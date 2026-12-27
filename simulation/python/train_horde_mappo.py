"""PyTorch CTDE MAPPO (Multi-Agent PPO) trainer for Winter Coop Hybrid HordeAI.

Trains a decentralized shared actor ``HordeActor(28 -> 64 -> 64 -> 9, Tanh)`` paired
with a training-only centralized critic ``CentralCritic([28 || 8] -> 64 -> 64 -> 1, Tanh)``
across parallel LuaJIT simulation workers (``simulation/lua/rl_worker.lua``).

Implements the frozen v1 contract in ``simulation/docs/RL_CONTRACT.md``.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
import json
import math
import os
from pathlib import Path
import random
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical
import torch.nn.functional as F

try:
    from .export_policy_lua import (
        build_actor_module_from_state_dict,
        export_actor_to_lua,
        verify_python_lua_parity,
    )
    from .luajit_bridge import ParallelLuaJITPool
    from .winter_coop_env import (
        ACT_DIM,
        GLOBAL_DIM,
        HERO_STRATEGIES,
        OBS_DIM,
        _TRUNCATION_OUTCOMES,
        _validate_vector,
    )
except ImportError:
    from export_policy_lua import (
        build_actor_module_from_state_dict,
        export_actor_to_lua,
        verify_python_lua_parity,
    )
    from luajit_bridge import ParallelLuaJITPool
    from winter_coop_env import (
        ACT_DIM,
        GLOBAL_DIM,
        HERO_STRATEGIES,
        OBS_DIM,
        _TRUNCATION_OUTCOMES,
        _validate_vector,
    )

REWARD_COMPONENT_KEYS: tuple[str, ...] = (
    "r_encircle",
    "r_role",
    "r_pressure_balance",
    "r_survival_flow",
    "r_engagement_cap",
)

BEHAVIORAL_METRIC_KEYS: tuple[str, ...] = (
    "angular_spread",
    "clumping_rate",
    "role_fidelity",
    "pressure_balance",
    "hazard_exposure_rate",
    "stall_rate",
)

ALL_TRACKED_METRIC_KEYS: tuple[str, ...] = REWARD_COMPONENT_KEYS + BEHAVIORAL_METRIC_KEYS

DEFAULT_WORKER_SCRIPT = Path(__file__).resolve().parent.parent / "lua" / "rl_worker.lua"
DEFAULT_WORKDIR = Path(__file__).resolve().parents[2]
DEFAULT_ARTIFACTS_DIR = Path(__file__).resolve().parent.parent / "artifacts"


def _orthogonal_init_mlp(
    module: nn.Sequential,
    *,
    hidden_gain: float = math.sqrt(2.0),
    output_gain: float = 0.01,
) -> None:
    linear_layers = [layer for layer in module if isinstance(layer, nn.Linear)]
    for idx, layer in enumerate(linear_layers):
        gain = output_gain if idx == len(linear_layers) - 1 else hidden_gain
        nn.init.orthogonal_(layer.weight, gain=gain)
        nn.init.constant_(layer.bias, 0.0)


class HordeActor(nn.Module):
    """Decentralized shared actor: ``28 -> H1 [Tanh] -> H2 [Tanh] -> 9``.

    Uses ``self.net`` Sequential keys (``net.0``, ``net.2``, ``net.4``) directly
    compatible with ``simulation/python/export_policy_lua.py``.
    """

    def __init__(
        self,
        obs_dim: int = OBS_DIM,
        act_dim: int = ACT_DIM,
        hidden: tuple[int, int] = (64, 64),
    ) -> None:
        super().__init__()
        h1, h2 = int(hidden[0]), int(hidden[1])
        self.obs_dim = int(obs_dim)
        self.act_dim = int(act_dim)
        self.hidden = (h1, h2)
        self.net = nn.Sequential(
            nn.Linear(self.obs_dim, h1),
            nn.Tanh(),
            nn.Linear(h1, h2),
            nn.Tanh(),
            nn.Linear(h2, self.act_dim),
        )
        _orthogonal_init_mlp(self.net, hidden_gain=math.sqrt(2.0), output_gain=0.01)

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        return self.net(obs)

    def get_action_and_log_prob(
        self,
        obs: torch.Tensor,
        action: torch.Tensor | None = None,
        *,
        deterministic: bool = False,
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
        logits = self.forward(obs)
        if not torch.all(torch.isfinite(logits)):
            raise RuntimeError("HordeActor produced non-finite logits.")
        dist = Categorical(logits=logits)
        if action is None:
            if deterministic:
                action = torch.argmax(logits, dim=-1)
            else:
                action = dist.sample()
        log_prob = dist.log_prob(action)
        entropy = dist.entropy()
        return action, log_prob, entropy, logits


class CentralCritic(nn.Module):
    """Training-only CTDE centralized critic: ``[local (28) || global (8)] -> H1 -> H2 -> 1``.

    Discarded completely when exporting the actor to pure Lua.
    """

    def __init__(
        self,
        local_dim: int = OBS_DIM,
        global_dim: int = GLOBAL_DIM,
        hidden: tuple[int, int] = (64, 64),
    ) -> None:
        super().__init__()
        h1, h2 = int(hidden[0]), int(hidden[1])
        self.local_dim = int(local_dim)
        self.global_dim = int(global_dim)
        self.hidden = (h1, h2)
        self.net = nn.Sequential(
            nn.Linear(self.local_dim + self.global_dim, h1),
            nn.Tanh(),
            nn.Linear(h1, h2),
            nn.Tanh(),
            nn.Linear(h2, 1),
        )
        _orthogonal_init_mlp(self.net, hidden_gain=math.sqrt(2.0), output_gain=1.0)

    def forward(self, local_obs: torch.Tensor, global_obs: torch.Tensor) -> torch.Tensor:
        x = torch.cat([local_obs, global_obs], dim=-1)
        val = self.net(x).squeeze(-1)
        if not torch.all(torch.isfinite(val)):
            raise RuntimeError("CentralCritic produced non-finite values.")
        return val


@dataclass
class StepRecord:
    obs: np.ndarray
    global_obs: np.ndarray
    action: int
    log_prob: float
    reward: float
    value: float


@dataclass
class RolloutBatch:
    obs: torch.Tensor
    global_obs: torch.Tensor
    actions: torch.Tensor
    log_probs: torch.Tensor
    advantages: torch.Tensor
    returns: torch.Tensor
    values: torch.Tensor

    def __len__(self) -> int:
        return int(self.actions.shape[0])


def _is_finite_number(val: Any) -> bool:
    if isinstance(val, bool):
        return False
    if isinstance(val, (int, float, np.integer, np.floating)):
        return math.isfinite(float(val))
    return False


def _parse_global_obs(resp: Mapping[str, Any]) -> np.ndarray:
    if "global_obs" not in resp:
        raise ValueError("Worker response missing required 'global_obs' field.")
    return _validate_vector(resp["global_obs"], GLOBAL_DIM, "global_obs", low=-2.0, high=4.0)


def _parse_agent_obs(entry: Mapping[str, Any], uid: str) -> np.ndarray:
    if "obs" not in entry:
        raise ValueError(f"Agent entry {uid!r} missing required 'obs' field.")
    return _validate_vector(entry["obs"], OBS_DIM, f"obs[{uid}]", low=-2.0, high=2.0)


def _extract_alive_obs(resp: Mapping[str, Any]) -> dict[str, np.ndarray]:
    raw_agents = resp.get("agents")
    if not isinstance(raw_agents, Mapping):
        raise ValueError("Worker response missing dict 'agents' field.")
    out: dict[str, np.ndarray] = {}
    for uid in sorted(str(k) for k in raw_agents.keys()):
        entry = raw_agents[uid]
        if not isinstance(entry, Mapping):
            raise ValueError(f"Agent entry for {uid!r} must be a dict.")
        if bool(entry.get("alive", True)):
            out[uid] = _parse_agent_obs(entry, uid)
    return out


def _is_truncated_outcome(done: bool, outcome: str) -> bool:
    return done and outcome.lower() in _TRUNCATION_OUTCOMES


def _next_disjoint_seed(
    base_seed: int,
    counter: int,
    *,
    forbidden_start: int = 5000,
    forbidden_end: int = 5099,
) -> int:
    """Generate deterministic episode seeds disjoint from the held-out eval range."""
    span = forbidden_end - forbidden_start + 1
    candidate = int(base_seed) + int(counter)
    if forbidden_start <= candidate <= forbidden_end:
        candidate += span
    return candidate


def _sample_dr_cadence(rng: random.Random) -> float:
    return round(rng.uniform(0.2, 0.8), 2)


def compute_gae_for_segment(
    segment: Sequence[StepRecord],
    *,
    bootstrap_value: float,
    gamma: float,
    gae_lambda: float,
) -> tuple[list[float], list[float]]:
    """Compute exact per-agent GAE advantages and returns for one continuous lifetime."""
    n = len(segment)
    advantages = [0.0] * n
    returns = [0.0] * n
    last_gae = 0.0
    next_value = float(bootstrap_value)

    for idx in range(n - 1, -1, -1):
        rec = segment[idx]
        delta = float(rec.reward) + gamma * next_value - float(rec.value)
        last_gae = delta + gamma * gae_lambda * last_gae
        advantages[idx] = last_gae
        returns[idx] = last_gae + float(rec.value)
        next_value = float(rec.value)

    return advantages, returns


def _collate_rollout(
    obs_list: list[np.ndarray],
    global_list: list[np.ndarray],
    action_list: list[int],
    log_prob_list: list[float],
    adv_list: list[float],
    ret_list: list[float],
    val_list: list[float],
) -> RolloutBatch | None:
    if not action_list:
        return None
    return RolloutBatch(
        obs=torch.from_numpy(np.stack(obs_list, axis=0).astype(np.float32, copy=False)),
        global_obs=torch.from_numpy(np.stack(global_list, axis=0).astype(np.float32, copy=False)),
        actions=torch.tensor(action_list, dtype=torch.int64),
        log_probs=torch.tensor(log_prob_list, dtype=torch.float32),
        advantages=torch.tensor(adv_list, dtype=torch.float32),
        returns=torch.tensor(ret_list, dtype=torch.float32),
        values=torch.tensor(val_list, dtype=torch.float32),
    )


@dataclass
class EpisodeAccumulator:
    """Tracks reward components, behavioral metrics, and actions for one episode."""

    seed: int
    hero_strategy: str
    env_steps: int = 0
    agent_steps: int = 0
    total_reward: float = 0.0
    action_counts: list[int] = field(default_factory=lambda: [0] * ACT_DIM)
    worker_action_counts_seen: bool = False
    metric_sums: dict[str, float] = field(default_factory=dict)
    metric_counts: dict[str, int] = field(default_factory=dict)
    resp_metric_sums: dict[str, float] = field(default_factory=dict)
    resp_metric_counts: dict[str, int] = field(default_factory=dict)
    final_resp_metrics: dict[str, float] = field(default_factory=dict)
    sim_time: float = 0.0
    outcome: str = "running"
    enemy_kills: float | None = None
    hero_deaths: float | None = None
    hang_detected: bool = False

    def _add_agent_metric(self, key: str, value: Any) -> None:
        if _is_finite_number(value):
            fval = float(value)
            self.metric_sums[key] = self.metric_sums.get(key, 0.0) + fval
            self.metric_counts[key] = self.metric_counts.get(key, 0) + 1

    def _add_resp_metric(self, key: str, value: Any) -> None:
        if _is_finite_number(value):
            fval = float(value)
            self.resp_metric_sums[key] = self.resp_metric_sums.get(key, 0.0) + fval
            self.resp_metric_counts[key] = self.resp_metric_counts.get(key, 0) + 1

    def record_step(
        self,
        resp: Mapping[str, Any],
        *,
        submitted_actions: Mapping[str, int] | None = None,
        counted_rewards: Mapping[str, float] | None = None,
    ) -> None:
        self.env_steps += 1
        self.sim_time = float(resp.get("time", self.sim_time))
        self.outcome = str(resp.get("outcome", self.outcome))

        raw_agents = resp.get("agents") or {}
        if counted_rewards is not None:
            for _, rew in counted_rewards.items():
                self.agent_steps += 1
                self.total_reward += float(rew)
        elif isinstance(raw_agents, Mapping):
            for _, entry in raw_agents.items():
                if not isinstance(entry, Mapping):
                    continue
                if bool(entry.get("alive", True)) or "reward" in entry:
                    rew = entry.get("reward", 0.0)
                    if _is_finite_number(rew):
                        self.agent_steps += 1
                        self.total_reward += float(rew)

        if submitted_actions:
            for act in submitted_actions.values():
                if 0 <= int(act) < ACT_DIM:
                    self.action_counts[int(act)] += 1
        elif isinstance(raw_agents, Mapping):
            for _, entry in raw_agents.items():
                if not isinstance(entry, Mapping):
                    continue
                u_metrics = entry.get("metrics") or {}
                raw_act = entry.get("action")
                if raw_act is None and isinstance(u_metrics, Mapping):
                    raw_act = u_metrics.get("action_id", u_metrics.get("action"))
                if isinstance(raw_act, (int, np.integer)) and not isinstance(raw_act, bool):
                    idx = int(raw_act)
                    if 0 <= idx < ACT_DIM:
                        self.action_counts[idx] += 1
                        self.worker_action_counts_seen = True

        if isinstance(raw_agents, Mapping):
            for _, entry in raw_agents.items():
                if not isinstance(entry, Mapping):
                    continue
                u_metrics = entry.get("metrics")
                if not isinstance(u_metrics, Mapping):
                    continue
                for key in ALL_TRACKED_METRIC_KEYS:
                    if key in u_metrics:
                        self._add_agent_metric(key, u_metrics[key])

        resp_metrics = resp.get("metrics")
        if isinstance(resp_metrics, Mapping):
            for key in ALL_TRACKED_METRIC_KEYS:
                if key in resp_metrics:
                    self._add_resp_metric(key, resp_metrics[key])
                    if bool(resp.get("done", False)) and _is_finite_number(resp_metrics[key]):
                        self.final_resp_metrics[key] = float(resp_metrics[key])
            # Exact keys emitted by horde_policy_bridge.lua:getEpisodeMetrics()
            if bool(resp.get("done", False)):
                ep_key_aliases = {
                    "mean_angular_spread": "angular_spread",
                    "r_encircle_mean": "r_encircle",
                    "r_role_mean": "r_role",
                    "r_pressure_balance_mean": "r_pressure_balance",
                    "r_survival_flow_mean": "r_survival_flow",
                    "r_engagement_cap_mean": "r_engagement_cap",
                }
                for src_key, dst_key in ep_key_aliases.items():
                    if src_key in resp_metrics and _is_finite_number(resp_metrics[src_key]):
                        self.final_resp_metrics[dst_key] = float(resp_metrics[src_key])
            for key in (
                "tactical_score",
                "mean_reward",
                "enemy_kills",
                "hero_deaths",
                "enemyKills",
                "heroDeaths",
                "baseline_fallbacks",
                "total_hero_dmg",
                "hero_displacement",
            ):
                if key in resp_metrics and _is_finite_number(resp_metrics[key]):
                    self.final_resp_metrics[key] = float(resp_metrics[key])
            if resp_metrics.get("hang_detected") or resp_metrics.get("softlock"):
                self.hang_detected = True
            if bool(resp.get("done", False)) and "action_counts" in resp_metrics:
                raw_counts = resp_metrics.get("action_counts")
                if isinstance(raw_counts, Sequence) and len(raw_counts) == ACT_DIM:
                    if all(_is_finite_number(c) for c in raw_counts):
                        parsed = [int(round(float(c))) for c in raw_counts]
                        if not submitted_actions or sum(parsed) > 0:
                            self.action_counts = parsed
                            self.worker_action_counts_seen = True
                elif isinstance(raw_counts, Mapping):
                    parsed = [0] * ACT_DIM
                    any_val = False
                    for idx in range(ACT_DIM):
                        v = raw_counts.get(str(idx), raw_counts.get(idx))
                        if _is_finite_number(v):
                            parsed[idx] = int(round(float(v)))
                            any_val = True
                    if any_val and (not submitted_actions or sum(parsed) > 0):
                        self.action_counts = parsed
                        self.worker_action_counts_seen = True

    def finalize(self) -> dict[str, Any]:
        mean_step_reward = (
            self.total_reward / float(self.agent_steps) if self.agent_steps > 0 else 0.0
        )
        metrics: dict[str, float | None] = {}
        for key in REWARD_COMPONENT_KEYS:
            if self.metric_counts.get(key, 0) > 0:
                metrics[key] = self.metric_sums[key] / float(self.metric_counts[key])
            elif key in self.final_resp_metrics:
                metrics[key] = self.final_resp_metrics[key]
            elif self.resp_metric_counts.get(key, 0) > 0:
                metrics[key] = self.resp_metric_sums[key] / float(self.resp_metric_counts[key])
            else:
                metrics[key] = None
        for key in BEHAVIORAL_METRIC_KEYS:
            # Prefer exact final cumulative episode ratio from horde_policy_bridge.lua.
            if key in self.final_resp_metrics:
                metrics[key] = self.final_resp_metrics[key]
            elif self.metric_counts.get(key, 0) > 0:
                metrics[key] = self.metric_sums[key] / float(self.metric_counts[key])
            elif self.resp_metric_counts.get(key, 0) > 0:
                metrics[key] = self.resp_metric_sums[key] / float(self.resp_metric_counts[key])
            else:
                metrics[key] = None

        if "tactical_score" in self.final_resp_metrics:
            tactical_score = self.final_resp_metrics["tactical_score"]
            tactical_score_source = "worker"
        else:
            tactical_score = mean_step_reward
            tactical_score_source = "mean_step_reward"

        total_actions = sum(self.action_counts)
        if total_actions > 0:
            action_dist: list[float] | None = [
                float(c) / float(total_actions) for c in self.action_counts
            ]
        else:
            action_dist = None

        enemy_kills = self.final_resp_metrics.get(
            "enemy_kills", self.final_resp_metrics.get("enemyKills")
        )
        hero_deaths = self.final_resp_metrics.get(
            "hero_deaths", self.final_resp_metrics.get("heroDeaths")
        )

        return {
            "seed": int(self.seed),
            "hero_strategy": self.hero_strategy,
            "outcome": self.outcome,
            "sim_time": float(self.sim_time),
            "env_steps": int(self.env_steps),
            "agent_steps": int(self.agent_steps),
            "total_reward": float(self.total_reward),
            "mean_step_reward": float(mean_step_reward),
            "tactical_score": float(tactical_score),
            "tactical_score_source": tactical_score_source,
            "metrics": metrics,
            "action_counts": list(self.action_counts) if total_actions > 0 else None,
            "action_distribution": action_dist,
            "enemy_kills": enemy_kills,
            "hero_deaths": hero_deaths,
            "hang_detected": bool(self.hang_detected),
        }


def aggregate_episode_summaries(episodes: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    """Aggregate a list of finalized episode summary dicts."""
    if not episodes:
        return {"num_episodes": 0}

    def _mean(vals: Sequence[float]) -> float | None:
        return float(sum(vals) / len(vals)) if vals else None

    metric_means: dict[str, float | None] = {}
    for key in ALL_TRACKED_METRIC_KEYS:
        vals = [
            float(ep["metrics"][key])
            for ep in episodes
            if ep.get("metrics", {}).get(key) is not None
        ]
        metric_means[key] = _mean(vals)

    total_counts = [0] * ACT_DIM
    has_actions = False
    for ep in episodes:
        counts = ep.get("action_counts")
        if isinstance(counts, Sequence) and len(counts) == ACT_DIM:
            for i in range(ACT_DIM):
                total_counts[i] += int(counts[i])
            has_actions = True
    action_sum = sum(total_counts)
    action_dist = (
        [float(c) / float(action_sum) for c in total_counts]
        if (has_actions and action_sum > 0)
        else None
    )

    outcomes: dict[str, int] = {}
    for ep in episodes:
        out = str(ep.get("outcome", "unknown"))
        outcomes[out] = outcomes.get(out, 0) + 1

    kills = [float(ep["enemy_kills"]) for ep in episodes if ep.get("enemy_kills") is not None]
    deaths = [float(ep["hero_deaths"]) for ep in episodes if ep.get("hero_deaths") is not None]
    hangs = sum(1 for ep in episodes if ep.get("hang_detected"))

    return {
        "num_episodes": len(episodes),
        "mean_step_reward": _mean([float(ep["mean_step_reward"]) for ep in episodes]),
        "tactical_score": _mean([float(ep["tactical_score"]) for ep in episodes]),
        "mean_episode_reward": _mean([float(ep["total_reward"]) for ep in episodes]),
        "mean_sim_time": _mean([float(ep["sim_time"]) for ep in episodes]),
        "mean_env_steps": _mean([float(ep["env_steps"]) for ep in episodes]),
        "mean_agent_steps": _mean([float(ep["agent_steps"]) for ep in episodes]),
        "mean_enemy_kills": _mean(kills),
        "mean_hero_deaths": _mean(deaths),
        "hang_count": int(hangs),
        "outcomes": outcomes,
        "metrics": metric_means,
        "action_counts": total_counts if (has_actions and action_sum > 0) else None,
        "action_distribution": action_dist,
    }


def _reset_subset(
    pool: ParallelLuaJITPool,
    indices: Sequence[int],
    configs: Sequence[Mapping[str, Any]],
) -> dict[int, dict[str, Any]]:
    if not indices:
        return {}
    if len(indices) == 1:
        idx = indices[0]
        return {idx: pool.reset_one(idx, **dict(configs[0]))}
    results: dict[int, dict[str, Any]] = {}
    with ThreadPoolExecutor(max_workers=len(indices)) as exc:
        futs = {
            idx: exc.submit(pool.reset_one, idx, **dict(cfg))
            for idx, cfg in zip(indices, configs)
        }
        for idx, fut in futs.items():
            results[idx] = fut.result()
    return results


def run_evaluation(
    pool: ParallelLuaJITPool,
    *,
    eval_cases: Sequence[tuple[int, str]],
    scenario: str,
    max_time: float,
    order_cadence: float,
    physics: Mapping[str, Any] | None = None,
    policy_mode: str = "external",
    actor: HordeActor | None = None,
    lua_policy_path: str | Path | None = None,
) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    """Run deterministic evaluation episodes across ``eval_cases = [(seed, strategy), ...]``."""
    if policy_mode == "external" and actor is None:
        raise ValueError("actor must be provided when policy_mode='external'.")

    if actor is not None:
        was_training = actor.training
        actor.eval()
    else:
        was_training = False

    resolved_lua = str(Path(lua_policy_path).expanduser().resolve()) if lua_policy_path else None
    episodes: list[dict[str, Any]] = []
    num_workers = len(pool)

    try:
        for batch_start in range(0, len(eval_cases), num_workers):
            batch = list(eval_cases[batch_start : batch_start + num_workers])
            active_count = len(batch)

            reset_cfgs: list[dict[str, Any]] = []
            for seed, strategy in batch:
                cfg: dict[str, Any] = {
                    "seed": int(seed),
                    "scenario": str(scenario),
                    "hero_strategy": str(strategy),
                    "domain_rand": False,
                    "order_cadence": float(order_cadence),
                    "max_time": float(max_time),
                    "policy_mode": str(policy_mode),
                }
                if physics is not None:
                    cfg["physics"] = dict(physics)
                if policy_mode == "lua_policy" and resolved_lua is not None:
                    cfg["policy_path"] = resolved_lua
                reset_cfgs.append(cfg)

            active_indices = list(range(active_count))
            resps = _reset_subset(pool, active_indices, reset_cfgs)

            obs_by_w: dict[int, dict[str, np.ndarray]] = {}
            acc_by_w: dict[int, EpisodeAccumulator] = {}
            done_flags: dict[int, bool] = {}

            for w, (seed, strategy) in enumerate(batch):
                if policy_mode == "lua_policy":
                    rm = resps[w].get("metrics") or {}
                    if rm.get("policy_loaded") is False:
                        raise RuntimeError(
                            f"LuaJIT worker {w} failed to load exported Lua policy: {resolved_lua}"
                        )
                obs_by_w[w] = _extract_alive_obs(resps[w])
                acc_by_w[w] = EpisodeAccumulator(seed=int(seed), hero_strategy=str(strategy))
                done_flags[w] = bool(resps[w].get("done", False))
                if done_flags[w]:
                    acc_by_w[w].outcome = str(resps[w].get("outcome", "init_done"))
                    acc_by_w[w].sim_time = float(resps[w].get("time", 0.0))

            while not all(done_flags.values()):
                pending_w = [w for w in range(active_count) if not done_flags[w]]
                actions_by_w: dict[int, dict[str, int]] = {w: {} for w in pending_w}

                if policy_mode == "external":
                    assert actor is not None
                    flat_obs: list[np.ndarray] = []
                    flat_keys: list[tuple[int, str]] = []
                    for w in pending_w:
                        for uid, obs_vec in obs_by_w[w].items():
                            flat_obs.append(obs_vec)
                            flat_keys.append((w, uid))
                    if flat_obs:
                        obs_t = torch.from_numpy(
                            np.stack(flat_obs, axis=0).astype(np.float32, copy=False)
                        )
                        with torch.no_grad():
                            logits = actor(obs_t)
                            if not torch.all(torch.isfinite(logits)):
                                raise RuntimeError("Actor produced non-finite logits during eval.")
                            greedy_acts = torch.argmax(logits, dim=-1).tolist()
                        for (w, uid), act_id in zip(flat_keys, greedy_acts):
                            actions_by_w[w][uid] = int(act_id)

                worker_mode = str(policy_mode)
                with ThreadPoolExecutor(max_workers=len(pending_w)) as exc:
                    futs = {
                        w: exc.submit(pool.step_one, w, actions_by_w[w], mode=worker_mode)
                        for w in pending_w
                    }
                    step_resps = {w: fut.result() for w, fut in futs.items()}

                for w in pending_w:
                    resp = step_resps[w]
                    submitted = actions_by_w[w] if policy_mode == "external" else None
                    acc_by_w[w].record_step(resp, submitted_actions=submitted)
                    if bool(resp.get("done", False)):
                        done_flags[w] = True
                        obs_by_w[w] = {}
                    else:
                        obs_by_w[w] = _extract_alive_obs(resp)

            for w in range(active_count):
                episodes.append(acc_by_w[w].finalize())
    finally:
        if actor is not None and was_training:
            actor.train()

    return aggregate_episode_summaries(episodes), episodes


def save_checkpoint(
    path: str | Path,
    *,
    actor: HordeActor,
    critic: CentralCritic,
    metadata: Mapping[str, Any],
) -> Path:
    """Save a ``weights_only=True``-safe PyTorch checkpoint compatible with ``export_policy_lua.py``."""
    out_path = Path(path).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    payload: dict[str, Any] = {
        "actor_state_dict": {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()},
        "critic_state_dict": {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()},
        "algorithm": str(metadata.get("algorithm", "MAPPO_CTDE")),
        "seed": int(metadata.get("seed", 0)),
        "trained_steps": int(metadata.get("trained_steps", 0)),
        "trained_env_steps": int(metadata.get("trained_env_steps", 0)),
        "scenario": str(metadata.get("scenario", "trolls")),
        "domain_rand": bool(metadata.get("domain_rand", True)),
        "metadata": dict(metadata),
    }
    torch.save(payload, out_path)
    return out_path


def load_actor_from_checkpoint(checkpoint_path: str | Path) -> tuple[HordeActor, dict[str, Any]]:
    """Load ``HordeActor`` strictly from a checkpoint saved by ``train_horde_mappo.py``."""
    ckpt_path = Path(checkpoint_path).expanduser().resolve()
    if not ckpt_path.is_file():
        raise FileNotFoundError(f"Checkpoint not found: {ckpt_path}")
    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=True)
    if not isinstance(ckpt, Mapping):
        raise TypeError(f"Checkpoint must be a mapping, got {type(ckpt).__name__}")
    raw_sd = ckpt.get("actor_state_dict", ckpt.get("actor", ckpt.get("state_dict", ckpt)))
    if not isinstance(raw_sd, Mapping):
        raise ValueError(f"Checkpoint {ckpt_path} does not contain a valid actor state_dict.")

    w1 = raw_sd.get("net.0.weight")
    w2 = raw_sd.get("net.2.weight")
    if isinstance(w1, torch.Tensor) and isinstance(w2, torch.Tensor):
        actor = HordeActor(
            obs_dim=int(w1.shape[1]),
            act_dim=ACT_DIM,
            hidden=(int(w1.shape[0]), int(w2.shape[0])),
        )
        actor.load_state_dict(raw_sd, strict=True)
    else:
        # Support arbitrary 3-layer actor dicts via export_policy_lua helper.
        seq_model, obs_mean, obs_std = build_actor_module_from_state_dict(raw_sd)
        if obs_mean is not None or obs_std is not None:
            raise ValueError(
                f"Checkpoint {ckpt_path} uses obs normalization stats, which HordeActor does not apply internally."
            )
        h1 = int(seq_model[0].out_features)
        h2 = int(seq_model[2].out_features)
        actor = HordeActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=(h1, h2))
        actor.net.load_state_dict(seq_model.state_dict(), strict=True)
    actor.eval()
    meta = dict(ckpt.get("metadata") or {})
    return actor, meta


def _collect_rollout(
    pool: ParallelLuaJITPool,
    actor: HordeActor,
    critic: CentralCritic,
    *,
    num_workers: int,
    steps_per_update: int,
    gamma: float,
    gae_lambda: float,
    obs_by_w: list[dict[str, np.ndarray]],
    global_by_w: list[np.ndarray],
    active_traj: list[dict[str, list[StepRecord]]],
    ep_acc: list[EpisodeAccumulator],
    completed_episodes: list[dict[str, Any]],
    next_ep_idx: list[int],
    train_seed: int,
    scenario: str,
    max_time: float,
    domain_rand: bool,
    base_cadence: float,
    dr_rng: random.Random,
) -> tuple[RolloutBatch | None, int, int]:
    """Collect ``steps_per_update`` parallel steps per worker and compute per-agent GAE."""
    actor.eval()
    critic.eval()

    buf_obs: list[np.ndarray] = []
    buf_global: list[np.ndarray] = []
    buf_act: list[int] = []
    buf_lp: list[float] = []
    buf_adv: list[float] = []
    buf_ret: list[float] = []
    buf_val: list[float] = []

    def _flush_segment(w: int, uid: str, bootstrap_value: float) -> None:
        seg = active_traj[w].pop(uid, None)
        if not seg:
            return
        advs, rets = compute_gae_for_segment(
            seg,
            bootstrap_value=bootstrap_value,
            gamma=gamma,
            gae_lambda=gae_lambda,
        )
        for rec, adv, ret in zip(seg, advs, rets):
            buf_obs.append(rec.obs)
            buf_global.append(rec.global_obs)
            buf_act.append(rec.action)
            buf_lp.append(rec.log_prob)
            buf_adv.append(adv)
            buf_ret.append(ret)
            buf_val.append(rec.value)

    env_steps_collected = 0
    for _ in range(steps_per_update):
        flat_obs: list[np.ndarray] = []
        flat_global: list[np.ndarray] = []
        flat_keys: list[tuple[int, str]] = []
        for w in range(num_workers):
            g_obs = global_by_w[w]
            for uid, o_vec in obs_by_w[w].items():
                flat_obs.append(o_vec)
                flat_global.append(g_obs)
                flat_keys.append((w, uid))

        actions_list: list[dict[str, int]] = [{} for _ in range(num_workers)]
        pending: list[dict[str, tuple[np.ndarray, np.ndarray, int, float, float]]] = [
            {} for _ in range(num_workers)
        ]

        if flat_obs:
            obs_t = torch.from_numpy(np.stack(flat_obs, axis=0).astype(np.float32, copy=False))
            glob_t = torch.from_numpy(np.stack(flat_global, axis=0).astype(np.float32, copy=False))
            with torch.no_grad():
                act_t, lp_t, _, _ = actor.get_action_and_log_prob(obs_t, deterministic=False)
                val_t = critic(obs_t, glob_t)
            acts_np = act_t.numpy()
            lps_np = lp_t.numpy()
            vals_np = val_t.numpy()
            for idx, (w, uid) in enumerate(flat_keys):
                a_id = int(acts_np[idx])
                actions_list[w][uid] = a_id
                pending[w][uid] = (
                    flat_obs[idx],
                    flat_global[idx],
                    a_id,
                    float(lps_np[idx]),
                    float(vals_np[idx]),
                )

        responses = pool.step_all(actions_list)
        env_steps_collected += num_workers

        # Collect truncated-episode surviving agents so bootstrap values are computed in one batch.
        trunc_keys: list[tuple[int, str]] = []
        trunc_obs: list[np.ndarray] = []
        trunc_global: list[np.ndarray] = []
        done_workers: list[int] = []

        for w in range(num_workers):
            resp = responses[w]
            ep_done = bool(resp.get("done", False))
            ep_outcome = str(resp.get("outcome", "running"))
            ep_truncated = _is_truncated_outcome(ep_done, ep_outcome)
            next_global = _parse_global_obs(resp)
            raw_agents = resp.get("agents")
            if not isinstance(raw_agents, Mapping):
                raise ValueError("Worker response missing dict 'agents' field.")

            counted_rewards: dict[str, float] = {}
            next_obs_map: dict[str, np.ndarray] = {}

            for uid, p_data in pending[w].items():
                obs_prev, glob_prev, act_prev, lp_prev, val_prev = p_data
                entry = raw_agents.get(uid)
                if entry is None:
                    # Died and pruned inside Lua during this step.
                    counted_rewards[uid] = 0.0
                    active_traj[w].setdefault(uid, []).append(
                        StepRecord(obs_prev, glob_prev, act_prev, lp_prev, 0.0, val_prev)
                    )
                    _flush_segment(w, uid, bootstrap_value=0.0)
                    continue

                if not isinstance(entry, Mapping):
                    raise ValueError(f"Agent entry for {uid!r} must be a dict.")
                rew = float(entry.get("reward", 0.0))
                if not math.isfinite(rew):
                    raise ValueError(f"Non-finite reward for agent {uid!r}: {rew!r}")
                counted_rewards[uid] = rew
                is_alive = bool(entry.get("alive", True))

                active_traj[w].setdefault(uid, []).append(
                    StepRecord(obs_prev, glob_prev, act_prev, lp_prev, rew, val_prev)
                )

                if not is_alive:
                    _flush_segment(w, uid, bootstrap_value=0.0)
                elif ep_done:
                    if ep_truncated:
                        next_o = _parse_agent_obs(entry, uid)
                        trunc_keys.append((w, uid))
                        trunc_obs.append(next_o)
                        trunc_global.append(next_global)
                    else:
                        _flush_segment(w, uid, bootstrap_value=0.0)
                else:
                    next_obs_map[uid] = _parse_agent_obs(entry, uid)

            # Register newly spawned alive units for next step (no prior action yet).
            if not ep_done:
                for raw_uid in sorted(str(k) for k in raw_agents.keys()):
                    if raw_uid in pending[w]:
                        continue
                    entry = raw_agents[raw_uid]
                    if not isinstance(entry, Mapping):
                        continue
                    if bool(entry.get("alive", True)):
                        next_obs_map[raw_uid] = _parse_agent_obs(entry, raw_uid)

            ep_acc[w].record_step(
                resp,
                submitted_actions=actions_list[w],
                counted_rewards=counted_rewards,
            )

            if ep_done:
                done_workers.append(w)
            else:
                obs_by_w[w] = next_obs_map
                global_by_w[w] = next_global

        if trunc_keys:
            t_obs = torch.from_numpy(np.stack(trunc_obs, axis=0).astype(np.float32, copy=False))
            t_glob = torch.from_numpy(np.stack(trunc_global, axis=0).astype(np.float32, copy=False))
            with torch.no_grad():
                t_vals = critic(t_obs, t_glob).numpy()
            for idx, (w, uid) in enumerate(trunc_keys):
                _flush_segment(w, uid, bootstrap_value=float(t_vals[idx]))

        if done_workers:
            reset_cfgs: list[dict[str, Any]] = []
            for w in done_workers:
                # Defensive flush in case any stale segment somehow existed.
                for stale_uid in list(active_traj[w].keys()):
                    _flush_segment(w, stale_uid, bootstrap_value=0.0)
                completed_episodes.append(ep_acc[w].finalize())

                ep_id = next_ep_idx[0]
                next_ep_idx[0] += 1
                ep_seed = _next_disjoint_seed(train_seed, ep_id)
                ep_strat = HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)]
                cadence = _sample_dr_cadence(dr_rng) if domain_rand else base_cadence
                reset_cfgs.append(
                    {
                        "seed": ep_seed,
                        "scenario": scenario,
                        "hero_strategy": ep_strat,
                        "domain_rand": domain_rand,
                        "order_cadence": cadence,
                        "max_time": max_time,
                        "policy_mode": "external",
                    }
                )
            reset_resps = _reset_subset(pool, done_workers, reset_cfgs)
            for w, cfg in zip(done_workers, reset_cfgs):
                r_resp = reset_resps[w]
                obs_by_w[w] = _extract_alive_obs(r_resp)
                global_by_w[w] = _parse_global_obs(r_resp)
                active_traj[w] = {}
                ep_acc[w] = EpisodeAccumulator(
                    seed=int(cfg["seed"]),
                    hero_strategy=str(cfg["hero_strategy"]),
                )

    # Bootstrap all surviving trajectories at the rollout horizon boundary.
    tail_keys: list[tuple[int, str]] = []
    tail_obs: list[np.ndarray] = []
    tail_global: list[np.ndarray] = []
    for w in range(num_workers):
        g_obs = global_by_w[w]
        for uid, seg in active_traj[w].items():
            if not seg:
                continue
            o_vec = obs_by_w[w].get(uid)
            if o_vec is None:
                _flush_segment(w, uid, bootstrap_value=0.0)
                continue
            tail_keys.append((w, uid))
            tail_obs.append(o_vec)
            tail_global.append(g_obs)

    if tail_keys:
        t_obs = torch.from_numpy(np.stack(tail_obs, axis=0).astype(np.float32, copy=False))
        t_glob = torch.from_numpy(np.stack(tail_global, axis=0).astype(np.float32, copy=False))
        with torch.no_grad():
            t_vals = critic(t_obs, t_glob).numpy()
        for idx, (w, uid) in enumerate(tail_keys):
            _flush_segment(w, uid, bootstrap_value=float(t_vals[idx]))

    # Clear any empty residual lists; live obs_by_w/global_by_w continue into the next update.
    for w in range(num_workers):
        active_traj[w].clear()

    batch = _collate_rollout(
        buf_obs, buf_global, buf_act, buf_lp, buf_adv, buf_ret, buf_val
    )
    transitions = len(batch) if batch is not None else 0
    return batch, env_steps_collected, transitions


def ppo_update(
    actor: HordeActor,
    critic: CentralCritic,
    optimizer: torch.optim.Optimizer,
    batch: RolloutBatch,
    *,
    clip_eps: float,
    vf_coef: float,
    ent_coef: float,
    max_grad_norm: float,
    ppo_epochs: int,
    minibatch_size: int,
) -> dict[str, float]:
    """Perform PPO clipped surrogate + critic MSE + entropy bonus optimization."""
    actor.train()
    critic.train()

    n = len(batch)
    adv = batch.advantages
    if n > 1:
        adv = (adv - adv.mean()) / (adv.std(unbiased=False) + 1e-8)

    with torch.no_grad():
        ret_var = float(torch.var(batch.returns, unbiased=False).item())
        if ret_var > 1e-8:
            explained_var = 1.0 - float(
                torch.var(batch.returns - batch.values, unbiased=False).item()
            ) / ret_var
        else:
            explained_var = 0.0

    actor_params = list(actor.parameters())
    critic_params = list(critic.parameters())
    pi_losses: list[float] = []
    vf_losses: list[float] = []
    entropies: list[float] = []
    approx_kls: list[float] = []
    clip_fracs: list[float] = []

    mb_size = max(1, min(int(minibatch_size), n))
    for _ in range(ppo_epochs):
        perm = torch.randperm(n)
        for start in range(0, n, mb_size):
            idx = perm[start : start + mb_size]
            b_obs = batch.obs[idx]
            b_glob = batch.global_obs[idx]
            b_act = batch.actions[idx]
            b_old_lp = batch.log_probs[idx]
            b_adv = adv[idx]
            b_ret = batch.returns[idx]

            _, new_lp, entropy, _ = actor.get_action_and_log_prob(b_obs, action=b_act)
            ent_mean = entropy.mean()

            log_ratio = new_lp - b_old_lp
            ratio = torch.exp(torch.clamp(log_ratio, -20.0, 20.0))

            surr1 = ratio * b_adv
            surr2 = torch.clamp(ratio, 1.0 - clip_eps, 1.0 + clip_eps) * b_adv
            policy_loss = -torch.min(surr1, surr2).mean()

            new_val = critic(b_obs, b_glob)
            value_loss = 0.5 * F.mse_loss(new_val, b_ret)

            loss = policy_loss + vf_coef * value_loss - ent_coef * ent_mean
            if not torch.isfinite(loss):
                raise RuntimeError(
                    f"Non-finite PPO loss: pi={policy_loss.item()}, vf={value_loss.item()}, ent={ent_mean.item()}"
                )

            optimizer.zero_grad(set_to_none=True)
            loss.backward()
            # Clip actor and critic independently so large critic value loss never squashes actor policy steps.
            nn.utils.clip_grad_norm_(actor_params, max_grad_norm)
            nn.utils.clip_grad_norm_(critic_params, max_grad_norm)
            optimizer.step()

            with torch.no_grad():
                approx_kl = ((ratio - 1.0) - log_ratio).mean().item()
                clip_frac = ((ratio - 1.0).abs() > clip_eps).float().mean().item()

            pi_losses.append(float(policy_loss.item()))
            vf_losses.append(float(value_loss.item()))
            entropies.append(float(ent_mean.item()))
            approx_kls.append(float(approx_kl))
            clip_fracs.append(float(clip_frac))

    return {
        "policy_loss": float(sum(pi_losses) / len(pi_losses)),
        "value_loss": float(sum(vf_losses) / len(vf_losses)),
        "entropy": float(sum(entropies) / len(entropies)),
        "approx_kl": float(sum(approx_kls) / len(approx_kls)),
        "clip_frac": float(sum(clip_fracs) / len(clip_fracs)),
        "explained_var": float(explained_var),
    }


def _init_training_workers(
    pool: ParallelLuaJITPool,
    *,
    num_workers: int,
    next_ep_idx: list[int],
    train_seed: int,
    scenario: str,
    max_time: float,
    domain_rand: bool,
    base_cadence: float,
    dr_rng: random.Random,
) -> tuple[
    list[dict[str, np.ndarray]],
    list[np.ndarray],
    list[dict[str, list[StepRecord]]],
    list[EpisodeAccumulator],
]:
    cfgs: list[dict[str, Any]] = []
    for _ in range(num_workers):
        ep_id = next_ep_idx[0]
        next_ep_idx[0] += 1
        ep_seed = _next_disjoint_seed(train_seed, ep_id)
        ep_strat = HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)]
        cadence = _sample_dr_cadence(dr_rng) if domain_rand else base_cadence
        cfgs.append(
            {
                "seed": ep_seed,
                "scenario": scenario,
                "hero_strategy": ep_strat,
                "domain_rand": domain_rand,
                "order_cadence": cadence,
                "max_time": max_time,
                "policy_mode": "external",
            }
        )
    resps = pool.reset_all(cfgs)
    obs_by_w = [_extract_alive_obs(r) for r in resps]
    global_by_w = [_parse_global_obs(r) for r in resps]
    active_traj: list[dict[str, list[StepRecord]]] = [{} for _ in range(num_workers)]
    ep_acc = [
        EpisodeAccumulator(seed=int(cfg["seed"]), hero_strategy=str(cfg["hero_strategy"]))
        for cfg in cfgs
    ]
    return obs_by_w, global_by_w, active_traj, ep_acc


def _parse_eval_seeds(spec: str) -> list[int]:
    spec = spec.strip()
    if ".." in spec:
        left, right = spec.split("..", 1)
        start, end = int(left), int(right)
        if end < start:
            raise ValueError(f"Invalid seed range {spec!r}")
        return list(range(start, end + 1))
    if "-" in spec and "," not in spec and not spec.startswith("-"):
        left, right = spec.split("-", 1)
        start, end = int(left), int(right)
        if end < start:
            raise ValueError(f"Invalid seed range {spec!r}")
        return list(range(start, end + 1))
    return [int(tok.strip()) for tok in spec.split(",") if tok.strip()]


def _fmt_opt(val: float | None, digits: int = 3) -> str:
    if val is None or not math.isfinite(val):
        return "N/A"
    return f"{val:.{digits}f}"


def train(args: argparse.Namespace) -> dict[str, Any]:
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    if args.torch_threads > 0:
        torch.set_num_threads(int(args.torch_threads))

    hidden = (int(args.hidden_dim), int(args.hidden_dim))
    actor = HordeActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=hidden)
    critic = CentralCritic(local_dim=OBS_DIM, global_dim=GLOBAL_DIM, hidden=hidden)
    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=float(args.lr),
        eps=1e-5,
    )

    eval_seeds = _parse_eval_seeds(args.eval_seeds)
    eval_cases = [
        (seed, HERO_STRATEGIES[i % len(HERO_STRATEGIES)])
        for i, seed in enumerate(eval_seeds)
    ]

    dr_rng = random.Random(args.seed + 7919)
    next_ep_idx = [0]
    total_env_steps = 0
    total_transitions = 0
    history: list[dict[str, Any]] = []
    eval_history: list[dict[str, Any]] = []
    best_eval_score: float | None = None
    best_update: int | None = None
    best_actor_sd: dict[str, torch.Tensor] | None = None

    ckpt_out = Path(args.checkpoint_out).expanduser().resolve()
    best_ckpt_out = ckpt_out.with_name(ckpt_out.stem + "_best" + ckpt_out.suffix)
    metrics_out = Path(args.metrics_out).expanduser().resolve()

    t_start = time.perf_counter()
    print(
        f"[MAPPO] Starting training: scenario={args.scenario} updates={args.updates} "
        f"workers={args.num_workers} steps/worker={args.steps_per_update} "
        f"domain_rand={args.domain_rand} seed={args.seed} eval_cases={len(eval_cases)}"
    )

    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=args.worker_script,
        workdir=args.workdir,
        luajit_exe=args.luajit_exe,
        request_timeout=args.request_timeout,
    ) as pool:
        obs_by_w, global_by_w, active_traj, ep_acc = _init_training_workers(
            pool,
            num_workers=args.num_workers,
            next_ep_idx=next_ep_idx,
            train_seed=args.seed,
            scenario=args.scenario,
            max_time=args.max_time,
            domain_rand=args.domain_rand,
            base_cadence=args.order_cadence,
            dr_rng=dr_rng,
        )

        for update in range(1, args.updates + 1):
            u_start = time.perf_counter()
            if args.updates > 1:
                frac = float(update - 1) / float(args.updates - 1)
            else:
                frac = 0.0
            ent_coef = args.ent_start + frac * (args.ent_end - args.ent_start)
            cur_lr = (
                args.lr * (1.0 - 0.9 * frac) if args.anneal_lr else float(args.lr)
            )
            for pg in optimizer.param_groups:
                pg["lr"] = cur_lr

            completed_eps: list[dict[str, Any]] = []
            batch, env_steps, transitions = _collect_rollout(
                pool,
                actor,
                critic,
                num_workers=args.num_workers,
                steps_per_update=args.steps_per_update,
                gamma=args.gamma,
                gae_lambda=args.gae_lambda,
                obs_by_w=obs_by_w,
                global_by_w=global_by_w,
                active_traj=active_traj,
                ep_acc=ep_acc,
                completed_episodes=completed_eps,
                next_ep_idx=next_ep_idx,
                train_seed=args.seed,
                scenario=args.scenario,
                max_time=args.max_time,
                domain_rand=args.domain_rand,
                base_cadence=args.order_cadence,
                dr_rng=dr_rng,
            )
            total_env_steps += env_steps
            total_transitions += transitions

            if batch is None or len(batch) == 0:
                print(
                    f"[MAPPO] update={update:03d}/{args.updates:03d} "
                    f"WARNING: 0 agent transitions collected; skipping optimizer step."
                )
                continue

            ppo_stats = ppo_update(
                actor,
                critic,
                optimizer,
                batch,
                clip_eps=args.clip_eps,
                vf_coef=args.vf_coef,
                ent_coef=ent_coef,
                max_grad_norm=args.max_grad_norm,
                ppo_epochs=args.ppo_epochs,
                minibatch_size=args.minibatch_size,
            )

            u_elapsed = time.perf_counter() - u_start
            total_elapsed = time.perf_counter() - t_start
            tps = float(transitions) / max(u_elapsed, 1e-6)
            ep_summary = aggregate_episode_summaries(completed_eps)
            train_rew_str = _fmt_opt(ep_summary.get("mean_step_reward"))

            record: dict[str, Any] = {
                "update": update,
                "elapsed_s": round(total_elapsed, 3),
                "update_s": round(u_elapsed, 3),
                "env_steps": env_steps,
                "transitions": transitions,
                "transitions_per_sec": round(tps, 1),
                "total_env_steps": total_env_steps,
                "total_transitions": total_transitions,
                "lr": cur_lr,
                "ent_coef": ent_coef,
                "ppo": ppo_stats,
                "completed_episodes": ep_summary,
            }
            history.append(record)

            print(
                f"[MAPPO] upd {update:03d}/{args.updates:03d} | "
                f"trans={transitions:5d} ({tps:7.0f}/s) | "
                f"pi={ppo_stats['policy_loss']:+.4f} vf={ppo_stats['value_loss']:.4f} "
                f"ent={ppo_stats['entropy']:.3f} kl={ppo_stats['approx_kl']:.4f} "
                f"ev={ppo_stats['explained_var']:+.2f} | "
                f"eps={len(completed_eps):2d} rew={train_rew_str} | "
                f"t={total_elapsed:6.1f}s"
            )

            should_eval = (
                args.eval_every > 0
                and len(eval_cases) > 0
                and (update % args.eval_every == 0 or update == args.updates)
            )
            if should_eval:
                eval_summary, eval_eps = run_evaluation(
                    pool,
                    eval_cases=eval_cases,
                    scenario=args.scenario,
                    max_time=args.max_time,
                    order_cadence=args.order_cadence,
                    physics={
                        "turnRateScale": 1.0,
                        "moveSpeedScale": 1.0,
                        "windupScale": 1.0,
                        "hullSeparation": True,
                    },
                    policy_mode="external",
                    actor=actor,
                )
                eval_score = eval_summary.get("tactical_score")
                eval_record = {
                    "update": update,
                    "total_transitions": total_transitions,
                    "summary": eval_summary,
                    "episodes": eval_eps,
                }
                eval_history.append(eval_record)

                if eval_score is not None and (
                    best_eval_score is None or float(eval_score) > best_eval_score
                ):
                    best_eval_score = float(eval_score)
                    best_update = update
                    best_actor_sd = {
                        k: v.detach().cpu().clone() for k, v in actor.state_dict().items()
                    }
                    best_meta = {
                        "algorithm": "MAPPO_CTDE",
                        "seed": int(args.seed),
                        "trained_steps": int(total_transitions),
                        "trained_env_steps": int(total_env_steps),
                        "updates": int(update),
                        "best_update": int(update),
                        "scenario": str(args.scenario),
                        "domain_rand": bool(args.domain_rand),
                        "hidden": [hidden[0], hidden[1]],
                        "gamma": float(args.gamma),
                        "gae_lambda": float(args.gae_lambda),
                        "lr": float(args.lr),
                        "clip_eps": float(args.clip_eps),
                        "obs_dim": OBS_DIM,
                        "global_dim": GLOBAL_DIM,
                        "act_dim": ACT_DIM,
                        "eval_score": float(best_eval_score),
                    }
                    save_checkpoint(best_ckpt_out, actor=actor, critic=critic, metadata=best_meta)

                em = eval_summary.get("metrics", {})
                print(
                    f"  [EVAL@{update:03d}] score={_fmt_opt(eval_score)} "
                    f"rew={_fmt_opt(eval_summary.get('mean_step_reward'))} "
                    f"spread={_fmt_opt(em.get('angular_spread'))} "
                    f"clump={_fmt_opt(em.get('clumping_rate'))} "
                    f"role={_fmt_opt(em.get('role_fidelity'))} "
                    f"bal={_fmt_opt(em.get('pressure_balance'))} "
                    f"haz={_fmt_opt(em.get('hazard_exposure_rate'))} "
                    f"stall={_fmt_opt(em.get('stall_rate'))} "
                    f"best={_fmt_opt(best_eval_score)}@{best_update}"
                )

                # Reset workers cleanly back to training distribution if more updates remain.
                if update < args.updates:
                    obs_by_w, global_by_w, active_traj, ep_acc = _init_training_workers(
                        pool,
                        num_workers=args.num_workers,
                        next_ep_idx=next_ep_idx,
                        train_seed=args.seed,
                        scenario=args.scenario,
                        max_time=args.max_time,
                        domain_rand=args.domain_rand,
                        base_cadence=args.order_cadence,
                        dr_rng=dr_rng,
                    )

    final_meta = {
        "algorithm": "MAPPO_CTDE",
        "seed": int(args.seed),
        "trained_steps": int(total_transitions),
        "trained_env_steps": int(total_env_steps),
        "updates": int(args.updates),
        "best_update": int(best_update) if best_update is not None else None,
        "best_eval_score": float(best_eval_score) if best_eval_score is not None else None,
        "scenario": str(args.scenario),
        "domain_rand": bool(args.domain_rand),
        "hidden": [hidden[0], hidden[1]],
        "gamma": float(args.gamma),
        "gae_lambda": float(args.gae_lambda),
        "lr": float(args.lr),
        "clip_eps": float(args.clip_eps),
        "obs_dim": OBS_DIM,
        "global_dim": GLOBAL_DIM,
        "act_dim": ACT_DIM,
    }
    saved_final = save_checkpoint(ckpt_out, actor=actor, critic=critic, metadata=final_meta)

    export_info: dict[str, Any] | None = None
    if args.export_lua_out:
        use_best = best_actor_sd is not None
        chosen_sd = best_actor_sd if use_best else actor.state_dict()
        chosen_label = f"best@{best_update}" if use_best else f"final@{args.updates}"
        export_meta = dict(final_meta)
        export_meta["exported_source"] = chosen_label
        if use_best and best_eval_score is not None:
            export_meta["eval_score"] = float(best_eval_score)
        exported_path = export_actor_to_lua(chosen_sd, args.export_lua_out, metadata=export_meta)
        parity_model, obs_mean, obs_std = build_actor_module_from_state_dict(chosen_sd)
        parity = verify_python_lua_parity(
            parity_model,
            exported_path,
            num_samples=200,
            seed=12345,
            atol=1e-5,
            obs_mean=obs_mean,
            obs_std=obs_std,
            luajit_exe=args.luajit_exe,
        )
        export_info = {
            "source": chosen_label,
            "lua_path": str(exported_path),
            "parity": parity,
        }
        print(
            f"[EXPORT] source={chosen_label} path={exported_path} "
            f"max_abs_diff={parity['max_abs_diff']:.3e} "
            f"argmax={parity['argmax_matches']}/{parity['num_samples']}"
        )

    total_wall = time.perf_counter() - t_start
    report: dict[str, Any] = {
        "config": {
            "scenario": str(args.scenario),
            "updates": int(args.updates),
            "steps_per_update": int(args.steps_per_update),
            "num_workers": int(args.num_workers),
            "seed": int(args.seed),
            "domain_rand": bool(args.domain_rand),
            "order_cadence": float(args.order_cadence),
            "max_time": float(args.max_time),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "vf_coef": float(args.vf_coef),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "max_grad_norm": float(args.max_grad_norm),
            "lr": float(args.lr),
            "anneal_lr": bool(args.anneal_lr),
            "ppo_epochs": int(args.ppo_epochs),
            "minibatch_size": int(args.minibatch_size),
            "hidden_dim": int(args.hidden_dim),
            "eval_every": int(args.eval_every),
            "eval_seeds": eval_seeds,
            "hero_strategies": list(HERO_STRATEGIES),
        },
        "summary": {
            "wall_time_s": round(total_wall, 3),
            "total_env_steps": int(total_env_steps),
            "total_agent_transitions": int(total_transitions),
            "best_update": best_update,
            "best_eval_score": best_eval_score,
            "final_checkpoint": str(saved_final),
            "best_checkpoint": str(best_ckpt_out) if best_actor_sd is not None else None,
            "lua_export": export_info,
        },
        "history": history,
        "eval_history": eval_history,
    }

    metrics_out.parent.mkdir(parents=True, exist_ok=True)
    metrics_out.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
    print(f"[MAPPO] Done in {total_wall:.1f}s | ckpt={saved_final} | metrics={metrics_out}")
    return report


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="PyTorch CTDE MAPPO trainer for Winter Coop Hybrid HordeAI."
    )
    parser.add_argument("--scenario", default="trolls")
    parser.add_argument("--updates", type=int, default=50)
    parser.add_argument("--steps-per-update", type=int, default=64)
    parser.add_argument("--num-workers", type=int, default=6)
    parser.add_argument("--seed", type=int, default=202)
    parser.add_argument(
        "--domain-rand",
        dest="domain_rand",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Enable domain randomization (0.2..0.8s cadence + worker physics jitter/noise).",
    )
    parser.add_argument("--order-cadence", type=float, default=0.2)
    parser.add_argument("--max-time", type=float, default=90.0)
    parser.add_argument("--gamma", type=float, default=0.88)
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--clip-eps", type=float, default=0.2)
    parser.add_argument("--vf-coef", type=float, default=0.5)
    parser.add_argument("--ent-start", type=float, default=0.035)
    parser.add_argument("--ent-end", type=float, default=0.012)
    parser.add_argument("--max-grad-norm", type=float, default=0.5)
    parser.add_argument("--lr", type=float, default=1e-3)
    parser.add_argument(
        "--anneal-lr",
        dest="anneal_lr",
        action=argparse.BooleanOptionalAction,
        default=True,
    )
    parser.add_argument("--ppo-epochs", type=int, default=4)
    parser.add_argument("--minibatch-size", type=int, default=256)
    parser.add_argument("--hidden-dim", type=int, default=64)
    parser.add_argument("--eval-every", type=int, default=5)
    parser.add_argument("--eval-seeds", default="5000..5003")
    parser.add_argument("--torch-threads", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("--request-timeout", type=float, default=60.0)
    parser.add_argument("--worker-script", default=str(DEFAULT_WORKER_SCRIPT))
    parser.add_argument("--workdir", default=str(DEFAULT_WORKDIR))
    parser.add_argument("--luajit-exe", default=None)
    parser.add_argument(
        "--checkpoint-out",
        default=str(DEFAULT_ARTIFACTS_DIR / "checkpoints" / "horde_mappo.pt"),
    )
    parser.add_argument(
        "--metrics-out",
        default=str(DEFAULT_ARTIFACTS_DIR / "checkpoints" / "horde_mappo_metrics.json"),
    )
    parser.add_argument(
        "--export-lua-out",
        default=None,
        help="Optional output path for pure-Lua policy export + parity verification.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    if args.updates < 1:
        parser.error("--updates must be >= 1")
    if args.steps_per_update < 1:
        parser.error("--steps-per-update must be >= 1")
    if args.num_workers < 1:
        parser.error("--num-workers must be >= 1")
    if args.order_cadence <= 0.0:
        parser.error("--order-cadence must be > 0")
    if args.max_time <= 0.0:
        parser.error("--max-time must be > 0")
    train(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
