#!/usr/bin/env python3
"""Zero-Shot Control-Group Benchmark of Frozen Package 8c Models on Package 9 (Track P2-D).

Runs identical paired seeds across 6 parallel persistent LuaJIT workers invoking
`simulation/lua/eval_pkg9_zeroshot.lua --worker` (zero edits to winter/*, sim_runner.lua,
or any frozen Package 8c model file).

Writes strict finite JSON to:
  simulation/artifacts/pkg9_zeroshot_benchmark.json
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import math
import subprocess
import sys
import threading
import time
from collections import defaultdict
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
SIM_DIR = SCRIPT_DIR.parent
REPO_ROOT = SIM_DIR.parent
LUA_BIN = Path(r"C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe")
EVAL_LUA = SIM_DIR / "lua" / "eval_pkg9_zeroshot.lua"
OUT_JSON = SIM_DIR / "artifacts" / "pkg9_zeroshot_benchmark.json"

# Student-t 97.5% two-sided critical values (95% CI) for df = 1..30
T_CRIT_95 = {
    1: 12.7062, 2: 4.3027, 3: 3.1824, 4: 2.7764, 5: 2.5706,
    6: 2.4469, 7: 2.3646, 8: 2.3060, 9: 2.2622, 10: 2.2281,
    11: 2.2010, 12: 2.1788, 13: 2.1604, 14: 2.1448, 15: 2.1314,
    16: 2.1199, 17: 2.1098, 18: 2.1009, 19: 2.0930, 20: 2.0860,
    21: 2.0796, 22: 2.0739, 23: 2.0687, 24: 2.0639, 25: 2.0595,
    26: 2.0555, 27: 2.0518, 28: 2.0484, 29: 2.0452, 30: 2.0423,
}

HORDE_ACTIONS = [
    "ENGAGE_PRIMARY_DIRECT",
    "FLANK_LEFT_PRIMARY",
    "FLANK_RIGHT_PRIMARY",
    "SWITCH_ALT_HERO",
    "STANDOFF_KITE_SMART",
    "ORBIT_PRESSURE",
    "SUPPORT_CLUSTER",
    "EVADE_HAZARD_SAFE",
    "COORDINATED_HOLD_STRIKE",
]

BOSS_ACTIONS = [
    "PRESSURE_NEAREST",
    "FOCUS_BACKLINE_RANGED",
    "SPLIT_TEAM_ZONE",
    "PRESSURE_LOW_HP_SAFE",
    "DEFER_BOSS_AI",
]

HORDE_POLICIES = [
    ("baseline", "baseline", None),
    ("gen1", "lua_policy", "simulation/lua/exported_horde_policy.lua"),
    ("gen2", "lua_policy", "simulation/lua/exported_horde_policy_gen2.lua"),
    ("gen3", "lua_policy", "simulation/lua/exported_horde_policy_gen3.lua"),
]

# Act stratification covering all 3 density_cfg.lua tiers (liveCap 80/100/120).
# Note: winter/progression.lua shuffles normal encounters across Acts I-III at runtime.
ALL_9_ENCOUNTERS = [
    ("wolf", 1),
    ("ghost", 1),
    ("trolls", 1),
    ("bears", 2),
    ("stone", 2),
    ("winged", 2),
    ("mechanical", 3),
    ("meepo", 3),
    ("forest", 3),
]
PAIRED_5_ENCOUNTERS = [
    ("wolf", 1),
    ("ghost", 1),
    ("trolls", 1),
    ("bears", 2),
    ("mechanical", 3),
]

HERO_POLICIES = [
    ("scripted", "scripted", None, None),
    ("gen1", "lua_policy", "simulation/lua/exported_hero_policy.lua", 44),
    ("gen2", "lua_policy", "simulation/lua/exported_hero_policy_gen2.lua", 44),
    ("gen3", "lua_policy", "simulation/lua/exported_hero_policy_gen3.lua", 55),
]
# wc_runtime.lua preset names: v4_control_burst = {chen, earth_spirit, templar_assassin, faceless_void}
HERO_PRESETS = ["v1_classic", "v2_core", "v4_control_burst"]
HERO_FIGHTS = [("wolf", 1), ("ghost", 1), ("trolls", 1), ("ogre_duo", 1)]

DIRECTOR_POLICIES = [
    ("baseline", "baseline", None),
    ("v2", "lua_policy", "simulation/lua/exported_director_policy.lua"),
]

BOSS_POLICIES = [
    ("baseline", "baseline", None),
    ("hybrid", "lua_policy", "simulation/lua/exported_boss_tactics_policy.lua"),
]
BOSS_SCENARIOS = [("ogre_duo", 1), ("enigma", 2), ("razor", 2)]
BOSS_PRESETS = ["v2_core", "v4_control_burst"]

MIRROR_POLICIES = [
    ("baseline", "baseline", None),
    ("v2", "lua_policy", "simulation/lua/exported_mirror_policy.lua"),
]
MIRROR_PRESET_CYCLE = ["v4_control_burst", "v1_classic", "v2_core"]

GREEVIL_POLICIES = [
    ("baseline", "baseline", None),
    ("v2", "lua_policy", "simulation/lua/exported_greevil_policy.lua"),
]


def t_crit(df: int) -> float:
    if df <= 0:
        return 0.0
    if df in T_CRIT_95:
        return T_CRIT_95[df]
    # Cornish-Fisher approximation for df > 30
    z = 1.959963984540054
    return z + (z**3 + z) / (4.0 * df)


def summarize(vals: List[float]) -> Dict[str, Any]:
    clean = [float(v) for v in vals if isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(float(v))]
    n = len(clean)
    if n == 0:
        return {"n": 0, "mean": 0.0, "std": 0.0, "se": 0.0, "ci95_lo": 0.0, "ci95_hi": 0.0, "min": 0.0, "max": 0.0}
    mean = sum(clean) / n
    if n == 1:
        r = round(mean, 6)
        return {"n": 1, "mean": r, "std": 0.0, "se": 0.0, "ci95_lo": r, "ci95_hi": r, "min": r, "max": r}
    var = sum((x - mean) ** 2 for x in clean) / (n - 1)
    std = math.sqrt(max(0.0, var))
    se = std / math.sqrt(n)
    half = t_crit(n - 1) * se
    return {
        "n": n,
        "mean": round(mean, 6),
        "std": round(std, 6),
        "se": round(se, 6),
        "ci95_lo": round(mean - half, 6),
        "ci95_hi": round(mean + half, 6),
        "min": round(min(clean), 6),
        "max": round(max(clean), 6),
    }


def paired_delta(pairs: List[Tuple[float, float]]) -> Dict[str, Any]:
    """Compute summary statistics of (a - b) across matched pairs."""
    diffs = [float(a) - float(b) for a, b in pairs if math.isfinite(float(a)) and math.isfinite(float(b))]
    n = len(diffs)
    if n == 0:
        return {"n": 0, "delta_mean": 0.0, "paired_std": 0.0, "paired_se": 0.0, "ci95_lo": 0.0, "ci95_hi": 0.0, "paired_t": 0.0, "a_wins": 0, "b_wins": 0, "ties": 0}
    mean = sum(diffs) / n
    a_wins = sum(1 for d in diffs if d > 1e-9)
    b_wins = sum(1 for d in diffs if d < -1e-9)
    ties = n - a_wins - b_wins
    if n == 1:
        r = round(mean, 6)
        return {"n": 1, "delta_mean": r, "paired_std": 0.0, "paired_se": 0.0, "ci95_lo": r, "ci95_hi": r, "paired_t": 0.0, "a_wins": a_wins, "b_wins": b_wins, "ties": ties}
    var = sum((d - mean) ** 2 for d in diffs) / (n - 1)
    std = math.sqrt(max(0.0, var))
    se = std / math.sqrt(n)
    half = t_crit(n - 1) * se
    t_stat = (mean / se) if se > 1e-12 else 0.0
    return {
        "n": n,
        "delta_mean": round(mean, 6),
        "paired_std": round(std, 6),
        "paired_se": round(se, 6),
        "ci95_lo": round(mean - half, 6),
        "ci95_hi": round(mean + half, 6),
        "paired_t": round(t_stat, 4),
        "a_wins": a_wins,
        "b_wins": b_wins,
        "ties": ties,
    }


def action_dist_stats(counts: List[int], names: List[str]) -> Dict[str, Any]:
    total = sum(counts)
    if total <= 0:
        return {
            "total": 0,
            "counts": {names[i]: 0 for i in range(len(names))},
            "probs": {names[i]: 0.0 for i in range(len(names))},
            "probs_vec": [0.0] * len(names),
            "shannon_entropy_bits": 0.0,
            "normalized_entropy": 0.0,
            "dominant_action": "NONE",
            "dominant_share": 0.0,
            "collapse_flag": False,
        }
    probs = [c / total for c in counts]
    h_bits = -sum(p * math.log2(p) for p in probs if p > 0.0)
    h_norm = h_bits / math.log2(len(names)) if len(names) > 1 else 0.0
    dom_i = max(range(len(probs)), key=lambda i: probs[i])
    collapse = (probs[dom_i] >= 0.70) or (h_norm < 0.35)
    return {
        "total": int(total),
        "counts": {names[i]: int(counts[i]) for i in range(len(names))},
        "probs": {names[i]: round(probs[i], 6) for i in range(len(names))},
        "probs_vec": [round(p, 6) for p in probs],
        "shannon_entropy_bits": round(h_bits, 6),
        "normalized_entropy": round(h_norm, 6),
        "dominant_action": names[dom_i],
        "dominant_share": round(probs[dom_i], 6),
        "collapse_flag": bool(collapse),
    }


def kl_bits(p: List[float], q: List[float]) -> float:
    return sum(pi * math.log2(pi / qi) for pi, qi in zip(p, q) if pi > 0.0 and qi > 0.0)


def jsd_bits(p: List[float], q: List[float]) -> float:
    sp, sq = sum(p), sum(q)
    if sp <= 0.0 or sq <= 0.0:
        return 0.0
    pn = [x / sp for x in p]
    qn = [x / sq for x in q]
    m = [0.5 * (a + b) for a, b in zip(pn, qn)]
    val = 0.5 * kl_bits(pn, m) + 0.5 * kl_bits(qn, m)
    return max(0.0, min(1.0, val))


def l1_dist(p: List[float], q: List[float]) -> float:
    sp, sq = sum(p), sum(q)
    if sp <= 0.0 or sq <= 0.0:
        return 0.0
    pn = [x / sp for x in p]
    qn = [x / sq for x in q]
    return sum(abs(a - b) for a, b in zip(pn, qn))


def assert_all_finite(obj: Any, path: str = "$") -> None:
    if isinstance(obj, float):
        if not math.isfinite(obj):
            raise ValueError(f"Non-finite float at {path}: {obj!r}")
    elif isinstance(obj, dict):
        for k, v in obj.items():
            assert_all_finite(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            assert_all_finite(v, f"{path}[{i}]")


class PersistentLuaWorker:
    def __init__(self, worker_id: int) -> None:
        self.worker_id = worker_id
        self.proc = subprocess.Popen(
            [str(LUA_BIN), str(EVAL_LUA), "--worker"],
            cwd=str(REPO_ROOT),
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )
        assert self.proc.stdout is not None and self.proc.stdin is not None
        ready_line = self.proc.stdout.readline()
        if not ready_line:
            err = self.proc.stderr.read() if self.proc.stderr else ""
            raise RuntimeError(f"Worker {worker_id} failed to start: {err}")
        ready = json.loads(ready_line)
        if not ready.get("ok"):
            raise RuntimeError(f"Worker {worker_id} ready error: {ready}")

    def run_task(self, task: Dict[str, Any]) -> Dict[str, Any]:
        payload = dict(task)
        payload["cmd"] = "run"
        assert self.proc.stdin is not None and self.proc.stdout is not None
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            err = self.proc.stderr.read() if self.proc.stderr else ""
            raise RuntimeError(f"Worker {self.worker_id} EOF on task {task}: {err}")
        resp = json.loads(line)
        if not resp.get("ok"):
            raise RuntimeError(f"Worker {self.worker_id} error on {task}: {resp.get('error')}")
        return resp["result"]

    def close(self) -> None:
        try:
            if self.proc.poll() is None and self.proc.stdin is not None:
                self.proc.stdin.write(json.dumps({"cmd": "quit"}) + "\n")
                self.proc.stdin.flush()
                self.proc.wait(timeout=3.0)
        except Exception:
            self.proc.kill()


def execute_tasks(tasks: List[Dict[str, Any]], max_workers: int, label: str) -> List[Dict[str, Any]]:
    if not tasks:
        return []
    n_workers = max(1, min(max_workers, len(tasks)))
    buckets: List[List[Dict[str, Any]]] = [[] for _ in range(n_workers)]
    for idx, t in enumerate(tasks):
        buckets[idx % n_workers].append(t)

    done_count = 0
    lock = threading.Lock()
    t0 = time.perf_counter()

    def run_bucket(wid: int, bucket: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
        nonlocal done_count
        worker = PersistentLuaWorker(wid)
        out: List[Dict[str, Any]] = []
        try:
            for task in bucket:
                res = worker.run_task(task)
                out.append(res)
                with lock:
                    done_count += 1
                    if done_count % 25 == 0 or done_count == len(tasks):
                        dt = time.perf_counter() - t0
                        print(f"[{label}] {done_count}/{len(tasks)} episodes done ({dt:.1f}s)", flush=True)
        finally:
            worker.close()
        return out

    results: List[Dict[str, Any]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=n_workers) as pool:
        futs = [pool.submit(run_bucket, wid, b) for wid, b in enumerate(buckets) if b]
        for fut in concurrent.futures.as_completed(futs):
            results.extend(fut.result())
    return results


def build_tasks(args: argparse.Namespace) -> Tuple[List[Dict[str, Any]], List[Dict[str, Any]]]:
    horde_seeds = [9001 + i for i in range(args.horde_seeds)]
    hero_seeds = [9101 + i for i in range(args.hero_seeds)]
    dir_seeds = [9201 + i for i in range(args.director_seeds)]
    boss_seeds = [9301 + i for i in range(args.boss_seeds)]
    mirror_seeds = [9401 + i for i in range(args.mirror_seeds)]
    greevil_seeds = [9501 + i for i in range(args.greevil_seeds)]

    shared_tasks: List[Dict[str, Any]] = []
    mirror_tasks: List[Dict[str, Any]] = []

    # 1. HordeAI: all 9 encounters in pkg9 + 5 encounters in legacy
    for label, mode, pol_path in HORDE_POLICIES:
        for enc, act in ALL_9_ENCOUNTERS:
            for seed in horde_seeds:
                shared_tasks.append({
                    "suite": "horde", "seed": seed, "scenario": enc, "act": act,
                    "density_mode": "pkg9", "policy_label": label, "policy_mode": mode,
                    "policy_path": pol_path, "team_preset": "v1_classic",
                    "max_time": args.horde_time, "decision_dt": 0.5,
                })
        for enc, act in PAIRED_5_ENCOUNTERS:
            for seed in horde_seeds:
                shared_tasks.append({
                    "suite": "horde", "seed": seed, "scenario": enc, "act": act,
                    "density_mode": "legacy", "policy_label": label, "policy_mode": mode,
                    "policy_path": pol_path, "team_preset": "v1_classic",
                    "max_time": args.horde_time, "decision_dt": 0.5,
                })

    # 2. Allied Heroes: 4 policies x 3 presets x 4 Act I fights x legacy/pkg9
    for label, mode, pol_path, obs_dim in HERO_POLICIES:
        for preset in HERO_PRESETS:
            for enc, act in HERO_FIGHTS:
                for density in ("legacy", "pkg9"):
                    for seed in hero_seeds:
                        shared_tasks.append({
                            "suite": "hero", "seed": seed, "scenario": enc, "act": act,
                            "density_mode": density, "policy_label": label, "policy_mode": mode,
                            "policy_path": pol_path, "expected_obs_dim": obs_dim,
                            "team_preset": preset, "max_time": args.hero_time, "decision_dt": 0.5,
                        })

    # 3. AI Director: 2 policies x 5 encounters x legacy/pkg9
    for label, mode, pol_path in DIRECTOR_POLICIES:
        for enc, act in PAIRED_5_ENCOUNTERS:
            for density in ("legacy", "pkg9"):
                for seed in dir_seeds:
                    shared_tasks.append({
                        "suite": "director", "seed": seed, "scenario": enc, "act": act,
                        "density_mode": density, "policy_label": label, "policy_mode": mode,
                        "policy_path": pol_path, "team_preset": "v1_classic",
                        "decision_dt": 2.0, "max_steps": 22,
                    })

    # 4. Per-Boss BossAI: 2 policies x 3 bosses x 2 presets (v2_core primary + v4_control_burst CC stress)
    for label, mode, pol_path in BOSS_POLICIES:
        for preset in BOSS_PRESETS:
            for boss_id, act in BOSS_SCENARIOS:
                for seed in boss_seeds:
                    shared_tasks.append({
                        "suite": "boss", "seed": seed, "scenario": boss_id, "act": act,
                        "density_mode": "pkg9", "policy_label": label, "policy_mode": mode,
                        "policy_path": pol_path, "team_preset": preset,
                        "decision_dt": 1.0, "max_steps": 45,
                    })

    # 5a. MirrorCopies (isolated runtime per episode)
    for label, mode, pol_path in MIRROR_POLICIES:
        for idx, seed in enumerate(mirror_seeds):
            preset = MIRROR_PRESET_CYCLE[idx % len(MIRROR_PRESET_CYCLE)]
            mirror_tasks.append({
                "suite": "mirror", "seed": seed, "team_preset": preset,
                "policy_label": label, "policy_mode": mode, "policy_path": pol_path,
                "warmup_dur": 14.0, "eval_dur": 22.0,
            })

    # 5b. GreevilAI evacuation
    for label, mode, pol_path in GREEVIL_POLICIES:
        for seed in greevil_seeds:
            shared_tasks.append({
                "suite": "greevil", "seed": seed, "policy_label": label,
                "policy_mode": mode, "policy_path": pol_path,
                "decision_dt": 0.2, "max_time": 35.0,
            })

    return shared_tasks, mirror_tasks


def analyze_horde(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = [
        "peak_live_enemies", "mean_reward", "mean_angular_spread", "clumping_rate",
        "role_fidelity", "pressure_balance", "hazard_exposure_rate", "stall_rate",
        "hero_deaths", "enemy_kills", "r_encircle_mean", "r_role_mean",
        "r_pressure_balance_mean", "r_survival_flow_mean", "r_engagement_cap_mean",
        "total_hero_dmg",
    ]
    by_pol_dens: Dict[Tuple[str, str], List[Dict[str, Any]]] = defaultdict(list)
    by_pol_dens_enc: Dict[Tuple[str, str, str], List[Dict[str, Any]]] = defaultdict(list)
    idx_map: Dict[Tuple[str, str, str, int], Dict[str, Any]] = {}

    for r in rows:
        p, d, e, s = r["policy_label"], r["density_mode"], r["scenario"], r["seed"]
        by_pol_dens[(p, d)].append(r)
        by_pol_dens_enc[(p, d, e)].append(r)
        idx_map[(p, d, e, s)] = r

    overall_pkg9_9enc: Dict[str, Any] = {}
    overall_5enc_by_density: Dict[str, Any] = {}
    per_encounter: Dict[str, Any] = {}
    action_audit_pkg9: Dict[str, Any] = {}
    density_action_shift: Dict[str, Any] = {}

    def sum_actions(rs: List[Dict[str, Any]]) -> List[int]:
        acc = [0] * 9
        for r in rs:
            ac = r.get("action_counts") or {}
            for a in range(9):
                acc[a] += int(ac.get(str(a), 0))
        return acc

    for label, _, _ in HORDE_POLICIES:
        rs9 = by_pol_dens[(label, "pkg9")]
        overall_pkg9_9enc[label] = {
            "episodes": len(rs9),
            "runtime_errors": sum(r["runtime_errors"] for r in rs9),
            "metrics": {m: summarize([r[m] for r in rs9]) for m in metrics},
            "actions": action_dist_stats(sum_actions(rs9), HORDE_ACTIONS),
        }

        overall_5enc_by_density[label] = {}
        for dens in ("legacy", "pkg9"):
            rs5 = [r for enc, _ in PAIRED_5_ENCOUNTERS for r in by_pol_dens_enc[(label, dens, enc)]]
            overall_5enc_by_density[label][dens] = {
                "episodes": len(rs5),
                "runtime_errors": sum(r["runtime_errors"] for r in rs5),
                "metrics": {m: summarize([r[m] for r in rs5]) for m in metrics},
                "actions": action_dist_stats(sum_actions(rs5), HORDE_ACTIONS),
            }

        per_encounter[label] = {}
        enc_probs: Dict[str, List[float]] = {}
        for enc, act in ALL_9_ENCOUNTERS:
            rs_pkg9 = by_pol_dens_enc[(label, "pkg9", enc)]
            act_pkg9 = action_dist_stats(sum_actions(rs_pkg9), HORDE_ACTIONS)
            enc_probs[enc] = act_pkg9["probs_vec"]
            entry: Dict[str, Any] = {
                "act": act,
                "pkg9": {
                    "episodes": len(rs_pkg9),
                    "runtime_errors": sum(r["runtime_errors"] for r in rs_pkg9),
                    "metrics": {m: summarize([r[m] for r in rs_pkg9]) for m in metrics},
                    "actions": act_pkg9,
                },
            }
            rs_leg = by_pol_dens_enc[(label, "legacy", enc)]
            if rs_leg:
                act_leg = action_dist_stats(sum_actions(rs_leg), HORDE_ACTIONS)
                entry["legacy"] = {
                    "episodes": len(rs_leg),
                    "runtime_errors": sum(r["runtime_errors"] for r in rs_leg),
                    "metrics": {m: summarize([r[m] for r in rs_leg]) for m in metrics},
                    "actions": act_leg,
                }
                if label != "baseline":
                    density_action_shift.setdefault(label, {})[enc] = {
                        "jsd_bits": round(jsd_bits(act_pkg9["probs_vec"], act_leg["probs_vec"]), 6),
                        "l1": round(l1_dist(act_pkg9["probs_vec"], act_leg["probs_vec"]), 6),
                        "dom_pkg9": act_pkg9["dominant_action"],
                        "dom_share_pkg9": act_pkg9["dominant_share"],
                        "dom_legacy": act_leg["dominant_action"],
                        "dom_share_legacy": act_leg["dominant_share"],
                    }
            per_encounter[label][enc] = entry

        if label != "baseline":
            enc_names = [e for e, _ in ALL_9_ENCOUNTERS]
            pairwise_jsd: List[Tuple[str, str, float]] = []
            pairwise_l1: List[Tuple[str, str, float]] = []
            for i in range(len(enc_names)):
                for j in range(i + 1, len(enc_names)):
                    a, b = enc_names[i], enc_names[j]
                    pairwise_jsd.append((a, b, jsd_bits(enc_probs[a], enc_probs[b])))
                    pairwise_l1.append((a, b, l1_dist(enc_probs[a], enc_probs[b])))
            jsd_vals = [x[2] for x in pairwise_jsd]
            l1_vals = [x[2] for x in pairwise_l1]
            most_sim = min(pairwise_jsd, key=lambda x: x[2])
            most_div = max(pairwise_jsd, key=lambda x: x[2])
            action_audit_pkg9[label] = {
                "overall": overall_pkg9_9enc[label]["actions"],
                "pairwise_jsd_bits": summarize(jsd_vals),
                "pairwise_l1": summarize(l1_vals),
                "most_similar_pair": {"a": most_sim[0], "b": most_sim[1], "jsd_bits": round(most_sim[2], 6)},
                "most_distinct_pair": {"a": most_div[0], "b": most_div[1], "jsd_bits": round(most_div[2], 6)},
                "per_encounter_summary": {
                    e: {
                        "dominant_action": per_encounter[label][e]["pkg9"]["actions"]["dominant_action"],
                        "dominant_share": per_encounter[label][e]["pkg9"]["actions"]["dominant_share"],
                        "normalized_entropy": per_encounter[label][e]["pkg9"]["actions"]["normalized_entropy"],
                        "collapse_flag": per_encounter[label][e]["pkg9"]["actions"]["collapse_flag"],
                    }
                    for e in enc_names
                },
            }

    # Paired deltas: pkg9 - legacy (5 enc) and policy - baseline (9 enc pkg9, 5 enc legacy/pkg9)
    deltas_pkg9_minus_legacy: Dict[str, Any] = {}
    for label, _, _ in HORDE_POLICIES:
        deltas_pkg9_minus_legacy[label] = {}
        for m in metrics:
            pairs = []
            for enc, _ in PAIRED_5_ENCOUNTERS:
                for seed in sorted({r["seed"] for r in by_pol_dens_enc[(label, "pkg9", enc)]}):
                    rp = idx_map.get((label, "pkg9", enc, seed))
                    rl = idx_map.get((label, "legacy", enc, seed))
                    if rp and rl:
                        pairs.append((rp[m], rl[m]))
            deltas_pkg9_minus_legacy[label][m] = paired_delta(pairs)

    deltas_vs_baseline_pkg9_9enc: Dict[str, Any] = {}
    deltas_vs_baseline_5enc: Dict[str, Any] = {}
    for label, _, _ in HORDE_POLICIES:
        if label == "baseline":
            continue
        deltas_vs_baseline_pkg9_9enc[label] = {}
        for m in metrics:
            pairs = []
            for enc, _ in ALL_9_ENCOUNTERS:
                for seed in sorted({r["seed"] for r in by_pol_dens_enc[(label, "pkg9", enc)]}):
                    ra = idx_map.get((label, "pkg9", enc, seed))
                    rb = idx_map.get(("baseline", "pkg9", enc, seed))
                    if ra and rb:
                        pairs.append((ra[m], rb[m]))
            deltas_vs_baseline_pkg9_9enc[label][m] = paired_delta(pairs)

        deltas_vs_baseline_5enc[label] = {}
        for dens in ("legacy", "pkg9"):
            deltas_vs_baseline_5enc[label][dens] = {}
            for m in metrics:
                pairs = []
                for enc, _ in PAIRED_5_ENCOUNTERS:
                    for seed in sorted({r["seed"] for r in by_pol_dens_enc[(label, dens, enc)]}):
                        ra = idx_map.get((label, dens, enc, seed))
                        rb = idx_map.get(("baseline", dens, enc, seed))
                        if ra and rb:
                            pairs.append((ra[m], rb[m]))
                deltas_vs_baseline_5enc[label][dens][m] = paired_delta(pairs)

    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "overall_pkg9_9enc": overall_pkg9_9enc,
        "overall_5enc_by_density": overall_5enc_by_density,
        "per_encounter": per_encounter,
        "cross_encounter_divergence_pkg9": action_audit_pkg9,
        "density_action_shift_5enc": density_action_shift,
        "paired_delta_pkg9_minus_legacy_5enc": deltas_pkg9_minus_legacy,
        "paired_delta_vs_baseline_pkg9_9enc": deltas_vs_baseline_pkg9_9enc,
        "paired_delta_vs_baseline_5enc": deltas_vs_baseline_5enc,
    }


def analyze_heroes(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = [
        "hero_deaths", "enemy_kills", "boss_kills", "damage_dealt", "hero_damage_taken",
        "ability_casts", "hazard_dodge_rate", "hazard_exposure_rate", "peak_live_enemies",
        "puck_orb_casts", "puck_jaunt_casts", "puck_jaunt_total_disp", "puck_jaunt_max_disp",
        "active_item_casts", "chen_tame_attempts", "chen_tame_legal",
        "chen_tame_illegal_attempts", "chen_tame_legal_succeeded", "chen_tame_illegal_succeeded",
        "boss_cc_blocked", "boss_cc_leaked",
    ]
    idx_map: Dict[Tuple[str, str, str, str, int], Dict[str, Any]] = {}
    by_pd: Dict[Tuple[str, str], List[Dict[str, Any]]] = defaultdict(list)
    by_pdp: Dict[Tuple[str, str, str], List[Dict[str, Any]]] = defaultdict(list)

    for r in rows:
        key = (r["policy_label"], r["density_mode"], r["team_preset"], r["scenario"], r["seed"])
        idx_map[key] = r
        by_pd[(r["policy_label"], r["density_mode"])].append(r)
        by_pdp[(r["policy_label"], r["density_mode"], r["team_preset"])].append(r)

    def agg(rs: List[Dict[str, Any]]) -> Dict[str, Any]:
        wins = sum(1 for r in rs if r.get("victory"))
        wipes = sum(1 for r in rs if r.get("outcome") == "wipe")
        horizons = sum(1 for r in rs if r.get("outcome") == "horizon")
        n = max(1, len(rs))
        return {
            "episodes": len(rs),
            "clear_rate": round(wins / n, 6),
            "wipe_rate": round(wipes / n, 6),
            "horizon_rate": round(horizons / n, 6),
            "runtime_errors": sum(r["runtime_errors"] for r in rs),
            "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in rs),
            "chen_tame_illegal_attempts_total": sum(r["chen_tame_illegal_attempts"] for r in rs),
            "boss_cc_leaked_total": sum(r["boss_cc_leaked"] for r in rs),
            "boss_cc_blocked_total": sum(r["boss_cc_blocked"] for r in rs),
            "metrics": {m: summarize([r[m] for r in rs]) for m in metrics},
        }

    overall: Dict[str, Any] = {}
    by_preset: Dict[str, Any] = {}
    puck_summary: Dict[str, Any] = {}
    for label, _, _, _ in HERO_POLICIES:
        overall[label] = {dens: agg(by_pd[(label, dens)]) for dens in ("legacy", "pkg9")}
        by_preset[label] = {
            preset: {dens: agg(by_pdp[(label, dens, preset)]) for dens in ("legacy", "pkg9")}
            for preset in HERO_PRESETS
        }
        puck_summary[label] = {dens: agg(by_pdp[(label, dens, "v1_classic")]) for dens in ("legacy", "pkg9")}

    deltas_pkg9_minus_legacy: Dict[str, Any] = {}
    for label, _, _, _ in HERO_POLICIES:
        deltas_pkg9_minus_legacy[label] = {}
        for m in ("damage_dealt", "hero_deaths", "enemy_kills", "ability_casts", "peak_live_enemies", "puck_jaunt_casts"):
            pairs = []
            for preset in HERO_PRESETS:
                for enc, _ in HERO_FIGHTS:
                    for seed in sorted({r["seed"] for r in by_pdp[(label, "pkg9", preset)] if r["scenario"] == enc}):
                        rp = idx_map.get((label, "pkg9", preset, enc, seed))
                        rl = idx_map.get((label, "legacy", preset, enc, seed))
                        if rp and rl:
                            pairs.append((rp[m], rl[m]))
            deltas_pkg9_minus_legacy[label][m] = paired_delta(pairs)
        win_pairs = []
        for preset in HERO_PRESETS:
            for enc, _ in HERO_FIGHTS:
                for seed in sorted({r["seed"] for r in by_pdp[(label, "pkg9", preset)] if r["scenario"] == enc}):
                    rp = idx_map.get((label, "pkg9", preset, enc, seed))
                    rl = idx_map.get((label, "legacy", preset, enc, seed))
                    if rp and rl:
                        win_pairs.append((1.0 if rp["victory"] else 0.0, 1.0 if rl["victory"] else 0.0))
        deltas_pkg9_minus_legacy[label]["clear_rate"] = paired_delta(win_pairs)

    deltas_vs_scripted: Dict[str, Any] = {}
    for label, _, _, _ in HERO_POLICIES:
        if label == "scripted":
            continue
        deltas_vs_scripted[label] = {}
        for dens in ("legacy", "pkg9"):
            deltas_vs_scripted[label][dens] = {}
            for m in ("damage_dealt", "hero_deaths", "enemy_kills", "ability_casts", "puck_jaunt_casts"):
                pairs = []
                for preset in HERO_PRESETS:
                    for enc, _ in HERO_FIGHTS:
                        for seed in sorted({r["seed"] for r in by_pdp[(label, dens, preset)] if r["scenario"] == enc}):
                            ra = idx_map.get((label, dens, preset, enc, seed))
                            rb = idx_map.get(("scripted", dens, preset, enc, seed))
                            if ra and rb:
                                pairs.append((ra[m], rb[m]))
                deltas_vs_scripted[label][dens][m] = paired_delta(pairs)
            win_pairs = []
            for preset in HERO_PRESETS:
                for enc, _ in HERO_FIGHTS:
                    for seed in sorted({r["seed"] for r in by_pdp[(label, dens, preset)] if r["scenario"] == enc}):
                        ra = idx_map.get((label, dens, preset, enc, seed))
                        rb = idx_map.get(("scripted", dens, preset, enc, seed))
                        if ra and rb:
                            win_pairs.append((1.0 if ra["victory"] else 0.0, 1.0 if rb["victory"] else 0.0))
            deltas_vs_scripted[label][dens]["clear_rate"] = paired_delta(win_pairs)

    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in rows),
        "boss_cc_leaked_total": sum(r["boss_cc_leaked"] for r in rows),
        "overall": overall,
        "by_preset": by_preset,
        "puck_v1_classic_focus": puck_summary,
        "paired_delta_pkg9_minus_legacy": deltas_pkg9_minus_legacy,
        "paired_delta_vs_scripted": deltas_vs_scripted,
    }


def analyze_director(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = [
        "drama_score", "episode_return", "r_tension_arc", "r_respite_fairness",
        "r_motif_variety", "r_unfair_wipe", "r_close_call", "motif_switches",
        "state_transitions", "avg_dwell_s", "avg_motif_dwell_s", "respite_share",
        "respite_motif_share", "peak_live_enemies", "intensity_mean",
        "cap_violations", "illegal_action_fallbacks", "space_blocked_waves",
        "hero_deaths", "enemy_kills",
    ]
    by_pd: Dict[Tuple[str, str], List[Dict[str, Any]]] = defaultdict(list)
    by_pde: Dict[Tuple[str, str, str], List[Dict[str, Any]]] = defaultdict(list)
    idx_map: Dict[Tuple[str, str, str, int], Dict[str, Any]] = {}
    for r in rows:
        by_pd[(r["policy_label"], r["density_mode"])].append(r)
        by_pde[(r["policy_label"], r["density_mode"], r["scenario"])].append(r)
        idx_map[(r["policy_label"], r["density_mode"], r["scenario"], r["seed"])] = r

    def agg(rs: List[Dict[str, Any]]) -> Dict[str, Any]:
        return {
            "episodes": len(rs),
            "runtime_errors": sum(r["runtime_errors"] for r in rs),
            "cap_violations_total": sum(r["cap_violations"] for r in rs),
            "illegal_fallbacks_total": sum(r["illegal_action_fallbacks"] for r in rs),
            "max_motif_switches": max((r["motif_switches"] for r in rs), default=0),
            "min_avg_dwell_s": round(min((r["avg_dwell_s"] for r in rs), default=0.0), 6),
            "metrics": {m: summarize([r[m] for r in rs]) for m in metrics},
        }

    overall = {label: {dens: agg(by_pd[(label, dens)]) for dens in ("legacy", "pkg9")} for label, _, _ in DIRECTOR_POLICIES}
    per_enc = {
        label: {
            enc: {dens: agg(by_pde[(label, dens, enc)]) for dens in ("legacy", "pkg9")}
            for enc, _ in PAIRED_5_ENCOUNTERS
        }
        for label, _, _ in DIRECTOR_POLICIES
    }

    delta_v2_minus_base: Dict[str, Any] = {}
    for dens in ("legacy", "pkg9"):
        delta_v2_minus_base[dens] = {}
        for m in metrics:
            pairs = []
            for enc, _ in PAIRED_5_ENCOUNTERS:
                for seed in sorted({r["seed"] for r in by_pde[("v2", dens, enc)]}):
                    ra = idx_map.get(("v2", dens, enc, seed))
                    rb = idx_map.get(("baseline", dens, enc, seed))
                    if ra and rb:
                        pairs.append((ra[m], rb[m]))
            delta_v2_minus_base[dens][m] = paired_delta(pairs)

    delta_pkg9_minus_legacy: Dict[str, Any] = {}
    for label, _, _ in DIRECTOR_POLICIES:
        delta_pkg9_minus_legacy[label] = {}
        for m in metrics:
            pairs = []
            for enc, _ in PAIRED_5_ENCOUNTERS:
                for seed in sorted({r["seed"] for r in by_pde[(label, "pkg9", enc)]}):
                    rp = idx_map.get((label, "pkg9", enc, seed))
                    rl = idx_map.get((label, "legacy", enc, seed))
                    if rp and rl:
                        pairs.append((rp[m], rl[m]))
            delta_pkg9_minus_legacy[label][m] = paired_delta(pairs)

    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "overall": overall,
        "per_encounter": per_enc,
        "paired_delta_v2_minus_baseline": delta_v2_minus_base,
        "paired_delta_pkg9_minus_legacy": delta_pkg9_minus_legacy,
    }


def analyze_boss(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = [
        "dramatic_score", "reward_sum", "target_pressure_spread",
        "telegraph_engagement_quality", "sustained_combat_tempo",
        "fair_danger_close_call", "unfair_penalty", "episode_hit_entropy",
        "episode_target_entropy", "mean_forced_move", "hero_deaths",
        "boss_avg_hp_remaining", "boss_attack_hints", "non_cast_orders_issued",
        "boss_cc_blocked", "boss_cc_leaked",
    ]
    by_pp: Dict[Tuple[str, str], List[Dict[str, Any]]] = defaultdict(list)
    by_ppb: Dict[Tuple[str, str, str], List[Dict[str, Any]]] = defaultdict(list)
    idx_map: Dict[Tuple[str, str, str, int], Dict[str, Any]] = {}
    for r in rows:
        by_pp[(r["team_preset"], r["policy_label"])].append(r)
        by_ppb[(r["team_preset"], r["policy_label"], r["scenario"])].append(r)
        idx_map[(r["team_preset"], r["policy_label"], r["scenario"], r["seed"])] = r

    def sum_boss_actions(rs: List[Dict[str, Any]]) -> List[int]:
        return [sum(int((r.get("action_counts") or {}).get(name, 0)) for r in rs) for name in BOSS_ACTIONS]

    by_preset: Dict[str, Any] = {}
    for preset in BOSS_PRESETS:
        overall = {}
        for label, _, _ in BOSS_POLICIES:
            rs = by_pp[(preset, label)]
            overall[label] = {
                "episodes": len(rs),
                "runtime_errors": sum(r["runtime_errors"] for r in rs),
                "telegraph_violations_total": sum(r["telegraph_violations"] for r in rs),
                "mutated_boss_stats_total": sum(r["mutated_boss_stats"] for r in rs),
                "boss_cc_blocked_total": sum(r["boss_cc_blocked"] for r in rs),
                "boss_cc_leaked_total": sum(r["boss_cc_leaked"] for r in rs),
                "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in rs),
                "outcomes": {
                    o: sum(1 for r in rs if r["outcome"] == o)
                    for o in sorted({r["outcome"] for r in rs})
                },
                "metrics": {m: summarize([r[m] for r in rs]) for m in metrics},
                "actions": action_dist_stats(sum_boss_actions(rs), BOSS_ACTIONS),
            }
        per_boss = {}
        for boss_id, act in BOSS_SCENARIOS:
            entry: Dict[str, Any] = {"act": act}
            for label, _, _ in BOSS_POLICIES:
                rs = by_ppb[(preset, label, boss_id)]
                entry[label] = {
                    "episodes": len(rs),
                    "runtime_errors": sum(r["runtime_errors"] for r in rs),
                    "telegraph_violations_total": sum(r["telegraph_violations"] for r in rs),
                    "mutated_boss_stats_total": sum(r["mutated_boss_stats"] for r in rs),
                    "boss_cc_blocked_total": sum(r["boss_cc_blocked"] for r in rs),
                    "boss_cc_leaked_total": sum(r["boss_cc_leaked"] for r in rs),
                    "outcomes": {
                        o: sum(1 for r in rs if r["outcome"] == o)
                        for o in sorted({r["outcome"] for r in rs})
                    },
                    "metrics": {m: summarize([r[m] for r in rs]) for m in metrics},
                    "actions": action_dist_stats(sum_boss_actions(rs), BOSS_ACTIONS),
                }
            deltas = {}
            for m in metrics:
                pairs = []
                for seed in sorted({r["seed"] for r in by_ppb[(preset, "hybrid", boss_id)]}):
                    ra = idx_map.get((preset, "hybrid", boss_id, seed))
                    rb = idx_map.get((preset, "baseline", boss_id, seed))
                    if ra and rb:
                        pairs.append((ra[m], rb[m]))
                deltas[m] = paired_delta(pairs)
            entry["paired_delta_hybrid_minus_baseline"] = deltas
            per_boss[boss_id] = entry

        overall_delta = {}
        for m in metrics:
            pairs = []
            for boss_id, _ in BOSS_SCENARIOS:
                for seed in sorted({r["seed"] for r in by_ppb[(preset, "hybrid", boss_id)]}):
                    ra = idx_map.get((preset, "hybrid", boss_id, seed))
                    rb = idx_map.get((preset, "baseline", boss_id, seed))
                    if ra and rb:
                        pairs.append((ra[m], rb[m]))
            overall_delta[m] = paired_delta(pairs)

        by_preset[preset] = {
            "overall": overall,
            "paired_delta_hybrid_minus_baseline": overall_delta,
            "per_boss": per_boss,
        }

    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "telegraph_violations_total": sum(r["telegraph_violations"] for r in rows),
        "mutated_boss_stats_total": sum(r["mutated_boss_stats"] for r in rows),
        "boss_cc_leaked_total": sum(r["boss_cc_leaked"] for r in rows),
        "boss_cc_blocked_total": sum(r["boss_cc_blocked"] for r in rows),
        "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in rows),
        "by_preset": by_preset,
    }


def analyze_mirror(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = ["action_tvd", "action_cosine_sim", "range_mae", "total_decisions", "mirror_cc_received", "mirror_cc_blocked"]
    by_p: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    idx_map: Dict[Tuple[str, int], Dict[str, Any]] = {}
    for r in rows:
        by_p[r["policy_label"]].append(r)
        idx_map[(r["policy_label"], r["seed"])] = r
    summary = {
        label: {
            "episodes": len(by_p[label]),
            "runtime_errors": sum(r["runtime_errors"] for r in by_p[label]),
            "chen_tame_illegal_attempts_total": sum(r["chen_tame_illegal_attempts"] for r in by_p[label]),
            "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in by_p[label]),
            "mirror_cc_received_total": sum(r["mirror_cc_received"] for r in by_p[label]),
            "mirror_cc_blocked_total": sum(r["mirror_cc_blocked"] for r in by_p[label]),
            "metrics": {m: summarize([r[m] for r in by_p[label]]) for m in metrics},
        }
        for label, _, _ in MIRROR_POLICIES
    }
    deltas = {}
    for m in ("action_tvd", "action_cosine_sim", "range_mae"):
        pairs = []
        for seed in sorted({r["seed"] for r in by_p["v2"]}):
            ra = idx_map.get(("v2", seed))
            rb = idx_map.get(("baseline", seed))
            if ra and rb:
                pairs.append((ra[m], rb[m]))
        deltas[m] = paired_delta(pairs)
    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "chen_tame_illegal_succeeded_total": sum(r["chen_tame_illegal_succeeded"] for r in rows),
        "mirror_cc_received_total": sum(r["mirror_cc_received"] for r in rows),
        "mirror_cc_blocked_total": sum(r["mirror_cc_blocked"] for r in rows),
        "policies": summary,
        "paired_delta_v2_minus_baseline": deltas,
    }


def analyze_greevil(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    metrics = [
        "mean_step_reward", "latches_per_ep", "rescues", "old_year_deliveries",
        "heroes_delivered_unique", "avg_escape_delay_s", "intercept_alignment",
        "pack_angular_spread", "angular_crowding", "r_latch_success",
        "r_intercept_cutoff", "r_pack_spread", "r_rescuer_disrupt",
    ]
    by_p: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    idx_map: Dict[Tuple[str, int], Dict[str, Any]] = {}
    for r in rows:
        by_p[r["policy_label"]].append(r)
        idx_map[(r["policy_label"], r["seed"])] = r
    summary = {
        label: {
            "episodes": len(by_p[label]),
            "runtime_errors": sum(r["runtime_errors"] for r in by_p[label]),
            "invariant_violations_total": sum(r["invariant_violations"] for r in by_p[label]),
            "unassigned_fallbacks_total": sum(r["unassigned_fallbacks"] for r in by_p[label]),
            "metrics": {m: summarize([r[m] for r in by_p[label]]) for m in metrics},
        }
        for label, _, _ in GREEVIL_POLICIES
    }
    deltas = {}
    for m in metrics:
        pairs = []
        for seed in sorted({r["seed"] for r in by_p["v2"]}):
            ra = idx_map.get(("v2", seed))
            rb = idx_map.get(("baseline", seed))
            if ra and rb:
                pairs.append((ra[m], rb[m]))
        deltas[m] = paired_delta(pairs)
    return {
        "episodes_total": len(rows),
        "runtime_errors_total": sum(r["runtime_errors"] for r in rows),
        "invariant_violations_total": sum(r["invariant_violations"] for r in rows),
        "policies": summary,
        "paired_delta_v2_minus_baseline": deltas,
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--workers", type=int, default=6)
    parser.add_argument("--horde-seeds", type=int, default=3)
    parser.add_argument("--horde-time", type=float, default=45.0)
    parser.add_argument("--hero-seeds", type=int, default=4)
    parser.add_argument("--hero-time", type=float, default=45.0)
    parser.add_argument("--director-seeds", type=int, default=4)
    parser.add_argument("--boss-seeds", type=int, default=6)
    parser.add_argument("--mirror-seeds", type=int, default=6)
    parser.add_argument("--greevil-seeds", type=int, default=6)
    args = parser.parse_args()

    t_start = time.perf_counter()
    shared_tasks, mirror_tasks = build_tasks(args)
    print(f"Total episodes planned: {len(shared_tasks) + len(mirror_tasks)} (shared={len(shared_tasks)}, mirror={len(mirror_tasks)})", flush=True)

    shared_results = execute_tasks(shared_tasks, max_workers=args.workers, label="SHARED")
    mirror_results = execute_tasks(mirror_tasks, max_workers=min(args.workers, len(mirror_tasks) or 1), label="MIRROR")
    all_results = shared_results + mirror_results

    by_suite: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    for r in all_results:
        by_suite[r["suite"]].append(r)

    git_head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=str(REPO_ROOT), text=True).strip()
    git_branch = subprocess.check_output(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd=str(REPO_ROOT), text=True).strip()

    report: Dict[str, Any] = {
        "metadata": {
            "track": "P2-D",
            "title": "Zero-Shot Control-Group Benchmark: Frozen Package 8c Models on Package 9",
            "git_branch": git_branch,
            "git_head": git_head,
            "frozen_control_group_tag": "sim-lab/pkg8c-baseline-stage9",
            "wall_time_s": round(time.perf_counter() - t_start, 2),
            "workers": args.workers,
            "total_episodes": len(all_results),
            "total_runtime_errors": sum(r["runtime_errors"] for r in all_results),
            "seeds": {
                "horde": [9001 + i for i in range(args.horde_seeds)],
                "hero": [9101 + i for i in range(args.hero_seeds)],
                "director": [9201 + i for i in range(args.director_seeds)],
                "boss": [9301 + i for i in range(args.boss_seeds)],
                "mirror": [9401 + i for i in range(args.mirror_seeds)],
                "greevil": [9501 + i for i in range(args.greevil_seeds)],
            },
            "config_notes": {
                "horde_team": "v1_classic (scripted HeroPolicyBridge useBridgeScripted=true, giftMode=all4, max_time=%.1fs)" % args.horde_time,
                "hero_presets": HERO_PRESETS,
                "hero_preset_note": "wc_runtime.lua defines v4_control_burst={chen, earth_spirit, templar_assassin, faceless_void} (no v4_control preset with batrider/lich).",
                "act_stratification": "Act 1: wolf/ghost/trolls/ogre_duo; Act 2: bears/stone/winged/enigma/razor; Act 3: mechanical/meepo/forest/mirror_copies. Note: winter/progression.lua shuffles normal/regular bosses across acts.",
                "active_items_note": "Default wc_runtime.lua heroes spawn with 600g and 0 active items; active_item_casts reflects default match spawns.",
                "boss_presets": BOSS_PRESETS,
                "mirror_preset_cycle": MIRROR_PRESET_CYCLE,
            },
        },
        "horde": analyze_horde(by_suite["horde"]),
        "hero": analyze_heroes(by_suite["hero"]),
        "director": analyze_director(by_suite["director"]),
        "boss": analyze_boss(by_suite["boss"]),
        "mirror": analyze_mirror(by_suite["mirror"]),
        "greevil": analyze_greevil(by_suite["greevil"]),
        "raw_episodes": all_results,
    }

    assert_all_finite(report)
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    OUT_JSON.write_text(json.dumps(report, indent=2, allow_nan=False) + "\n", encoding="utf-8")

    print("\n=== BENCHMARK COMPLETE ===", flush=True)
    print(f"Wall time: {report['metadata']['wall_time_s']:.2f}s | Episodes: {len(all_results)} | Runtime errors: {report['metadata']['total_runtime_errors']}", flush=True)
    print(f"Wrote: {OUT_JSON}", flush=True)

    # Concise stdout highlights
    print("\n[HORDE 9-enc pkg9]")
    for label, _, _ in HORDE_POLICIES:
        s = report["horde"]["overall_pkg9_9enc"][label]
        act = s["actions"]
        print(f"  {label:8s}: rew={s['metrics']['mean_reward']['mean']:.4f} peak={s['metrics']['peak_live_enemies']['mean']:.1f} spread={s['metrics']['mean_angular_spread']['mean']:.3f} clump={s['metrics']['clumping_rate']['mean']:.3f} role={s['metrics']['role_fidelity']['mean']:.3f} haz={s['metrics']['hazard_exposure_rate']['mean']:.3f} dom={act['dominant_action']}({act['dominant_share']:.2%}) H={act['normalized_entropy']:.3f}")

    print("\n[HERO overall pkg9]")
    for label, _, _, _ in HERO_POLICIES:
        s = report["hero"]["overall"][label]["pkg9"]
        print(f"  {label:8s}: clear={s['clear_rate']:.2%} deaths={s['metrics']['hero_deaths']['mean']:.2f} dmg={s['metrics']['damage_dealt']['mean']:.0f} puck_orb={s['metrics']['puck_orb_casts']['mean']:.2f} puck_jaunt={s['metrics']['puck_jaunt_casts']['mean']:.2f} chen_ill_ok={s['chen_tame_illegal_succeeded_total']} cc_leak={s['boss_cc_leaked_total']}")

    print("\n[DIRECTOR pkg9]")
    for label, _, _ in DIRECTOR_POLICIES:
        s = report["director"]["overall"][label]["pkg9"]
        print(f"  {label:8s}: drama={s['metrics']['drama_score']['mean']:.4f} m_sw={s['metrics']['motif_switches']['mean']:.2f} dwell={s['metrics']['avg_dwell_s']['mean']:.2f}s resp={s['metrics']['respite_share']['mean']:.2%} peak={s['metrics']['peak_live_enemies']['mean']:.1f} cap_v={s['cap_violations_total']} fb={s['illegal_fallbacks_total']}")

    print("\n[BOSS v2_core pkg9]")
    for boss_id, _ in BOSS_SCENARIOS:
        pb = report["boss"]["by_preset"]["v2_core"]["per_boss"][boss_id]
        b0 = pb["baseline"]["metrics"]["dramatic_score"]["mean"]
        b1 = pb["hybrid"]["metrics"]["dramatic_score"]["mean"]
        d = pb["paired_delta_hybrid_minus_baseline"]["dramatic_score"]["delta_mean"]
        print(f"  {boss_id:10s}: base={b0:.4f} hybrid={b1:.4f} delta={d:+.4f} cc_blk={pb['hybrid']['boss_cc_blocked_total']} cc_leak={pb['hybrid']['boss_cc_leaked_total']}")

    print("\n[MIRROR]")
    for label, _, _ in MIRROR_POLICIES:
        s = report["mirror"]["policies"][label]
        print(f"  {label:8s}: tvd={s['metrics']['action_tvd']['mean']:.4f} cos={s['metrics']['action_cosine_sim']['mean']:.4f} mae={s['metrics']['range_mae']['mean']:.1f} cc_rx={s['mirror_cc_received_total']} cc_blk={s['mirror_cc_blocked_total']} chen_ill_ok={s['chen_tame_illegal_succeeded_total']}")

    print("\n[GREEVIL]")
    for label, _, _ in GREEVIL_POLICIES:
        s = report["greevil"]["policies"][label]
        print(f"  {label:8s}: rew={s['metrics']['mean_step_reward']['mean']:.4f} latch={s['metrics']['latches_per_ep']['mean']:.2f} intercept={s['metrics']['intercept_alignment']['mean']:.3f} spread={s['metrics']['pack_angular_spread']['mean']:.3f} inv_v={s['invariant_violations_total']}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
