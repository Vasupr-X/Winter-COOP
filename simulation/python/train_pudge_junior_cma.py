"""Diagonal CMA-ES (sep-CMA-ES) Optimizer for PudgeJuniorAI Utility Weights (Track 9A - Part 1).

Evaluates real unmodified winter/ai/pudge_junior_ai.lua inside headless Winter Coop
encounters (trolls, forest, bears, mechanical, ogre_duo) on parallel LuaJIT workers,
exports zero-dependency pure-Lua simulation/lua/exported_pudge_junior_weights.lua,
and writes full unseen paired head-to-head comparison to
simulation/artifacts/pudge_junior_opt_report.json.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import math
from pathlib import Path
import queue
import re
import subprocess
import time
from typing import Any

import numpy as np

from luajit_bridge import discover_luajit_exe

SCRIPT_DIR = Path(__file__).resolve().parent
SIM_DIR = SCRIPT_DIR.parent
ROOT_DIR = SIM_DIR.parent
LUA_DIR = SIM_DIR / "lua"
VSCRIPTS_DIR = (
    ROOT_DIR
    / "files-mentioned-by-the-user-dota"
    / "winter_coop"
    / "game"
    / "dota_addons"
    / "winter_coop"
    / "scripts"
    / "vscripts"
)
EXPORT_LUA_PATH = LUA_DIR / "exported_pudge_junior_weights.lua"
REPORT_PATH = SIM_DIR / "artifacts" / "pudge_junior_opt_report.json"

SCENARIOS = ["trolls", "forest", "bears", "mechanical", "ogre_duo"]

# Exact mirror of Bridge.PARAM_SPECS in simulation/lua/pudge_junior_policy_bridge.lua
PARAM_SPECS: list[dict[str, Any]] = [
    {"key": "hysteresisBonus",     "kind": "cfg", "lo": 0.04,  "hi": 0.30,   "default": 0.12},
    {"key": "retreatHpPct",        "kind": "cfg", "lo": 16.0,  "hi": 44.0,   "default": 28.0},
    {"key": "safeHpPct",           "kind": "cfg", "lo": 38.0,  "hi": 72.0,   "default": 50.0},
    {"key": "threatReactionDelay", "kind": "cfg", "lo": 0.30,  "hi": 0.65,   "default": 0.38},
    {"key": "hazardDodgeStep",     "kind": "cfg", "lo": 190.0, "hi": 380.0,  "default": 275.0},
    {"key": "followIdealDist",     "kind": "cfg", "lo": 200.0, "hi": 460.0,  "default": 310.0},
    {"key": "followMaxDist",       "kind": "cfg", "lo": 480.0, "hi": 900.0,  "default": 660.0},
    {"key": "leashMaxDist",        "kind": "cfg", "lo": 820.0, "hi": 1280.0, "default": 1080.0},
    {"key": "repositionSideDist",  "kind": "cfg", "lo": 140.0, "hi": 340.0,  "default": 220.0},
    {"key": "rotEngageRange",      "kind": "cfg", "lo": 180.0, "hi": 320.0,  "default": 240.0},
    {"key": "hookWeight",          "kind": "utl", "lo": 0.75,  "hi": 1.50,   "default": 1.00},
    {"key": "peelWeight",          "kind": "utl", "lo": 0.00,  "hi": 0.45,   "default": 0.00},
    {"key": "hazardWeight",        "kind": "utl", "lo": 0.75,  "hi": 1.50,   "default": 1.00},
    {"key": "meleeWeight",         "kind": "utl", "lo": 0.70,  "hi": 1.40,   "default": 1.00},
]

FORBIDDEN_TOKENS = (
    "ffi",
    "io.",
    "os.",
    "require",
    "loadfile",
    "loadstring",
    "dofile",
    "debug.",
    "package.",
    "getfenv",
    "setfenv",
    "popen",
)


def _lua_path_str() -> str:
    sim_lua = str(LUA_DIR).replace("\\", "/")
    vs = str(VSCRIPTS_DIR).replace("\\", "/")
    return f"{sim_lua}/?.lua;{vs}/?.lua;{vs}/?/init.lua;"


class PJWorker:
    def __init__(self, luajit_exe: str) -> None:
        boot = f'package.path="{_lua_path_str()}" .. package.path; require("pudge_junior_policy_bridge").runWorker()'
        self.proc = subprocess.Popen(
            [luajit_exe, "-e", boot],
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
            raise RuntimeError(f"PJWorker failed to start: {err}")
        ready = json.loads(ready_line)
        if not ready.get("ok"):
            raise RuntimeError(f"PJWorker ready error: {ready}")

    def request(self, payload: dict[str, Any]) -> dict[str, Any]:
        assert self.proc.stdin is not None and self.proc.stdout is not None
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            err = self.proc.stderr.read() if self.proc.stderr else ""
            raise RuntimeError(f"PJWorker closed unexpectedly: {err}")
        resp = json.loads(line)
        if not resp.get("ok"):
            raise RuntimeError(f"PJWorker error: {resp.get('error')}")
        return resp

    def close(self) -> None:
        if self.proc.poll() is not None:
            return
        try:
            self.request({"cmd": "close"})
        except Exception:
            pass
        try:
            self.proc.wait(timeout=3.0)
        except Exception:
            self.proc.kill()


class PJWorkerPool:
    def __init__(self, num_workers: int, luajit_exe: str) -> None:
        self.workers = [PJWorker(luajit_exe) for _ in range(num_workers)]
        self._q: queue.Queue[PJWorker] = queue.Queue()
        for w in self.workers:
            self._q.put(w)
        self._exec = ThreadPoolExecutor(max_workers=num_workers)

    def eval_batch(self, tasks: list[dict[str, Any]]) -> list[dict[str, Any]]:
        def _run_one(req: dict[str, Any]) -> dict[str, Any]:
            w = self._q.get()
            try:
                return w.request(req)["metrics"]
            finally:
                self._q.put(w)

        return list(self._exec.map(_run_one, tasks))

    def close(self) -> None:
        self._exec.shutdown(wait=True)
        for w in self.workers:
            w.close()


def decode_params(u: np.ndarray) -> dict[str, float]:
    u_clip = np.clip(u, 0.0, 1.0)
    out: dict[str, float] = {}
    for i, sp in enumerate(PARAM_SPECS):
        lo, hi = float(sp["lo"]), float(sp["hi"])
        out[sp["key"]] = float(lo + u_clip[i] * (hi - lo))
    # Mirror Lua structural ordering invariants
    if out["safeHpPct"] < out["retreatHpPct"] + 8.0:
        out["safeHpPct"] = float(np.clip(out["retreatHpPct"] + 8.0, 38.0, 72.0))
    if out["leashMaxDist"] < out["followMaxDist"] + 140.0:
        out["leashMaxDist"] = float(np.clip(out["followMaxDist"] + 140.0, 820.0, 1280.0))
    if out["followIdealDist"] > out["followMaxDist"] - 120.0:
        out["followIdealDist"] = float(np.clip(out["followMaxDist"] - 120.0, 200.0, 460.0))
    return {k: round(v, 6) for k, v in out.items()}


def encode_default() -> np.ndarray:
    vec = np.zeros(len(PARAM_SPECS), dtype=np.float64)
    for i, sp in enumerate(PARAM_SPECS):
        vec[i] = (float(sp["default"]) - float(sp["lo"])) / (float(sp["hi"]) - float(sp["lo"]))
    return np.clip(vec, 0.0, 1.0)


def summarize_metrics(rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    n = len(rows)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        vals = np.array([float(r.get(k, 0.0)) for r in rows], dtype=np.float64)
        mean = float(np.mean(vals)) if n > 0 else 0.0
        std = float(np.std(vals, ddof=1)) if n > 1 else 0.0
        se = float(std / math.sqrt(n)) if n > 1 else 0.0
        out[k] = {"mean": round(mean, 6), "std": round(std, 6), "se": round(se, 6)}
    out["win_rate"] = round(sum(1 for r in rows if r.get("outcome") == "victory") / max(1, n), 6)
    out["wipe_rate"] = round(sum(1 for r in rows if r.get("outcome") == "wipe") / max(1, n), 6)
    out["runtime_errors"] = int(sum(int(r.get("runtime_errors", 0)) for r in rows))
    out["total_hook_casts"] = int(sum(int(r.get("hook_casts", 0)) for r in rows))
    out["total_hook_hits"] = int(sum(int(r.get("hook_hits", 0)) for r in rows))
    out["total_hook_peel_hits"] = int(sum(int(r.get("hook_peel_hits", 0)) for r in rows))
    out["total_dismember_casts"] = int(sum(int(r.get("dismember_casts", 0)) for r in rows))
    out["total_son_deaths"] = int(sum(int(r.get("son_deaths", 0)) for r in rows))
    return out


def paired_delta_stats(base_rows: list[dict[str, Any]], opt_rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    assert len(base_rows) == len(opt_rows)
    n = len(base_rows)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        b = np.array([float(r.get(k, 0.0)) for r in base_rows], dtype=np.float64)
        o = np.array([float(r.get(k, 0.0)) for r in opt_rows], dtype=np.float64)
        d = o - b
        mean_d = float(np.mean(d))
        std_d = float(np.std(d, ddof=1)) if n > 1 else 0.0
        se_d = float(std_d / math.sqrt(n)) if n > 1 else 0.0
        t_stat = float(mean_d / se_d) if se_d > 1e-12 else 0.0
        out[k] = {
            "delta_mean": round(mean_d, 6),
            "paired_std": round(std_d, 6),
            "paired_se": round(se_d, 6),
            "paired_t": round(t_stat, 4),
            "opt_wins": int(np.sum(d > 1e-9)),
            "base_wins": int(np.sum(d < -1e-9)),
            "ties": int(np.sum(np.abs(d) <= 1e-9)),
        }
    return out


def export_lua_weights(params: dict[str, float], metadata: dict[str, Any], out_path: Path) -> None:
    cfg_items = [sp for sp in PARAM_SPECS if sp["kind"] == "cfg"]
    utl_items = [sp for sp in PARAM_SPECS if sp["kind"] == "utl"]

    def fmt_table(items: list[dict[str, Any]], src: dict[str, float]) -> str:
        return ",\n".join(f'    {sp["key"]} = {float(src[sp["key"]]):.9g}' for sp in items)

    def fmt_bounds() -> str:
        return ",\n".join(
            f'    {sp["key"]} = {{ lo = {sp["lo"]:.9g}, hi = {sp["hi"]:.9g}, default = {sp["default"]:.9g}, kind = "{sp["kind"]}" }}'
            for sp in PARAM_SPECS
        )

    def fmt_meta_val(v: Any) -> str:
        if isinstance(v, bool):
            return "true" if v else "false"
        if isinstance(v, int):
            return str(v)
        if isinstance(v, float):
            return f"{v:.9g}"
        if isinstance(v, str):
            esc = v.replace("\\", "\\\\").replace('"', '\\"')
            return f'"{esc}"'
        if isinstance(v, (list, tuple)):
            return "{ " + ", ".join(fmt_meta_val(x) for x in v) + " }"
        return '""'

    meta_lines = ",\n".join(f"    {k} = {fmt_meta_val(v)}" for k, v in metadata.items())
    order_lua = ", ".join(f'"{sp["key"]}"' for sp in PARAM_SPECS)
    cfg_keys_lua = ", ".join(f'"{sp["key"]}"' for sp in cfg_items)
    all_weights = ",\n".join(f'    {sp["key"]} = {float(params[sp["key"]]):.9g}' for sp in PARAM_SPECS)
    defaults_lua = ",\n".join(f'    {sp["key"]} = {float(sp["default"]):.9g}' for sp in PARAM_SPECS)
    cfg_weights_lua = fmt_table(cfg_items, params)
    utl_weights_lua = fmt_table(utl_items, params)

    lua_src = f"""-- Auto-generated by simulation/python/train_pudge_junior_cma.py (Track 9A - Part 1)
-- Pure Lua 5.1 / LuaJIT configuration module: zero external deps, zero side effects on load.
-- Preserves real hook range, hook width, respawnTime, cooldowns, and 300-650ms reaction bounds.

local M = {{}}

M.VERSION = "track9a_sep_cmaes_v1"
M.METADATA = {{
{meta_lines}
}}

M.PARAM_ORDER = {{ {order_lua} }}
M.CFG_KEYS = {{ {cfg_keys_lua} }}

M.DEFAULTS = {{
{defaults_lua}
}}

M.BOUNDS = {{
{fmt_bounds()}
}}

M.WEIGHTS = {{
{all_weights}
}}

M.CFG_WEIGHTS = {{
{cfg_weights_lua}
}}

M.UTILITY_WEIGHTS = {{
{utl_weights_lua}
}}

local function clamp(v, lo, hi)
    if type(v) ~= "number" or v ~= v then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

--- Apply optimized Pudge Junior config parameters directly onto a PJ.cfg-compatible table.
--- Writes ONLY real PJ.cfg keys (never mutates hook range, hook width, respawnTime, or cooldowns).
--- Returns (cfg, utilityWeightsCopy).
function M.apply(cfg)
    local target = (type(cfg) == "table") and cfg or {{}}
    for i = 1, #M.CFG_KEYS do
        local k = M.CFG_KEYS[i]
        local b = M.BOUNDS[k]
        target[k] = clamp(M.CFG_WEIGHTS[k], b.lo, b.hi)
    end
    if target.safeHpPct < target.retreatHpPct + 8.0 then
        target.safeHpPct = clamp(target.retreatHpPct + 8.0, M.BOUNDS.safeHpPct.lo, M.BOUNDS.safeHpPct.hi)
    end
    if target.leashMaxDist < target.followMaxDist + 140.0 then
        target.leashMaxDist = clamp(target.followMaxDist + 140.0, M.BOUNDS.leashMaxDist.lo, M.BOUNDS.leashMaxDist.hi)
    end
    if target.followIdealDist > target.followMaxDist - 120.0 then
        target.followIdealDist = clamp(target.followMaxDist - 120.0, M.BOUNDS.followIdealDist.lo, M.BOUNDS.followIdealDist.hi)
    end
    local utl = {{}}
    for k, v in pairs(M.UTILITY_WEIGHTS) do
        local b = M.BOUNDS[k]
        utl[k] = clamp(v, b.lo, b.hi)
    end
    return target, utl
end

function M.getUtilityWeights()
    local utl = {{}}
    for k, v in pairs(M.UTILITY_WEIGHTS) do
        local b = M.BOUNDS[k]
        utl[k] = clamp(v, b.lo, b.hi)
    end
    return utl
end

return M
"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(lua_src, encoding="utf-8", newline="\n")


def verify_lua_export(export_path: Path, expected_params: dict[str, float], luajit_exe: str) -> dict[str, Any]:
    src = export_path.read_text(encoding="utf-8")
    forbidden_found = [tok for tok in FORBIDDEN_TOKENS if tok in src]
    norm = str(export_path).replace("\\", "/")
    # Emit exact IEEE-754 precision via string.format("%.17g", ...) (json.lua uses %.6g).
    check_lua = (
        f'local M = loadfile("{norm}")(); '
        f'local cfg, utl = M.apply({{}}); '
        f'print("VERSION=" .. tostring(M.VERSION)); '
        f'for _, k in ipairs(M.PARAM_ORDER) do '
        f'  local v = (cfg[k] ~= nil) and cfg[k] or utl[k]; '
        f'  print(k .. "=" .. string.format("%.17g", v)); '
        f'end'
    )
    proc = subprocess.run([luajit_exe, "-e", check_lua], capture_output=True, text=True, check=True)
    parsed: dict[str, float] = {}
    lua_version = None
    for line in proc.stdout.strip().splitlines():
        if line.startswith("VERSION="):
            lua_version = line.split("=", 1)[1].strip()
        elif "=" in line:
            k, vs = line.split("=", 1)
            parsed[k.strip()] = float(vs.strip())
    max_diff = 0.0
    for sp in PARAM_SPECS:
        k = sp["key"]
        got = float(parsed[k])
        exp = float(expected_params[k])
        diff = abs(got - exp)
        if diff > max_diff:
            max_diff = diff
    passed = (len(forbidden_found) == 0) and (max_diff < 1e-5)
    return {
        "passed": passed,
        "max_abs_diff": round(max_diff, 10),
        "forbidden_tokens": forbidden_found,
        "lua_version": lua_version,
        "param_count": len(PARAM_SPECS),
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=901)
    parser.add_argument("--generations", type=int, default=18)
    parser.add_argument("--popsize", type=int, default=12)
    parser.add_argument("--workers", type=int, default=8)
    parser.add_argument("--max-sim-s", type=float, default=30.0)
    parser.add_argument("--boss-sim-s", type=float, default=40.0)
    args = parser.parse_args()

    t_start = time.time()
    rng = np.random.default_rng(args.seed)
    luajit_exe = discover_luajit_exe()
    dim = len(PARAM_SPECS)

    # Diagonal CMA-ES (sep-CMA-ES) hyperparameters in [0, 1]^dim
    lam = args.popsize
    mu = max(2, lam // 2)
    raw_w = np.log(mu + 0.5) - np.log(np.arange(1, mu + 1))
    weights = raw_w / np.sum(raw_w)
    mu_eff = 1.0 / float(np.sum(weights ** 2))
    c_sigma = (mu_eff + 2.0) / (dim + mu_eff + 3.0)
    d_sigma = 1.0 + 2.0 * max(0.0, math.sqrt((mu_eff - 1.0) / (dim + 1.0)) - 1.0) + c_sigma
    c_c = (4.0 + mu_eff / dim) / (dim + 4.0 + 2.0 * mu_eff / dim)
    c_1 = 2.0 / ((dim + 1.3) ** 2 + mu_eff)
    c_mu = min(1.0 - c_1, 2.0 * (mu_eff - 2.0 + 1.0 / mu_eff) / ((dim + 2.0) ** 2 + mu_eff))
    # sep-CMA-ES diagonal scaling boost
    c_1_sep = min(1.0, c_1 * (dim + 2.0) / 3.0)
    c_mu_sep = min(1.0 - c_1_sep, c_mu * (dim + 2.0) / 3.0)
    chi_n = math.sqrt(dim) * (1.0 - 1.0 / (4.0 * dim) + 1.0 / (21.0 * dim * dim))

    mean = encode_default()
    sigma = 0.22
    diag_C = np.ones(dim, dtype=np.float64)
    p_sigma = np.zeros(dim, dtype=np.float64)
    p_c = np.zeros(dim, dtype=np.float64)

    # Disjoint seed splits (train 100..2999, val 6950..6953, test 7000..7015)
    val_pairs = [
        (6950, "trolls"),
        (6951, "forest"),
        (6952, "bears"),
        (6953, "mechanical"),
        (6953, "ogre_duo"),
    ]
    test_pairs = [
        (7000 + i, SCENARIOS[i % len(SCENARIOS)]) for i in range(16)
    ]

    metric_keys = [
        "fitness",
        "ally_peel_and_hook_value",
        "companion_survival_and_hazard_avoid",
        "team_combat_contribution",
        "leash_discipline",
        "son_alive_frac",
        "son_mean_hp_ratio",
        "son_hazard_ticks",
        "son_dodge_ticks",
        "son_idle_combat_ticks",
        "son_damage_dealt",
        "son_damage_share",
        "son_kills",
        "hook_casts",
        "hook_hits",
        "hook_peel_hits",
        "dismember_casts",
        "peel_action_events",
        "peel_damage_events",
        "father_band_score",
        "ally_prox_score",
    ]

    pool = PJWorkerPool(args.workers, luajit_exe)
    training_history: list[dict[str, Any]] = []
    total_train_episodes = 0

    try:
        def eval_on_pairs(params_dict: dict[str, float] | None, pairs: list[tuple[int, str]], mode: str = "params", weights_path: str | None = None) -> list[dict[str, Any]]:
            tasks = []
            for seed, sc in pairs:
                req: dict[str, Any] = {
                    "cmd": "eval_episode",
                    "seed": int(seed),
                    "scenario": sc,
                    "mode": mode,
                    "max_sim_s": args.boss_sim_s if sc == "ogre_duo" else args.max_sim_s,
                    "hero_strategy": "balanced",
                }
                if mode == "params" and params_dict is not None:
                    req["params"] = params_dict
                elif mode == "lua_file" and weights_path is not None:
                    req["weights_path"] = weights_path
                tasks.append(req)
            return pool.eval_batch(tasks)

        # Baseline validation score (gen 0 anchor)
        default_params = decode_params(mean)
        base_val_rows = eval_on_pairs(None, val_pairs, mode="baseline")
        base_val_fit = float(np.mean([r["fitness"] for r in base_val_rows]))
        best_val_fit = base_val_fit
        best_params = dict(default_params)
        best_gen = 0
        print(f"[PJ-CMA] Baseline val fitness={base_val_fit:.4f} (seeds 6950..6953 across 5 scenarios)", flush=True)

        strategies_cycle = ["balanced", "kiting_split", "deathball", "aggressive_focus"]
        for gen in range(1, args.generations + 1):
            g_t0 = time.time()
            # Stratified CRN train pairs drawn strictly from 100..2999
            gen_pairs = [
                (int(rng.integers(100, 3000)), sc)
                for sc in SCENARIOS
            ]
            gen_strat = strategies_cycle[(gen - 1) % len(strategies_cycle)]

            # Sample lambda candidates around current mean
            diag_D = np.sqrt(np.maximum(diag_C, 1e-8))
            z_pop = rng.standard_normal((lam, dim))
            y_pop = z_pop * diag_D[None, :]
            u_raw = mean[None, :] + sigma * y_pop
            # Bound via clip (reflect-less clean box constraint)
            u_pop = np.clip(u_raw, 0.0, 1.0)
            cand_params_list = [decode_params(u_pop[c]) for c in range(lam)]

            # Evaluate all candidates × 5 scenarios in one parallel batch
            all_tasks: list[dict[str, Any]] = []
            for c in range(lam):
                for seed, sc in gen_pairs:
                    all_tasks.append({
                        "cmd": "eval_episode",
                        "seed": int(seed),
                        "scenario": sc,
                        "mode": "params",
                        "params": cand_params_list[c],
                        "max_sim_s": args.boss_sim_s if sc == "ogre_duo" else args.max_sim_s,
                        "hero_strategy": gen_strat,
                    })
            all_rows = pool.eval_batch(all_tasks)
            total_train_episodes += len(all_rows)

            cand_fitness = np.zeros(lam, dtype=np.float64)
            gen_errs = 0
            for c in range(lam):
                chunk = all_rows[c * len(gen_pairs) : (c + 1) * len(gen_pairs)]
                cand_fitness[c] = float(np.mean([r["fitness"] for r in chunk]))
                gen_errs += sum(int(r.get("runtime_errors", 0)) for r in chunk)
            assert gen_errs == 0, f"Runtime errors in gen {gen}: {gen_errs}"

            order = np.argsort(-cand_fitness) # descending (maximize)
            top_idx = order[:mu]
            best_c = int(order[0])

            # Recombination using realized (clipped) steps so covariance tracks feasible directions
            old_mean = mean.copy()
            mean = np.sum(weights[:, None] * u_pop[top_idx], axis=0)
            mean = np.clip(mean, 0.0, 1.0)
            step_y = (mean - old_mean) / max(sigma, 1e-8)
            inv_D = 1.0 / diag_D

            # Evolution paths (diagonal CMA-ES)
            p_sigma = (1.0 - c_sigma) * p_sigma + math.sqrt(c_sigma * (2.0 - c_sigma) * mu_eff) * (inv_D * step_y)
            norm_ps = float(np.linalg.norm(p_sigma))
            h_sigma = 1.0 if (norm_ps / math.sqrt(1.0 - (1.0 - c_sigma) ** (2 * gen))) < ((1.4 + 2.0 / (dim + 1.0)) * chi_n) else 0.0
            p_c = (1.0 - c_c) * p_c + h_sigma * math.sqrt(c_c * (2.0 - c_c) * mu_eff) * step_y

            # Rank-1 + rank-mu diagonal covariance update
            y_sel = (u_pop[top_idx] - old_mean[None, :]) / max(sigma, 1e-8)
            rank_mu_diag = np.sum(weights[:, None] * (y_sel ** 2), axis=0)
            diag_C = (
                (1.0 - c_1_sep - c_mu_sep) * diag_C
                + c_1_sep * (p_c ** 2 + (1.0 - h_sigma) * c_c * (2.0 - c_c) * diag_C)
                + c_mu_sep * rank_mu_diag
            )
            diag_C = np.clip(diag_C, 0.05, 4.0)

            # CSA step-size update
            sigma = sigma * math.exp((c_sigma / d_sigma) * (norm_ps / chi_n - 1.0))
            sigma = float(np.clip(sigma, 0.03, 0.45))

            # Validate incumbent mean AND best candidate of generation on val_seeds
            gen_best_params = cand_params_list[best_c]
            mean_params = decode_params(mean)
            val_best_rows = eval_on_pairs(gen_best_params, val_pairs, mode="params")
            val_mean_rows = eval_on_pairs(mean_params, val_pairs, mode="params")
            val_best_fit = float(np.mean([r["fitness"] for r in val_best_rows]))
            val_mean_fit = float(np.mean([r["fitness"] for r in val_mean_rows]))

            picked_val = max(
                (val_best_fit, gen_best_params, "gen_best"),
                (val_mean_fit, mean_params, "mean"),
                key=lambda item: item[0],
            )
            if picked_val[0] > best_val_fit:
                best_val_fit = picked_val[0]
                best_params = dict(picked_val[1])
                best_gen = gen

            rec = {
                "generation": gen,
                "hero_strategy": gen_strat,
                "train_seeds": [s for s, _ in gen_pairs],
                "train_mean_fitness": round(float(np.mean(cand_fitness)), 6),
                "train_best_fitness": round(float(cand_fitness[best_c]), 6),
                "train_min_fitness": round(float(np.min(cand_fitness)), 6),
                "val_best_cand_fitness": round(val_best_fit, 6),
                "val_mean_fitness": round(val_mean_fit, 6),
                "best_val_so_far": round(best_val_fit, 6),
                "best_gen_so_far": best_gen,
                "sigma": round(sigma, 6),
                "elapsed_s": round(time.time() - g_t0, 2),
                "runtime_errors": gen_errs,
            }
            training_history.append(rec)
            print(
                f"[PJ-CMA] gen={gen:02d}/{args.generations} strat={gen_strat:<16} "
                f"tr_mean={rec['train_mean_fitness']:.4f} tr_best={rec['train_best_fitness']:.4f} "
                f"val_best={val_best_fit:.4f} val_mean={val_mean_fit:.4f} "
                f"best_val={best_val_fit:.4f}@{best_gen} sigma={sigma:.3f} dt={rec['elapsed_s']:.1f}s",
                flush=True,
            )

        # Export pure-Lua weights module and verify round-trip
        export_meta = {
            "algorithm": "SEP_CMA_ES_UTILITY_WEIGHTS",
            "seed": args.seed,
            "generations": args.generations,
            "popsize": args.popsize,
            "best_generation": best_gen,
            "baseline_val_fitness": round(base_val_fit, 6),
            "best_val_fitness": round(best_val_fit, 6),
            "total_train_episodes": total_train_episodes,
            "param_dim": dim,
            "scenarios": SCENARIOS,
            "train_seed_range": "100..2999",
            "val_seeds": [6950, 6951, 6952, 6953],
            "test_seeds": "7000..7015",
        }
        export_lua_weights(best_params, export_meta, EXPORT_LUA_PATH)
        export_check = verify_lua_export(EXPORT_LUA_PATH, best_params, luajit_exe)
        assert export_check["passed"], f"Export verification failed: {export_check}"
        print(f"[PJ-CMA] Export verified: {export_check}", flush=True)

        # Strictly disjoint unseen paired evaluation: 7000..7015 (16 episodes across 5 scenarios)
        lua_path_norm = str(EXPORT_LUA_PATH).replace("\\", "/")
        base_test_rows = eval_on_pairs(None, test_pairs, mode="baseline")
        opt_test_rows = eval_on_pairs(None, test_pairs, mode="lua_file", weights_path=lua_path_norm)

        base_summary = summarize_metrics(base_test_rows, metric_keys)
        opt_summary = summarize_metrics(opt_test_rows, metric_keys)
        paired = paired_delta_stats(base_test_rows, opt_test_rows, metric_keys)
        assert base_summary["runtime_errors"] == 0, f"Baseline test runtime errors: {base_summary['runtime_errors']}"
        assert opt_summary["runtime_errors"] == 0, f"Optimized test runtime errors: {opt_summary['runtime_errors']}"

        per_scenario: dict[str, Any] = {}
        for sc in SCENARIOS:
            b_sc = [r for r in base_test_rows if r["scenario"] == sc]
            o_sc = [r for r in opt_test_rows if r["scenario"] == sc]
            per_scenario[sc] = {
                "n": len(b_sc),
                "baseline_fitness_mean": round(float(np.mean([r["fitness"] for r in b_sc])), 6),
                "optimized_fitness_mean": round(float(np.mean([r["fitness"] for r in o_sc])), 6),
                "delta_fitness": round(float(np.mean([o["fitness"] - b["fitness"] for b, o in zip(b_sc, o_sc)])), 6),
                "baseline_hook_hits": int(sum(int(r.get("hook_hits", 0)) for r in b_sc)),
                "optimized_hook_hits": int(sum(int(r.get("hook_hits", 0)) for r in o_sc)),
                "baseline_son_dmg": round(float(np.mean([r["son_damage_dealt"] for r in b_sc])), 2),
                "optimized_son_dmg": round(float(np.mean([r["son_damage_dealt"] for r in o_sc])), 2),
            }

        report = {
            "metadata": {
                **export_meta,
                "wall_time_s": round(time.time() - t_start, 2),
                "max_sim_s": args.max_sim_s,
                "boss_sim_s": args.boss_sim_s,
                "exported_lua_path": str(EXPORT_LUA_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
                "s2_adapter_bug_note": (
                    "s2_adapter.lua:5383 assigns DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE an auto-enum "
                    "value overlapping DOTA_ABILITY_BEHAVIOR_PASSIVE (bit 2), causing "
                    "wc_reverse_hook:IsPassive() to falsely return true on Pudge Junior. "
                    "pudge_junior_policy_bridge.lua overrides Junior's wc_reverse_hook.IsPassive "
                    "to false identically for both baseline_default and optimized_junior_lua without "
                    "modifying s2_adapter.lua or any cooldown/mana/range/damage rules."
                ),
            },
            "fitness_weights": {
                "ally_peel_and_hook_value": 0.35,
                "companion_survival_and_hazard_avoid": 0.30,
                "team_combat_contribution": 0.20,
                "leash_discipline": 0.15,
            },
            "param_specs": PARAM_SPECS,
            "default_params": default_params,
            "optimized_params": best_params,
            "export_verification": export_check,
            "validation_summary": {
                "baseline_val_fitness": round(base_val_fit, 6),
                "best_val_fitness": round(best_val_fit, 6),
                "best_generation": best_gen,
                "val_delta": round(best_val_fit - base_val_fit, 6),
            },
            "baseline_default": base_summary,
            "optimized_junior_lua": opt_summary,
            "paired_deltas": paired,
            "per_scenario": per_scenario,
            "runtime_errors": base_summary["runtime_errors"] + opt_summary["runtime_errors"],
            "training_history": training_history,
            "test_episodes": {
                "baseline_default": base_test_rows,
                "optimized_junior_lua": opt_test_rows,
            },
        }
        REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
        REPORT_PATH.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
        print(
            f"[PJ-CMA] DONE in {report['metadata']['wall_time_s']:.1f}s | "
            f"unseen base={base_summary['fitness']['mean']:.4f}±{base_summary['fitness']['se']:.4f} "
            f"vs opt_lua={opt_summary['fitness']['mean']:.4f}±{opt_summary['fitness']['se']:.4f} "
            f"(delta={paired['fitness']['delta_mean']:+.4f}±{paired['fitness']['paired_se']:.4f}, "
            f"t={paired['fitness']['paired_t']:+.2f}, wins={paired['fitness']['opt_wins']}/{len(test_pairs)})",
            flush=True,
        )
    finally:
        pool.close()


if __name__ == "__main__":
    main()
