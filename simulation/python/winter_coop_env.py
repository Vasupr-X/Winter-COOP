"""PettingZoo ParallelEnv and Gymnasium wrappers for Winter Coop Simulation Lab.

Implements the frozen v1 RL/MARL contract in ``simulation/docs/RL_CONTRACT.md``:
  - Decentralized local observation per alive Horde unit: ``Box(-2.0, 2.0, (28,), float32)``
  - Centralized critic global context (training only): ``float32 (8,)`` via ``last_global_obs`` / ``state()``
  - Hybrid tactical discrete action space: ``Discrete(9)``
"""

from __future__ import annotations

from pathlib import Path
from typing import Any, Mapping, Sequence

import gymnasium as gym
from gymnasium import spaces
import numpy as np
from pettingzoo import ParallelEnv

try:
    from .luajit_bridge import LuaJITWorker
except ImportError:
    from luajit_bridge import LuaJITWorker

OBS_DIM = 28
GLOBAL_DIM = 8
ACT_DIM = 9

ACTION_NAMES: tuple[str, ...] = (
    "ENGAGE_PRIMARY_DIRECT",
    "FLANK_LEFT_PRIMARY",
    "FLANK_RIGHT_PRIMARY",
    "SWITCH_ALT_HERO",
    "STANDOFF_KITE_SMART",
    "ORBIT_PRESSURE",
    "SUPPORT_CLUSTER",
    "EVADE_HAZARD_SAFE",
    "COORDINATED_HOLD_STRIKE",
)

HERO_STRATEGIES: tuple[str, ...] = (
    "balanced",
    "deathball",
    "kiting_split",
    "aggressive_focus",
)

POLICY_MODES: tuple[str, ...] = (
    "external",
    "baseline",
    "lua_policy",
)

_TRUNCATION_OUTCOMES = frozenset(
    {"timeout", "truncated", "max_time", "softlock", "hang", "hang_detected"}
)

_DEFAULT_WORKER_SCRIPT = Path(__file__).resolve().parent.parent / "lua" / "rl_worker.lua"
_DEFAULT_WORKDIR = Path(__file__).resolve().parents[2]


def _validate_vector(
    raw: Any,
    expected_dim: int,
    name: str,
    *,
    low: float,
    high: float,
) -> np.ndarray:
    arr = np.asarray(raw, dtype=np.float32).reshape(-1)
    if arr.shape != (expected_dim,):
        raise ValueError(
            f"{name} must have shape ({expected_dim},), got {arr.shape}"
        )
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"{name} contains non-finite values: {arr!r}")
    # Only clips tiny floating-point edge drift after confirming all values are finite.
    return np.clip(arr, low, high).astype(np.float32, copy=False)


class WinterCoopHordeMARLEnv(ParallelEnv):
    """Dynamic-population PettingZoo ParallelEnv for Winter Coop HordeAI."""

    metadata = {"name": "winter_coop_horde_v1", "render_modes": []}

    def __init__(
        self,
        *,
        worker_script: str | Path | None = None,
        workdir: str | Path | None = None,
        luajit_exe: str | Path | None = None,
        request_timeout: float = 60.0,
        scenario: str = "trolls",
        hero_strategy: str = "balanced",
        domain_rand: bool = True,
        order_cadence: float = 0.2,
        max_time: float = 90.0,
        policy_mode: str = "external",
        seed: int | None = None,
        worker: LuaJITWorker | None = None,
    ) -> None:
        super().__init__()
        if policy_mode not in POLICY_MODES:
            raise ValueError(
                f"Invalid policy_mode {policy_mode!r}; expected one of {POLICY_MODES}"
            )
        if hero_strategy != "random" and hero_strategy not in HERO_STRATEGIES:
            raise ValueError(
                f"Invalid hero_strategy {hero_strategy!r}; "
                f"expected 'random' or one of {HERO_STRATEGIES}"
            )
        if order_cadence <= 0.0:
            raise ValueError(f"order_cadence must be > 0, got {order_cadence}")
        if max_time <= 0.0:
            raise ValueError(f"max_time must be > 0, got {max_time}")

        self.scenario = str(scenario)
        self.hero_strategy = str(hero_strategy)
        self.active_hero_strategy = self.hero_strategy
        self.domain_rand = bool(domain_rand)
        self.order_cadence = float(order_cadence)
        self.max_time = float(max_time)
        self.policy_mode = str(policy_mode)

        self._np_random = np.random.default_rng(seed)

        self._obs_space = spaces.Box(
            low=-2.0,
            high=2.0,
            shape=(OBS_DIM,),
            dtype=np.float32,
        )
        self._act_space = spaces.Discrete(ACT_DIM)

        self._owns_worker = worker is None
        if worker is not None:
            self._worker = worker
        else:
            script_path = Path(worker_script) if worker_script is not None else _DEFAULT_WORKER_SCRIPT
            work_path = Path(workdir) if workdir is not None else _DEFAULT_WORKDIR
            self._worker = LuaJITWorker(
                worker_script=script_path,
                workdir=work_path,
                luajit_exe=luajit_exe,
                request_timeout=request_timeout,
            )

        self.possible_agents: list[str] = []
        self.agents: list[str] = []
        self.last_global_obs: np.ndarray = np.zeros((GLOBAL_DIM,), dtype=np.float32)
        self.last_metrics: dict[str, Any] = {}
        self.last_outcome: str = "init"
        self.last_time: float = 0.0
        self.last_done: bool = False
        self.last_truncated: bool = False
        self.last_roles: dict[str, str] = {}
        self._last_obs: dict[str, np.ndarray] = {}

    def observation_space(self, agent: str) -> spaces.Box:
        return self._obs_space

    def action_space(self, agent: str) -> spaces.Discrete:
        return self._act_space

    def state(self) -> np.ndarray:
        """Return the latest CTDE centralized critic global context ``(8,)``."""
        return self.last_global_obs.copy()

    def _resolve_hero_strategy(self, override: str | None = None) -> str:
        choice = self.hero_strategy if override is None else str(override)
        if choice == "random":
            idx = int(self._np_random.integers(0, len(HERO_STRATEGIES)))
            return HERO_STRATEGIES[idx]
        if choice not in HERO_STRATEGIES:
            raise ValueError(
                f"Invalid hero_strategy {choice!r}; "
                f"expected 'random' or one of {HERO_STRATEGIES}"
            )
        return choice

    def _parse_global_obs(self, resp: Mapping[str, Any]) -> np.ndarray:
        if "global_obs" not in resp:
            raise ValueError("LuaJIT worker response missing required 'global_obs' field.")
        return _validate_vector(
            resp["global_obs"],
            GLOBAL_DIM,
            "global_obs",
            low=-2.0,
            high=4.0,
        )

    def reset(
        self,
        seed: int | None = None,
        options: Mapping[str, Any] | None = None,
    ) -> tuple[dict[str, np.ndarray], dict[str, dict[str, Any]]]:
        if seed is not None:
            self._np_random = np.random.default_rng(int(seed))
            worker_seed: int | None = int(seed)
        else:
            worker_seed = int(self._np_random.integers(1, 2_147_483_646))

        opts = dict(options) if options else {}
        scenario = str(opts.get("scenario", self.scenario))
        domain_rand = bool(opts.get("domain_rand", self.domain_rand))
        order_cadence = float(opts.get("order_cadence", self.order_cadence))
        max_time = float(opts.get("max_time", self.max_time))
        if "policy_mode" in opts:
            mode = str(opts["policy_mode"])
            if mode not in POLICY_MODES:
                raise ValueError(
                    f"Invalid policy_mode {mode!r}; expected one of {POLICY_MODES}"
                )
            self.policy_mode = mode

        if order_cadence <= 0.0:
            raise ValueError(f"order_cadence must be > 0, got {order_cadence}")
        if max_time <= 0.0:
            raise ValueError(f"max_time must be > 0, got {max_time}")

        self.active_hero_strategy = self._resolve_hero_strategy(
            opts.get("hero_strategy")
        )

        extra_reset: dict[str, Any] = {}
        for k, v in opts.items():
            if k not in {
                "scenario",
                "hero_strategy",
                "domain_rand",
                "order_cadence",
                "max_time",
                "policy_mode",
            }:
                extra_reset[k] = v

        resp = self._worker.reset(
            seed=worker_seed,
            scenario=scenario,
            hero_strategy=self.active_hero_strategy,
            domain_rand=domain_rand,
            order_cadence=order_cadence,
            max_time=max_time,
            policy_mode=self.policy_mode,
            **extra_reset,
        )

        self.last_global_obs = self._parse_global_obs(resp)
        self.last_time = float(resp.get("time", 0.0))
        self.last_outcome = str(resp.get("outcome", "running"))
        self.last_metrics = dict(resp.get("metrics") or {})
        self.last_done = bool(resp.get("done", False))
        self.last_truncated = self.last_done and (
            self.last_outcome.lower() in _TRUNCATION_OUTCOMES
        )

        raw_agents = resp.get("agents")
        if not isinstance(raw_agents, Mapping):
            raise ValueError("LuaJIT worker response missing dict 'agents' field.")

        observations: dict[str, np.ndarray] = {}
        infos: dict[str, dict[str, Any]] = {}
        alive_agents: list[str] = []
        roles: dict[str, str] = {}

        for uid in sorted(str(k) for k in raw_agents.keys()):
            entry = raw_agents[uid]
            if not isinstance(entry, Mapping):
                raise ValueError(f"Agent payload for {uid!r} must be a dict.")
            if not bool(entry.get("alive", True)):
                continue
            obs = _validate_vector(
                entry["obs"],
                OBS_DIM,
                f"obs[{uid}]",
                low=-2.0,
                high=2.0,
            )
            role = str(entry.get("role", "unknown"))
            observations[uid] = obs
            roles[uid] = role
            alive_agents.append(uid)
            infos[uid] = {
                "role": role,
                "alive": True,
                "time": self.last_time,
                "outcome": self.last_outcome,
                "hero_strategy": self.active_hero_strategy,
                "unit_metrics": dict(entry.get("metrics") or {}),
            }

        self.agents = alive_agents
        self.possible_agents = list(alive_agents)
        self.last_roles = roles
        self._last_obs = {k: v.copy() for k, v in observations.items()}
        return observations, infos

    def step(
        self,
        actions: Mapping[str, Any] | None,
    ) -> tuple[
        dict[str, np.ndarray],
        dict[str, float],
        dict[str, bool],
        dict[str, bool],
        dict[str, dict[str, Any]],
    ]:
        if not self.agents and self.last_done:
            return {}, {}, {}, {}, {}

        prev_agents = list(self.agents)
        prev_set = set(prev_agents)

        if self.policy_mode == "baseline":
            payload_actions: dict[str, int] = {}
            payload_mode: str | None = None
        elif self.policy_mode == "lua_policy":
            payload_actions = {}
            payload_mode = "lua_policy"
        else:
            payload_actions = {}
            if actions:
                for uid in prev_agents:
                    if uid not in actions:
                        continue
                    raw_act = actions[uid]
                    if hasattr(raw_act, "item") and callable(raw_act.item):
                        raw_act = raw_act.item()
                    if isinstance(raw_act, bool) or not isinstance(raw_act, int):
                        raise TypeError(
                            f"Action for agent {uid!r} must be an int, got {type(raw_act).__name__}"
                        )
                    if not (0 <= raw_act < ACT_DIM):
                        raise ValueError(
                            f"Action for agent {uid!r} out of range [0, {ACT_DIM - 1}]: {raw_act}"
                        )
                    payload_actions[uid] = int(raw_act)
            payload_mode = None

        resp = self._worker.step(payload_actions, mode=payload_mode)

        self.last_global_obs = self._parse_global_obs(resp)
        self.last_time = float(resp.get("time", self.last_time))
        self.last_outcome = str(resp.get("outcome", "running"))
        self.last_metrics = dict(resp.get("metrics") or {})
        done = bool(resp.get("done", False))
        is_truncated = done and (
            self.last_outcome.lower() in _TRUNCATION_OUTCOMES
        )
        self.last_done = done
        self.last_truncated = is_truncated

        raw_agents = resp.get("agents")
        if not isinstance(raw_agents, Mapping):
            raise ValueError("LuaJIT worker response missing dict 'agents' field.")

        observations: dict[str, np.ndarray] = {}
        rewards: dict[str, float] = {}
        terminations: dict[str, bool] = {}
        truncations: dict[str, bool] = {}
        infos: dict[str, dict[str, Any]] = {}
        next_alive: list[str] = []
        next_roles: dict[str, str] = {}
        next_last_obs: dict[str, np.ndarray] = {}
        possible_set = set(self.possible_agents)

        all_ids = sorted(prev_set | {str(k) for k in raw_agents.keys()})
        for uid in all_ids:
            was_alive = uid in prev_set
            entry = raw_agents.get(uid)

            if entry is None:
                # Unit died and was already pruned by the Lua worker during this step.
                if was_alive:
                    last_vec = self._last_obs.get(
                        uid, np.zeros((OBS_DIM,), dtype=np.float32)
                    )
                    observations[uid] = last_vec.copy()
                    rewards[uid] = 0.0
                    terminations[uid] = True
                    truncations[uid] = False
                    infos[uid] = {
                        "role": self.last_roles.get(uid, "unknown"),
                        "alive": False,
                        "pruned": True,
                        "time": self.last_time,
                        "outcome": self.last_outcome,
                        "hero_strategy": self.active_hero_strategy,
                        "unit_metrics": {},
                    }
                continue

            if not isinstance(entry, Mapping):
                raise ValueError(f"Agent payload for {uid!r} must be a dict.")

            is_alive = bool(entry.get("alive", True))
            if not is_alive and not was_alive:
                # Born and died between ticks (or already dead from an earlier step).
                continue

            obs = _validate_vector(
                entry["obs"],
                OBS_DIM,
                f"obs[{uid}]",
                low=-2.0,
                high=2.0,
            )
            rew = float(entry.get("reward", 0.0))
            if not np.isfinite(rew):
                raise ValueError(f"Non-finite reward for agent {uid!r}: {rew!r}")
            role = str(entry.get("role", self.last_roles.get(uid, "unknown")))

            if uid not in possible_set:
                self.possible_agents.append(uid)
                possible_set.add(uid)

            observations[uid] = obs
            rewards[uid] = rew

            if not is_alive:
                terminations[uid] = True
                truncations[uid] = False
            elif done:
                terminations[uid] = not is_truncated
                truncations[uid] = is_truncated
            else:
                terminations[uid] = False
                truncations[uid] = False
                next_alive.append(uid)
                next_roles[uid] = role
                next_last_obs[uid] = obs.copy()

            infos[uid] = {
                "role": role,
                "alive": is_alive,
                "spawned": not was_alive,
                "time": self.last_time,
                "outcome": self.last_outcome,
                "hero_strategy": self.active_hero_strategy,
                "unit_metrics": dict(entry.get("metrics") or {}),
            }

        self.agents = [] if done else next_alive
        self.last_roles = next_roles
        self._last_obs = next_last_obs
        return observations, rewards, terminations, truncations, infos

    def render(self) -> None:
        return None

    def close(self) -> None:
        if self._owns_worker and self._worker is not None:
            self._worker.close()

    def __enter__(self) -> WinterCoopHordeMARLEnv:
        return self

    def __exit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        self.close()


class WinterCoopHordeGymEnv(gym.Env):
    """Fixed-slot Gymnasium wrapper around ``WinterCoopHordeMARLEnv``.

    Exposes structured dictionary observations (``obs``, ``action_mask``,
    ``global_obs``) and ``MultiDiscrete([9] * max_agents)`` actions so standard
    Gymnasium / SB3 tools can inspect and step the environment cleanly.
    """

    metadata = {"render_modes": []}

    def __init__(
        self,
        max_agents: int = 20,
        **marl_kwargs: Any,
    ) -> None:
        super().__init__()
        if max_agents < 1:
            raise ValueError(f"max_agents must be >= 1, got {max_agents}")

        self.max_agents = int(max_agents)
        self._marl = WinterCoopHordeMARLEnv(**marl_kwargs)
        self._slot_to_agent: list[str | None] = [None] * self.max_agents

        self.observation_space = spaces.Dict(
            {
                "obs": spaces.Box(
                    low=-2.0,
                    high=2.0,
                    shape=(self.max_agents, OBS_DIM),
                    dtype=np.float32,
                ),
                "action_mask": spaces.Box(
                    low=0.0,
                    high=1.0,
                    shape=(self.max_agents,),
                    dtype=np.float32,
                ),
                "global_obs": spaces.Box(
                    low=-2.0,
                    high=4.0,
                    shape=(GLOBAL_DIM,),
                    dtype=np.float32,
                ),
            }
        )
        self.action_space = spaces.MultiDiscrete([ACT_DIM] * self.max_agents)

    @property
    def marl_env(self) -> WinterCoopHordeMARLEnv:
        return self._marl

    def _pack_observations(
        self,
        obs_dict: Mapping[str, np.ndarray],
        active_agents: Sequence[str],
    ) -> tuple[dict[str, np.ndarray], list[str]]:
        active_set = set(active_agents)

        # Free slots belonging to units that died or vanished.
        occupied: set[str] = set()
        for slot in range(self.max_agents):
            uid = self._slot_to_agent[slot]
            if uid is not None:
                if uid in active_set and uid in obs_dict:
                    occupied.add(uid)
                else:
                    self._slot_to_agent[slot] = None

        # Assign newly spawned active units to lowest free slots deterministically.
        overflow: list[str] = []
        for uid in sorted(active_agents):
            if uid in occupied or uid not in obs_dict:
                continue
            placed = False
            for slot in range(self.max_agents):
                if self._slot_to_agent[slot] is None:
                    self._slot_to_agent[slot] = uid
                    occupied.add(uid)
                    placed = True
                    break
            if not placed:
                overflow.append(uid)

        obs_mat = np.zeros((self.max_agents, OBS_DIM), dtype=np.float32)
        mask = np.zeros((self.max_agents,), dtype=np.float32)
        for slot, uid in enumerate(self._slot_to_agent):
            if uid is not None and uid in obs_dict:
                obs_mat[slot] = obs_dict[uid]
                mask[slot] = 1.0

        packed = {
            "obs": obs_mat,
            "action_mask": mask,
            "global_obs": self._marl.last_global_obs.copy(),
        }
        return packed, overflow

    def reset(
        self,
        *,
        seed: int | None = None,
        options: Mapping[str, Any] | None = None,
    ) -> tuple[dict[str, np.ndarray], dict[str, Any]]:
        super().reset(seed=seed)
        self._slot_to_agent = [None] * self.max_agents
        obs_dict, infos = self._marl.reset(seed=seed, options=options)
        packed, overflow = self._pack_observations(obs_dict, self._marl.agents)
        info: dict[str, Any] = {
            "active_agents": list(self._marl.agents),
            "slot_map": list(self._slot_to_agent),
            "overflow_agents": overflow,
            "time": self._marl.last_time,
            "outcome": self._marl.last_outcome,
            "hero_strategy": self._marl.active_hero_strategy,
            "metrics": dict(self._marl.last_metrics),
            "agent_infos": infos,
        }
        return packed, info

    def step(
        self,
        action: Any,
    ) -> tuple[dict[str, np.ndarray], float, bool, bool, dict[str, Any]]:
        act_arr = np.asarray(action, dtype=np.int64).reshape(-1)
        if act_arr.shape != (self.max_agents,):
            raise ValueError(
                f"Expected action shape ({self.max_agents},), got {act_arr.shape}"
            )

        action_map: dict[str, int] = {}
        active_set = set(self._marl.agents)
        for slot, uid in enumerate(self._slot_to_agent):
            if uid is not None and uid in active_set:
                action_map[uid] = int(act_arr[slot])

        obs_dict, rewards, terms, truncs, infos = self._marl.step(action_map)
        packed, overflow = self._pack_observations(obs_dict, self._marl.agents)

        if rewards:
            reward_vals = list(rewards.values())
            sum_reward = float(sum(reward_vals))
            mean_reward = sum_reward / float(len(reward_vals))
        else:
            sum_reward = 0.0
            mean_reward = 0.0

        terminated = bool(self._marl.last_done and not self._marl.last_truncated)
        truncated = bool(self._marl.last_done and self._marl.last_truncated)

        info: dict[str, Any] = {
            "active_agents": list(self._marl.agents),
            "slot_map": list(self._slot_to_agent),
            "overflow_agents": overflow,
            "sum_reward": sum_reward,
            "per_agent_rewards": dict(rewards),
            "per_agent_terminations": dict(terms),
            "per_agent_truncations": dict(truncs),
            "time": self._marl.last_time,
            "outcome": self._marl.last_outcome,
            "hero_strategy": self._marl.active_hero_strategy,
            "metrics": dict(self._marl.last_metrics),
            "agent_infos": infos,
        }
        return packed, float(mean_reward), terminated, truncated, info

    def render(self) -> None:
        return None

    def close(self) -> None:
        self._marl.close()
