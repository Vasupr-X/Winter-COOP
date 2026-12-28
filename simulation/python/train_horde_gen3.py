"""Gen-3 Co-Evolved HordeAI CTDE MAPPO Trainer & 9-Encounter Evaluation Suite.

1. Warm-starts actor/critic weights cleanly from ``horde_gen2_coevo.pt`` and trains
   across ALL 9 normal Winter Coop encounters and ALL 5 hero team presets
   (18/18 active beta heroes) against a coprime-rotated opponent league:
     - scripted bots (balanced, deathball, kiting_split, aggressive_focus)
     - Gen-1 pure-Lua hero policy (full 4-bot & mixed 2-bot/2-scripted)
     - Gen-2 pure-Lua hero policy (full 4-bot & mixed 2-bot/2-scripted)
   with ``gift_mode="draft"``, Domain Randomization (0.2s-0.8s cadence + physics
   jitter + obs noise), and independent actor & critic gradient clipping (0.5).

2. Selects the best Gen-3 checkpoint on disjoint validation seeds (6650..6658,
   9 episodes = 1 per encounter), exports zero-dependency pure Lua to
   ``simulation/lua/exported_horde_policy_gen3.lua``, and verifies:
     - Numerical parity (< 1e-5 max_abs_diff, 200/200 argmax)
     - Zero forbidden Lua tokens + restricted-sandbox load/inference check
     - Exact ``step_sync`` trajectory-hash parity (diff = 0.0) on trolls, stone, meepo

3. Evaluates 4 policies head-to-head on strictly disjoint unseen seeds
   (6700..6708, 18 cases/regime x 2 regimes = 36 episodes/policy) across all 9
   encounters, all 5 presets, and ``exported_hero_policy_gen2.lua``:
     - gen0_baseline (unmodified native Winter Coop HordeAI)
     - gen1_horde_lua (exported_horde_policy.lua)
     - gen2_horde_lua (exported_horde_policy_gen2.lua)
     - gen3_horde_lua (exported_horde_policy_gen3.lua)

Writes ``simulation/artifacts/horde_gen3_report.json``.
"""

from __future__ import annotations

import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import math
from pathlib import Path
import random
import re
import subprocess
import sys
import tempfile
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch
from torch import nn
import torch.nn.functional as F

THIS_DIR = Path(__file__).resolve().parent
if str(THIS_DIR) not in sys.path:
    sys.path.insert(0, str(THIS_DIR))

from export_policy_lua import (
    build_actor_module_from_state_dict,
    export_actor_to_lua,
    verify_python_lua_parity,
)
from luajit_bridge import LuaJITWorker, ParallelLuaJITPool, discover_luajit_exe
import train_horde_mappo as thm
from winter_coop_env import ACT_DIM, GLOBAL_DIM, HERO_STRATEGIES, OBS_DIM, _TRUNCATION_OUTCOMES

DEFAULT_WORKDIR = THIS_DIR.parents[1]
DEFAULT_WORKER_SCRIPT = THIS_DIR.parent / "lua" / "rl_worker.lua"
DEFAULT_ARTIFACTS_DIR = THIS_DIR.parent / "artifacts"
DEFAULT_GEN_DIR = DEFAULT_ARTIFACTS_DIR / "generations"
DEFAULT_LUA_DIR = THIS_DIR.parent / "lua"

ALL_9_ENCOUNTERS: tuple[str, ...] = (
    "trolls",
    "forest",
    "bears",
    "mechanical",
    "wolf",
    "ghost",
    "stone",
    "winged",
    "meepo",
)

ALL_5_PRESETS: tuple[str, ...] = (
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
)

VAL_SEEDS: tuple[int, ...] = tuple(range(6650, 6659))  # 9 episodes = 1 per encounter
UNSEEN_SEEDS: tuple[int, ...] = tuple(range(6700, 6709))  # 9 seeds; 2 seeds/enc = 18/regime = 36/policy

FORBIDDEN_LUA_TOKENS: tuple[str, ...] = (
    "ffi",
    "io",
    "os",
    "require",
    "loadfile",
    "dofile",
    "loadstring",
)

REGIMES: dict[str, dict[str, Any]] = {
    "nominal": {
        "order_cadence": 0.2,
        "physics": {
            "turnRateScale": 1.0,
            "moveSpeedScale": 1.0,
            "windupScale": 1.0,
            "hullSeparation": True,
        },
    },
    "physics_perturbed": {
        "order_cadence": 0.8,
        "physics": {
            "turnRateScale": 0.72,
            "moveSpeedScale": 0.90,
            "windupScale": 1.25,
            "hullSeparation": True,
        },
    },
}

REWARD_KEYS: tuple[str, ...] = (
    "r_encircle_mean",
    "r_role_mean",
    "r_pressure_balance_mean",
    "r_survival_flow_mean",
    "r_engagement_cap_mean",
)


def _mean_se(values: Sequence[float | None]) -> dict[str, float | int | None]:
    arr = [float(v) for v in values if v is not None and math.isfinite(float(v))]
    n = len(arr)
    if n == 0:
        return {"n": 0, "mean": None, "std": None, "se": None}
    mean = sum(arr) / n
    if n == 1:
        return {"n": 1, "mean": mean, "std": 0.0, "se": 0.0}
    var = sum((x - mean) ** 2 for x in arr) / (n - 1)
    std = math.sqrt(max(0.0, var))
    return {"n": n, "mean": mean, "std": std, "se": std / math.sqrt(n)}


def _paired_delta(
    a_vals: Sequence[float | None],
    b_vals: Sequence[float | None],
) -> dict[str, float | int | None]:
    diffs = [
        float(a) - float(b)
        for a, b in zip(a_vals, b_vals)
        if a is not None and b is not None and math.isfinite(float(a)) and math.isfinite(float(b))
    ]
    return _mean_se(diffs)


def _compute_action_shift(
    dist_a: Sequence[float] | None,
    dist_b: Sequence[float] | None,
) -> dict[str, Any] | None:
    if not dist_a or not dist_b or len(dist_a) != ACT_DIM or len(dist_b) != ACT_DIM:
        return None
    sa, sb = sum(dist_a), sum(dist_b)
    if sa <= 0.0 or sb <= 0.0:
        return None
    pa = [max(0.0, float(x)) / sa for x in dist_a]
    pb = [max(0.0, float(x)) / sb for x in dist_b]
    deltas = [pa[i] - pb[i] for i in range(ACT_DIM)]
    l1 = sum(abs(d) for d in deltas)
    tv = 0.5 * l1
    js = 0.0
    for a, b in zip(pa, pb):
        m = 0.5 * (a + b)
        if a > 0.0 and m > 0.0:
            js += 0.5 * a * math.log2(a / m)
        if b > 0.0 and m > 0.0:
            js += 0.5 * b * math.log2(b / m)
    return {
        "l1_distance": l1,
        "tv_distance": tv,
        "js_divergence_bits": max(0.0, min(1.0, js)),
        "per_action_delta": deltas,
    }


def _next_train_seed(base_seed: int, ep_id: int) -> int:
    # Keep training seeds strictly disjoint from all historical/val/eval ranges (5000..6999).
    return thm._next_disjoint_seed(base_seed, ep_id, forbidden_start=5000, forbidden_end=6999)


def _gen3_opponent_cfg(
    ep_id: int,
    hero_gen1_lua: Path,
    hero_gen2_lua: Path,
) -> dict[str, Any]:
    """7-slot opponent rotation (coprime to 9 encounters, 5 presets, 4 strategies)."""
    slot = ep_id % 7
    strat = HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)]
    if slot in (0, 1):
        return {
            "hero_policy_mode": "scripted",
            "hero_strategy": strat,
            "label": "scripted",
        }
    if slot == 2:
        return {
            "hero_policy_mode": "lua_policy",
            "hero_policy_path": str(hero_gen1_lua),
            "hero_strategy": strat,
            "label": "gen1_heroes_full",
        }
    if slot == 3:
        return {
            "hero_policy_mode": "mixed",
            "hero_policy_path": str(hero_gen1_lua),
            "controlled_hero_pids": [0, 1],
            "controlled_backend": "lua_policy",
            "hero_strategy": strat,
            "label": "gen1_heroes_mixed",
        }
    if slot in (4, 5):
        return {
            "hero_policy_mode": "lua_policy",
            "hero_policy_path": str(hero_gen2_lua),
            "hero_strategy": strat,
            "label": "gen2_heroes_full",
        }
    return {
        "hero_policy_mode": "mixed",
        "hero_policy_path": str(hero_gen2_lua),
        "controlled_hero_pids": [2, 3],
        "controlled_backend": "lua_policy",
        "hero_strategy": strat,
        "label": "gen2_heroes_mixed",
    }


def _build_train_reset_cfg(
    ep_id: int,
    *,
    base_seed: int,
    max_time: float,
    dr_rng: random.Random,
    hero_gen1_lua: Path,
    hero_gen2_lua: Path,
) -> tuple[dict[str, Any], dict[str, str]]:
    ep_seed = _next_train_seed(base_seed, ep_id)
    scenario = ALL_9_ENCOUNTERS[ep_id % len(ALL_9_ENCOUNTERS)]
    preset = ALL_5_PRESETS[ep_id % len(ALL_5_PRESETS)]
    opp = _gen3_opponent_cfg(ep_id, hero_gen1_lua, hero_gen2_lua)
    cadence = thm._sample_dr_cadence(dr_rng)
    cfg: dict[str, Any] = {
        "train_side": "horde",
        "seed": ep_seed,
        "scenario": scenario,
        "team_preset": preset,
        "gift_mode": "draft",
        "hero_strategy": opp["hero_strategy"],
        "hero_policy_mode": opp["hero_policy_mode"],
        "domain_rand": True,
        "order_cadence": cadence,
        "max_time": max_time,
        "policy_mode": "external",
    }
    if "hero_policy_path" in opp:
        cfg["hero_policy_path"] = opp["hero_policy_path"]
    if "controlled_hero_pids" in opp:
        cfg["controlled_hero_pids"] = opp["controlled_hero_pids"]
        cfg["controlled_backend"] = opp["controlled_backend"]
    tags = {
        "scenario": scenario,
        "preset": preset,
        "strategy": str(opp["hero_strategy"]),
        "opponent": str(opp["label"]),
    }
    return cfg, tags


def _build_val_cases(hero_gen2_lua: Path) -> list[dict[str, Any]]:
    """Disjoint validation suite: 9 episodes (seeds 6650..6658, 1 per encounter)."""
    cases: list[dict[str, Any]] = []
    for idx, (seed, scenario) in enumerate(zip(VAL_SEEDS, ALL_9_ENCOUNTERS)):
        cases.append(
            {
                "seed": int(seed),
                "scenario": scenario,
                "team_preset": ALL_5_PRESETS[idx % len(ALL_5_PRESETS)],
                "gift_mode": "draft",
                "hero_strategy": HERO_STRATEGIES[idx % len(HERO_STRATEGIES)],
                "hero_policy_mode": "lua_policy",
                "hero_policy_path": str(hero_gen2_lua),
                "domain_rand": False,
                "order_cadence": 0.2,
                "physics": dict(REGIMES["nominal"]["physics"]),
            }
        )
    return cases


def _build_unseen_eval_cases(hero_gen2_lua: Path) -> list[dict[str, Any]]:
    """Disjoint unseen suite: 18 cases/regime x 2 regimes = 36 episodes per policy.

    Uses all 9 seeds (6700..6708, each on 2 distinct encounters), all 9 encounters
    (2 distinct seeds each per regime), all 5 presets (v1_classic..v5_skirmish),
    all 4 hero strategies, ``gift_mode="draft"``, and ``exported_hero_policy_gen2.lua``.
    """
    cases: list[dict[str, Any]] = []
    for slot in range(2):
        for e_idx, scenario in enumerate(ALL_9_ENCOUNTERS):
            idx = slot * len(ALL_9_ENCOUNTERS) + e_idx
            seed = UNSEEN_SEEDS[(e_idx + slot * 4) % len(UNSEEN_SEEDS)]
            cases.append(
                {
                    "case_id": idx,
                    "seed": int(seed),
                    "scenario": scenario,
                    "team_preset": ALL_5_PRESETS[idx % len(ALL_5_PRESETS)],
                    "gift_mode": "draft",
                    "hero_strategy": HERO_STRATEGIES[idx % len(HERO_STRATEGIES)],
                    "hero_policy_mode": "lua_policy",
                    "hero_policy_path": str(hero_gen2_lua),
                }
            )
    return cases


def _ppo_update_independent(
    actor: thm.HordeActor,
    critic: thm.CentralCritic,
    optimizer: torch.optim.Optimizer,
    batch: thm.RolloutBatch,
    *,
    clip_eps: float,
    vf_coef: float,
    ent_coef: float,
    max_grad_norm: float,
    ppo_epochs: int,
    minibatch_size: int,
) -> dict[str, float]:
    """PPO update with explicit independent actor & critic gradient clipping."""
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
    actor_gnorms: list[float] = []
    critic_gnorms: list[float] = []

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
            a_gn = float(nn.utils.clip_grad_norm_(actor_params, max_grad_norm).item())
            c_gn = float(nn.utils.clip_grad_norm_(critic_params, max_grad_norm).item())
            optimizer.step()

            with torch.no_grad():
                approx_kl = ((ratio - 1.0) - log_ratio).mean().item()
                clip_frac = ((ratio - 1.0).abs() > clip_eps).float().mean().item()

            pi_losses.append(float(policy_loss.item()))
            vf_losses.append(float(value_loss.item()))
            entropies.append(float(ent_mean.item()))
            approx_kls.append(float(approx_kl))
            clip_fracs.append(float(clip_frac))
            actor_gnorms.append(a_gn)
            critic_gnorms.append(c_gn)

    return {
        "policy_loss": float(sum(pi_losses) / len(pi_losses)),
        "value_loss": float(sum(vf_losses) / len(vf_losses)),
        "entropy": float(sum(entropies) / len(entropies)),
        "approx_kl": float(sum(approx_kls) / len(approx_kls)),
        "clip_frac": float(sum(clip_fracs) / len(clip_fracs)),
        "explained_var": float(explained_var),
        "actor_grad_norm_pre_clip": float(sum(actor_gnorms) / len(actor_gnorms)),
        "critic_grad_norm_pre_clip": float(sum(critic_gnorms) / len(critic_gnorms)),
    }


def _run_validation(
    pool: ParallelLuaJITPool,
    actor: thm.HordeActor,
    val_cases: Sequence[Mapping[str, Any]],
    *,
    max_time: float,
) -> dict[str, Any]:
    """Deterministic greedy validation on disjoint 9-encounter seeds (6650..6658)."""
    was_training = actor.training
    actor.eval()
    n_w = len(pool)
    episodes: list[dict[str, Any]] = []
    try:
        for start in range(0, len(val_cases), n_w):
            chunk = list(val_cases[start : start + n_w])
            active = list(range(len(chunk)))
            cfgs = [
                {
                    "train_side": "horde",
                    "policy_mode": "external",
                    "max_time": float(max_time),
                    **dict(c),
                }
                for c in chunk
            ]
            resps = thm._reset_subset(pool, active, cfgs)
            obs_by_w = {w: thm._extract_alive_obs(resps[w]) for w in active}
            acc_by_w = {
                w: thm.EpisodeAccumulator(seed=int(chunk[w]["seed"]), hero_strategy=str(chunk[w]["hero_strategy"]))
                for w in active
            }
            done_flags = {w: bool(resps[w].get("done", False)) for w in active}

            while not all(done_flags.values()):
                pending = [w for w in active if not done_flags[w]]
                acts_by_w: dict[int, dict[str, int]] = {w: {} for w in pending}
                flat_obs: list[np.ndarray] = []
                flat_keys: list[tuple[int, str]] = []
                for w in pending:
                    for uid, ov in obs_by_w[w].items():
                        flat_obs.append(ov)
                        flat_keys.append((w, uid))
                if flat_obs:
                    ot = torch.from_numpy(np.stack(flat_obs, axis=0).astype(np.float32, copy=False))
                    with torch.no_grad():
                        logits = actor(ot)
                        if not torch.all(torch.isfinite(logits)):
                            raise RuntimeError("Non-finite logits during validation.")
                        g_acts = torch.argmax(logits, dim=-1).tolist()
                    for (w, uid), a_id in zip(flat_keys, g_acts):
                        acts_by_w[w][uid] = int(a_id)

                with ThreadPoolExecutor(max_workers=len(pending)) as exc:
                    futs = {w: exc.submit(pool.step_one, w, acts_by_w[w], mode="external") for w in pending}
                    step_resps = {w: fut.result() for w, fut in futs.items()}

                for w in pending:
                    r = step_resps[w]
                    acc_by_w[w].record_step(r, submitted_actions=acts_by_w[w])
                    if bool(r.get("done", False)):
                        done_flags[w] = True
                        obs_by_w[w] = {}
                    else:
                        obs_by_w[w] = thm._extract_alive_obs(r)

            for w in active:
                fin = acc_by_w[w].finalize()
                fin["scenario"] = chunk[w]["scenario"]
                fin["team_preset"] = chunk[w]["team_preset"]
                episodes.append(fin)
    finally:
        if was_training:
            actor.train()

    agg = thm.aggregate_episode_summaries(episodes)
    m = agg.get("metrics") or {}
    return {
        "n_episodes": len(episodes),
        "tactical_score": agg.get("tactical_score"),
        "mean_step_reward": agg.get("mean_step_reward"),
        "encirclement_spread": m.get("angular_spread"),
        "clump_rate": m.get("clumping_rate"),
        "role_fidelity": m.get("role_fidelity"),
        "pressure_balance": m.get("pressure_balance"),
        "hazard_exposure_rate": m.get("hazard_exposure_rate"),
        "stall_rate": m.get("stall_rate"),
        "action_distribution": agg.get("action_distribution"),
        "outcomes": agg.get("outcomes"),
        "per_encounter": {
            str(ep["scenario"]): {
                "seed": ep["seed"],
                "preset": ep["team_preset"],
                "mean_step_reward": ep["mean_step_reward"],
                "encirclement_spread": ep["metrics"].get("angular_spread"),
                "clump_rate": ep["metrics"].get("clumping_rate"),
                "hazard_exposure_rate": ep["metrics"].get("hazard_exposure_rate"),
            }
            for ep in episodes
        },
    }


def _strip_lua_comments(source: str) -> str:
    # Remove long block comments first, then single-line comments.
    no_block = re.sub(r"--\[(=*)\[.*?\]\1\]", "", source, flags=re.DOTALL)
    no_line = re.sub(r"--[^\n]*", "", no_block)
    return no_line


def check_forbidden_lua_tokens(lua_path: Path) -> dict[str, Any]:
    text = lua_path.read_text(encoding="utf-8")
    code_only = _strip_lua_comments(text)
    hits_code: dict[str, int] = {}
    hits_raw: dict[str, int] = {}
    for tok in FORBIDDEN_LUA_TOKENS:
        pat = re.compile(rf"\b{re.escape(tok)}\b")
        c_cnt = len(pat.findall(code_only))
        r_cnt = len(pat.findall(text))
        if c_cnt > 0:
            hits_code[tok] = c_cnt
        if r_cnt > 0:
            hits_raw[tok] = r_cnt
    return {
        "checked_tokens": list(FORBIDDEN_LUA_TOKENS),
        "code_hits": hits_code,
        "raw_hits_including_comments": hits_raw,
        "passed": len(hits_code) == 0,
    }


def check_lua_sandbox_load(lua_path: Path) -> dict[str, Any]:
    exe = discover_luajit_exe()
    escaped = str(lua_path).replace("\\", "\\\\").replace('"', '\\"')
    harness = f"""
local chunk, err = loadfile("{escaped}")
assert(chunk ~= nil, "loadfile failed: " .. tostring(err))
local sandbox = {{
    math = {{ exp = math.exp, tanh = math.tanh }},
    type = type,
    tonumber = tonumber,
    tostring = tostring,
}}
setfenv(chunk, sandbox)
local pol = chunk()
assert(type(pol) == "table", "policy module must return table")
assert(type(pol.act) == "function", "missing M.act")
assert(type(pol.forward) == "function", "missing M.forward")
assert(pol.OBS_DIM == {OBS_DIM}, "OBS_DIM mismatch")
assert(pol.ACT_DIM == {ACT_DIM}, "ACT_DIM mismatch")
local obs = {{}}
for i = 1, {OBS_DIM} do obs[i] = ((i % 5) - 2) * 0.25 end
local a, logits = pol.act(obs)
assert(type(a) == "number" and a >= 0 and a < {ACT_DIM}, "invalid action")
for j = 1, {ACT_DIM} do
    assert(type(logits[j]) == "number" and logits[j] == logits[j], "non-finite logit")
end
io.write("SANDBOX_OK act=" .. tostring(a) .. "\\n")
"""
    with tempfile.TemporaryDirectory(prefix="wc_gen3_sandbox_") as tmp_dir:
        hp = Path(tmp_dir) / "sandbox_check.lua"
        hp.write_text(harness, encoding="utf-8", newline="\n")
        kwargs: dict[str, Any] = {
            "text": True,
            "encoding": "utf-8",
            "capture_output": True,
            "timeout": 30.0,
        }
        no_win = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if no_win:
            kwargs["creationflags"] = no_win
        proc = subprocess.run([exe, str(hp)], **kwargs)
    passed = proc.returncode == 0 and "SANDBOX_OK" in proc.stdout
    return {
        "passed": passed,
        "returncode": int(proc.returncode),
        "stdout": proc.stdout.strip(),
        "stderr": proc.stderr.strip(),
    }


def _canonical_step_digest(resp: Mapping[str, Any]) -> str:
    m = resp.get("metrics") or {}
    agents = resp.get("agents") or {}
    alive_ids = sorted(
        str(k) for k, v in agents.items() if isinstance(v, Mapping) and bool(v.get("alive", False))
    )
    ac = m.get("action_counts") or {}
    ac_norm = {str(k): int(ac[k]) for k in sorted(ac.keys())}
    payload = {
        "t": round(float(resp.get("time", 0.0)), 4),
        "done": bool(resp.get("done", False)),
        "outcome": str(resp.get("outcome", "")),
        "alive": alive_ids,
        "dec": int(m.get("decisions", 0)),
        "rew": round(float(m.get("total_reward", 0.0)), 6),
        "ac": ac_norm,
    }
    return json.dumps(payload, sort_keys=True, separators=(",", ":"), allow_nan=False)


def verify_step_sync_parity(
    *,
    worker_script: str | Path,
    workdir: str | Path,
    checkpoint_path: Path,
    lua_policy_path: Path,
    hero_gen2_lua: Path,
) -> dict[str, Any]:
    actor, _ = thm.load_actor_from_checkpoint(checkpoint_path)

    cases = [
        {
            "seed": 6701,
            "scenario": "trolls",
            "team_preset": "v1_classic",
            "gift_mode": "all4",
            "hero_policy_mode": "scripted",
        },
        {
            "seed": 6702,
            "scenario": "stone",
            "team_preset": "v3_magic_summon",
            "gift_mode": "draft",
            "hero_policy_mode": "lua_policy",
            "hero_policy_path": str(hero_gen2_lua),
        },
        {
            "seed": 6703,
            "scenario": "meepo",
            "team_preset": "v4_control_burst",
            "gift_mode": "draft",
            "hero_policy_mode": "lua_policy",
            "hero_policy_path": str(hero_gen2_lua),
        },
    ]

    reports: list[dict[str, Any]] = []
    all_exact = True
    for spec in cases:
        common = {
            "train_side": "horde",
            "seed": spec["seed"],
            "scenario": spec["scenario"],
            "team_preset": spec["team_preset"],
            "gift_mode": spec["gift_mode"],
            "hero_strategy": "balanced",
            "hero_policy_mode": spec["hero_policy_mode"],
            "domain_rand": False,
            "order_cadence": 0.2,
            "max_time": 35.0,
            "sync_mode": "step_sync",
        }
        if "hero_policy_path" in spec:
            common["hero_policy_path"] = spec["hero_policy_path"]

        # Fresh LuaJITWorker per case side isolates step_sync parity from existing
        # cross-episode reset state leak on meepo in reused workers.
        with ParallelLuaJITPool(
            num_workers=2,
            worker_script=worker_script,
            workdir=workdir,
            request_timeout=120.0,
        ) as case_pool:
            w_ext = case_pool.workers[0]
            w_lua = case_pool.workers[1]

            h_ext = hashlib.sha256()
            r_ext = w_ext.reset(policy_mode="external", **common)
            h_ext.update(_canonical_step_digest(r_ext).encode("utf-8"))
            ext_obs = thm._extract_alive_obs(r_ext)
            last_ext = r_ext
            ext_steps = 0
            while not bool(last_ext.get("done", False)) and ext_steps < 180:
                acts: dict[str, int] = {}
                if ext_obs:
                    uids = sorted(ext_obs.keys())
                    ot = torch.from_numpy(np.stack([ext_obs[u] for u in uids], axis=0))
                    with torch.no_grad():
                        ga = torch.argmax(actor(ot), dim=-1).tolist()
                    acts = {u: int(a) for u, a in zip(uids, ga)}
                last_ext = w_ext.step(acts)
                h_ext.update(_canonical_step_digest(last_ext).encode("utf-8"))
                ext_obs = thm._extract_alive_obs(last_ext)
                ext_steps += 1

            h_lua = hashlib.sha256()
            r_lua = w_lua.reset(policy_mode="lua_policy", policy_path=str(lua_policy_path), **common)
            h_lua.update(_canonical_step_digest(r_lua).encode("utf-8"))
            last_lua = r_lua
            lua_steps = 0
            while not bool(last_lua.get("done", False)) and lua_steps < 180:
                last_lua = w_lua.step({})
                h_lua.update(_canonical_step_digest(last_lua).encode("utf-8"))
                lua_steps += 1

        ext_hash = h_ext.hexdigest()[:16]
        lua_hash = h_lua.hexdigest()[:16]
        me = last_ext.get("metrics") or {}
        ml = last_lua.get("metrics") or {}
        mean_diff = abs(float(me.get("mean_reward", 0.0)) - float(ml.get("mean_reward", 0.0)))
        tot_diff = abs(float(me.get("total_reward", 0.0)) - float(ml.get("total_reward", 0.0)))
        exact = (
            ext_hash == lua_hash
            and mean_diff == 0.0
            and tot_diff == 0.0
            and int(me.get("decisions", -1)) == int(ml.get("decisions", -2))
            and me.get("action_counts") == ml.get("action_counts")
            and int(ml.get("policy_load_count", 0)) == 1
        )
        if not exact:
            all_exact = False
        reports.append(
            {
                "seed": spec["seed"],
                "scenario": spec["scenario"],
                "team_preset": spec["team_preset"],
                "gift_mode": spec["gift_mode"],
                "hero_policy_mode": spec["hero_policy_mode"],
                "steps": lua_steps,
                "external_hash": ext_hash,
                "lua_hash": lua_hash,
                "hash_match": ext_hash == lua_hash,
                "mean_reward_diff": mean_diff,
                "total_reward_diff": tot_diff,
                "decisions": int(ml.get("decisions", 0)),
                "external_baseline_fallbacks": int(me.get("baseline_fallbacks", 0)),
                "lua_baseline_fallbacks": int(ml.get("baseline_fallbacks", 0)),
                "policy_load_count": int(ml.get("policy_load_count", 0)),
                "runtime_errors": int(ml.get("runtime_error_count", 0)),
                "worker_isolation": "fresh_worker_per_side_per_case",
                "exact_match": exact,
            }
        )
    return {"exact_behavioral_parity": all_exact, "cases": reports}


def _run_eval_batch_fresh(
    *,
    num_workers: int,
    worker_script: str | Path,
    workdir: str | Path,
    payloads: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """Run each eval_policy episode in a fresh LuaJITWorker for zero cross-episode leak."""
    def _one(payload: dict[str, Any]) -> dict[str, Any]:
        with LuaJITWorker(
            worker_script=worker_script,
            workdir=workdir,
            request_timeout=120.0,
        ) as w:
            return w.send({"cmd": "eval_policy", **payload})

    with ThreadPoolExecutor(max_workers=max(1, int(num_workers))) as ex:
        futs = [ex.submit(_one, p) for p in payloads]
        return [f.result() for f in futs]


def _run_eval_batch(pool: ParallelLuaJITPool, payloads: list[dict[str, Any]]) -> list[dict[str, Any]]:
    results: list[dict[str, Any]] = []
    n_w = pool.num_workers
    for start in range(0, len(payloads), n_w):
        chunk = payloads[start : start + n_w]
        with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
            futs = [
                ex.submit(pool.workers[i].send, {"cmd": "eval_policy", **chunk[i]})
                for i in range(len(chunk))
            ]
            for f in futs:
                results.append(f.result())
    return results


def _format_eval_episode(case: Mapping[str, Any], resp: Mapping[str, Any]) -> dict[str, Any]:
    m = resp.get("metrics") or {}
    s = resp.get("summary") or {}
    raw_ac = m.get("action_counts") or {}
    ac_list = [int(raw_ac.get(str(a), 0)) for a in range(ACT_DIM)]
    ac_sum = sum(ac_list)
    mean_rew = float(m.get("mean_reward", 0.0))
    return {
        "case_id": int(case["case_id"]),
        "seed": int(case["seed"]),
        "scenario": str(case["scenario"]),
        "team_preset": str(case["team_preset"]),
        "hero_strategy": str(case["hero_strategy"]),
        "outcome": str(resp.get("outcome", "unknown")),
        "sim_time": float(resp.get("time", 0.0)),
        "decisions": int(m.get("decisions", 0)),
        "tactical_score": mean_rew,
        "mean_step_reward": mean_rew,
        "total_reward": float(m.get("total_reward", 0.0)),
        "encirclement_spread": float(m.get("mean_angular_spread", 0.0)),
        "clump_rate": float(m.get("clumping_rate", 0.0)),
        "role_fidelity": float(m.get("role_fidelity", 0.0)),
        "pressure_balance": float(m.get("pressure_balance", 0.0)),
        "hazard_exposure_rate": float(m.get("hazard_exposure_rate", 0.0)),
        "stall_rate": float(m.get("stall_rate", 0.0)),
        "r_encircle_mean": float(m.get("r_encircle_mean", 0.0)),
        "r_role_mean": float(m.get("r_role_mean", 0.0)),
        "r_pressure_balance_mean": float(m.get("r_pressure_balance_mean", 0.0)),
        "r_survival_flow_mean": float(m.get("r_survival_flow_mean", 0.0)),
        "r_engagement_cap_mean": float(m.get("r_engagement_cap_mean", 0.0)),
        "enemy_kills": int(m.get("enemy_kills", 0)),
        "hero_deaths": int(m.get("hero_deaths", 0)),
        "total_damage_dealt": float(m.get("total_damage_dealt", 0.0)),
        "hero_damage_taken": float(m.get("hero_damage_taken", 0.0)),
        "abilities_cast": int(m.get("abilities_cast", 0)),
        "baseline_fallbacks": int(m.get("baseline_fallbacks", 0)),
        "runtime_errors": int(m.get("runtime_error_count", 0)),
        "horde_policy_loaded": bool(s.get("horde_policy_loaded", False)),
        "hero_policy_loaded": bool(s.get("hero_policy_loaded", False)),
        "action_counts": ac_list if ac_sum > 0 else None,
        "action_distribution": [c / ac_sum for c in ac_list] if ac_sum > 0 else None,
    }


def _aggregate_eval_group(eps: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    ac_tot = [0] * ACT_DIM
    has_actions = False
    for ep in eps:
        c = ep.get("action_counts")
        if c is not None and len(c) == ACT_DIM:
            for a in range(ACT_DIM):
                ac_tot[a] += int(c[a])
            has_actions = True
    ac_sum = sum(ac_tot)
    outcomes = dict(sorted(Counter(str(ep["outcome"]) for ep in eps).items()))
    return {
        "n_episodes": len(eps),
        "tactical_score": _mean_se([ep["tactical_score"] for ep in eps]),
        "mean_step_reward": _mean_se([ep["mean_step_reward"] for ep in eps]),
        "encirclement_spread": _mean_se([ep["encirclement_spread"] for ep in eps]),
        "clump_rate": _mean_se([ep["clump_rate"] for ep in eps]),
        "role_fidelity": _mean_se([ep["role_fidelity"] for ep in eps]),
        "pressure_balance": _mean_se([ep["pressure_balance"] for ep in eps]),
        "hazard_exposure_rate": _mean_se([ep["hazard_exposure_rate"] for ep in eps]),
        "stall_rate": _mean_se([ep["stall_rate"] for ep in eps]),
        "reward_components": {k: _mean_se([ep[k] for ep in eps]) for k in REWARD_KEYS},
        "enemy_kills": _mean_se([ep["enemy_kills"] for ep in eps]),
        "hero_deaths": _mean_se([ep["hero_deaths"] for ep in eps]),
        "decisions_total": int(sum(int(ep["decisions"]) for ep in eps)),
        "baseline_fallbacks": int(sum(int(ep["baseline_fallbacks"]) for ep in eps)),
        "runtime_errors": int(sum(int(ep["runtime_errors"]) for ep in eps)),
        "outcomes": outcomes,
        "action_counts": ac_tot if (has_actions and ac_sum > 0) else None,
        "action_distribution": [c / ac_sum for c in ac_tot] if (has_actions and ac_sum > 0) else None,
    }


def _compute_retention(nom_agg: Mapping[str, Any], pert_agg: Mapping[str, Any]) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for key in (
        "tactical_score",
        "mean_step_reward",
        "encirclement_spread",
        "clump_rate",
        "role_fidelity",
        "hazard_exposure_rate",
        "stall_rate",
    ):
        nv = nom_agg[key]["mean"]
        pv = pert_agg[key]["mean"]
        if nv is None or pv is None:
            out[key] = {"nominal": nv, "physics_perturbed": pv, "delta": None, "retention_pct": None}
        else:
            ret = round(100.0 * float(pv) / float(nv), 2) if float(nv) > 1e-6 else None
            out[key] = {
                "nominal": float(nv),
                "physics_perturbed": float(pv),
                "delta": float(pv) - float(nv),
                "retention_pct": ret,
            }
    return out


def _compute_pair_report(
    eps_a: Sequence[Mapping[str, Any]],
    eps_b: Sequence[Mapping[str, Any]],
    agg_a: Mapping[str, Any],
    agg_b: Mapping[str, Any],
) -> dict[str, Any]:
    map_a = {int(ep["case_id"]): ep for ep in eps_a}
    map_b = {int(ep["case_id"]): ep for ep in eps_b}
    shared = sorted(set(map_a.keys()) & set(map_b.keys()))
    metric_keys = (
        "tactical_score",
        "mean_step_reward",
        "encirclement_spread",
        "clump_rate",
        "role_fidelity",
        "pressure_balance",
        "hazard_exposure_rate",
        "stall_rate",
        "enemy_kills",
        "hero_deaths",
    )
    deltas = {
        k: _paired_delta([map_a[cid][k] for cid in shared], [map_b[cid][k] for cid in shared])
        for k in metric_keys
    }
    by_enc: dict[str, Any] = {}
    for enc in ALL_9_ENCOUNTERS:
        enc_ids = [cid for cid in shared if map_a[cid]["scenario"] == enc]
        if enc_ids:
            by_enc[enc] = {
                k: _paired_delta(
                    [map_a[cid][k] for cid in enc_ids],
                    [map_b[cid][k] for cid in enc_ids],
                )
                for k in ("tactical_score", "mean_step_reward", "encirclement_spread", "clump_rate", "hazard_exposure_rate")
            }
    return {
        "paired_episodes": len(shared),
        "deltas": deltas,
        "by_encounter": by_enc,
        "action_shift": _compute_action_shift(
            agg_a.get("action_distribution"),
            agg_b.get("action_distribution"),
        ),
    }


def _build_honest_notes(
    policies_out: Mapping[str, Any],
    paired: Mapping[str, Any],
) -> dict[str, Any]:
    notes: dict[str, Any] = {}
    for comp_name in ("gen3_minus_baseline", "gen3_minus_gen2", "gen3_minus_gen1"):
        comp = paired.get(comp_name, {})
        c_summary: dict[str, Any] = {}
        for r_name in ("nominal", "physics_perturbed"):
            d = comp[r_name]["deltas"]
            be = comp[r_name]["by_encounter"]
            wins, ties, losses = [], [], []
            for enc in ALL_9_ENCOUNTERS:
                val = be[enc]["mean_step_reward"]["mean"]
                if val is None or abs(val) < 1e-6:
                    ties.append(enc)
                elif val > 0.0:
                    wins.append(enc)
                else:
                    losses.append(enc)
            c_summary[r_name] = {
                "mean_step_reward_delta": d["mean_step_reward"]["mean"],
                "mean_step_reward_se": d["mean_step_reward"]["se"],
                "encirclement_spread_delta": d["encirclement_spread"]["mean"],
                "clump_rate_delta": d["clump_rate"]["mean"],
                "hazard_exposure_rate_delta": d["hazard_exposure_rate"]["mean"],
                "encounters_gen3_higher_reward": wins,
                "encounters_tied_reward": ties,
                "encounters_gen3_lower_reward": losses,
            }
        notes[comp_name] = c_summary
    notes["overall_tactical_score_ranking_nominal"] = sorted(
        (
            (name, float(pdata["nominal"]["summary"]["tactical_score"]["mean"]))
            for name, pdata in policies_out.items()
        ),
        key=lambda x: x[1],
        reverse=True,
    )
    notes["overall_tactical_score_ranking_physics_perturbed"] = sorted(
        (
            (name, float(pdata["physics_perturbed"]["summary"]["tactical_score"]["mean"]))
            for name, pdata in policies_out.items()
        ),
        key=lambda x: x[1],
        reverse=True,
    )
    return notes


def train_and_export(args: argparse.Namespace) -> tuple[dict[str, Any], dict[str, Any]]:
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    torch.set_num_threads(min(4, max(1, int(args.torch_threads))))

    warm_ckpt = Path(args.warm_start).expanduser().resolve()
    if not warm_ckpt.is_file():
        raise FileNotFoundError(f"Warm-start checkpoint not found: {warm_ckpt}")
    hero_gen1_lua = Path(args.hero_gen1_lua).expanduser().resolve()
    hero_gen2_lua = Path(args.hero_gen2_lua).expanduser().resolve()
    if not hero_gen1_lua.is_file():
        raise FileNotFoundError(f"Hero Gen-1 Lua policy not found: {hero_gen1_lua}")
    if not hero_gen2_lua.is_file():
        raise FileNotFoundError(f"Hero Gen-2 Lua policy not found: {hero_gen2_lua}")

    actor = thm.HordeActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=(64, 64))
    critic = thm.CentralCritic(local_dim=OBS_DIM, global_dim=GLOBAL_DIM, hidden=(64, 64))

    ckpt = torch.load(warm_ckpt, map_location="cpu", weights_only=True)
    if not isinstance(ckpt, Mapping) or "actor_state_dict" not in ckpt or "critic_state_dict" not in ckpt:
        raise ValueError(f"Warm-start checkpoint {warm_ckpt} missing actor_state_dict/critic_state_dict.")
    actor.load_state_dict(ckpt["actor_state_dict"], strict=True)
    critic.load_state_dict(ckpt["critic_state_dict"], strict=True)
    warm_meta = dict(ckpt.get("metadata") or {})
    print(f"[GEN3] Warm-started actor+critic (strict=True) from {warm_ckpt}")

    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=float(args.lr),
        eps=1e-5,
    )

    val_cases = _build_val_cases(hero_gen2_lua)
    dr_rng = random.Random(args.seed + 13107)
    next_ep_idx = [0]
    cov_enc: Counter[str] = Counter()
    cov_preset: Counter[str] = Counter()
    cov_strat: Counter[str] = Counter()
    cov_opp: Counter[str] = Counter()

    def _next_cfg() -> dict[str, Any]:
        ep_id = next_ep_idx[0]
        next_ep_idx[0] += 1
        cfg, tags = _build_train_reset_cfg(
            ep_id,
            base_seed=args.seed,
            max_time=args.max_time,
            dr_rng=dr_rng,
            hero_gen1_lua=hero_gen1_lua,
            hero_gen2_lua=hero_gen2_lua,
        )
        cov_enc[tags["scenario"]] += 1
        cov_preset[tags["preset"]] += 1
        cov_strat[tags["strategy"]] += 1
        cov_opp[tags["opponent"]] += 1
        return cfg

    final_ckpt_out = Path(args.final_checkpoint_out).expanduser().resolve()
    best_ckpt_out = Path(args.best_checkpoint_out).expanduser().resolve()
    lua_out = Path(args.gen3_lua_out).expanduser().resolve()

    history: list[dict[str, Any]] = []
    val_history: list[dict[str, Any]] = []
    best_val_score: float | None = None
    best_update: int | None = None
    best_actor_sd: dict[str, torch.Tensor] | None = None
    best_critic_sd: dict[str, torch.Tensor] | None = None
    warm_val_baseline: dict[str, Any] | None = None
    total_env_steps = 0
    total_transitions = 0
    t_start = time.perf_counter()

    print(
        f"[GEN3] Training HordeAI Gen-3: updates={args.updates} workers={args.num_workers} "
        f"steps/worker={args.steps_per_update} encounters={len(ALL_9_ENCOUNTERS)} "
        f"presets={len(ALL_5_PRESETS)} lr={args.lr}->{args.lr_end} "
        f"ent={args.ent_start}->{args.ent_end} max_grad_norm={args.max_grad_norm}"
    )

    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=args.worker_script,
        workdir=args.workdir,
        request_timeout=120.0,
    ) as pool:
        # Update-0 validation baseline (warm-started Gen-2 checkpoint on seeds 6650..6658).
        warm_val_baseline = _run_validation(pool, actor, val_cases, max_time=60.0)
        print(
            f"  [VAL@000 warm_start] score={warm_val_baseline['tactical_score']:.4f} "
            f"spread={warm_val_baseline['encirclement_spread']:.3f} "
            f"clump={warm_val_baseline['clump_rate']:.3f} "
            f"haz={warm_val_baseline['hazard_exposure_rate']:.4f}"
        )

        def _init_workers() -> tuple[
            list[dict[str, np.ndarray]],
            list[np.ndarray],
            list[dict[str, list[thm.StepRecord]]],
            list[thm.EpisodeAccumulator],
        ]:
            cfgs = [_next_cfg() for _ in range(args.num_workers)]
            resps = pool.reset_all(cfgs)
            for idx, (c, r) in enumerate(zip(cfgs, resps)):
                if c.get("hero_policy_mode") in ("lua_policy", "mixed"):
                    if (r.get("metrics") or {}).get("hero_policy_loaded") is False:
                        raise RuntimeError(f"Worker {idx} failed to load hero policy: {c.get('hero_policy_path')}")
            return (
                [thm._extract_alive_obs(r) for r in resps],
                [thm._parse_global_obs(r) for r in resps],
                [{} for _ in range(args.num_workers)],
                [
                    thm.EpisodeAccumulator(seed=int(c["seed"]), hero_strategy=str(c["hero_strategy"]))
                    for c in cfgs
                ],
            )

        obs_by_w, global_by_w, active_traj, ep_acc = _init_workers()

        for upd in range(1, args.updates + 1):
            frac = float(upd - 1) / float(max(1, args.updates - 1)) if args.updates > 1 else 0.0
            cur_lr = float(args.lr) + frac * (float(args.lr_end) - float(args.lr))
            cur_ent = float(args.ent_start) + frac * (float(args.ent_end) - float(args.ent_start))
            for pg in optimizer.param_groups:
                pg["lr"] = cur_lr

            actor.eval()
            critic.eval()
            buf_obs: list[np.ndarray] = []
            buf_glob: list[np.ndarray] = []
            buf_act: list[int] = []
            buf_lp: list[float] = []
            buf_adv: list[float] = []
            buf_ret: list[float] = []
            buf_val: list[float] = []
            completed: list[dict[str, Any]] = []

            def _flush(w: int, uid: str, bootstrap: float) -> None:
                seg = active_traj[w].pop(uid, None)
                if not seg:
                    return
                advs, rets = thm.compute_gae_for_segment(
                    seg,
                    bootstrap_value=bootstrap,
                    gamma=float(args.gamma),
                    gae_lambda=float(args.gae_lambda),
                )
                for rec, av, rv in zip(seg, advs, rets):
                    buf_obs.append(rec.obs)
                    buf_glob.append(rec.global_obs)
                    buf_act.append(rec.action)
                    buf_lp.append(rec.log_prob)
                    buf_adv.append(av)
                    buf_ret.append(rv)
                    buf_val.append(rec.value)

            for _ in range(args.steps_per_update):
                flat_obs: list[np.ndarray] = []
                flat_glob: list[np.ndarray] = []
                flat_keys: list[tuple[int, str]] = []
                for w in range(args.num_workers):
                    g = global_by_w[w]
                    for uid, ov in obs_by_w[w].items():
                        flat_obs.append(ov)
                        flat_glob.append(g)
                        flat_keys.append((w, uid))

                acts_list: list[dict[str, int]] = [{} for _ in range(args.num_workers)]
                pending: list[dict[str, tuple[np.ndarray, np.ndarray, int, float, float]]] = [
                    {} for _ in range(args.num_workers)
                ]
                if flat_obs:
                    ot = torch.from_numpy(np.stack(flat_obs, axis=0).astype(np.float32, copy=False))
                    gt = torch.from_numpy(np.stack(flat_glob, axis=0).astype(np.float32, copy=False))
                    with torch.no_grad():
                        at, lpt, _, _ = actor.get_action_and_log_prob(ot, deterministic=False)
                        vt = critic(ot, gt)
                    at_np = at.numpy()
                    lp_np = lpt.numpy()
                    v_np = vt.numpy()
                    for idx, (w, uid) in enumerate(flat_keys):
                        a_id = int(at_np[idx])
                        acts_list[w][uid] = a_id
                        pending[w][uid] = (
                            flat_obs[idx],
                            flat_glob[idx],
                            a_id,
                            float(lp_np[idx]),
                            float(v_np[idx]),
                        )

                resps = pool.step_all(acts_list)
                total_env_steps += args.num_workers
                done_workers: list[int] = []
                trunc_keys: list[tuple[int, str]] = []
                trunc_obs: list[np.ndarray] = []
                trunc_glob: list[np.ndarray] = []

                for w, resp in enumerate(resps):
                    raw_agents = resp.get("agents") or {}
                    ep_done = bool(resp.get("done", False))
                    ep_outcome = str(resp.get("outcome", "running")).lower()
                    is_trunc = ep_done and ep_outcome in _TRUNCATION_OUTCOMES
                    next_glob = thm._parse_global_obs(resp)
                    counted_rews: dict[str, float] = {}
                    next_obs_map: dict[str, np.ndarray] = {}

                    for uid, (ov, gv, a_id, lp_v, val_v) in pending[w].items():
                        entry = raw_agents.get(uid) if isinstance(raw_agents, Mapping) else None
                        if entry is None:
                            counted_rews[uid] = 0.0
                            active_traj[w].setdefault(uid, []).append(
                                thm.StepRecord(ov, gv, a_id, lp_v, 0.0, val_v)
                            )
                            _flush(w, uid, 0.0)
                            continue
                        rew = float(entry.get("reward", 0.0))
                        if not math.isfinite(rew):
                            raise ValueError(f"Non-finite reward for {uid}: {rew}")
                        counted_rews[uid] = rew
                        active_traj[w].setdefault(uid, []).append(
                            thm.StepRecord(ov, gv, a_id, lp_v, rew, val_v)
                        )
                        alive_now = bool(entry.get("alive", True))
                        if not alive_now:
                            _flush(w, uid, 0.0)
                        elif ep_done:
                            if is_trunc:
                                trunc_keys.append((w, uid))
                                trunc_obs.append(thm._parse_agent_obs(entry, uid))
                                trunc_glob.append(next_glob)
                            else:
                                _flush(w, uid, 0.0)
                        else:
                            next_obs_map[uid] = thm._parse_agent_obs(entry, uid)

                    if not ep_done:
                        for raw_uid in sorted(str(k) for k in raw_agents.keys()):
                            if raw_uid in pending[w]:
                                continue
                            entry = raw_agents[raw_uid]
                            if isinstance(entry, Mapping) and bool(entry.get("alive", True)):
                                next_obs_map[raw_uid] = thm._parse_agent_obs(entry, raw_uid)

                    ep_acc[w].record_step(resp, submitted_actions=acts_list[w], counted_rewards=counted_rews)
                    if ep_done:
                        done_workers.append(w)
                    else:
                        obs_by_w[w] = next_obs_map
                        global_by_w[w] = next_glob

                if trunc_keys:
                    to = torch.from_numpy(np.stack(trunc_obs, axis=0).astype(np.float32, copy=False))
                    tg = torch.from_numpy(np.stack(trunc_glob, axis=0).astype(np.float32, copy=False))
                    with torch.no_grad():
                        tv = critic(to, tg).numpy()
                    for idx, (w, uid) in enumerate(trunc_keys):
                        _flush(w, uid, float(tv[idx]))

                if done_workers:
                    for w in done_workers:
                        for stale in list(active_traj[w].keys()):
                            _flush(w, stale, 0.0)
                        completed.append(ep_acc[w].finalize())
                    rcfgs = [_next_cfg() for _ in done_workers]
                    rresps = thm._reset_subset(pool, done_workers, rcfgs)
                    for w, cfg in zip(done_workers, rcfgs):
                        if cfg.get("hero_policy_mode") in ("lua_policy", "mixed"):
                            if (rresps[w].get("metrics") or {}).get("hero_policy_loaded") is False:
                                raise RuntimeError(f"Worker {w} failed to load hero policy: {cfg.get('hero_policy_path')}")
                        obs_by_w[w] = thm._extract_alive_obs(rresps[w])
                        global_by_w[w] = thm._parse_global_obs(rresps[w])
                        active_traj[w] = {}
                        ep_acc[w] = thm.EpisodeAccumulator(
                            seed=int(cfg["seed"]), hero_strategy=str(cfg["hero_strategy"])
                        )

            tail_keys: list[tuple[int, str]] = []
            tail_obs: list[np.ndarray] = []
            tail_glob: list[np.ndarray] = []
            for w in range(args.num_workers):
                g_v = global_by_w[w]
                for uid, seg in active_traj[w].items():
                    if not seg:
                        continue
                    ov = obs_by_w[w].get(uid)
                    if ov is None:
                        _flush(w, uid, 0.0)
                        continue
                    tail_keys.append((w, uid))
                    tail_obs.append(ov)
                    tail_glob.append(g_v)
            if tail_keys:
                to = torch.from_numpy(np.stack(tail_obs, axis=0).astype(np.float32, copy=False))
                tg = torch.from_numpy(np.stack(tail_glob, axis=0).astype(np.float32, copy=False))
                with torch.no_grad():
                    tv = critic(to, tg).numpy()
                for idx, (w, uid) in enumerate(tail_keys):
                    _flush(w, uid, float(tv[idx]))
            for w in range(args.num_workers):
                active_traj[w].clear()

            batch = thm._collate_rollout(buf_obs, buf_glob, buf_act, buf_lp, buf_adv, buf_ret, buf_val)
            if batch is not None and len(batch) > 0:
                stats = _ppo_update_independent(
                    actor,
                    critic,
                    optimizer,
                    batch,
                    clip_eps=float(args.clip_eps),
                    vf_coef=float(args.vf_coef),
                    ent_coef=cur_ent,
                    max_grad_norm=float(args.max_grad_norm),
                    ppo_epochs=int(args.ppo_epochs),
                    minibatch_size=int(args.minibatch_size),
                )
                n_tr = len(batch)
                total_transitions += n_tr
                comp_agg = thm.aggregate_episode_summaries(completed) if completed else None
                mean_r = comp_agg.get("mean_step_reward") if comp_agg else None
                haz_r = (comp_agg.get("metrics") or {}).get("hazard_exposure_rate") if comp_agg else None
                history.append(
                    {
                        "update": upd,
                        "transitions": n_tr,
                        "lr": cur_lr,
                        "ent_coef": cur_ent,
                        "ppo": stats,
                        "completed_episodes": len(completed),
                        "mean_step_reward": mean_r,
                        "hazard_exposure_rate": haz_r,
                        "elapsed_s": round(time.perf_counter() - t_start, 2),
                    }
                )
                if upd == 1 or upd % 5 == 0 or upd == args.updates:
                    print(
                        f"[GEN3] upd {upd:03d}/{args.updates:03d} | trans={n_tr:5d} | "
                        f"ent={stats['entropy']:.3f} ev={stats['explained_var']:+.2f} "
                        f"agn={stats['actor_grad_norm_pre_clip']:.2f} cgn={stats['critic_grad_norm_pre_clip']:.2f} | "
                        f"eps={len(completed):2d} rew={f'{mean_r:.3f}' if mean_r is not None else 'N/A'} "
                        f"haz={f'{haz_r:.3f}' if haz_r is not None else 'N/A'} | t={time.perf_counter()-t_start:5.1f}s"
                    )

            if args.eval_every > 0 and (upd % args.eval_every == 0 or upd == args.updates):
                val_res = _run_validation(pool, actor, val_cases, max_time=60.0)
                val_score = float(val_res["tactical_score"])
                val_history.append({"update": upd, "total_transitions": total_transitions, **val_res})
                is_best = best_val_score is None or val_score > best_val_score
                if is_best:
                    best_val_score = val_score
                    best_update = upd
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                print(
                    f"  [VAL@{upd:03d}] score={val_score:.4f} "
                    f"spread={val_res['encirclement_spread']:.3f} "
                    f"clump={val_res['clump_rate']:.3f} "
                    f"haz={val_res['hazard_exposure_rate']:.4f} "
                    f"best={best_val_score:.4f}@{best_update}{' *NEW BEST*' if is_best else ''}"
                )
                if upd < args.updates:
                    obs_by_w, global_by_w, active_traj, ep_acc = _init_workers()

        # Save final and best checkpoints cleanly.
        common_meta = {
            "algorithm": "MAPPO_CTDE_COEVO_GEN3",
            "generation": 3,
            "seed": int(args.seed),
            "trained_steps": int(total_transitions),
            "trained_env_steps": int(total_env_steps),
            "updates": int(args.updates),
            "encounters": list(ALL_9_ENCOUNTERS),
            "team_presets": list(ALL_5_PRESETS),
            "hero_strategies": list(HERO_STRATEGIES),
            "opponents": ["scripted", "gen1_heroes_full", "gen1_heroes_mixed", "gen2_heroes_full", "gen2_heroes_mixed"],
            "gift_mode": "draft",
            "domain_rand": True,
            "independent_grad_clip": float(args.max_grad_norm),
            "warm_start": warm_ckpt.name,
            "warm_start_val_score": float(warm_val_baseline["tactical_score"]),
            "val_seeds": list(VAL_SEEDS),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "lr_start": float(args.lr),
            "lr_end": float(args.lr_end),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "clip_eps": float(args.clip_eps),
            "vf_coef": float(args.vf_coef),
            "ppo_epochs": int(args.ppo_epochs),
            "minibatch_size": int(args.minibatch_size),
            "hidden": [64, 64],
            "obs_dim": OBS_DIM,
            "global_dim": GLOBAL_DIM,
            "act_dim": ACT_DIM,
        }
        final_meta = {
            **common_meta,
            "scenario": "all9_normal",
            "best_update": best_update,
            "best_eval_score": best_val_score,
        }
        thm.save_checkpoint(final_ckpt_out, actor=actor, critic=critic, metadata=final_meta)

        if best_actor_sd is not None and best_critic_sd is not None:
            best_actor = thm.HordeActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=(64, 64))
            best_critic = thm.CentralCritic(local_dim=OBS_DIM, global_dim=GLOBAL_DIM, hidden=(64, 64))
            best_actor.load_state_dict(best_actor_sd, strict=True)
            best_critic.load_state_dict(best_critic_sd, strict=True)
            best_meta = {
                **common_meta,
                "scenario": "all9_normal",
                "best_update": int(best_update),
                "eval_score": float(best_val_score),
            }
            thm.save_checkpoint(best_ckpt_out, actor=best_actor, critic=best_critic, metadata=best_meta)
            export_sd = best_actor_sd
            export_source = f"best@{best_update}"
            export_meta = {**best_meta, "exported_source": export_source}
        else:
            thm.save_checkpoint(best_ckpt_out, actor=actor, critic=critic, metadata=final_meta)
            export_sd = actor.state_dict()
            export_source = f"final@{args.updates}"
            export_meta = {**final_meta, "exported_source": export_source}

        # Export zero-dependency pure Lua policy and verify numerical, token, sandbox, and step_sync parity.
        export_actor_to_lua(export_sd, lua_out, metadata=export_meta)
        p_model, o_m, o_s = build_actor_module_from_state_dict(export_sd)
        num_parity = verify_python_lua_parity(
            p_model,
            lua_out,
            num_samples=200,
            seed=12345,
            atol=1e-5,
            obs_mean=o_m,
            obs_std=o_s,
        )
        token_check = check_forbidden_lua_tokens(lua_out)
        sandbox_check = check_lua_sandbox_load(lua_out)
        assert num_parity["passed"], f"Numerical parity failed: {num_parity}"
        assert token_check["passed"], f"Forbidden Lua token check failed: {token_check}"
        assert sandbox_check["passed"], f"Lua sandbox load check failed: {sandbox_check}"

        step_sync_parity = verify_step_sync_parity(
            worker_script=args.worker_script,
            workdir=args.workdir,
            checkpoint_path=best_ckpt_out,
            lua_policy_path=lua_out,
            hero_gen2_lua=hero_gen2_lua,
        )
        assert step_sync_parity["exact_behavioral_parity"], f"step_sync parity failed: {step_sync_parity}"

        print(
            f"[GEN3-EXPORT] source={export_source} path={lua_out.name} "
            f"max_abs_diff={num_parity['max_abs_diff']:.3e} "
            f"argmax={num_parity['argmax_matches']}/{num_parity['num_samples']} "
            f"forbidden_code_hits={len(token_check['code_hits'])} "
            f"sandbox={sandbox_check['passed']} "
            f"step_sync={step_sync_parity['exact_behavioral_parity']}"
        )

    wall_s = time.perf_counter() - t_start
    training_info = {
        "wall_time_s": round(wall_s, 3),
        "total_env_steps": int(total_env_steps),
        "total_transitions": int(total_transitions),
        "warm_start_checkpoint": str(warm_ckpt),
        "warm_start_metadata": warm_meta,
        "warm_start_val_baseline_upd0": warm_val_baseline,
        "best_update": best_update,
        "best_val_score": best_val_score,
        "final_checkpoint": str(final_ckpt_out),
        "best_checkpoint": str(best_ckpt_out),
        "episodes_started": int(next_ep_idx[0]),
        "training_coverage": {
            "encounters": dict(sorted(cov_enc.items())),
            "presets": dict(sorted(cov_preset.items())),
            "strategies": dict(sorted(cov_strat.items())),
            "opponents": dict(sorted(cov_opp.items())),
        },
        "history": history,
        "val_history": val_history,
    }
    export_info = {
        "lua_policy": str(lua_out),
        "source": export_source,
        "numerical_parity": num_parity,
        "forbidden_tokens_check": token_check,
        "sandbox_load_check": sandbox_check,
        "step_sync_trajectory_parity": step_sync_parity,
    }
    return training_info, export_info


def evaluate_unseen_4way(args: argparse.Namespace) -> dict[str, Any]:
    hero_gen2_lua = Path(args.hero_gen2_lua).expanduser().resolve()
    gen1_lua = Path(args.gen1_horde_lua).expanduser().resolve()
    gen2_lua = Path(args.gen2_horde_lua).expanduser().resolve()
    gen3_lua = Path(args.gen3_lua_out).expanduser().resolve()

    for p in (hero_gen2_lua, gen1_lua, gen2_lua, gen3_lua):
        if not p.is_file():
            raise FileNotFoundError(f"Required Lua policy missing: {p}")

    eval_cases = _build_unseen_eval_cases(hero_gen2_lua)
    policy_specs = [
        ("gen0_baseline", {"policy_mode": "baseline"}, None),
        ("gen1_horde_lua", {"policy_mode": "lua_policy", "policy_path": str(gen1_lua)}, str(gen1_lua)),
        ("gen2_horde_lua", {"policy_mode": "lua_policy", "policy_path": str(gen2_lua)}, str(gen2_lua)),
        ("gen3_horde_lua", {"policy_mode": "lua_policy", "policy_path": str(gen3_lua)}, str(gen3_lua)),
    ]

    policies_out: dict[str, Any] = {}
    raw_eps: dict[str, dict[str, list[dict[str, Any]]]] = {}
    t_eval = time.perf_counter()

    for p_name, p_cfg, p_src in policy_specs:
        policies_out[p_name] = {"source": p_src or "native_horde_ai"}
        raw_eps[p_name] = {}
        for r_name in ("nominal", "physics_perturbed"):
            r_cfg = REGIMES[r_name]
            payloads = [
                {
                    "train_side": "horde",
                    "seed": c["seed"],
                    "scenario": c["scenario"],
                    "team_preset": c["team_preset"],
                    "gift_mode": c["gift_mode"],
                    "hero_strategy": c["hero_strategy"],
                    "hero_policy_mode": c["hero_policy_mode"],
                    "hero_policy_path": c["hero_policy_path"],
                    "domain_rand": False,
                    "order_cadence": r_cfg["order_cadence"],
                    "physics": dict(r_cfg["physics"]),
                    "max_time": float(args.eval_max_time),
                    **p_cfg,
                }
                for c in eval_cases
            ]
            resps = _run_eval_batch_fresh(
                num_workers=args.num_workers,
                worker_script=args.worker_script,
                workdir=args.workdir,
                payloads=payloads,
            )
            eps = [_format_eval_episode(c, r) for c, r in zip(eval_cases, resps)]
            for ep in eps:
                if not ep["hero_policy_loaded"]:
                    raise RuntimeError(f"{p_name}/{r_name} case {ep['case_id']}: hero policy failed to load!")
                if p_name != "gen0_baseline" and not ep["horde_policy_loaded"]:
                    raise RuntimeError(f"{p_name}/{r_name} case {ep['case_id']}: horde policy failed to load!")
            raw_eps[p_name][r_name] = eps
            agg = _aggregate_eval_group(eps)
            by_enc = {
                enc: _aggregate_eval_group([ep for ep in eps if ep["scenario"] == enc])
                for enc in ALL_9_ENCOUNTERS
            }
            policies_out[p_name][r_name] = {
                "summary": agg,
                "by_encounter": by_enc,
                "episodes": eps,
            }
            print(
                f"[GEN3-EVAL] {p_name:15s} {r_name:17s} | n={agg['n_episodes']:2d} "
                f"tac={agg['tactical_score']['mean']:.4f}±{agg['tactical_score']['se']:.4f} "
                f"spread={agg['encirclement_spread']['mean']:.3f} "
                f"clump={agg['clump_rate']['mean']:.3f} "
                f"haz={agg['hazard_exposure_rate']['mean']:.4f} "
                f"fb={agg['baseline_fallbacks']} err={agg['runtime_errors']}"
            )

        nom_sum = policies_out[p_name]["nominal"]["summary"]
        pert_sum = policies_out[p_name]["physics_perturbed"]["summary"]
        policies_out[p_name]["physics_perturbed_retention"] = _compute_retention(nom_sum, pert_sum)
        policies_out[p_name]["physics_perturbed_retention_by_encounter"] = {
            enc: _compute_retention(
                policies_out[p_name]["nominal"]["by_encounter"][enc],
                policies_out[p_name]["physics_perturbed"]["by_encounter"][enc],
            )
            for enc in ALL_9_ENCOUNTERS
        }

    pairs = [
        ("gen3_minus_baseline", "gen3_horde_lua", "gen0_baseline"),
        ("gen3_minus_gen2", "gen3_horde_lua", "gen2_horde_lua"),
        ("gen3_minus_gen1", "gen3_horde_lua", "gen1_horde_lua"),
        ("gen2_minus_baseline", "gen2_horde_lua", "gen0_baseline"),
        ("gen1_minus_baseline", "gen1_horde_lua", "gen0_baseline"),
    ]
    paired: dict[str, Any] = {}
    for label, a_name, b_name in pairs:
        paired[label] = {
            r_name: _compute_pair_report(
                raw_eps[a_name][r_name],
                raw_eps[b_name][r_name],
                policies_out[a_name][r_name]["summary"],
                policies_out[b_name][r_name]["summary"],
            )
            for r_name in ("nominal", "physics_perturbed")
        }

    eval_design = {
        "unseen_seeds": list(UNSEEN_SEEDS),
        "val_seeds_disjoint": list(VAL_SEEDS),
        "historical_forbidden_seed_range": [5000, 6999],
        "encounters": list(ALL_9_ENCOUNTERS),
        "presets": list(ALL_5_PRESETS),
        "opponent_hero_policy": str(hero_gen2_lua),
        "gift_mode": "draft",
        "cases_per_regime": len(eval_cases),
        "episodes_per_policy": len(eval_cases) * len(REGIMES),
        "regimes": REGIMES,
        "eval_max_time": float(args.eval_max_time),
        "cases": eval_cases,
        "metric_mapping_note": (
            "Worker horde_policy_bridge.lua emits mean_reward (no separate tactical_score key), "
            "mean_angular_spread, and clumping_rate; following train_horde_mappo.py, tactical_score "
            "aliases mean_step_reward (mean_reward), encirclement_spread = mean_angular_spread, and "
            "clump_rate = clumping_rate."
        ),
        "l2_scope_note": (
            "Sim physics perturbation (0.8s cadence + turn/speed/windup jitter) measures L2 "
            "simulation robustness only, NOT live Source 2 L3 transfer or L4 owner playtest quality."
        ),
    }

    return {
        "eval_wall_time_s": round(time.perf_counter() - t_eval, 3),
        "eval_design": eval_design,
        "policies": policies_out,
        "paired_deltas": paired,
        "honest_comparison_notes": _build_honest_notes(policies_out, paired),
    }


def build_arg_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(description="Gen-3 Co-Evolved HordeAI (All 9 Encounters + 18-Hero AoE Hazards)")
    ap.add_argument("--updates", type=int, default=45)
    ap.add_argument("--steps-per-update", type=int, default=64)
    ap.add_argument("--num-workers", type=int, default=6)
    ap.add_argument("--seed", type=int, default=700)
    ap.add_argument("--gamma", type=float, default=0.88)
    ap.add_argument("--gae-lambda", type=float, default=0.95)
    ap.add_argument("--clip-eps", type=float, default=0.2)
    ap.add_argument("--vf-coef", type=float, default=0.5)
    ap.add_argument("--lr", type=float, default=6e-4)
    ap.add_argument("--lr-end", type=float, default=1.2e-4)
    ap.add_argument("--ent-start", type=float, default=0.028)
    ap.add_argument("--ent-end", type=float, default=0.008)
    ap.add_argument("--max-grad-norm", type=float, default=0.5)
    ap.add_argument("--ppo-epochs", type=int, default=4)
    ap.add_argument("--minibatch-size", type=int, default=256)
    ap.add_argument("--eval-every", type=int, default=5)
    ap.add_argument("--max-time", type=float, default=65.0)
    ap.add_argument("--eval-max-time", type=float, default=60.0)
    ap.add_argument("--torch-threads", type=int, default=4)
    ap.add_argument("--warm-start", default=str(DEFAULT_GEN_DIR / "horde_gen2_coevo.pt"))
    ap.add_argument("--hero-gen1-lua", default=str(DEFAULT_LUA_DIR / "exported_hero_policy.lua"))
    ap.add_argument("--hero-gen2-lua", default=str(DEFAULT_LUA_DIR / "exported_hero_policy_gen2.lua"))
    ap.add_argument("--gen1-horde-lua", default=str(DEFAULT_LUA_DIR / "exported_horde_policy.lua"))
    ap.add_argument("--gen2-horde-lua", default=str(DEFAULT_LUA_DIR / "exported_horde_policy_gen2.lua"))
    ap.add_argument("--final-checkpoint-out", default=str(DEFAULT_GEN_DIR / "horde_gen3_all9.pt"))
    ap.add_argument("--best-checkpoint-out", default=str(DEFAULT_GEN_DIR / "horde_gen3_all9_best.pt"))
    ap.add_argument("--gen3-lua-out", default=str(DEFAULT_LUA_DIR / "exported_horde_policy_gen3.lua"))
    ap.add_argument("--report-out", default=str(DEFAULT_ARTIFACTS_DIR / "horde_gen3_report.json"))
    ap.add_argument("--worker-script", default=str(DEFAULT_WORKER_SCRIPT))
    ap.add_argument("--workdir", default=str(DEFAULT_WORKDIR))
    ap.add_argument(
        "--eval-only",
        action="store_true",
        help="Skip training and run export verification + 4-way unseen eval on existing checkpoints/Lua.",
    )
    return ap


def verify_existing_export(args: argparse.Namespace) -> tuple[dict[str, Any], dict[str, Any]]:
    final_ckpt_out = Path(args.final_checkpoint_out).expanduser().resolve()
    best_ckpt_out = Path(args.best_checkpoint_out).expanduser().resolve()
    lua_out = Path(args.gen3_lua_out).expanduser().resolve()
    hero_gen2_lua = Path(args.hero_gen2_lua).expanduser().resolve()

    for p in (final_ckpt_out, best_ckpt_out, lua_out, hero_gen2_lua):
        if not p.is_file():
            raise FileNotFoundError(f"Required artifact missing for --eval-only: {p}")

    best_ckpt = torch.load(best_ckpt_out, map_location="cpu", weights_only=True)
    final_ckpt = torch.load(final_ckpt_out, map_location="cpu", weights_only=True)
    best_meta = dict(best_ckpt.get("metadata") or {})
    final_meta = dict(final_ckpt.get("metadata") or {})

    actor_sd = best_ckpt["actor_state_dict"]
    p_model, o_m, o_s = build_actor_module_from_state_dict(actor_sd)
    num_parity = verify_python_lua_parity(
        p_model,
        lua_out,
        num_samples=200,
        seed=12345,
        atol=1e-5,
        obs_mean=o_m,
        obs_std=o_s,
    )
    token_check = check_forbidden_lua_tokens(lua_out)
    sandbox_check = check_lua_sandbox_load(lua_out)
    step_sync_parity = verify_step_sync_parity(
        worker_script=args.worker_script,
        workdir=args.workdir,
        checkpoint_path=best_ckpt_out,
        lua_policy_path=lua_out,
        hero_gen2_lua=hero_gen2_lua,
    )
    assert num_parity["passed"], f"Numerical parity failed: {num_parity}"
    assert token_check["passed"], f"Forbidden Lua token check failed: {token_check}"
    assert sandbox_check["passed"], f"Lua sandbox load check failed: {sandbox_check}"
    assert step_sync_parity["exact_behavioral_parity"], f"step_sync parity failed: {step_sync_parity}"

    best_update = best_meta.get("best_update")
    export_source = f"best@{best_update}" if best_update is not None else "best"
    print(
        f"[GEN3-VERIFY] source={export_source} path={lua_out.name} "
        f"max_abs_diff={num_parity['max_abs_diff']:.3e} "
        f"argmax={num_parity['argmax_matches']}/{num_parity['num_samples']} "
        f"forbidden_code_hits={len(token_check['code_hits'])} "
        f"sandbox={sandbox_check['passed']} "
        f"step_sync={step_sync_parity['exact_behavioral_parity']}"
    )
    training_info = {
        "loaded_from_existing_checkpoints": True,
        "best_checkpoint": str(best_ckpt_out),
        "final_checkpoint": str(final_ckpt_out),
        "best_checkpoint_metadata": best_meta,
        "final_checkpoint_metadata": final_meta,
        "total_env_steps": int(final_meta.get("trained_env_steps", 0)),
        "total_transitions": int(final_meta.get("trained_steps", 0)),
        "best_update": best_update,
        "best_val_score": best_meta.get("eval_score"),
        "warm_start_val_score": best_meta.get("warm_start_val_score"),
    }
    export_info = {
        "lua_policy": str(lua_out),
        "source": export_source,
        "numerical_parity": num_parity,
        "forbidden_tokens_check": token_check,
        "sandbox_load_check": sandbox_check,
        "step_sync_trajectory_parity": step_sync_parity,
    }
    return training_info, export_info


def main(argv: list[str] | None = None) -> int:
    args = build_arg_parser().parse_args(argv)
    t0 = time.perf_counter()
    if args.eval_only:
        training_info, export_info = verify_existing_export(args)
    else:
        training_info, export_info = train_and_export(args)
    eval_info = evaluate_unseen_4way(args)
    report = {
        "config": {
            "seed": int(args.seed),
            "updates": int(args.updates),
            "steps_per_update": int(args.steps_per_update),
            "num_workers": int(args.num_workers),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "vf_coef": float(args.vf_coef),
            "lr": float(args.lr),
            "lr_end": float(args.lr_end),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "max_grad_norm": float(args.max_grad_norm),
            "ppo_epochs": int(args.ppo_epochs),
            "minibatch_size": int(args.minibatch_size),
            "eval_every": int(args.eval_every),
            "max_time": float(args.max_time),
            "eval_max_time": float(args.eval_max_time),
            "warm_start": str(args.warm_start),
            "hero_gen1_lua": str(args.hero_gen1_lua),
            "hero_gen2_lua": str(args.hero_gen2_lua),
        },
        "total_wall_time_s": round(time.perf_counter() - t0, 3),
        "training": training_info,
        "lua_export": export_info,
        **eval_info,
    }
    out_path = Path(args.report_out).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
    print(f"[GEN3] Done in {report['total_wall_time_s']:.1f}s | report={out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
