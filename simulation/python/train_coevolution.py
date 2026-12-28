"""Stage 4 Co-Evolution Trainer & Cross-Generation Evaluation Suite.

1. Trains Gen-2 Co-Evolved HordeAI (warm-started from Gen-1 checkpoint) across
   ALL 4 real normal encounters (`trolls`, `forest`, `bears`, `mechanical`) with
   real hostile hero AoE hazards (`team=2`) active, against a diverse opponent
   league:
     - Scripted v1_classic (4 strategies)
     - Scripted v2_core (sven, drow_ranger, wisp, pudge + 3x3 gift draft)
     - Gen-1 Learned Pure-Lua Allied Heroes (`exported_hero_policy.lua`, full 4-bot & mixed 2-bot)
   Exports `simulation/lua/exported_horde_policy_gen2.lua` with verified <1e-5 parity.

2. Evaluates the full cross-generation matchup matrix on STRICTLY UNSEEN seeds
   (`5200..5207`, disjoint from train `100..4999` and validation `5000..5099`):
     - Allied Heroes comparison (`scripted` vs `trained_heroes_lua` vs `mixed_2bot_2scripted`)
       across `trolls`, `forest`, `bears`, `ogre_duo`, `enigma` with random 3x3 gift drafts.
     - HordeAI cross-generation comparison (`gen0_baseline` vs `gen1_horde_lua` vs `gen2_horde_lua`)
       across `trolls`, `forest`, `bears`, `mechanical` under Nominal (0.2s) and
       Sim Physics Perturbation (0.8s + turn/windup/speed jitter — explicitly L2 sim robustness,
       NOT Source 2 L3 transfer proof).
     - Exact `step_sync` episode behavioral parity check (`external` vs `lua_policy`).

Writes structured report to `simulation/artifacts/coevolution_report.json`.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import math
from pathlib import Path
import random
import shutil
import sys
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch

THIS_DIR = Path(__file__).resolve().parent
if str(THIS_DIR) not in sys.path:
    sys.path.insert(0, str(THIS_DIR))

from export_policy_lua import (
    build_actor_module_from_state_dict,
    export_actor_to_lua,
    verify_python_lua_parity,
)
from luajit_bridge import ParallelLuaJITPool
import train_horde_mappo as thm
from winter_coop_env import ACT_DIM, GLOBAL_DIM, HERO_STRATEGIES, OBS_DIM

DEFAULT_WORKDIR = THIS_DIR.parents[1]
DEFAULT_WORKER_SCRIPT = THIS_DIR.parent / "lua" / "rl_worker.lua"
DEFAULT_ARTIFACTS_DIR = THIS_DIR.parent / "artifacts"
DEFAULT_LUA_DIR = THIS_DIR.parent / "lua"

COEVO_ENCOUNTERS: tuple[str, ...] = ("trolls", "forest", "bears", "mechanical")
HERO_EVAL_SCENARIOS: tuple[str, ...] = ("trolls", "forest", "bears", "ogre_duo", "enigma")


def _mean_se(values: Sequence[float]) -> dict[str, float | int]:
    arr = [float(v) for v in values if v is not None and math.isfinite(float(v))]
    n = len(arr)
    if n == 0:
        return {"n": 0, "mean": 0.0, "std": 0.0, "se": 0.0}
    mean = sum(arr) / n
    if n == 1:
        return {"n": 1, "mean": mean, "std": 0.0, "se": 0.0}
    var = sum((x - mean) ** 2 for x in arr) / (n - 1)
    std = math.sqrt(max(0.0, var))
    return {"n": n, "mean": mean, "std": std, "se": std / math.sqrt(n)}


def _paired_delta(a_vals: Sequence[float], b_vals: Sequence[float]) -> dict[str, float | int]:
    diffs = [
        float(a) - float(b)
        for a, b in zip(a_vals, b_vals)
        if a is not None and b is not None and math.isfinite(float(a)) and math.isfinite(float(b))
    ]
    return _mean_se(diffs)


def _league_opponent_cfg(ep_id: int, hero_lua_path: Path | None) -> dict[str, Any]:
    """Rotate HordeAI training opponents across scripted v1, scripted v2, and learned Gen-1 heroes."""
    slot = ep_id % 6
    if slot in (0, 1) and hero_lua_path is not None and hero_lua_path.is_file():
        return {
            "team_preset": "v2_core" if slot == 0 else "v1_classic",
            "gift_mode": "draft",
            "hero_policy_mode": "lua_policy",
            "hero_policy_path": str(hero_lua_path),
            "hero_strategy": HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)],
            "label": "gen1_heroes_full",
        }
    if slot == 2 and hero_lua_path is not None and hero_lua_path.is_file():
        return {
            "team_preset": "v2_core",
            "gift_mode": "draft",
            "hero_policy_mode": "mixed",
            "hero_policy_path": str(hero_lua_path),
            "controlled_hero_pids": [0, 1],
            "controlled_backend": "lua_policy",
            "hero_strategy": HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)],
            "label": "gen1_heroes_mixed",
        }
    if slot == 3:
        return {
            "team_preset": "v2_core",
            "gift_mode": "draft",
            "hero_policy_mode": "scripted",
            "hero_strategy": HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)],
            "label": "scripted_v2",
        }
    return {
        "team_preset": "v1_classic",
        "gift_mode": "all4" if slot == 4 else "draft",
        "hero_policy_mode": "scripted",
        "hero_strategy": HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)],
        "label": "scripted_v1",
    }


def _build_horde_reset_cfg(
    ep_id: int,
    *,
    base_seed: int,
    domain_rand: bool,
    base_cadence: float,
    max_time: float,
    dr_rng: random.Random,
    hero_lua_path: Path | None,
) -> dict[str, Any]:
    ep_seed = thm._next_disjoint_seed(base_seed, ep_id, forbidden_start=5000, forbidden_end=5999)
    scenario = COEVO_ENCOUNTERS[ep_id % len(COEVO_ENCOUNTERS)]
    opp = _league_opponent_cfg(ep_id, hero_lua_path)
    cadence = thm._sample_dr_cadence(dr_rng) if domain_rand else base_cadence
    cfg: dict[str, Any] = {
        "train_side": "horde",
        "seed": ep_seed,
        "scenario": scenario,
        "team_preset": opp["team_preset"],
        "gift_mode": opp["gift_mode"],
        "hero_strategy": opp["hero_strategy"],
        "hero_policy_mode": opp["hero_policy_mode"],
        "domain_rand": domain_rand,
        "order_cadence": cadence,
        "max_time": max_time,
        "policy_mode": "external",
    }
    if "hero_policy_path" in opp:
        cfg["hero_policy_path"] = opp["hero_policy_path"]
    if "controlled_hero_pids" in opp:
        cfg["controlled_hero_pids"] = opp["controlled_hero_pids"]
        cfg["controlled_backend"] = opp["controlled_backend"]
    return cfg


def train_horde_gen2(args: argparse.Namespace) -> dict[str, Any]:
    """Warm-start Gen-2 HordeAI from Gen-1 and co-evolve across 4 encounters + learned heroes."""
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    torch.set_num_threads(min(4, max(1, int(args.torch_threads))))

    actor = thm.HordeActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=(64, 64))
    critic = thm.CentralCritic(local_dim=OBS_DIM, global_dim=GLOBAL_DIM, hidden=(64, 64))

    warm_ckpt = Path(args.warm_start_horde).expanduser().resolve() if args.warm_start_horde else None
    if warm_ckpt and warm_ckpt.is_file():
        ckpt = torch.load(warm_ckpt, map_location="cpu", weights_only=True)
        if isinstance(ckpt, Mapping):
            if "actor_state_dict" in ckpt:
                actor.load_state_dict(ckpt["actor_state_dict"], strict=True)
            if "critic_state_dict" in ckpt:
                critic.load_state_dict(ckpt["critic_state_dict"], strict=True)
        print(f"[COEVO] Warm-started Gen-2 HordeAI from {warm_ckpt.name}")

    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=float(args.lr),
        eps=1e-5,
    )
    hero_lua = Path(args.hero_lua_policy).expanduser().resolve() if args.hero_lua_policy else None
    dr_rng = random.Random(args.seed + 9137)
    next_ep_idx = [0]
    total_transitions = 0
    history: list[dict[str, Any]] = []
    t_start = time.perf_counter()

    print(
        f"[COEVO] Training Gen-2 HordeAI: updates={args.updates} workers={args.num_workers} "
        f"encounters={list(COEVO_ENCOUNTERS)} hero_lua={hero_lua.name if hero_lua and hero_lua.is_file() else 'NONE'}"
    )

    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=args.worker_script,
        workdir=args.workdir,
        request_timeout=90.0,
    ) as pool:
        init_cfgs = []
        for _ in range(args.num_workers):
            ep_id = next_ep_idx[0]
            next_ep_idx[0] += 1
            init_cfgs.append(
                _build_horde_reset_cfg(
                    ep_id,
                    base_seed=args.seed,
                    domain_rand=True,
                    base_cadence=0.2,
                    max_time=args.max_time,
                    dr_rng=dr_rng,
                    hero_lua_path=hero_lua,
                )
            )
        init_resps = pool.reset_all(init_cfgs)
        obs_by_w = [thm._extract_alive_obs(r) for r in init_resps]
        global_by_w = [thm._parse_global_obs(r) for r in init_resps]
        active_traj: list[dict[str, list[thm.StepRecord]]] = [{} for _ in range(args.num_workers)]
        ep_acc = [
            thm.EpisodeAccumulator(seed=int(c["seed"]), hero_strategy=str(c["hero_strategy"]))
            for c in init_cfgs
        ]

        for upd in range(1, args.updates + 1):
            u_t0 = time.perf_counter()
            frac = 1.0 - (upd - 1) / float(max(1, args.updates))
            cur_lr = float(args.lr) * (0.2 + 0.8 * frac)
            for pg in optimizer.param_groups:
                pg["lr"] = cur_lr
            cur_ent = float(args.ent_end) + (float(args.ent_start) - float(args.ent_end)) * frac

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
                    seg, bootstrap_value=bootstrap, gamma=float(args.gamma), gae_lambda=0.95
                )
                for rec, a_v, r_v in zip(seg, advs, rets):
                    buf_obs.append(rec.obs)
                    buf_glob.append(rec.global_obs)
                    buf_act.append(rec.action)
                    buf_lp.append(rec.log_prob)
                    buf_adv.append(a_v)
                    buf_ret.append(r_v)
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
                    for idx, (w, uid) in enumerate(flat_keys):
                        a_id = int(at[idx].item())
                        acts_list[w][uid] = a_id
                        pending[w][uid] = (
                            flat_obs[idx],
                            flat_glob[idx],
                            a_id,
                            float(lpt[idx].item()),
                            float(vt[idx].item()),
                        )
                resps = pool.step_all(acts_list)
                done_workers: list[int] = []
                for w, resp in enumerate(resps):
                    raw_agents = resp.get("agents") or {}
                    ep_done = bool(resp.get("done", False))
                    ep_outcome = str(resp.get("outcome", "running")).lower()
                    is_trunc = ep_done and ep_outcome in thm._TRUNCATION_OUTCOMES
                    next_obs = thm._extract_alive_obs(resp)
                    next_glob = thm._parse_global_obs(resp)
                    counted_rews: dict[str, float] = {}
                    for uid, (o_v, g_v, a_id, lp_v, val_v) in pending[w].items():
                        entry = raw_agents.get(uid) if isinstance(raw_agents, Mapping) else None
                        rew = float(entry.get("reward", 0.0)) if isinstance(entry, Mapping) else 0.0
                        if not math.isfinite(rew):
                            raise ValueError(f"Non-finite reward for unit {uid}: {rew}")
                        counted_rews[uid] = rew
                        active_traj[w].setdefault(uid, []).append(
                            thm.StepRecord(obs=o_v, global_obs=g_v, action=a_id, log_prob=lp_v, reward=rew, value=val_v)
                        )
                        alive_now = bool(entry.get("alive", False)) if isinstance(entry, Mapping) else False
                        if not alive_now:
                            _flush(w, uid, 0.0)
                        elif ep_done:
                            if is_trunc and uid in next_obs:
                                with torch.no_grad():
                                    bv = float(
                                        critic(
                                            torch.from_numpy(next_obs[uid][None, :]),
                                            torch.from_numpy(next_glob[None, :]),
                                        ).item()
                                    )
                                _flush(w, uid, bv)
                            else:
                                _flush(w, uid, 0.0)
                    ep_acc[w].record_step(resp, submitted_actions=acts_list[w], counted_rewards=counted_rews)
                    if ep_done:
                        for stale in list(active_traj[w].keys()):
                            _flush(w, stale, 0.0)
                        completed.append(ep_acc[w].finalize())
                        done_workers.append(w)
                    else:
                        obs_by_w[w] = next_obs
                        global_by_w[w] = next_glob

                if done_workers:
                    rcfgs = []
                    for _ in done_workers:
                        ep_id = next_ep_idx[0]
                        next_ep_idx[0] += 1
                        rcfgs.append(
                            _build_horde_reset_cfg(
                                ep_id,
                                base_seed=args.seed,
                                domain_rand=True,
                                base_cadence=0.2,
                                max_time=args.max_time,
                                dr_rng=dr_rng,
                                hero_lua_path=hero_lua,
                            )
                        )
                    rresps = thm._reset_subset(pool, done_workers, rcfgs)
                    for w, cfg in zip(done_workers, rcfgs):
                        obs_by_w[w] = thm._extract_alive_obs(rresps[w])
                        global_by_w[w] = thm._parse_global_obs(rresps[w])
                        active_traj[w] = {}
                        ep_acc[w] = thm.EpisodeAccumulator(
                            seed=int(cfg["seed"]), hero_strategy=str(cfg["hero_strategy"])
                        )

            for w in range(args.num_workers):
                g_v = global_by_w[w]
                for uid in list(active_traj[w].keys()):
                    o_v = obs_by_w[w].get(uid)
                    if o_v is None:
                        _flush(w, uid, 0.0)
                    else:
                        with torch.no_grad():
                            bv = float(
                                critic(torch.from_numpy(o_v[None, :]), torch.from_numpy(g_v[None, :])).item()
                            )
                        _flush(w, uid, bv)

            batch = thm._collate_rollout(buf_obs, buf_glob, buf_act, buf_lp, buf_adv, buf_ret, buf_val)
            if batch is not None:
                stats = thm.ppo_update(
                    actor,
                    critic,
                    optimizer,
                    batch,
                    clip_eps=0.2,
                    vf_coef=0.5,
                    ent_coef=cur_ent,
                    max_grad_norm=0.5,
                    ppo_epochs=4,
                    minibatch_size=256,
                )
                n_tr = len(batch)
                total_transitions += n_tr
                comp_agg = thm.aggregate_episode_summaries(completed) if completed else None
                mean_r = comp_agg["mean_step_reward"] if comp_agg else None
                haz_r = comp_agg["metrics"].get("hazard_exposure_rate") if comp_agg else None
                history.append(
                    {
                        "update": upd,
                        "transitions": n_tr,
                        "entropy": stats["entropy"],
                        "explained_var": stats["explained_var"],
                        "completed_episodes": len(completed),
                        "mean_step_reward": mean_r,
                        "hazard_exposure_rate": haz_r,
                    }
                )
                print(
                    f"[COEVO-G2] upd {upd:03d}/{args.updates:03d} | trans={n_tr:5d} | "
                    f"ent={stats['entropy']:.3f} ev={stats['explained_var']:+.2f} | "
                    f"eps={len(completed):2d} rew={f'{mean_r:.3f}' if mean_r is not None else 'N/A'} "
                    f"haz={f'{haz_r:.3f}' if haz_r is not None else 'N/A'} | t={time.perf_counter()-t_start:5.1f}s"
                )

    wall_s = time.perf_counter() - t_start
    meta = {
        "algorithm": "MAPPO_CTDE_COEVO_GEN2",
        "generation": 2,
        "seed": int(args.seed),
        "trained_steps": int(total_transitions),
        "encounters": list(COEVO_ENCOUNTERS),
        "domain_rand": True,
        "warm_start": str(warm_ckpt.name) if warm_ckpt else None,
    }
    ckpt_out = Path(args.gen2_checkpoint_out).expanduser().resolve()
    thm.save_checkpoint(ckpt_out, actor=actor, critic=critic, metadata=meta)

    lua_out = Path(args.gen2_lua_out).expanduser().resolve()
    export_actor_to_lua(actor.state_dict(), lua_out, metadata=meta)
    p_model, o_m, o_s = build_actor_module_from_state_dict(actor.state_dict())
    parity = verify_python_lua_parity(p_model, lua_out, num_samples=200, seed=12345, atol=1e-5, obs_mean=o_m, obs_std=o_s)
    print(
        f"[COEVO-EXPORT] path={lua_out} max_abs_diff={parity['max_abs_diff']:.3e} "
        f"argmax={parity['argmax_matches']}/{parity['num_samples']}"
    )
    assert parity["passed"], f"Gen-2 Horde Lua export parity failed: {parity}"

    gen_dir = DEFAULT_ARTIFACTS_DIR / "generations"
    gen_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(ckpt_out, gen_dir / "horde_gen2_coevo.pt")
    shutil.copy2(lua_out, gen_dir / "exported_horde_gen2.lua")

    return {
        "wall_time_s": round(wall_s, 3),
        "total_transitions": total_transitions,
        "checkpoint": str(ckpt_out),
        "lua_policy": str(lua_out),
        "parity": parity,
        "history": history,
    }


def _run_eval_batch(
    pool: ParallelLuaJITPool,
    payloads: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """Run eval_policy payloads in parallel across the LuaJIT worker pool."""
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


def _canonical_step_digest(resp: Mapping[str, Any]) -> str:
    """Deterministic per-step digest for canonical trajectory hashing."""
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


def verify_step_sync_behavioral_parity(
    pool: ParallelLuaJITPool,
    checkpoint_path: Path,
    lua_policy_path: Path,
    seed: int = 5201,
    hero_checkpoint_path: Path | None = None,
    hero_lua_policy_path: Path | None = None,
) -> dict[str, Any]:
    """Verify exact 0.0 trajectory-hash & reward parity between Python external and Lua step_sync."""
    import hashlib

    actor, _ = thm.load_actor_from_checkpoint(checkpoint_path)
    w_ext = pool.workers[0]
    w_lua = pool.workers[1] if len(pool.workers) > 1 else pool.workers[0]
    w_live = pool.workers[2] if len(pool.workers) > 2 else pool.workers[0]

    # Multi-seed cases: classic v1_classic all4 + v2_core draft + forest encounter
    horde_cases = [
        {"seed": seed, "scenario": "trolls", "team_preset": "v1_classic", "gift_mode": "all4"},
        {"seed": seed + 1, "scenario": "trolls", "team_preset": "v2_core", "gift_mode": "draft"},
        {"seed": seed + 2, "scenario": "forest", "team_preset": "v2_core", "gift_mode": "draft"},
    ]

    case_reports: list[dict[str, Any]] = []
    primary_report: dict[str, Any] | None = None
    all_cases_exact = True

    for c_idx, c_spec in enumerate(horde_cases):
        c_seed = int(c_spec["seed"])
        h_ext = hashlib.sha256()
        h_lua = hashlib.sha256()

        r_ext = w_ext.reset(
            seed=c_seed,
            scenario=c_spec["scenario"],
            team_preset=c_spec["team_preset"],
            gift_mode=c_spec["gift_mode"],
            hero_strategy="balanced",
            domain_rand=False,
            order_cadence=0.2,
            max_time=35.0,
            policy_mode="external",
            sync_mode="step_sync",
        )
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

        r_lua = w_lua.reset(
            seed=c_seed,
            scenario=c_spec["scenario"],
            team_preset=c_spec["team_preset"],
            gift_mode=c_spec["gift_mode"],
            hero_strategy="balanced",
            domain_rand=False,
            order_cadence=0.2,
            max_time=35.0,
            policy_mode="lua_policy",
            policy_path=str(lua_policy_path),
            sync_mode="step_sync",
        )
        h_lua.update(_canonical_step_digest(r_lua).encode("utf-8"))
        last_lua = r_lua
        lua_steps = 0
        while not bool(last_lua.get("done", False)) and lua_steps < 180:
            last_lua = w_lua.step({})
            h_lua.update(_canonical_step_digest(last_lua).encode("utf-8"))
            lua_steps += 1

        ext_hash = h_ext.hexdigest()[:16]
        lua_hash = h_lua.hexdigest()[:16]
        m_ext = last_ext.get("metrics") or {}
        m_lua = last_lua.get("metrics") or {}
        tac_diff = abs(float(m_ext.get("mean_reward", 0.0)) - float(m_lua.get("mean_reward", 0.0)))
        rew_diff = abs(float(m_ext.get("total_reward", 0.0)) - float(m_lua.get("total_reward", 0.0)))
        c_exact = (
            ext_hash == lua_hash
            and tac_diff < 1e-6
            and rew_diff < 1e-6
            and int(m_ext.get("decisions", -1)) == int(m_lua.get("decisions", -2))
            and m_ext.get("action_counts") == m_lua.get("action_counts")
            and int(m_lua.get("policy_load_count", 0)) == 1
        )
        if not c_exact:
            all_cases_exact = False

        c_rep = {
            **c_spec,
            "external_hash": ext_hash,
            "lua_hash": lua_hash,
            "hash_match": ext_hash == lua_hash,
            "mean_reward_diff": tac_diff,
            "total_reward_diff": rew_diff,
            "decisions": int(m_lua.get("decisions", 0)),
            "exact_match": c_exact,
        }
        case_reports.append(c_rep)

        if c_idx == 0:
            # Also compare production live_decide on primary case
            r_live = w_live.reset(
                seed=c_seed,
                scenario=c_spec["scenario"],
                team_preset=c_spec["team_preset"],
                gift_mode=c_spec["gift_mode"],
                hero_strategy="balanced",
                domain_rand=False,
                order_cadence=0.2,
                max_time=35.0,
                policy_mode="lua_policy",
                policy_path=str(lua_policy_path),
                sync_mode="live_decide",
            )
            last_live = r_live
            live_steps = 0
            while not bool(last_live.get("done", False)) and live_steps < 180:
                last_live = w_live.step({})
                live_steps += 1
            m_live = last_live.get("metrics") or {}
            primary_report = {
                "seed": c_seed,
                "external_step_sync": {
                    "steps": ext_steps,
                    "replay_hash": ext_hash,
                    "mean_reward": float(m_ext.get("mean_reward", 0.0)),
                    "total_reward": float(m_ext.get("total_reward", 0.0)),
                    "decisions": int(m_ext.get("decisions", 0)),
                    "baseline_fallbacks": int(m_ext.get("baseline_fallbacks", 0)),
                },
                "lua_step_sync": {
                    "steps": lua_steps,
                    "replay_hash": lua_hash,
                    "mean_reward": float(m_lua.get("mean_reward", 0.0)),
                    "total_reward": float(m_lua.get("total_reward", 0.0)),
                    "decisions": int(m_lua.get("decisions", 0)),
                    "baseline_fallbacks": int(m_lua.get("baseline_fallbacks", 0)),
                    "policy_load_count": int(m_lua.get("policy_load_count", 0)),
                },
                "lua_live_decide": {
                    "steps": live_steps,
                    "mean_reward": float(m_live.get("mean_reward", 0.0)),
                    "total_reward": float(m_live.get("total_reward", 0.0)),
                    "decisions": int(m_live.get("decisions", 0)),
                    "baseline_fallbacks": int(m_live.get("baseline_fallbacks", 0)),
                    "policy_load_count": int(m_live.get("policy_load_count", 0)),
                },
                "step_sync_mean_reward_diff": tac_diff,
                "step_sync_total_reward_diff": rew_diff,
            }

    # Optional Hero step_sync parity verification (masked greedy actor + GiftDraftNet)
    hero_parity: dict[str, Any] | None = None
    if hero_checkpoint_path and hero_checkpoint_path.is_file() and hero_lua_policy_path and hero_lua_policy_path.is_file():
        import train_heroes_mappo as thero

        h_actor = thero.HeroActor()
        h_draft = thero.GiftDraftNet()
        thero.load_hero_checkpoint(hero_checkpoint_path, actor=h_actor, draft_net=h_draft)
        h_actor.eval()
        h_draft.eval()

        # Pass 1: query initial draft from external reset to get deterministic gift_choices for pre-warmup sync
        r_probe = w_ext.reset(
            train_side="heroes",
            seed=seed,
            scenario="trolls",
            team_preset="v2_core",
            gift_mode="draft",
            hero_strategy="balanced",
            hero_policy_mode="external",
            horde_policy_mode="baseline",
            domain_rand=False,
            order_cadence=0.2,
            max_time=35.0,
            sync_mode="step_sync",
        )
        d_choices, _ = thero._extract_draft_records(r_probe, h_draft, deterministic=True)

        hh_ext = hashlib.sha256()
        hh_lua = hashlib.sha256()
        rh_ext = w_ext.reset(
            train_side="heroes",
            seed=seed,
            scenario="trolls",
            team_preset="v2_core",
            gift_mode="draft",
            gift_choices=d_choices,
            hero_strategy="balanced",
            hero_policy_mode="external",
            horde_policy_mode="baseline",
            domain_rand=False,
            order_cadence=0.2,
            max_time=35.0,
            sync_mode="step_sync",
        )
        hh_ext.update(_canonical_step_digest(rh_ext).encode("utf-8"))
        h_obs = thero._extract_controlled_obs(rh_ext)
        h_masks = thero._extract_controlled_masks(rh_ext)
        last_he = rh_ext
        he_steps = 0
        while not bool(last_he.get("done", False)) and he_steps < 180:
            acts_h: dict[str, int] = {}
            if h_obs:
                hids = sorted(h_obs.keys())
                ot = torch.from_numpy(np.stack([h_obs[k] for k in hids], axis=0))
                mt = torch.from_numpy(np.stack([h_masks[k] for k in hids], axis=0))
                with torch.no_grad():
                    ga, _, _, _ = h_actor.get_action_and_log_prob(ot, action_mask=mt, deterministic=True)
                acts_h = {k: int(a) for k, a in zip(hids, ga.tolist())}
            last_he = w_ext.step(acts_h)
            hh_ext.update(_canonical_step_digest(last_he).encode("utf-8"))
            h_obs = thero._extract_controlled_obs(last_he)
            h_masks = thero._extract_controlled_masks(last_he)
            he_steps += 1

        rh_lua = w_lua.reset(
            train_side="heroes",
            seed=seed,
            scenario="trolls",
            team_preset="v2_core",
            gift_mode="draft",
            hero_strategy="balanced",
            hero_policy_mode="lua_policy",
            hero_policy_path=str(hero_lua_policy_path),
            horde_policy_mode="baseline",
            domain_rand=False,
            order_cadence=0.2,
            max_time=35.0,
            sync_mode="step_sync",
        )
        hh_lua.update(_canonical_step_digest(rh_lua).encode("utf-8"))
        last_hl = rh_lua
        hl_steps = 0
        while not bool(last_hl.get("done", False)) and hl_steps < 180:
            last_hl = w_lua.step({})
            hh_lua.update(_canonical_step_digest(last_hl).encode("utf-8"))
            hl_steps += 1

        he_hash = hh_ext.hexdigest()[:16]
        hl_hash = hh_lua.hexdigest()[:16]
        m_he = last_he.get("metrics") or {}
        m_hl = last_hl.get("metrics") or {}
        h_diff = abs(float(m_he.get("mean_reward", 0.0)) - float(m_hl.get("mean_reward", 0.0)))
        h_exact = (
            he_hash == hl_hash
            and h_diff < 1e-6
            and int(m_he.get("decisions", -1)) == int(m_hl.get("decisions", -2))
            and m_he.get("action_counts") == m_hl.get("action_counts")
            and int(m_hl.get("policy_load_count", 0)) == 1
        )
        if not h_exact:
            all_cases_exact = False
        hero_parity = {
            "seed": seed,
            "scenario": "trolls",
            "team_preset": "v2_core",
            "gift_mode": "draft",
            "external_hash": he_hash,
            "lua_hash": hl_hash,
            "hash_match": he_hash == hl_hash,
            "mean_reward_diff": h_diff,
            "decisions": int(m_hl.get("decisions", 0)),
            "policy_load_count": int(m_hl.get("policy_load_count", 0)),
            "exact_match": h_exact,
        }

    assert primary_report is not None
    primary_report["horde_cases"] = case_reports
    if hero_parity is not None:
        primary_report["hero_step_sync"] = hero_parity
    primary_report["exact_behavioral_parity"] = all_cases_exact
    return primary_report


def evaluate_coevolution(args: argparse.Namespace) -> dict[str, Any]:
    """Run strictly unseen (seeds 5200..5207) cross-generation evaluation for Heroes & HordeAI."""
    unseen_seeds = list(range(5200, 5208))  # Disjoint from train (100..4999) and val (5000..5099)
    gen1_horde = Path(args.gen1_lua_policy).expanduser().resolve()
    gen2_horde = Path(args.gen2_lua_out).expanduser().resolve()
    hero_lua = Path(args.hero_lua_policy).expanduser().resolve()

    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=args.worker_script,
        workdir=args.workdir,
        request_timeout=120.0,
    ) as pool:
        # 1. Exact step_sync behavioral parity check (Requirement #7: HordeAI multi-seed + Heroes masked draft)
        hero_best_ckpt = (THIS_DIR.parent / "artifacts" / "hero_policy_checkpoint_best.pt").resolve()
        parity_check = verify_step_sync_behavioral_parity(
            pool,
            checkpoint_path=Path(args.gen2_checkpoint_out).expanduser().resolve(),
            lua_policy_path=gen2_horde,
            seed=5201,
            hero_checkpoint_path=hero_best_ckpt if hero_best_ckpt.is_file() else None,
            hero_lua_policy_path=hero_lua if hero_lua.is_file() else None,
        )
        print(
            f"[PARITY] exact_behavioral_parity={parity_check['exact_behavioral_parity']} "
            f"tac_diff={parity_check['step_sync_mean_reward_diff']:.2e} "
            f"live_rew={parity_check['lua_live_decide']['mean_reward']:.4f} "
            f"vs sync_rew={parity_check['lua_step_sync']['mean_reward']:.4f}"
        )

        # 2. Allied Heroes Evaluation on unseen seeds x 5 scenarios x random 3x3 gift drafts (v2_core + v1_classic)
        #    Comparing: scripted_heroes vs trained_heroes_lua (4 bots) vs mixed_2bot_2scripted (human-proxy co-op)
        hero_cases = []
        for idx, seed in enumerate(unseen_seeds):
            for sc in HERO_EVAL_SCENARIOS:
                preset = "v2_core" if (idx % 2 == 0) else "v1_classic"
                horde_mode = "lua_policy" if (idx % 2 == 1) else "baseline"
                hero_cases.append((seed, sc, preset, horde_mode))  # 8 * 5 = 40 unseen episodes per hero policy!

        hero_modes = {
            "scripted_heroes": {"hero_policy_mode": "scripted"},
            "trained_heroes_lua": {
                "hero_policy_mode": "lua_policy",
                "hero_policy_path": str(hero_lua),
            },
            "mixed_2bot_2scripted": {
                "hero_policy_mode": "mixed",
                "hero_policy_path": str(hero_lua),
                "controlled_hero_pids": [0, 1],
                "controlled_backend": "lua_policy",
            },
        }
        hero_results: dict[str, Any] = {}
        hero_raw_by_mode: dict[str, list[dict[str, Any]]] = {}
        for mode_name, mcfg in hero_modes.items():
            payloads = []
            for seed, sc, preset, h_mode in hero_cases:
                p = {
                    "train_side": "heroes",
                    "seed": seed,
                    "scenario": sc,
                    "team_preset": preset,
                    "gift_mode": "draft",
                    "hero_strategy": "balanced",
                    "horde_policy_mode": h_mode,
                    "horde_policy_path": str(gen2_horde) if h_mode == "lua_policy" else None,
                    "domain_rand": False,
                    "order_cadence": 0.2,
                    "max_time": 60.0,
                    **mcfg,
                }
                payloads.append(p)
            resps = _run_eval_batch(pool, payloads)
            hero_raw_by_mode[mode_name] = resps
            rews = [float((r.get("metrics") or {}).get("mean_reward", 0.0)) for r in resps]
            wins = [1.0 if str(r.get("outcome", "")).lower() == "victory" else 0.0 for r in resps]
            deaths = [float((r.get("metrics") or {}).get("hero_deaths", 0.0)) for r in resps]
            dodges = [float((r.get("metrics") or {}).get("hazard_dodge_rate", 0.0)) for r in resps]
            haz_exp = [float((r.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for r in resps]
            casts = [float((r.get("metrics") or {}).get("ability_casts", 0.0)) for r in resps]
            peels = [float((r.get("metrics") or {}).get("ally_heals_or_peels", 0.0)) for r in resps]
            errs = sum(int((r.get("metrics") or {}).get("runtime_error_count", 0)) for r in resps)
            hero_ac_tot = {str(a): 0 for a in range(10)}
            for r in resps:
                ac = (r.get("metrics") or {}).get("action_counts") or {}
                for k, v in ac.items():
                    if str(k) in hero_ac_tot:
                        hero_ac_tot[str(k)] += int(v)
            hero_ac_sum = max(1, sum(hero_ac_tot.values()))
            hero_action_dist = {k: round(v / hero_ac_sum, 4) for k, v in hero_ac_tot.items()}
            hero_results[mode_name] = {
                "n_episodes": len(resps),
                "mean_reward": _mean_se(rews),
                "victory_rate": _mean_se(wins),
                "hero_deaths": _mean_se(deaths),
                "hazard_dodge_rate": _mean_se(dodges),
                "hazard_exposure_rate": _mean_se(haz_exp),
                "ability_casts": _mean_se(casts),
                "ally_heals_or_peels": _mean_se(peels),
                "action_distribution": hero_action_dist,
                "runtime_errors": errs,
            }
            print(
                f"[HERO-EVAL] {mode_name:22s} | n={len(resps)} | rew={hero_results[mode_name]['mean_reward']['mean']:.4f} "
                f"win={hero_results[mode_name]['victory_rate']['mean']*100:5.1f}% "
                f"deaths={hero_results[mode_name]['hero_deaths']['mean']:.2f} "
                f"dodge={hero_results[mode_name]['hazard_dodge_rate']['mean']:.3f} "
                f"casts={hero_results[mode_name]['ability_casts']['mean']:.1f} err={errs}"
            )

        # Paired hero deltas vs scripted
        hero_deltas: dict[str, Any] = {}
        base_r = hero_raw_by_mode["scripted_heroes"]
        for mode_name in ("trained_heroes_lua", "mixed_2bot_2scripted"):
            cur_r = hero_raw_by_mode[mode_name]
            hero_deltas[mode_name] = {
                "mean_reward": _paired_delta(
                    [float((x.get("metrics") or {}).get("mean_reward", 0.0)) for x in cur_r],
                    [float((x.get("metrics") or {}).get("mean_reward", 0.0)) for x in base_r],
                ),
                "victory_rate": _paired_delta(
                    [1.0 if str(x.get("outcome", "")).lower() == "victory" else 0.0 for x in cur_r],
                    [1.0 if str(x.get("outcome", "")).lower() == "victory" else 0.0 for x in base_r],
                ),
                "hero_deaths": _paired_delta(
                    [float((x.get("metrics") or {}).get("hero_deaths", 0.0)) for x in cur_r],
                    [float((x.get("metrics") or {}).get("hero_deaths", 0.0)) for x in base_r],
                ),
                "hazard_exposure_rate": _paired_delta(
                    [float((x.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for x in cur_r],
                    [float((x.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for x in base_r],
                ),
            }

        # 3. HordeAI Cross-Generation Evaluation across 4 encounters (trolls, forest, bears, mechanical)
        #    against BOTH scripted and Gen-1 Learned Heroes, in Nominal (0.2s) & Physics Perturbation (0.8s)
        horde_cases = []
        for idx, seed in enumerate(unseen_seeds):
            for sc in COEVO_ENCOUNTERS:
                preset = "v2_core" if (idx % 2 == 0) else "v1_classic"
                opp_mode = "lua_policy" if (idx % 2 == 1) else "scripted"
                horde_cases.append((seed, sc, preset, opp_mode))  # 8 * 4 = 32 unseen episodes per policy/regime

        horde_gens = {
            "gen0_baseline": {"policy_mode": "baseline"},
            "gen1_horde_lua": {"policy_mode": "lua_policy", "policy_path": str(gen1_horde)},
            "gen2_horde_lua": {"policy_mode": "lua_policy", "policy_path": str(gen2_horde)},
        }
        regimes = {
            "nominal": {"order_cadence": 0.2, "physics": {"turnRateScale": 1.0, "moveSpeedScale": 1.0, "windupScale": 1.0}},
            "physics_perturbed": {
                "order_cadence": 0.8,
                "physics": {"turnRateScale": 0.72, "moveSpeedScale": 0.90, "windupScale": 1.25},
            },
        }
        horde_results: dict[str, Any] = {}
        horde_raw: dict[str, dict[str, list[dict[str, Any]]]] = {}
        for g_name, g_cfg in horde_gens.items():
            horde_results[g_name] = {}
            horde_raw[g_name] = {}
            for r_name, r_cfg in regimes.items():
                payloads = []
                for seed, sc, preset, opp_mode in horde_cases:
                    p = {
                        "train_side": "horde",
                        "seed": seed,
                        "scenario": sc,
                        "team_preset": preset,
                        "gift_mode": "draft",
                        "hero_strategy": "balanced",
                        "hero_policy_mode": opp_mode,
                        "hero_policy_path": str(hero_lua) if opp_mode == "lua_policy" else None,
                        "domain_rand": False,
                        "order_cadence": r_cfg["order_cadence"],
                        "physics": r_cfg["physics"],
                        "max_time": 60.0,
                        **g_cfg,
                    }
                    payloads.append(p)
                resps = _run_eval_batch(pool, payloads)
                horde_raw[g_name][r_name] = resps
                rews = [float((r.get("metrics") or {}).get("mean_reward", 0.0)) for r in resps]
                spreads = [float((r.get("metrics") or {}).get("mean_angular_spread", 0.0)) for r in resps]
                clumps = [float((r.get("metrics") or {}).get("clumping_rate", 0.0)) for r in resps]
                roles = [float((r.get("metrics") or {}).get("role_fidelity", 0.0)) for r in resps]
                hazs = [float((r.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for r in resps]
                stalls = [float((r.get("metrics") or {}).get("stall_rate", 0.0)) for r in resps]
                ac_tot = [0] * ACT_DIM
                for r in resps:
                    ac = (r.get("metrics") or {}).get("action_counts") or {}
                    for a in range(ACT_DIM):
                        ac_tot[a] += int(ac.get(str(a), 0))
                ac_sum = sum(ac_tot)
                ac_dist = [c / ac_sum for c in ac_tot] if ac_sum > 0 else None
                errs = sum(int((r.get("metrics") or {}).get("runtime_error_count", 0)) for r in resps)
                horde_results[g_name][r_name] = {
                    "n_episodes": len(resps),
                    "mean_reward": _mean_se(rews),
                    "angular_spread": _mean_se(spreads),
                    "clumping_rate": _mean_se(clumps),
                    "role_fidelity": _mean_se(roles),
                    "hazard_exposure_rate": _mean_se(hazs),
                    "stall_rate": _mean_se(stalls),
                    "action_distribution": ac_dist,
                    "runtime_errors": errs,
                }
                print(
                    f"[HORDE-COEVO] {g_name:15s} {r_name:17s} | rew={horde_results[g_name][r_name]['mean_reward']['mean']:.4f} "
                    f"spread={horde_results[g_name][r_name]['angular_spread']['mean']:.3f} "
                    f"clump={horde_results[g_name][r_name]['clumping_rate']['mean']:.3f} "
                    f"role={horde_results[g_name][r_name]['role_fidelity']['mean']:.3f} "
                    f"haz={horde_results[g_name][r_name]['hazard_exposure_rate']['mean']:.4f} err={errs}"
                )
            nom_m = horde_results[g_name]["nominal"]["mean_reward"]["mean"]
            str_m = horde_results[g_name]["physics_perturbed"]["mean_reward"]["mean"]
            horde_results[g_name]["sim_physics_retention_pct"] = (
                round(100.0 * str_m / nom_m, 2) if nom_m > 1e-6 else None
            )

        horde_deltas: dict[str, Any] = {}
        for g_name in ("gen1_horde_lua", "gen2_horde_lua"):
            horde_deltas[g_name] = {}
            for r_name in ("nominal", "physics_perturbed"):
                cur_r = horde_raw[g_name][r_name]
                bas_r = horde_raw["gen0_baseline"][r_name]
                horde_deltas[g_name][r_name] = {
                    "mean_reward": _paired_delta(
                        [float((x.get("metrics") or {}).get("mean_reward", 0.0)) for x in cur_r],
                        [float((x.get("metrics") or {}).get("mean_reward", 0.0)) for x in bas_r],
                    ),
                    "angular_spread": _paired_delta(
                        [float((x.get("metrics") or {}).get("mean_angular_spread", 0.0)) for x in cur_r],
                        [float((x.get("metrics") or {}).get("mean_angular_spread", 0.0)) for x in bas_r],
                    ),
                    "clumping_rate": _paired_delta(
                        [float((x.get("metrics") or {}).get("clumping_rate", 0.0)) for x in cur_r],
                        [float((x.get("metrics") or {}).get("clumping_rate", 0.0)) for x in bas_r],
                    ),
                    "hazard_exposure_rate": _paired_delta(
                        [float((x.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for x in cur_r],
                        [float((x.get("metrics") or {}).get("hazard_exposure_rate", 0.0)) for x in bas_r],
                    ),
                }

    # Build viewer-friendly flat rows for coevolution table in viewer/index.html
    matchup_rows = []
    for m_name, res in hero_results.items():
        matchup_rows.append(
            {
                "group": "Allied Heroes (40 unseen ep, 5 scenarios, 3x3 draft)",
                "policy": m_name,
                "regime": "nominal",
                "mean_reward": round(res["mean_reward"]["mean"], 4),
                "se": round(res["mean_reward"]["se"], 4),
                "victory_rate": round(res["victory_rate"]["mean"], 4),
                "hero_deaths": round(res["hero_deaths"]["mean"], 3),
                "hazard_exposure": round(res["hazard_exposure_rate"]["mean"], 4),
            }
        )
    for g_name, g_res in horde_results.items():
        for r_name in ("nominal", "physics_perturbed"):
            res = g_res[r_name]
            matchup_rows.append(
                {
                    "group": "HordeAI (32 unseen ep, 4 encounters, hero AoE hazards)",
                    "policy": g_name,
                    "regime": r_name,
                    "mean_reward": round(res["mean_reward"]["mean"], 4),
                    "se": round(res["mean_reward"]["se"], 4),
                    "spread": round(res["angular_spread"]["mean"], 4),
                    "clump": round(res["clumping_rate"]["mean"], 4),
                    "hazard_exposure": round(res["hazard_exposure_rate"]["mean"], 4),
                    "retention_pct": g_res.get("sim_physics_retention_pct"),
                }
            )

    return {
        "unseen_seeds": unseen_seeds,
        "note": "Sim physics perturbation (0.8s cadence + turn/speed/windup jitter) is L2 simulation robustness, NOT live Source 2 L3 transfer verification.",
        "step_sync_behavioral_parity": parity_check,
        "hero_evaluation": hero_results,
        "hero_paired_deltas_vs_scripted": hero_deltas,
        "horde_evaluation": horde_results,
        "horde_paired_deltas_vs_baseline": horde_deltas,
        "matchups": matchup_rows,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Stage 4 Co-Evolution & Cross-Generation Evaluator")
    ap.add_argument("--updates", type=int, default=40)
    ap.add_argument("--steps-per-update", type=int, default=64)
    ap.add_argument("--num-workers", type=int, default=6)
    ap.add_argument("--seed", type=int, default=404)
    ap.add_argument("--gamma", type=float, default=0.88)
    ap.add_argument("--lr", type=float, default=8e-4)
    ap.add_argument("--ent-start", type=float, default=0.030)
    ap.add_argument("--ent-end", type=float, default=0.010)
    ap.add_argument("--max-time", type=float, default=65.0)
    ap.add_argument("--torch-threads", type=int, default=4)
    ap.add_argument("--warm-start-horde", default=str(DEFAULT_ARTIFACTS_DIR / "horde_policy_checkpoint_best.pt"))
    ap.add_argument("--gen1-lua-policy", default=str(DEFAULT_ARTIFACTS_DIR / "generations" / "exported_horde_gen1.lua"))
    ap.add_argument("--hero-lua-policy", default=str(DEFAULT_LUA_DIR / "exported_hero_policy.lua"))
    ap.add_argument("--gen2-checkpoint-out", default=str(DEFAULT_ARTIFACTS_DIR / "horde_policy_gen2_checkpoint.pt"))
    ap.add_argument("--gen2-lua-out", default=str(DEFAULT_LUA_DIR / "exported_horde_policy_gen2.lua"))
    ap.add_argument("--report-out", default=str(DEFAULT_ARTIFACTS_DIR / "coevolution_report.json"))
    ap.add_argument("--worker-script", default=str(DEFAULT_WORKER_SCRIPT))
    ap.add_argument("--workdir", default=str(DEFAULT_WORKDIR))
    ap.add_argument("--skip-train", action="store_true")
    args = ap.parse_args()

    train_info = None if args.skip_train else train_horde_gen2(args)
    eval_info = evaluate_coevolution(args)
    report = {
        "train_gen2_horde": train_info,
        **eval_info,
    }
    out_path = Path(args.report_out).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
    print(f"[COEVO] Saved co-evolution report to {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
