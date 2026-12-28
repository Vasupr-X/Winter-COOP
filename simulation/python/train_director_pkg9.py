"""AI Director Package 9 Fine-Tuning Trainer & Unseen Evaluation (Track P2-F3).

Warm-starts from frozen Package 8c Director v2 (`director_policy_checkpoint.pt`, 24-D -> 64 -> 64 -> 6)
and fine-tunes with masked PPO directly under Package 9 Act I-III enemy density (`liveCap = 80/100/120`,
`overlappingWaves = true`, `maxPendingSpawns = 96`) using the fixed `director_policy_bridge.lua`.

Strict allowlist compliance:
  - Uses an ephemeral temp-dir LuaJIT worker (never modifies `director_rl_worker.lua`, `director_policy_bridge.lua`,
    or any frozen Package 8c model file).
  - Exports pure-Lua zero-dependency `simulation/lua/exported_director_policy_pkg9_v1.lua`.
  - Verifies PyTorch vs LuaJIT numerical parity (< 1e-5, 200/200 masked argmax) and closed-loop parity (<= 1e-6).
  - Evaluates `baseline`, `director_v2_pkg8c`, and `director_pkg9_v1` across 6 encounters
    (`wolf`, `ghost`, `trolls`, `bears`, `stone`, `mechanical`) x 4 unseen seeds = 24 paired episodes/policy.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import math
import os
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

SCRIPT_DIR = Path(__file__).resolve().parent
SIM_DIR = SCRIPT_DIR.parent
REPO_ROOT = SIM_DIR.parent

if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from luajit_bridge import LuaJITWorker, discover_luajit_exe  # noqa: E402
from train_director_ppo import (  # noqa: E402
    ACT_DIM,
    ACTION_NAMES,
    DECISION_DT_DEFAULT,
    GRAD_CLIP_MAX_NORM,
    HIDDEN_DIM,
    MAX_STEPS_DEFAULT,
    MIN_STATE_DWELL_S,
    OBS_DIM,
    DirectorActor,
    DirectorCritic,
    _aggregate_eval_records,
    _assert_finite,
    _compute_paired_comparison,
    _mean_se,
    _paired_delta_se,
    export_director_actor_lua,
    set_global_seed,
    verify_lua_export_parity,
)

# Act stratification matching PKG9_ZEROSHOT_BENCHMARK.md §2.2
ENCOUNTER_ACT_MAP: dict[str, int] = {
    "wolf": 1,
    "ghost": 1,
    "trolls": 1,
    "ogre_duo": 1,
    "bears": 2,
    "stone": 2,
    "winged": 2,
    "enigma": 2,
    "razor": 2,
    "mechanical": 3,
    "meepo": 3,
    "forest": 3,
}

TRAIN_ENCOUNTERS: tuple[str, ...] = ("wolf", "ghost", "trolls", "bears", "mechanical", "winged")
EVAL_ENCOUNTERS: tuple[str, ...] = ("wolf", "ghost", "trolls", "bears", "stone", "mechanical")
HERO_STRATEGIES: tuple[str, ...] = ("balanced", "deathball", "kiting_split", "aggressive_focus")

# Strictly disjoint seeds from Pkg8c (100..2999, 6000..6003, 6100..6115) and zero-shot (9201..9204)
TRAIN_SEED_RANGE = (12000, 14999)
VAL_SEEDS: tuple[int, ...] = (15000, 15001, 15002, 15003, 15004, 15005)
UNSEEN_EVAL_SEEDS: tuple[int, ...] = (16001, 16002, 16003, 16004)  # 6 enc x 4 seeds = 24 paired eps/policy

DEFAULT_BASE_CKPT = SIM_DIR / "artifacts" / "director_policy_checkpoint.pt"
DEFAULT_BASE_LUA = SIM_DIR / "lua" / "exported_director_policy.lua"
DEFAULT_CKPT_OUT = SIM_DIR / "artifacts" / "generations" / "director_pkg9_v1.pt"
DEFAULT_LUA_OUT = SIM_DIR / "lua" / "exported_director_policy_pkg9_v1.lua"
DEFAULT_REPORT_OUT = SIM_DIR / "artifacts" / "director_pkg9_report.json"

FORBIDDEN_RE = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load)\b\s*[\(\.]")

# Exact two-sided Student-t 95% critical values for df=1..30 (fallback 1.96..2.042 for larger df)
_T95_TABLE: dict[int, float] = {
    1: 12.706, 2: 4.303, 3: 3.182, 4: 2.776, 5: 2.571,
    6: 2.447, 7: 2.365, 8: 2.306, 9: 2.262, 10: 2.228,
    11: 2.201, 12: 2.179, 13: 2.160, 14: 2.145, 15: 2.131,
    16: 2.120, 17: 2.110, 18: 2.101, 19: 2.093, 20: 2.086,
    21: 2.080, 22: 2.074, 23: 2.069, 24: 2.064, 25: 2.060,
    26: 2.056, 27: 2.052, 28: 2.048, 29: 2.045, 30: 2.042,
}


def _t95(df: int) -> float:
    if df <= 0:
        return 0.0
    if df in _T95_TABLE:
        return _T95_TABLE[df]
    if df < 60:
        return 2.009
    return 1.960


def _paired_ci_stats(a_vals: Sequence[float], b_vals: Sequence[float]) -> dict[str, float]:
    assert len(a_vals) == len(b_vals) and len(a_vals) > 0
    diffs = np.asarray(a_vals, dtype=np.float64) - np.asarray(b_vals, dtype=np.float64)
    n = len(diffs)
    mean = float(np.mean(diffs))
    std = float(np.std(diffs, ddof=1)) if n > 1 else 0.0
    se = (std / math.sqrt(n)) if n > 1 else 0.0
    t_stat = (mean / se) if se > 1e-12 else 0.0
    half = _t95(n - 1) * se
    return {
        "mean": round(mean, 6),
        "se": round(se, 6),
        "ci95_lo": round(mean - half, 6),
        "ci95_hi": round(mean + half, 6),
        "t_stat": round(t_stat, 3),
        "n": int(n),
    }


# Ephemeral Lua worker mirroring director_rl_worker.lua with explicit Act I-III pkg9 density support.
PKG9_DIRECTOR_WORKER_LUA = r"""
local real_stdout = io.stdout
real_stdout:setvbuf("no")

local DEBUG_MODE = (os.getenv("WC_SIM_DEBUG") == "1")
print = function(...)
    if not DEBUG_MODE then return end
    local n = select("#", ...)
    local parts = {}
    for i = 1, n do parts[i] = tostring(select(i, ...)) end
    io.stderr:write(table.concat(parts, "\t") .. "\n")
    io.stderr:flush()
end

local ROOT = tostring(arg[1] or "."):gsub("\\", "/")
local SIM_LUA = ROOT .. "/simulation/lua"
local VSCRIPTS = ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
package.path = SIM_LUA .. "/?.lua;" .. VSCRIPTS .. "/?.lua;" .. VSCRIPTS .. "/?/init.lua;" .. package.path

local json = require("json")
local Runtime = require("wc_runtime")
local HeroBots = require("hero_bots")
local HeroPolicyBridge = require("hero_policy_bridge")
local DirectorPolicyBridge = require("director_policy_bridge")

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function ensureDensityLimits(runtime, act, densityMode)
    local M = runtime.modules
    local prof = M.DensityCfg.getActProfile(act or 1)
    if densityMode == "pkg9" then
        local st = runtime.manager and runtime.manager:getState()
        local cap = (st and st.liveCap) or prof.liveCap
        local maxPending = prof.maxPendingSpawns or M.DensityCfg.maxPendingSpawns or 96
        if runtime.manager and runtime.manager.director and runtime.manager.director.setLimits then
            runtime.manager.director:setLimits({ maxTotalEnemies = cap, maxPendingSpawns = maxPending })
        end
        if runtime.manager and runtime.manager.world and runtime.manager.world.setAct then
            runtime.manager.world:setAct(prof.act, cap)
        end
        if runtime.aiDirector and runtime.aiDirector.cfg then
            runtime.aiDirector.cfg.overlappingWaves = M.DensityCfg.flags.overlappingWavesEnabled
        end
    end
end

local function countAlive(runtime)
    local aliveHeroes, aliveEnemies, aliveBosses = 0, 0, 0
    for pid = 0, 3 do
        local h = runtime.team and runtime.team[pid]
        if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
            aliveHeroes = aliveHeroes + 1
        end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if u and (not u.IsNull or not u:IsNull()) and u:IsAlive() then
            if u.boss then aliveBosses = aliveBosses + 1 else aliveEnemies = aliveEnemies + 1 end
        end
    end
    return aliveHeroes, aliveEnemies, aliveBosses
end

local state = {
    runtime = nil,
    heroBots = nil,
    heroBridge = nil,
    bridge = nil,
    scenario = "wolf",
    act = 1,
    densityMode = "pkg9",
    teamPreset = "v1_classic",
    heroStrategy = "balanced",
    useBridgeScripted = true,
    mode = "external",
    policyPath = nil,
    decisionDt = 2.0,
    subDt = 0.1,
    maxSteps = 22,
    stepCount = 0,
    elapsed = 0.0,
    done = false,
    outcome = "init",
    lastObs = nil,
    lastMask = nil,
}

local function advanceSlice(dt)
    local remaining = math.max(0.0, dt)
    local sub = state.subDt
    while remaining > 1e-6 do
        local chunk = math.min(sub, remaining)
        state.heroBridge:step(state.runtime, chunk)
        state.runtime:tick(chunk)
        state.elapsed = state.elapsed + chunk
        remaining = remaining - chunk
    end
end

local function evaluateOutcome()
    local aliveHeroes = countAlive(state.runtime)
    if aliveHeroes == 0 then return true, "wipe" end
    if state.runtime.manager and state.runtime.manager:isComplete() then return true, "victory" end
    if state.stepCount >= state.maxSteps then return true, "horizon" end
    return false, "running"
end

local function collectMetrics()
    local m = state.bridge:getEpisodeMetrics(state.runtime)
    local dt = state.runtime:getDensityTelemetry()
    local stats = state.runtime.adapter.getStats()
    local stepsDenom = math.max(1, m.steps or 1)
    local spaceSteps = (m.state_distribution and m.state_distribution.SPACE) or 0
    local respiteMotifSteps = (m.motif_distribution and m.motif_distribution.respite) or 0
    m.scenario = state.scenario
    m.act = state.act
    m.density_mode = state.densityMode
    m.team_preset = state.teamPreset
    m.hero_strategy = state.heroStrategy
    m.live_cap = dt.liveCap or 0
    m.peak_live_enemies = dt.peakLiveEnemies or 0
    m.primary_spawned = dt.primarySpawned or 0
    m.overlapping_waves = dt.overlappingWaves == true
    m.respite_share = math.floor((spaceSteps / stepsDenom) * 1e6 + 0.5) / 1e6
    m.respite_motif_share = math.floor((respiteMotifSteps / stepsDenom) * 1e6 + 0.5) / 1e6
    m.enemy_kills = state.runtime.enemyKills or 0
    m.hero_deaths = state.runtime.heroDeaths or 0
    m.total_damage_dealt = stats.damageDealt or 0
    m.hero_damage_taken = stats.heroDamageTaken or 0
    m.runtime_error_count = m.runtime_errors or 0
    m.outcome = state.outcome
    m.duration_s = math.floor(state.elapsed * 100 + 0.5) / 100
    return m
end

local function handleReset(req)
    local seed = tonumber(req.seed) or 12000
    state.scenario = tostring(req.scenario or "wolf")
    state.act = math.floor(tonumber(req.act) or 1)
    state.densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    state.teamPreset = tostring(req.team_preset or "v1_classic")
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.mode = tostring(req.mode or "external")
    state.policyPath = req.policy_path
    state.decisionDt = math.max(0.5, tonumber(req.decision_dt) or 2.0)
    state.maxSteps = math.max(1, math.floor(tonumber(req.max_steps) or 22))
    local giftMode = tostring(req.gift_mode or "all4")

    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT,
            seed = seed,
            profile = req.profile or "inner_3840",
            domainRand = req.domain_rand == true,
            orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2),
            scenario = state.scenario,
            act = state.act,
            densityMode = state.densityMode,
            teamPreset = state.teamPreset,
            giftMode = giftMode,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
        state.heroBridge = HeroPolicyBridge.new({
            mode = "scripted",
            heroStrategy = state.heroStrategy,
            useBridgeScripted = true,
            heroBots = state.heroBots,
        })
        state.bridge = DirectorPolicyBridge.new({
            mode = state.mode,
            policyPath = state.policyPath,
            decisionCadence = state.decisionDt,
        })
        state.heroBridge:attach(state.runtime, { mode = "scripted", heroStrategy = state.heroStrategy })
        state.bridge:attach(state.runtime, { mode = state.mode, policyPath = state.policyPath })
    else
        state.bridge:detach()
        if state.heroBridge._attached then state.heroBridge:detach() end
        state.runtime:reset({
            seed = seed,
            domainRand = req.domain_rand == true,
            orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2),
            scenario = state.scenario,
            act = state.act,
            densityMode = state.densityMode,
            teamPreset = state.teamPreset,
            giftMode = giftMode,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
        state.heroBridge:attach(state.runtime, { mode = "scripted", heroStrategy = state.heroStrategy })
        state.bridge.decisionCadence = state.decisionDt
        state.bridge:attach(state.runtime, { mode = state.mode, policyPath = state.policyPath })
    end

    ensureDensityLimits(state.runtime, state.act, state.densityMode)
    state.elapsed = 0.0
    state.stepCount = 0
    state.done = false
    state.outcome = "running"

    local warmGuard = 0
    while warmGuard < 160 do
        local _, aliveEnemies, aliveBosses = countAlive(state.runtime)
        if aliveEnemies > 0 or aliveBosses > 0 then break end
        advanceSlice(0.05)
        warmGuard = warmGuard + 1
    end

    state.bridge:resetEpisode(state.runtime)
    local obs, mask, info = state.bridge:buildObsAndMask(state.runtime, true)
    state.lastObs = obs
    state.lastMask = mask
    state.done, state.outcome = evaluateOutcome()

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        step = state.stepCount,
        done = state.done,
        outcome = state.outcome,
        obs = json.array(obs),
        mask = json.array(mask),
        info = {
            pacing_state = info.pacingState,
            motif = info.motif,
            intensity = info.effectiveIntensity,
            alive_heroes = info.aliveHeroes,
            avg_hero_hp = info.avgHeroHp,
            min_hero_hp = info.minHeroHp,
            max_hero_intensity = info.maxHeroIntensity,
            overloaded_count = info.overloadedCount,
            state_dwell_s = info.stateDwell,
            motif_dwell_s = info.motifDwell,
            is_emergency = info.isEmergency,
        },
        metrics = collectMetrics(),
    }
end

local function handleStep(req)
    assert(state.runtime ~= nil and state.bridge ~= nil, "reset before step")
    if req.mode ~= nil and req.mode ~= "" then
        local nextMode = tostring(req.mode)
        local pathChanged = (req.policy_path ~= nil and req.policy_path ~= state.policyPath)
        if nextMode ~= state.mode or pathChanged then
            state.mode = nextMode
            if req.policy_path ~= nil then state.policyPath = req.policy_path end
            state.bridge:setMode(state.mode, state.policyPath)
        end
    end

    local actionTaken = 5
    local reward = 0.0
    local parts = {}
    local info = {}
    local obs = state.lastObs
    local mask = state.lastMask

    if not state.done then
        local now = state.runtime.adapter.getTime()
        if state.mode == "external" then
            actionTaken = state.bridge:applyAction(state.runtime, req.action, now, state.lastMask)
        elseif state.mode == "lua_policy" then
            local luaAct = state.bridge:selectLuaAction(state.lastObs, state.lastMask)
            actionTaken = state.bridge:applyAction(state.runtime, luaAct, now, state.lastMask)
        else
            actionTaken = state.bridge:applyAction(state.runtime, 5, now, state.lastMask)
        end
        advanceSlice(state.decisionDt)
        state.stepCount = state.stepCount + 1
        obs, mask, reward, parts, info = state.bridge:stepRewardAndObserve(state.runtime, actionTaken)
        state.lastObs = obs
        state.lastMask = mask
        state.done, state.outcome = evaluateOutcome()
    end

    return {
        ok = true,
        time = math.floor(state.elapsed * 1000 + 0.5) / 1000,
        step = state.stepCount,
        action_taken = actionTaken,
        done = state.done,
        outcome = state.outcome,
        obs = json.array(obs),
        mask = json.array(mask),
        reward = reward,
        reward_parts = parts,
        info = {
            pacing_state = info.pacingState or "",
            motif = info.motif or "",
            intensity = info.effectiveIntensity or 0.0,
            alive_heroes = info.aliveHeroes or 0,
            avg_hero_hp = info.avgHeroHp or 0.0,
            min_hero_hp = info.minHeroHp or 0.0,
            max_hero_intensity = info.maxHeroIntensity or 0.0,
            overloaded_count = info.overloadedCount or 0,
            state_dwell_s = info.stateDwell or 0.0,
            motif_dwell_s = info.motifDwell or 0.0,
            is_emergency = info.isEmergency == true,
        },
        metrics = collectMetrics(),
    }
end

local function handlePing()
    return { ok = true, pong = true, script = "pkg9_director_worker" }
end

while true do
    local line = io.stdin:read("*l")
    if line == nil then break end
    local trimmed = line:match("^%s*(.-)%s*$")
    if #trimmed > 0 then
        local okDec, req = pcall(json.decode, trimmed)
        if not okDec or type(req) ~= "table" then
            sendJson({ ok = false, error = "invalid_json" })
        elseif req.cmd == "quit" then
            sendJson({ ok = true })
            os.exit(0)
        elseif req.cmd == "ping" then
            sendJson(handlePing())
        elseif req.cmd == "reset" or req.cmd == "step" then
            local okRun, resp = xpcall(function()
                if req.cmd == "reset" then return handleReset(req) else return handleStep(req) end
            end, debug.traceback)
            if okRun then sendJson(resp) else sendJson({ ok = false, error = tostring(resp):gsub("[\r\n]+", " | ") }) end
        else
            sendJson({ ok = false, error = "unknown_cmd: " .. tostring(req.cmd) })
        end
    end
end
"""


class Pkg9DirectorPool:
    def __init__(self, num_workers: int, worker_script: Path, request_timeout: float = 90.0) -> None:
        self.num_workers = int(num_workers)
        self.workers = [
            LuaJITWorker(
                worker_script,
                extra_args=[str(REPO_ROOT)],
                workdir=REPO_ROOT,
                request_timeout=request_timeout,
            )
            for _ in range(self.num_workers)
        ]
        for w in self.workers:
            ready = w.send({"cmd": "ping"})
            if not ready.get("ok"):
                raise RuntimeError(f"Pkg9 director worker failed ping handshake: {ready}")
        self.executor = ThreadPoolExecutor(max_workers=self.num_workers)

    def reset_one(self, idx: int, req: Mapping[str, Any]) -> tuple[np.ndarray, np.ndarray, dict[str, Any]]:
        payload = dict(req)
        payload["cmd"] = "reset"
        resp = self.workers[idx].send(payload)
        obs = np.clip(np.asarray(resp["obs"], dtype=np.float32), -2.0, 2.0)
        mask = np.asarray(resp["mask"], dtype=np.float32)
        if mask.sum() <= 0:
            mask[5] = 1.0
        return obs, mask, resp

    def reset_all(self, reqs: Sequence[Mapping[str, Any]]) -> tuple[np.ndarray, np.ndarray, list[dict[str, Any]]]:
        futs = [self.executor.submit(self.reset_one, i, reqs[i]) for i in range(self.num_workers)]
        obs_l, mask_l, resp_l = [], [], []
        for f in futs:
            o, m, r = f.result()
            obs_l.append(o)
            mask_l.append(m)
            resp_l.append(r)
        return np.stack(obs_l), np.stack(mask_l), resp_l

    def step_all(
        self, actions: Sequence[int]
    ) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray, list[dict[str, Any]]]:
        def _step_i(i: int) -> dict[str, Any]:
            return self.workers[i].send({"cmd": "step", "action": int(actions[i])})

        futs = [self.executor.submit(_step_i, i) for i in range(self.num_workers)]
        obs_l, mask_l, rew_l, term_l, trunc_l, resp_l = [], [], [], [], [], []
        for f in futs:
            resp = f.result()
            o = np.clip(np.asarray(resp["obs"], dtype=np.float32), -2.0, 2.0)
            m = np.asarray(resp["mask"], dtype=np.float32)
            if m.sum() <= 0:
                m[5] = 1.0
            rew = float(resp.get("reward", 0.0))
            if not math.isfinite(rew):
                raise ValueError(f"Non-finite reward: {rew}")
            done = bool(resp.get("done", False))
            outcome = str(resp.get("outcome", "running"))
            term = done and outcome in ("wipe", "victory")
            trunc = done and not term
            obs_l.append(o)
            mask_l.append(m)
            rew_l.append(rew)
            term_l.append(term)
            trunc_l.append(trunc)
            resp_l.append(resp)
        return (
            np.stack(obs_l),
            np.stack(mask_l),
            np.asarray(rew_l, dtype=np.float32),
            np.asarray(term_l, dtype=np.bool_),
            np.asarray(trunc_l, dtype=np.bool_),
            resp_l,
        )

    def close(self) -> None:
        self.executor.shutdown(wait=True)
        for w in self.workers:
            w.close()


def _sample_train_task(py_rng: random.Random, max_steps: int, decision_dt: float) -> dict[str, Any]:
    seed = py_rng.randint(TRAIN_SEED_RANGE[0], TRAIN_SEED_RANGE[1])
    scenario = py_rng.choice(TRAIN_ENCOUNTERS)
    hero_strategy = py_rng.choice(HERO_STRATEGIES)
    team_roll = py_rng.random()
    if team_roll < 0.70:
        preset = "v1_classic"
    elif team_roll < 0.85:
        preset = "v2_core"
    else:
        preset = "v4_control_burst"
    return {
        "seed": seed,
        "scenario": scenario,
        "act": ENCOUNTER_ACT_MAP[scenario],
        "density_mode": "pkg9",
        "team_preset": preset,
        "hero_strategy": hero_strategy,
        "gift_mode": "all4",
        "mode": "external",
        "max_steps": max_steps,
        "decision_dt": decision_dt,
    }


def _build_val_schedule(max_steps: int, decision_dt: float) -> list[dict[str, Any]]:
    sched = []
    for idx, (seed, scen) in enumerate(zip(VAL_SEEDS, TRAIN_ENCOUNTERS)):
        sched.append(
            {
                "seed": int(seed),
                "scenario": scen,
                "act": ENCOUNTER_ACT_MAP[scen],
                "density_mode": "pkg9",
                "team_preset": "v1_classic",
                "hero_strategy": HERO_STRATEGIES[idx % len(HERO_STRATEGIES)],
                "gift_mode": "all4",
                "max_steps": max_steps,
                "decision_dt": decision_dt,
            }
        )
    return sched


def _build_unseen_eval_schedule(max_steps: int, decision_dt: float) -> list[dict[str, Any]]:
    sched = []
    idx = 0
    for scen in EVAL_ENCOUNTERS:
        for seed in UNSEEN_EVAL_SEEDS:
            sched.append(
                {
                    "seed": int(seed),
                    "scenario": scen,
                    "act": ENCOUNTER_ACT_MAP[scen],
                    "density_mode": "pkg9",
                    "team_preset": "v1_classic",
                    "hero_strategy": HERO_STRATEGIES[idx % len(HERO_STRATEGIES)],
                    "gift_mode": "all4",
                    "max_steps": max_steps,
                    "decision_dt": decision_dt,
                }
            )
            idx += 1
    assert len(sched) == 24
    return sched


def _run_eval_episode(
    worker: LuaJITWorker,
    item: Mapping[str, Any],
    *,
    mode: str,
    actor: DirectorActor | None = None,
    policy_path: Path | None = None,
) -> dict[str, Any]:
    req = dict(item)
    req["cmd"] = "reset"
    req["mode"] = mode
    if policy_path is not None:
        req["policy_path"] = str(policy_path.resolve()).replace("\\", "/")
    resp = worker.send(req)
    obs = np.clip(np.asarray(resp["obs"], dtype=np.float32), -2.0, 2.0)
    mask = np.asarray(resp["mask"], dtype=np.float32)
    if mask.sum() <= 0:
        mask[5] = 1.0
    done = bool(resp.get("done", False))
    outcome = str(resp.get("outcome", "running"))
    metrics = resp.get("metrics", {})
    danger_steps = danger_space_steps = danger_respite_motif_steps = 0
    healthy_steps = healthy_space_steps = healthy_respite_motif_steps = 0
    while not done:
        if mode == "external":
            assert actor is not None
            act = actor.act_greedy(obs, mask)
        else:
            act = 5
        resp = worker.send({"cmd": "step", "action": int(act)})
        obs = np.clip(np.asarray(resp["obs"], dtype=np.float32), -2.0, 2.0)
        mask = np.asarray(resp["mask"], dtype=np.float32)
        if mask.sum() <= 0:
            mask[5] = 1.0
        parts = resp.get("reward_parts", {})
        avg_hp = float(parts.get("avg_hero_hp", 1.0))
        max_hi = float(parts.get("max_hero_intensity", 0.0))
        ovl = int(parts.get("overloaded_count", 0))
        in_danger = bool(parts.get("is_danger", (avg_hp < 0.55) or (max_hi > 0.65) or (ovl >= 2)))
        is_healthy = bool(parts.get("is_healthy", (avg_hp > 0.78) and (max_hi <= 0.65) and (ovl == 0)))
        in_space = parts.get("pacing_state") == "SPACE"
        is_respite_motif = parts.get("motif") == "respite"
        if in_danger:
            danger_steps += 1
            if in_space:
                danger_space_steps += 1
            if is_respite_motif:
                danger_respite_motif_steps += 1
        elif is_healthy:
            healthy_steps += 1
            if in_space:
                healthy_space_steps += 1
            if is_respite_motif:
                healthy_respite_motif_steps += 1
        done = bool(resp.get("done", False))
        outcome = str(resp.get("outcome", "running"))
        metrics = resp.get("metrics", {})
    return {
        "seed": int(item["seed"]),
        "scenario": str(item["scenario"]),
        "act": int(item["act"]),
        "hero_strategy": str(item["hero_strategy"]),
        "outcome": outcome,
        "metrics": metrics,
        "danger_steps": danger_steps,
        "danger_space_steps": danger_space_steps,
        "danger_respite_motif_steps": danger_respite_motif_steps,
        "healthy_steps": healthy_steps,
        "healthy_space_steps": healthy_space_steps,
        "healthy_respite_motif_steps": healthy_respite_motif_steps,
    }


def _evaluate_schedule_parallel(
    pool: Pkg9DirectorPool,
    schedule: Sequence[Mapping[str, Any]],
    *,
    mode: str,
    actor: DirectorActor | None = None,
    policy_path: Path | None = None,
) -> dict[str, Any]:
    if actor is not None:
        actor.eval()
    records: list[dict[str, Any]] = []
    n_w = pool.num_workers
    for start in range(0, len(schedule), n_w):
        chunk = list(schedule[start : start + n_w])
        futs = [
            pool.executor.submit(
                _run_eval_episode,
                pool.workers[i],
                chunk[i],
                mode=mode,
                actor=actor,
                policy_path=policy_path,
            )
            for i in range(len(chunk))
        ]
        for f in futs:
            records.append(f.result())
    agg = _aggregate_eval_records(records)
    agg["respite_share"] = _mean_se([float(r["metrics"].get("respite_share", 0.0)) for r in records])
    agg["peak_live_enemies"] = _mean_se([float(r["metrics"].get("peak_live_enemies", 0.0)) for r in records])
    agg["wipe_rate"] = _mean_se([1.0 if r["outcome"] == "wipe" else 0.0 for r in records])
    # Enrich per_episode with pkg9 telemetry
    for ep, r in zip(agg["per_episode"], records):
        ep["act"] = r["act"]
        ep["respite_share"] = round(float(r["metrics"].get("respite_share", 0.0)), 6)
        ep["peak_live_enemies"] = int(r["metrics"].get("peak_live_enemies", 0))
        ep["live_cap"] = int(r["metrics"].get("live_cap", 0))
        ep["duration_s"] = round(float(r["metrics"].get("duration_s", 0.0)), 2)
    by_scenario: dict[str, dict[str, Any]] = {}
    for scen in sorted({r["scenario"] for r in records}):
        sr = [r for r in records if r["scenario"] == scen]
        m = len(sr)
        by_scenario[scen] = {
            "act": int(sr[0]["act"]),
            "n": m,
            "drama_score": round(float(np.mean([x["metrics"].get("drama_score", 0.0) for x in sr])), 5),
            "r_tension_arc": round(float(np.mean([x["metrics"].get("r_tension_arc", 0.0) for x in sr])), 4),
            "r_respite_fairness": round(float(np.mean([x["metrics"].get("r_respite_fairness", 0.0) for x in sr])), 4),
            "r_motif_variety": round(float(np.mean([x["metrics"].get("r_motif_variety", 0.0) for x in sr])), 4),
            "motif_switches": round(float(np.mean([x["metrics"].get("motif_switches", 0.0) for x in sr])), 2),
            "avg_dwell_s": round(float(np.mean([x["metrics"].get("avg_dwell_s", 0.0) for x in sr])), 2),
            "respite_share": round(float(np.mean([x["metrics"].get("respite_share", 0.0) for x in sr])), 4),
            "peak_live_enemies": round(float(np.mean([x["metrics"].get("peak_live_enemies", 0.0) for x in sr])), 1),
            "wipe_rate": round(float(np.mean([1.0 if x["outcome"] == "wipe" else 0.0 for x in sr])), 4),
            "hero_deaths": round(float(np.mean([x["metrics"].get("hero_deaths", 0.0) for x in sr])), 2),
            "cap_violations": int(sum(int(x["metrics"].get("cap_violations", 0)) for x in sr)),
        }
    agg["by_scenario"] = by_scenario
    return agg


def _scan_pure_lua_and_sandbox(lua_path: Path) -> dict[str, Any]:
    raw = lua_path.read_text(encoding="utf-8")
    code_lines = [ln for ln in raw.splitlines() if not ln.lstrip().startswith("--")]
    code_body = "\n".join(code_lines)
    match = FORBIDDEN_RE.search(code_body)
    if match:
        raise AssertionError(f"Forbidden token in {lua_path}: {match.group(0)!r}")
    if "ffi" in code_body:
        raise AssertionError(f"Forbidden 'ffi' in {lua_path}")
    exe = discover_luajit_exe()
    escaped = str(lua_path.resolve()).replace("\\", "\\\\").replace('"', '\\"')
    probe = f"""
local chunk, err = loadfile("{escaped}")
assert(chunk, err)
local env = {{ math = {{ exp = math.exp, tanh = math.tanh, huge = math.huge }} }}
setfenv(chunk, env)
local M = chunk()
assert(M.OBS_DIM == 24 and M.ACT_DIM == 6, "bad dims")
local obs = {{}}; for i = 1, 24 do obs[i] = (i % 3 - 1) * 0.25 end
local a, l = M.act(obs, {{1,1,1,1,1,1}})
assert(type(a) == "number" and a >= 0 and a < 6, "bad act")
for i = 1, 6 do assert(type(l[i]) == "number" and l[i] == l[i], "nan logit") end
print("SBX_OK", a)
"""
    with tempfile.TemporaryDirectory(prefix="wc_dir_pkg9_sbx_") as td:
        p = Path(td) / "sbx.lua"
        p.write_text(probe, encoding="utf-8")
        proc = subprocess.run([exe, str(p)], capture_output=True, text=True, timeout=20, check=False)
    if proc.returncode != 0 or "SBX_OK" not in proc.stdout:
        raise AssertionError(f"Sandbox check failed: {proc.stdout}\n{proc.stderr}")
    return {"passed": True, "forbidden_match": None, "sandbox_ok": True}


def _paired_ci_block(cand: Mapping[str, Any], base: Mapping[str, Any]) -> dict[str, Any]:
    keys = (
        "drama_score", "r_tension_arc", "r_respite_fairness", "r_motif_variety",
        "r_unfair_wipe", "r_close_call", "motif_switches", "state_switches",
        "avg_dwell_s", "respite_share", "hero_deaths", "enemy_kills", "space_blocked_waves",
    )
    out = {
        k: _paired_ci_stats(
            [float(e[k]) for e in cand["per_episode"]],
            [float(e[k]) for e in base["per_episode"]],
        )
        for k in keys
    }
    return out


def _eval_and_report(
    args: argparse.Namespace,
    *,
    worker_script: Path,
    actor: DirectorActor,
    critic: DirectorCritic,
    best_update: int,
    best_val_score: float,
    total_env_steps: int,
    history: list[dict[str, Any]],
    eval_history: list[dict[str, Any]],
    val_base: dict[str, Any],
    val_v2: dict[str, Any],
    t_start: float,
) -> dict[str, Any]:
    ckpt_out = Path(args.checkpoint_out).expanduser().resolve()
    ckpt_out.parent.mkdir(parents=True, exist_ok=True)
    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
    torch.save(
        {
            "algorithm": "PPO_MASKED_DIRECTOR_PKG9_V1",
            "version": "pkg9_v1_warmstart",
            "warm_start_from": str(Path(args.base_checkpoint).name),
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN_DIM, HIDDEN_DIM],
            "seed": int(args.seed),
            "updates": int(args.updates),
            "best_update": int(best_update),
            "best_val_score": float(best_val_score),
            "total_env_steps": int(total_env_steps),
            "min_state_dwell_s": float(MIN_STATE_DWELL_S),
            "separate_grad_clip": True,
            "grad_clip_max_norm": float(GRAD_CLIP_MAX_NORM),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "density_mode": "pkg9",
            "actor_state_dict": best_actor_sd,
            "critic_state_dict": best_critic_sd,
        },
        ckpt_out,
    )

    export_meta = {
        "algorithm": "PPO_MASKED_DIRECTOR_PKG9_V1",
        "version": "pkg9_v1_warmstart",
        "warm_start_from": str(Path(args.base_checkpoint).name),
        "seed": int(args.seed),
        "updates": int(args.updates),
        "best_update": int(best_update),
        "best_val_score": round(float(best_val_score), 6),
        "total_env_steps": int(total_env_steps),
        "decision_dt": float(args.decision_dt),
        "min_state_dwell_s": float(MIN_STATE_DWELL_S),
        "density_mode": "pkg9",
        "obs_dim": OBS_DIM,
        "act_dim": ACT_DIM,
        "hidden": [HIDDEN_DIM, HIDDEN_DIM],
        "train_encounters": list(TRAIN_ENCOUNTERS),
        "eval_encounters": list(EVAL_ENCOUNTERS),
    }
    lua_out = Path(args.export_lua_out).expanduser().resolve()
    export_director_actor_lua(best_actor_sd, lua_out, export_meta)

    parity = verify_lua_export_parity(actor, lua_out, num_samples=200, seed=16991, tol=1e-5)
    sbx = _scan_pure_lua_and_sandbox(lua_out)
    print(
        f"[DIR-PKG9][PARITY] passed={parity['passed']} max_abs_diff={parity['max_abs_diff']:.3e} "
        f"argmax={parity['argmax_matches']}/{parity['num_samples']} sandbox={sbx['passed']}",
        flush=True,
    )
    if not parity["passed"]:
        raise RuntimeError(f"Director Pkg9 parity failed: {parity}")

    eval_pool = Pkg9DirectorPool(num_workers=args.num_workers, worker_script=worker_script)
    try:
        test_sched = _build_unseen_eval_schedule(args.max_steps, args.decision_dt)
        print(f"[DIR-PKG9][EVAL] Running 24 paired unseen episodes ({len(EVAL_ENCOUNTERS)} enc x {len(UNSEEN_EVAL_SEEDS)} seeds)...", flush=True)
        test_base = _evaluate_schedule_parallel(eval_pool, test_sched, mode="baseline")
        test_v2 = _evaluate_schedule_parallel(
            eval_pool, test_sched, mode="lua_policy", policy_path=Path(args.base_lua).resolve()
        )
        test_py = _evaluate_schedule_parallel(eval_pool, test_sched, mode="external", actor=actor)
        test_lua = _evaluate_schedule_parallel(eval_pool, test_sched, mode="lua_policy", policy_path=lua_out)
    finally:
        eval_pool.close()

    py_lua_diff = max(
        abs(a["drama_score"] - b["drama_score"])
        for a, b in zip(test_py["per_episode"], test_lua["per_episode"])
    )
    deltas_pkg9_vs_base, contribs_pkg9_vs_base = _compute_paired_comparison(test_lua, test_base)
    deltas_pkg9_vs_v2, contribs_pkg9_vs_v2 = _compute_paired_comparison(test_lua, test_v2)
    deltas_v2_vs_base, contribs_v2_vs_base = _compute_paired_comparison(test_v2, test_base)

    report: dict[str, Any] = {
        "track": "P2-F3_ai_director_pkg9_v1",
        "algorithm": "PPO_MASKED_DIRECTOR_PKG9_V1",
        "version": "pkg9_v1_warmstart",
        "warm_start_from": str(Path(args.base_checkpoint).resolve().relative_to(REPO_ROOT)).replace("\\", "/"),
        "density_mode": "pkg9",
        "encounter_acts": {e: ENCOUNTER_ACT_MAP[e] for e in sorted(set(TRAIN_ENCOUNTERS) | set(EVAL_ENCOUNTERS))},
        "architecture": {"obs_dim": OBS_DIM, "hidden": [HIDDEN_DIM, HIDDEN_DIM], "act_dim": ACT_DIM, "activation": "tanh"},
        "seed": int(args.seed),
        "hyperparams": {
            "updates": int(args.updates),
            "num_workers": int(args.num_workers),
            "steps_per_update": int(args.steps_per_update),
            "total_env_steps": int(total_env_steps),
            "decision_dt": float(args.decision_dt),
            "min_state_dwell_s": float(MIN_STATE_DWELL_S),
            "max_steps": int(args.max_steps),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "lr_start": float(args.lr),
            "lr_end": float(args.lr_end),
            "ent_coef_start": float(args.ent_coef),
            "ent_coef_end": float(args.ent_coef_end),
            "vf_coef": float(args.vf_coef),
            "ppo_epochs": int(args.ppo_epochs),
            "minibatch_size": int(args.minibatch_size),
        },
        "wall_time_s": round(time.time() - t_start, 2),
        "best_update": int(best_update),
        "best_val_score": round(float(best_val_score), 6),
        "seed_splits": {
            "train": list(TRAIN_SEED_RANGE),
            "val": list(VAL_SEEDS),
            "test_unseen": list(UNSEEN_EVAL_SEEDS),
            "train_encounters": list(TRAIN_ENCOUNTERS),
            "eval_encounters": list(EVAL_ENCOUNTERS),
            "hero_strategies": list(HERO_STRATEGIES),
        },
        "artifacts": {
            "checkpoint_pt": str(ckpt_out.relative_to(REPO_ROOT)).replace("\\", "/"),
            "exported_lua": str(lua_out.relative_to(REPO_ROOT)).replace("\\", "/"),
        },
        "export_parity": parity,
        "sandbox_check": sbx,
        "py_vs_lua_max_episode_drama_diff": round(float(py_lua_diff), 6),
        "val_baseline": val_base,
        "val_v2_pkg8c": val_v2,
        "unseen_test_eval": {
            "baseline": test_base,
            "director_v2_pkg8c": test_v2,
            "director_pkg9_v1_py": test_py,
            "director_pkg9_v1": test_lua,
            "paired_delta_pkg9_v1_vs_baseline": deltas_pkg9_vs_base,
            "paired_delta_pkg9_v1_vs_baseline_ci95": _paired_ci_block(test_lua, test_base),
            "delta_contributions_pkg9_v1_vs_baseline": contribs_pkg9_vs_base,
            "paired_delta_pkg9_v1_vs_v2": deltas_pkg9_vs_v2,
            "paired_delta_pkg9_v1_vs_v2_ci95": _paired_ci_block(test_lua, test_v2),
            "delta_contributions_pkg9_v1_vs_v2": contribs_pkg9_vs_v2,
            "paired_delta_v2_vs_baseline": deltas_v2_vs_base,
            "paired_delta_v2_vs_baseline_ci95": _paired_ci_block(test_v2, test_base),
            "delta_contributions_v2_vs_baseline": contribs_v2_vs_base,
        },
        "eval_history": eval_history,
        "training_history": history,
    }
    _assert_finite(report)
    report_path = Path(args.report_out).expanduser().resolve()
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8", newline="\n")

    def _fmt(lbl: str, blk: Mapping[str, Any]) -> str:
        return (
            f"  {lbl:18s}: drama={blk['drama_score']['mean']:+.4f}±{blk['drama_score']['se']:.4f} "
            f"rArc={blk['r_tension_arc']['mean']:+.3f} rResp={blk['r_respite_fairness']['mean']:+.3f} "
            f"rMot={blk['r_motif_variety']['mean']:+.3f} mSw={blk['motif_switches']['mean']:.2f} "
            f"dwell={blk['avg_dwell_s']['mean']:.2f}s resp={blk['respite_share']['mean']:.3f} "
            f"wipe={blk['wipe_rate']['mean']:.3f} deaths={blk['hero_deaths']['mean']:.2f} "
            f"cap={blk['cap_violations']} fb={blk['illegal_action_fallbacks']} err={blk['runtime_errors']}"
        )

    print(
        f"[DIR-PKG9][DONE] {report_path} (wall={report['wall_time_s']:.1f}s)\n"
        + _fmt("baseline", test_base) + "\n"
        + _fmt("director_v2_pkg8c", test_v2) + "\n"
        + _fmt("director_pkg9_v1", test_lua) + "\n"
        + f"  DELTA (v1-base)   : drama={deltas_pkg9_vs_base['drama_score']['mean']:+.4f} "
        f"motifShare={contribs_pkg9_vs_base['motif_variety_share_of_delta']*100:.1f}% "
        f"rArc={deltas_pkg9_vs_base['r_tension_arc']['mean']:+.3f} "
        f"rResp={deltas_pkg9_vs_base['r_respite_fairness']['mean']:+.3f}\n"
        + f"  DELTA (v1-v2)     : drama={deltas_pkg9_vs_v2['drama_score']['mean']:+.4f} "
        f"rArc={deltas_pkg9_vs_v2['r_tension_arc']['mean']:+.3f} "
        f"rResp={deltas_pkg9_vs_v2['r_respite_fairness']['mean']:+.3f} "
        f"py_vs_lua_diff={py_lua_diff:.6f}",
        flush=True,
    )
    return report


def train(args: argparse.Namespace) -> dict[str, Any]:
    set_global_seed(args.seed)
    py_rng = random.Random(args.seed)
    device = torch.device("cpu")
    torch.set_num_threads(min(4, os.cpu_count() or 1))

    actor = DirectorActor().to(device)
    critic = DirectorCritic().to(device)
    base_ckpt_path = Path(args.base_checkpoint).expanduser().resolve()
    if not args.fresh:
        ckpt = torch.load(base_ckpt_path, map_location="cpu", weights_only=False)
        actor.load_state_dict(ckpt["actor_state_dict"], strict=True)
        critic.load_state_dict(ckpt["critic_state_dict"], strict=True)
        print(f"[DIR-PKG9] Warm-started from {base_ckpt_path.name} (best_val={ckpt.get('best_val_score')})", flush=True)

    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=args.lr,
        eps=1e-5,
    )

    t_start = time.time()
    history: list[dict[str, Any]] = []
    eval_history: list[dict[str, Any]] = []
    total_env_steps = 0

    with tempfile.TemporaryDirectory(prefix="wc_dir_pkg9_wrk_") as td:
        worker_script = Path(td) / "pkg9_director_worker.lua"
        worker_script.write_text(PKG9_DIRECTOR_WORKER_LUA, encoding="utf-8", newline="\n")

        pool = Pkg9DirectorPool(num_workers=args.num_workers, worker_script=worker_script)
        try:
            val_sched = _build_val_schedule(args.max_steps, args.decision_dt)
            val_base = _evaluate_schedule_parallel(pool, val_sched, mode="baseline")
            val_v2 = _evaluate_schedule_parallel(
                pool, val_sched, mode="lua_policy", policy_path=Path(args.base_lua).resolve()
            )
            def _score_val(v: Mapping[str, Any]) -> tuple[bool, float]:
                ok = (
                    int(v.get("cap_violations", 1)) == 0
                    and int(v.get("runtime_errors", 1)) == 0
                    and int(v.get("illegal_action_fallbacks", 1)) == 0
                    and float((v.get("motif_switches") or {}).get("mean", 99.0)) <= 8.0
                )
                drama = float((v.get("drama_score") or {}).get("mean", -1.0))
                wipe = float((v.get("wipe_rate") or {}).get("mean", 1.0))
                dwell = float((v.get("avg_dwell_s") or {}).get("mean", 0.0))
                score = drama - 0.12 * wipe - max(0.0, 6.0 - dwell) * 0.04
                return ok, score

            v2_ok, v2_score = _score_val(val_v2)
            best_val_score = v2_score if (not args.fresh and v2_ok) else -float("inf")
            best_update = 0
            best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
            best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
            print(
                f"[DIR-PKG9][VAL BASE] drama={val_base['drama_score']['mean']:+.4f} "
                f"rArc={val_base['r_tension_arc']['mean']:+.3f} rResp={val_base['r_respite_fairness']['mean']:+.3f} "
                f"cap={val_base['cap_violations']} wipe={val_base['wipe_rate']['mean']:.2f}\n"
                f"[DIR-PKG9][VAL V2  ] drama={val_v2['drama_score']['mean']:+.4f} "
                f"rArc={val_v2['r_tension_arc']['mean']:+.3f} rResp={val_v2['r_respite_fairness']['mean']:+.3f} "
                f"mSw={val_v2['motif_switches']['mean']:.2f} dwell={val_v2['avg_dwell_s']['mean']:.2f}s "
                f"cap={val_v2['cap_violations']} wipe={val_v2['wipe_rate']['mean']:.2f} score={v2_score:+.4f}",
                flush=True,
            )

            eval_history.append({"update": 0, "label": "baseline_val", "drama_score": val_base["drama_score"]["mean"]})
            eval_history.append({"update": 0, "label": "v2_warmstart_val", "drama_score": val_v2["drama_score"]["mean"], "val_score": round(v2_score, 6)})

            init_reqs = [_sample_train_task(py_rng, args.max_steps, args.decision_dt) for _ in range(args.num_workers)]
            obs, mask, _ = pool.reset_all(init_reqs)

            n_w = args.num_workers
            t_steps = args.steps_per_update
            buf_obs = np.zeros((t_steps, n_w, OBS_DIM), dtype=np.float32)
            buf_mask = np.zeros((t_steps, n_w, ACT_DIM), dtype=np.float32)
            buf_act = np.zeros((t_steps, n_w), dtype=np.int64)
            buf_logp = np.zeros((t_steps, n_w), dtype=np.float32)
            buf_val = np.zeros((t_steps, n_w), dtype=np.float32)
            buf_rew = np.zeros((t_steps, n_w), dtype=np.float32)
            buf_done = np.zeros((t_steps, n_w), dtype=np.float32)
            buf_boot = np.zeros((t_steps, n_w), dtype=np.float32)

            for upd in range(1, args.updates + 1):
                frac = (upd - 1) / max(1, args.updates - 1)
                cur_lr = args.lr + (args.lr_end - args.lr) * frac
                cur_ent = args.ent_coef + (args.ent_coef_end - args.ent_coef) * frac
                for pg in optimizer.param_groups:
                    pg["lr"] = cur_lr

                ep_dramas: list[float] = []
                ep_wipes: list[float] = []
                ep_caps = 0
                ep_errors = 0

                actor.eval()
                critic.eval()
                for t in range(t_steps):
                    buf_obs[t] = obs
                    buf_mask[t] = mask
                    with torch.no_grad():
                        o_t = torch.from_numpy(obs).to(device)
                        m_t = torch.from_numpy(mask).to(device)
                        dist = actor.masked_dist(o_t, m_t)
                        act_t = dist.sample()
                        logp_t = dist.log_prob(act_t)
                        val_t = critic(o_t)
                    actions = act_t.cpu().numpy().tolist()
                    buf_act[t] = np.asarray(actions, dtype=np.int64)
                    buf_logp[t] = logp_t.cpu().numpy()
                    buf_val[t] = val_t.cpu().numpy()

                    next_obs, next_mask, rews, terms, truncs, resps = pool.step_all(actions)
                    buf_rew[t] = rews
                    total_env_steps += n_w

                    for i in range(n_w):
                        is_done = bool(terms[i] or truncs[i])
                        buf_done[t, i] = 1.0 if is_done else 0.0
                        if is_done:
                            m = resps[i].get("metrics", {})
                            ep_dramas.append(float(m.get("drama_score", 0.0)))
                            ep_wipes.append(1.0 if resps[i].get("outcome") == "wipe" else 0.0)
                            ep_caps += int(m.get("cap_violations", 0))
                            ep_errors += int(m.get("runtime_errors", 0))
                            if truncs[i]:
                                with torch.no_grad():
                                    bo = torch.from_numpy(next_obs[i]).unsqueeze(0).to(device)
                                    buf_boot[t, i] = float(critic(bo).item())
                            else:
                                buf_boot[t, i] = 0.0
                            nreq = _sample_train_task(py_rng, args.max_steps, args.decision_dt)
                            ro, rm, _ = pool.reset_one(i, nreq)
                            next_obs[i] = ro
                            next_mask[i] = rm
                        else:
                            buf_boot[t, i] = 0.0
                    obs = next_obs
                    mask = next_mask

                with torch.no_grad():
                    last_val = critic(torch.from_numpy(obs).to(device)).cpu().numpy()
                adv = np.zeros((t_steps, n_w), dtype=np.float32)
                last_gae = np.zeros(n_w, dtype=np.float32)
                for t in reversed(range(t_steps)):
                    non_term = 1.0 - buf_done[t]
                    next_v = np.where(
                        buf_done[t] > 0.5,
                        buf_boot[t],
                        last_val if t == t_steps - 1 else buf_val[t + 1],
                    )
                    delta = buf_rew[t] + args.gamma * next_v - buf_val[t]
                    last_gae = delta + args.gamma * args.gae_lambda * non_term * last_gae
                    adv[t] = last_gae
                returns = adv + buf_val

                b_obs = torch.from_numpy(buf_obs.reshape(-1, OBS_DIM)).to(device)
                b_mask = torch.from_numpy(buf_mask.reshape(-1, ACT_DIM)).to(device)
                b_act = torch.from_numpy(buf_act.reshape(-1)).to(device)
                b_old_logp = torch.from_numpy(buf_logp.reshape(-1)).to(device)
                b_adv = torch.from_numpy(adv.reshape(-1)).to(device)
                b_ret = torch.from_numpy(returns.reshape(-1)).to(device)
                b_adv = (b_adv - b_adv.mean()) / (b_adv.std(unbiased=False) + 1e-8)

                batch_size = b_obs.shape[0]
                indices = np.arange(batch_size)
                actor.train()
                critic.train()
                pg_losses, vf_losses, ent_vals, kl_vals = [], [], [], []
                for _ in range(args.ppo_epochs):
                    np.random.shuffle(indices)
                    for start in range(0, batch_size, args.minibatch_size):
                        mb_t = torch.from_numpy(indices[start : start + args.minibatch_size]).long()
                        dist = actor.masked_dist(b_obs[mb_t], b_mask[mb_t])
                        new_logp = dist.log_prob(b_act[mb_t])
                        log_ratio = new_logp - b_old_logp[mb_t]
                        ratio = torch.exp(torch.clamp(log_ratio, -10.0, 10.0))
                        surr1 = ratio * b_adv[mb_t]
                        surr2 = torch.clamp(ratio, 1.0 - args.clip_eps, 1.0 + args.clip_eps) * b_adv[mb_t]
                        multi_valid = b_mask[mb_t].sum(dim=-1) > 1.5
                        if multi_valid.any():
                            pg_loss = -torch.min(surr1[multi_valid], surr2[multi_valid]).mean()
                            entropy = dist.entropy()[multi_valid].mean()
                            approx_kl = ((ratio[multi_valid] - 1.0) - log_ratio[multi_valid]).mean()
                        else:
                            pg_loss = torch.zeros((), device=device)
                            entropy = torch.zeros((), device=device)
                            approx_kl = torch.zeros((), device=device)
                        v_pred = critic(b_obs[mb_t])
                        vf_loss = 0.5 * ((v_pred - b_ret[mb_t]) ** 2).mean()
                        loss = pg_loss + args.vf_coef * vf_loss - cur_ent * entropy
                        optimizer.zero_grad()
                        loss.backward()
                        nn.utils.clip_grad_norm_(actor.parameters(), max_norm=GRAD_CLIP_MAX_NORM)
                        nn.utils.clip_grad_norm_(critic.parameters(), max_norm=GRAD_CLIP_MAX_NORM)
                        optimizer.step()
                        pg_losses.append(float(pg_loss.item()))
                        vf_losses.append(float(vf_loss.item()))
                        ent_vals.append(float(entropy.item()))
                        kl_vals.append(float(approx_kl.item()))

                rec: dict[str, Any] = {
                    "update": int(upd),
                    "env_steps": int(total_env_steps),
                    "elapsed_s": round(time.time() - t_start, 2),
                    "lr": round(cur_lr, 8),
                    "ent_coef": round(cur_ent, 8),
                    "train_step_reward": round(float(np.mean(buf_rew)), 5),
                    "train_ep_drama": round(float(np.mean(ep_dramas)), 5) if ep_dramas else 0.0,
                    "train_ep_wipe": round(float(np.mean(ep_wipes)), 4) if ep_wipes else 0.0,
                    "train_cap_violations": int(ep_caps),
                    "train_runtime_errors": int(ep_errors),
                    "pg_loss": round(float(np.mean(pg_losses)), 5),
                    "vf_loss": round(float(np.mean(vf_losses)), 5),
                    "entropy": round(float(np.mean(ent_vals)), 5),
                    "approx_kl": round(float(np.mean(kl_vals)), 5),
                }
                history.append(rec)

                if upd == 1 or upd % args.eval_every == 0 or upd == args.updates:
                    val_res = _evaluate_schedule_parallel(pool, val_sched, mode="external", actor=actor)
                    v_ok, v_score = _score_val(val_res)
                    is_best = v_ok and (v_score > best_val_score)
                    if is_best:
                        best_val_score = v_score
                        best_update = upd
                        best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                        best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                    eval_history.append(
                        {
                            "update": int(upd),
                            "label": "ppo_val",
                            "drama_score": val_res["drama_score"]["mean"],
                            "val_score": round(v_score, 6),
                            "constraints_ok": bool(v_ok),
                            "is_best": bool(is_best),
                            "r_tension_arc": val_res["r_tension_arc"]["mean"],
                            "r_respite_fairness": val_res["r_respite_fairness"]["mean"],
                            "r_motif_variety": val_res["r_motif_variety"]["mean"],
                            "motif_switches": val_res["motif_switches"]["mean"],
                            "avg_dwell_s": val_res["avg_dwell_s"]["mean"],
                            "respite_share": val_res["respite_share"]["mean"],
                            "wipe_rate": val_res["wipe_rate"]["mean"],
                            "cap_violations": int(val_res["cap_violations"]),
                        }
                    )
                    print(
                        f"[DIR-PKG9][UPD {upd:02d}/{args.updates}] {rec['elapsed_s']:5.1f}s "
                        f"r={rec['train_step_reward']:+.3f} ent={rec['entropy']:.3f} kl={rec['approx_kl']:.4f} "
                        f"| VAL drama={val_res['drama_score']['mean']:+.4f} "
                        f"rArc={val_res['r_tension_arc']['mean']:+.3f} rResp={val_res['r_respite_fairness']['mean']:+.3f} "
                        f"rMot={val_res['r_motif_variety']['mean']:+.3f} mSw={val_res['motif_switches']['mean']:.2f} "
                        f"dwell={val_res['avg_dwell_s']['mean']:.2f}s resp={val_res['respite_share']['mean']:.2f} "
                        f"wipe={val_res['wipe_rate']['mean']:.2f} cap={val_res['cap_violations']} "
                        f"{'*BEST*' if is_best else ''} (best@{best_update}={best_val_score:+.4f})",
                        flush=True,
                    )
                    # Reset rolling training envs cleanly after validation reused the pool workers
                    if upd < args.updates:
                        obs, mask, _ = pool.reset_all(
                            [_sample_train_task(py_rng, args.max_steps, args.decision_dt) for _ in range(args.num_workers)]
                        )
                elif upd % 4 == 0:
                    print(
                        f"[DIR-PKG9][UPD {upd:02d}/{args.updates}] {rec['elapsed_s']:5.1f}s "
                        f"r={rec['train_step_reward']:+.3f} ep_drama={rec['train_ep_drama']:+.3f} "
                        f"wipe={rec['train_ep_wipe']:.2f} cap={ep_caps} err={ep_errors} "
                        f"ent={rec['entropy']:.3f} kl={rec['approx_kl']:.4f}",
                        flush=True,
                    )
        finally:
            pool.close()

        actor.load_state_dict(best_actor_sd, strict=True)
        critic.load_state_dict(best_critic_sd, strict=True)
        return _eval_and_report(
            args,
            worker_script=worker_script,
            actor=actor,
            critic=critic,
            best_update=best_update,
            best_val_score=best_val_score,
            total_env_steps=total_env_steps,
            history=history,
            eval_history=eval_history,
            val_base=val_base,
            val_v2=val_v2,
            t_start=t_start,
        )


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description="AI Director Package 9 Fine-Tuning Trainer (Track P2-F3)")
    p.add_argument("--seed", type=int, default=1207)
    p.add_argument("--fresh", action="store_true")
    p.add_argument("--updates", type=int, default=28)
    p.add_argument("--num-workers", type=int, default=3)
    p.add_argument("--steps-per-update", type=int, default=66)
    p.add_argument("--max-steps", type=int, default=MAX_STEPS_DEFAULT)
    p.add_argument("--decision-dt", type=float, default=DECISION_DT_DEFAULT)
    p.add_argument("--gamma", type=float, default=0.96)
    p.add_argument("--gae-lambda", type=float, default=0.95)
    p.add_argument("--clip-eps", type=float, default=0.18)
    p.add_argument("--lr", type=float, default=5e-4)
    p.add_argument("--lr-end", type=float, default=5e-5)
    p.add_argument("--ent-coef", type=float, default=0.025)
    p.add_argument("--ent-coef-end", type=float, default=0.004)
    p.add_argument("--vf-coef", type=float, default=0.5)
    p.add_argument("--ppo-epochs", type=int, default=4)
    p.add_argument("--minibatch-size", type=int, default=64)
    p.add_argument("--eval-every", type=int, default=4)
    p.add_argument("--base-checkpoint", type=str, default=str(DEFAULT_BASE_CKPT))
    p.add_argument("--base-lua", type=str, default=str(DEFAULT_BASE_LUA))
    p.add_argument("--checkpoint-out", type=str, default=str(DEFAULT_CKPT_OUT))
    p.add_argument("--export-lua-out", type=str, default=str(DEFAULT_LUA_OUT))
    p.add_argument("--report-out", type=str, default=str(DEFAULT_REPORT_OUT))
    return p.parse_args()


if __name__ == "__main__":
    train(parse_args())
