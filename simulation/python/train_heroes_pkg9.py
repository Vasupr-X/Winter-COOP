"""Allied Heroes Package 9 Fine-Tuning Trainer & Unseen Evaluation (Track P2-F3).

Warm-starts from frozen 55-D Gen-3 checkpoint (`heroes_gen3_18hero_id_best.pt`) and fine-tunes
with CTDE MAPPO directly under Package 9 density (`densityMode="pkg9"`, Act I liveCap=80,
Act II liveCap=100) across:
  - Encounters: wolf (A1), ghost (A1), trolls (A1), ogre_duo (A1), bears (A2)
  - All 5 hero presets (18/18 heroes), extra weight on v1_classic (Puck) & ghost
  - Mixed opponents: baseline HordeAI and exported_horde_policy_gen3.lua
  - Survival-, wipe-avoidance-, kiting/repositioning-, and ally-rescue-focused reward shaping
    (never rewards raw ability cast counts!)

Exports zero-dependency pure-Lua `simulation/lua/exported_hero_policy_pkg9_v1.lua` (55-D, 10-D, 12-D gift)
and verifies:
  - PyTorch vs LuaJIT numerical parity (< 1e-5, 200/200 actor & draft argmax match)
  - Forbidden-token regex scan + restricted Lua sandbox execution
  - 55-D obs equivalence & legacy 44-D compatibility (via unmodified `rl_worker.lua`)
  - Exact `step_sync` behavioral parity (0.0 diff via unmodified `rl_worker.lua`)
  - Unseen paired-seed evaluation (`hero_pkg9_report.json`) across
    {v1_classic, v2_core, v4_control_burst} x {wolf, ghost, trolls, ogre_duo} x 4 unseen seeds
    = 48 episodes per mode across scripted_heroes, gen2_pkg8c, gen3_pkg8c, pkg9_v1, mixed_2pkg9_2scripted.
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
import re
import sys
import tempfile
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch

SCRIPT_DIR = Path(__file__).resolve().parent
SIM_DIR = SCRIPT_DIR.parent
REPO_ROOT = SIM_DIR.parent

if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from luajit_bridge import LuaJITWorker  # noqa: E402
from train_heroes_gen3 import (  # noqa: E402
    ALL_5_PRESETS,
    HERO_HIDDEN_V3,
    HERO_ORDER_18,
    OBS_DIM_LEGACY,
    OBS_DIM_V3,
    CentralHeroCriticV3,
    HeroActorV3,
    StepRecord,
    _check_v3_seed14_no_softlock,
    _collate_rollout,
    _extract_controlled_masks,
    _extract_controlled_obs_v3,
    _parse_global_obs,
    _parse_hero_mask,
    _parse_hero_obs_v3,
    export_hero_v3_policy_to_lua,
    ppo_update_heroes_v3,
    save_v3_checkpoint,
    scan_forbidden_tokens_and_sandbox,
    verify_hero_v3_python_lua_parity,
    verify_obs55_equivalence_and_legacy_compat,
    verify_step_sync_parity_v3,
)
from train_heroes_mappo import (  # noqa: E402
    ACT_DIM,
    DRAFT_FEAT_DIM,
    GLOBAL_DIM,
    TEAM_PRESETS,
    GiftDraftNet,
    _extract_draft_records,
    compute_gae_for_segment,
    reinforce_update_draft,
)
from winter_coop_env import HERO_STRATEGIES, _TRUNCATION_OUTCOMES  # noqa: E402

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

# Weighted curriculum emphasizing Act I high-lethality fights + Act II bears to prevent overfitting
TRAIN_SCENARIO_POOL: tuple[str, ...] = (
    "wolf", "wolf", "wolf",
    "ghost", "ghost", "ghost",
    "trolls", "trolls",
    "ogre_duo",
    "bears", "bears",
)
TRAIN_PRESET_POOL: tuple[str, ...] = (
    "v1_classic", "v1_classic", "v1_classic",
    "v2_core", "v2_core",
    "v4_control_burst", "v4_control_burst",
    "v3_magic_summon",
    "v5_skirmish",
)

EVAL_PRESETS: tuple[str, ...] = ("v1_classic", "v2_core", "v4_control_burst")
EVAL_SCENARIOS: tuple[str, ...] = ("wolf", "ghost", "trolls", "ogre_duo")

# Strictly disjoint seeds from Pkg8c (6600..6999), zero-shot (9101..9104), and Director Pkg9 (12000..16999)
TRAIN_SEED_BASE = 17000
VAL_CASES: tuple[tuple[int, str, str, str], ...] = (
    (18501, "v1_classic", "wolf", "baseline"),
    (18502, "v1_classic", "ghost", "gen3"),
    (18503, "v1_classic", "trolls", "baseline"),
    (18504, "v2_core", "wolf", "gen3"),
    (18505, "v2_core", "ghost", "baseline"),
    (18506, "v2_core", "bears", "gen3"),
    (18507, "v4_control_burst", "wolf", "baseline"),
    (18508, "v4_control_burst", "ghost", "gen3"),
    (18509, "v4_control_burst", "trolls", "baseline"),
)
UNSEEN_EVAL_SEEDS: tuple[int, ...] = (19101, 19102, 19103, 19104)  # 3 presets x 4 enc x 4 seeds = 48 ep/mode

DEFAULT_SIM_LUA = SIM_DIR / "lua"
DEFAULT_BASE_CKPT = SIM_DIR / "artifacts" / "generations" / "heroes_gen3_18hero_id_best.pt"
DEFAULT_HORDE_GEN2 = DEFAULT_SIM_LUA / "exported_horde_policy_gen2.lua"
DEFAULT_HORDE_GEN3 = DEFAULT_SIM_LUA / "exported_horde_policy_gen3.lua"
DEFAULT_HERO_GEN1 = DEFAULT_SIM_LUA / "exported_hero_policy.lua"
DEFAULT_HERO_GEN2 = DEFAULT_SIM_LUA / "exported_hero_policy_gen2.lua"
DEFAULT_HERO_GEN3 = DEFAULT_SIM_LUA / "exported_hero_policy_gen3.lua"
DEFAULT_CKPT_OUT = SIM_DIR / "artifacts" / "generations" / "heroes_pkg9_v1.pt"
DEFAULT_LUA_OUT = DEFAULT_SIM_LUA / "exported_hero_policy_pkg9_v1.lua"
DEFAULT_REPORT_OUT = SIM_DIR / "artifacts" / "hero_pkg9_report.json"

FORBIDDEN_RE = re.compile(
    r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load|getfenv|setfenv|coroutine)\b\s*[\(\.]"
)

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


def _assert_finite(obj: Any, path: str = "root") -> None:
    if isinstance(obj, bool) or obj is None or isinstance(obj, str):
        return
    if isinstance(obj, (int, float)):
        if not math.isfinite(float(obj)):
            raise ValueError(f"Non-finite number at {path}: {obj!r}")
        return
    if isinstance(obj, Mapping):
        for k, v in obj.items():
            _assert_finite(v, f"{path}.{k}")
        return
    if isinstance(obj, (list, tuple)):
        for i, v in enumerate(obj):
            _assert_finite(v, f"{path}[{i}]")


def _mean_se(values: Sequence[float]) -> dict[str, float]:
    arr = np.asarray(list(values), dtype=np.float64)
    n = len(arr)
    if n == 0:
        return {"mean": 0.0, "se": 0.0, "n": 0}
    mean = float(np.mean(arr))
    se = float(np.std(arr, ddof=1) / math.sqrt(n)) if n > 1 else 0.0
    return {"mean": round(mean, 5), "se": round(se, 5), "n": int(n)}


def _paired_ci_stats(a_vals: Sequence[float], b_vals: Sequence[float]) -> dict[str, float]:
    a = np.asarray(list(a_vals), dtype=np.float64)
    b = np.asarray(list(b_vals), dtype=np.float64)
    assert len(a) == len(b) and len(a) > 0
    d = a - b
    n = len(d)
    mean = float(np.mean(d))
    std = float(np.std(d, ddof=1)) if n > 1 else 0.0
    se = (std / math.sqrt(n)) if n > 1 else 0.0
    t_stat = (mean / se) if se > 1e-12 else 0.0
    half = _t95(n - 1) * se
    return {
        "mean": round(mean, 5),
        "se": round(se, 5),
        "ci95_lo": round(mean - half, 5),
        "ci95_hi": round(mean + half, 5),
        "t_stat": round(t_stat, 3),
        "n": int(n),
    }


def _clamp(v: float, lo: float, hi: float) -> float:
    if v < lo:
        return lo
    if v > hi:
        return hi
    return v


def compute_pkg9_shaped_reward(
    *,
    raw_metrics: Mapping[str, Any],
    o_prev: np.ndarray,
    o_curr: np.ndarray | None,
    alive_now: bool,
    outcome: str,
    live_enemies: int,
    deaths_this_step: int,
) -> tuple[float, float]:
    """Density-aware survival/kiting/rescue reward shaping. Never rewards raw ability cast counts.

    Returns (shaped_reward, raw_bridge_reward).
    """
    r_combat = float(raw_metrics.get("r_combat_progress", 0.0))
    r_surv = float(raw_metrics.get("r_survival_dodge", 0.0))
    r_team = float(raw_metrics.get("r_teamwork_role", 0.0))
    r_abil = float(raw_metrics.get("r_ability_usage", 0.0))
    raw_total = r_combat + r_surv + r_team + r_abil

    shaped = 0.90 * r_combat + 1.65 * r_surv + 1.40 * r_team + 1.60 * r_abil
    if not alive_now:
        shaped -= 0.40
    if outcome.lower() == "wipe":
        shaped -= 0.60

    if alive_now and o_curr is not None and live_enemies >= 20:
        hp_pct = float(o_prev[7])
        hp_delta = float(o_curr[7]) - hp_pct
        if hp_pct >= 0.45 and hp_delta >= -0.02:
            shaped += 0.03
        prev_dist = float(o_prev[31]) * 1350.0
        cur_dist = float(o_curr[31]) * 1350.0
        is_ranged = (float(o_prev[10]) * 800.0) >= 300.0
        if (hp_pct < 0.65 and prev_dist < 320.0) or (is_ranged and prev_dist < 340.0):
            sep_gain = _clamp((cur_dist - prev_dist) / 140.0, -1.0, 1.0)
            shaped += 0.10 * sep_gain
            if cur_dist < 190.0 and hp_pct < 0.45:
                shaped -= 0.08
        low_ally_hp = float(o_prev[28])
        if 0.0 < low_ally_hp < 0.45 and r_team > 0.10 and deaths_this_step == 0:
            shaped += 0.06

    shaped = _clamp(shaped, -3.0, 2.0)
    if not math.isfinite(shaped):
        shaped = 0.0
    return float(shaped), float(raw_total)


# Ephemeral Lua worker supporting explicit Act I-III pkg9 density + Puck/Chen/Boss read-only auditor.
PKG9_HERO_WORKER_LUA = r"""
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
local HordePolicyBridge = require("horde_policy_bridge")
local HeroPolicyBridge = require("hero_policy_bridge")
local GiftDraft = require("gift_draft")

local BOSS_SCENARIOS = {
    ogre_duo = true, boss_ogre_duo = true, treant = true, boss_treant = true,
    enigma = true, boss_enigma = true, razor = true, boss_razor = true,
    jakiro = true, boss_jakiro = true, ancient_apparition = true, boss_ancient_apparition = true,
    elder_titan = true, boss_elder_titan = true, mirror_copies = true, boss_mirror_copies = true,
}

local function sendJson(obj)
    real_stdout:write(json.encode(obj) .. "\n")
    real_stdout:flush()
end

local function isFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function round6(v)
    if not isFinite(v) then return 0.0 end
    return math.floor(v * 1e6 + 0.5) / 1e6
end

local function isValid(u)
    if u == nil then return false end
    if (type(u) == "userdata" or type(u) == "table") and u.IsNull then
        local ok, n = pcall(u.IsNull, u)
        return ok and not n
    end
    return true
end

local function isAlive(u)
    if not isValid(u) then return false end
    if u.IsAlive then
        local ok, a = pcall(u.IsAlive, u)
        return ok and a == true
    end
    return u._alive == true
end

local function getPos(u)
    if not isValid(u) or not u.GetAbsOrigin then return nil end
    local ok, p = pcall(u.GetAbsOrigin, u)
    if ok and p and isFinite(p.x) and isFinite(p.y) then
        return { x = p.x, y = p.y, z = isFinite(p.z) and p.z or 0 }
    end
    return nil
end

local function dist2D(a, b)
    if not a or not b then return 0.0 end
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    local d = math.sqrt(dx * dx + dy * dy)
    return isFinite(d) and d or 0.0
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
        if isAlive(runtime.team and runtime.team[pid]) then aliveHeroes = aliveHeroes + 1 end
    end
    local foes = (runtime.modules and runtime.modules.Arena and runtime.modules.Arena.foes) or {}
    for i = 1, #foes do
        local u = foes[i]
        if isAlive(u) then
            if u.boss then aliveBosses = aliveBosses + 1 else aliveEnemies = aliveEnemies + 1 end
        end
    end
    local pending = #((runtime.modules and runtime.modules.Arena and runtime.modules.Arena.pending) or {})
    return aliveHeroes, aliveEnemies, aliveBosses, pending
end

local function makeAuditor(runtime)
    local M = runtime.modules
    local BossImmunity = M.BossImmunity
    local aud = {
        puckOrbCasts = 0, puckJauntCasts = 0, puckJauntDisps = {}, pendingJaunts = {},
        chenTameAttempts = 0, chenTameLegal = 0, chenTameIllegalAttempts = 0,
        chenTameIllegalSucceeded = 0, chenTameLegalSucceeded = 0,
        trackedUnits = {}, bossCcBlocked = 0, bossCcLeaked = 0,
        origExecOrder = nil, origFilterMod = nil,
    }
    local function registerUnit(u)
        if not isValid(u) or not u.entindex then return end
        local idx = u:entindex()
        if aud.trackedUnits[idx] then return end
        local team = (u.GetTeamNumber and u:GetTeamNumber()) or 0
        if team ~= (DOTA_TEAM_BADGUYS or 3) then return end
        local tameable = BossImmunity and BossImmunity.isTameableByChen and BossImmunity.isTameableByChen(u, nil) or false
        aud.trackedUnits[idx] = {
            ent = u, initTeam = team,
            isBoss = (u.boss == true or (BossImmunity and BossImmunity.isBoss and BossImmunity.isBoss(u)) or false),
            isMirror = (u.wc == "mirror_copy"),
            tameableAtSpawn = tameable, countedTame = false,
        }
    end
    function aud:scanUnits()
        local all = (runtime.adapter and runtime.adapter.getUnits and runtime.adapter.getUnits()) or {}
        for i = 1, #all do
            local u = all[i]
            if isValid(u) then
                registerUnit(u)
                local idx = u.entindex and u:entindex()
                local rec = idx and aud.trackedUnits[idx]
                if rec and not rec.countedTame then
                    local curTeam = (u.GetTeamNumber and u:GetTeamNumber()) or rec.initTeam
                    local flipped = (u.wcTamed ~= nil) or (rec.initTeam == (DOTA_TEAM_BADGUYS or 3) and curTeam == (DOTA_TEAM_GOODGUYS or 2))
                    if flipped then
                        rec.countedTame = true
                        if rec.tameableAtSpawn and not rec.isBoss and not rec.isMirror then
                            aud.chenTameLegalSucceeded = aud.chenTameLegalSucceeded + 1
                        else
                            aud.chenTameIllegalSucceeded = aud.chenTameIllegalSucceeded + 1
                        end
                    end
                end
            end
        end
    end
    function aud:checkBossCcLeaks()
        local bosses = (runtime.manager and runtime.manager.bosses and runtime.manager.bosses:getBosses()) or {}
        for i = 1, #bosses do
            local u = bosses[i] and bosses[i].entity
            if isAlive(u) and u.FindAllModifiers then
                local mods = u:FindAllModifiers() or {}
                for j = 1, #mods do
                    local m = mods[j]
                    if m and (not m.IsNull or not m:IsNull()) then
                        local mName = m.GetName and m:GetName() or ""
                        local caster = m.GetCaster and m:GetCaster() or nil
                        if BossImmunity and BossImmunity.isBlockedModifier and BossImmunity.isBlockedModifier(mName, u, caster) then
                            aud.bossCcLeaked = aud.bossCcLeaked + 1
                        end
                    end
                end
            end
        end
    end
    function aud:flushPendingJaunts()
        local kept = {}
        for i = 1, #aud.pendingJaunts do
            local pj = aud.pendingJaunts[i]
            local pAfter = getPos(pj.unit)
            if pAfter and pj.before then
                local d = dist2D(pj.before, pAfter)
                if d > 1.0 or pj.ticks >= 2 then
                    aud.puckJauntDisps[#aud.puckJauntDisps + 1] = d
                else
                    pj.ticks = pj.ticks + 1
                    kept[#kept + 1] = pj
                end
            end
        end
        aud.pendingJaunts = kept
    end
    function aud:install()
        aud.origExecOrder = _G.ExecuteOrderFromTable
        _G.ExecuteOrderFromTable = function(order)
            local abName, unit, tgt = nil, nil, nil
            if type(order) == "table" then
                if order.Units then
                    local uidx = order.Units["0"] or order.Units[1]
                    if uidx and EntIndexToHScript then unit = EntIndexToHScript(uidx) end
                end
                if order.AbilityIndex and EntIndexToHScript then
                    local ab = EntIndexToHScript(order.AbilityIndex)
                    if isValid(ab) and ab.GetAbilityName then abName = ab:GetAbilityName() end
                end
                if not abName then abName = order.AbilityName end
                if order.TargetIndex and EntIndexToHScript then tgt = EntIndexToHScript(order.TargetIndex) end
            end
            local ot = order and order.OrderType
            local isCast = (ot == (DOTA_UNIT_ORDER_CAST_POSITION or 5)
                or ot == (DOTA_UNIT_ORDER_CAST_TARGET or 6)
                or ot == (DOTA_UNIT_ORDER_CAST_NO_TARGET or 8)
                or ot == (DOTA_UNIT_ORDER_CAST_TOGGLE or 9))
            local beforePos = nil
            if isCast and abName and (abName == "wc_jaunt" or abName == "puck_ethereal_jaunt") and isValid(unit) then
                beforePos = getPos(unit)
            end
            local res = aud.origExecOrder(order)
            if isCast and abName and res ~= false then
                if abName == "wc_orb" or abName == "puck_illusory_orb" then
                    aud.puckOrbCasts = aud.puckOrbCasts + 1
                elseif abName == "wc_jaunt" or abName == "puck_ethereal_jaunt" then
                    aud.puckJauntCasts = aud.puckJauntCasts + 1
                    if beforePos and isValid(unit) then
                        local afterNow = getPos(unit)
                        local d = afterNow and dist2D(beforePos, afterNow) or 0.0
                        if d > 1.0 then aud.puckJauntDisps[#aud.puckJauntDisps + 1] = d
                        else aud.pendingJaunts[#aud.pendingJaunts + 1] = { unit = unit, before = beforePos, ticks = 0 } end
                    end
                elseif abName == "wc_tame" or abName == "chen_holy_persuasion" then
                    aud.chenTameAttempts = aud.chenTameAttempts + 1
                    local okTame = tgt and BossImmunity and BossImmunity.isTameableByChen and (BossImmunity.isTameableByChen(tgt, unit) == true)
                    if okTame then aud.chenTameLegal = aud.chenTameLegal + 1
                    else aud.chenTameIllegalAttempts = aud.chenTameIllegalAttempts + 1 end
                end
            end
            return res
        end
        if BossImmunity and type(BossImmunity.filterModifierGained) == "function" then
            aud.origFilterMod = BossImmunity.filterModifierGained
            BossImmunity.filterModifierGained = function(ft)
                local allow = aud.origFilterMod(ft)
                local parent = (ft and ft.entindex_parent_const and EntIndexToHScript) and EntIndexToHScript(ft.entindex_parent_const) or nil
                if isValid(parent) and BossImmunity.isBoss and BossImmunity.isBoss(parent) and allow == false then
                    aud.bossCcBlocked = aud.bossCcBlocked + 1
                end
                return allow
            end
        end
    end
    function aud:uninstall()
        if aud.origExecOrder then _G.ExecuteOrderFromTable = aud.origExecOrder; aud.origExecOrder = nil end
        if aud.origFilterMod and BossImmunity then BossImmunity.filterModifierGained = aud.origFilterMod; aud.origFilterMod = nil end
    end
    function aud:summary()
        local tot, mx = 0.0, 0.0
        for i = 1, #aud.puckJauntDisps do
            local d = aud.puckJauntDisps[i]
            tot = tot + d
            if d > mx then mx = d end
        end
        return {
            puck_orb_casts = aud.puckOrbCasts,
            puck_jaunt_casts = aud.puckJauntCasts,
            puck_jaunt_total_disp = round6(tot),
            puck_jaunt_max_disp = round6(mx),
            chen_tame_attempts = aud.chenTameAttempts,
            chen_tame_legal = aud.chenTameLegal,
            chen_tame_illegal_attempts = aud.chenTameIllegalAttempts,
            chen_tame_legal_succeeded = aud.chenTameLegalSucceeded,
            chen_tame_illegal_succeeded = aud.chenTameIllegalSucceeded,
            boss_cc_blocked = aud.bossCcBlocked,
            boss_cc_leaked = aud.bossCcLeaked,
        }
    end
    return aud
end

local state = {
    runtime = nil, heroBots = nil, hordeBridge = nil, heroBridge = nil, aud = nil,
    scenario = "wolf", act = 1, densityMode = "pkg9", teamPreset = "v1_classic",
    heroes = nil, giftMode = "all4", heroStrategy = "balanced", domainRand = false,
    orderCadence = 0.2, maxTime = 35.0, decisionDt = 0.5,
    heroPolicyMode = "external", heroPolicyPath = nil,
    hordePolicyMode = "baseline", hordePolicyPath = nil,
    controlledHeroPids = nil, controlledBackend = "external",
    pendingDraft = {}, elapsed = 0.0, done = false, outcome = "init",
    prevDeaths = 0, lastProgressAt = 0.0, lastDmg = 0.0, lastKills = 0,
}

local function formatDraftEvent(ev)
    return ev
end

local function applyPendingDrafts(rawChoices)
    if not state.pendingDraft or next(state.pendingDraft) == nil then return end
    local choices = (type(rawChoices) == "table") and rawChoices or {}
    local ids = {}
    for hid in pairs(state.pendingDraft) do ids[#ids + 1] = hid end
    table.sort(ids)
    for i = 1, #ids do
        local hid = ids[i]
        local entry = state.pendingDraft[hid]
        local rawPick = choices[hid]
        if rawPick == nil then rawPick = choices[tostring(entry.pid)] end
        local c0 = tonumber(rawPick)
        if c0 == nil or c0 ~= c0 then
            c0 = (state.heroBridge and state.heroBridge:pickGift(entry.features)) or 0
        else
            c0 = math.floor(c0)
        end
        local c1 = math.max(1, math.min(#entry.offer, c0 + 1))
        GiftDraft.applyChoice(state.runtime, entry.pid, entry.offer, c1, entry.stage)
        state.pendingDraft[hid] = nil
    end
end

local function runInitialDraftStage()
    state.pendingDraft = {}
    local pendingList = {}
    if state.giftMode ~= "draft" then return pendingList end
    state.runtime.nextEncounterId = state.scenario
    state.runtime.nextIsBoss = (BOSS_SCENARIOS[state.scenario] == true)
    for pid = 0, 3 do
        local h = state.runtime.team and state.runtime.team[pid]
        local m = state.runtime.heroGifts and state.runtime.heroGifts[pid]
        if h and m and isValid(h) then
            local offer = GiftDraft.generateOffer(state.runtime, pid, 1)
            if #offer > 0 then
                local feats = {}
                for i = 1, #offer do
                    local f = offer[i].feat or GiftDraft.buildCandidateFeature(state.runtime, pid, offer[i], 1)
                    feats[i] = json.array(f)
                end
                local featsJson = json.array(feats)
                local hid = "h_" .. tostring(pid)
                local isExt = state.heroBridge ~= nil
                    and state.heroBridge:_isHeroControlled(pid)
                    and state.heroBridge:_heroBackend(pid) == "external"
                if isExt then
                    state.pendingDraft[hid] = { pid = pid, hid = hid, stage = 1, offer = offer, features = feats }
                    pendingList[#pendingList + 1] = { hero_id = hid, pid = pid, stage = 1, features = featsJson, candidates = featsJson }
                else
                    local c0 = (state.heroBridge and state.heroBridge:pickGift(feats)) or 0
                    GiftDraft.applyChoice(state.runtime, pid, offer, math.max(1, math.min(#offer, c0 + 1)), 1)
                end
            end
        end
    end
    return pendingList
end

local function advanceSlice(dt)
    local rem = math.max(0.0, dt)
    while rem > 1e-6 do
        local chunk = math.min(0.1, rem)
        state.heroBridge:step(state.runtime, chunk)
        state.runtime:tick(chunk)
        state.elapsed = state.elapsed + chunk
        if state.aud then
            state.aud:scanUnits()
            state.aud:checkBossCcLeaks()
            state.aud:flushPendingJaunts()
        end
        rem = rem - chunk
    end
end

local function evaluateOutcome()
    local rt = state.runtime
    local ah = countAlive(rt)
    if ah == 0 then return true, "wipe" end
    if rt.manager and rt.manager:isComplete() then return true, "victory" end
    if state.elapsed >= state.maxTime - 1e-6 then return true, "horizon" end
    local stats = rt.adapter.getStats()
    if (stats.damageDealt or 0) > state.lastDmg + 0.5 or (rt.enemyKills or 0) > state.lastKills then
        state.lastDmg = stats.damageDealt or 0
        state.lastKills = rt.enemyKills or 0
        state.lastProgressAt = state.elapsed
    end
    if (state.elapsed - state.lastProgressAt) >= 24.0 then return true, "softlock" end
    return false, "running"
end

local function collectMetrics(deathsThisStep)
    local hm = state.heroBridge:getEpisodeMetrics()
    local dt = state.runtime:getDensityTelemetry()
    local stats = state.runtime.adapter.getStats()
    local ah, ae, ab = countAlive(state.runtime)
    local audSum = state.aud and state.aud:summary() or {}
    hm.alive_heroes = ah
    hm.live_enemies = ae
    hm.live_bosses = ab
    hm.deaths_this_step = deathsThisStep or 0
    hm.live_cap = dt.liveCap or 0
    hm.peak_live_enemies = dt.peakLiveEnemies or 0
    hm.primary_spawned = dt.primarySpawned or 0
    hm.hero_deaths = state.runtime.heroDeaths or 0
    hm.enemy_kills = state.runtime.enemyKills or 0
    hm.total_damage_dealt = round6(stats.damageDealt or 0)
    hm.hero_damage_taken = round6(stats.heroDamageTaken or 0)
    hm.runtime_error_count = stats.runtimeErrors or 0
    hm.duration_s = round6(state.elapsed)
    hm.outcome = state.outcome
    hm.obs_dim = state.heroBridge:getObsDim()
    for k, v in pairs(audSum) do hm[k] = v end
    return hm
end

local function setupEpisode(req)
    local seed = tonumber(req.seed) or 17000
    state.scenario = tostring(req.scenario or "wolf")
    state.act = math.floor(tonumber(req.act) or 1)
    state.densityMode = (req.density_mode == "legacy") and "legacy" or "pkg9"
    state.teamPreset = tostring(req.team_preset or "v1_classic")
    state.heroes = (type(req.heroes) == "table" and #req.heroes > 0) and req.heroes or nil
    state.giftMode = tostring(req.gift_mode or "all4")
    state.heroStrategy = tostring(req.hero_strategy or "balanced")
    state.domainRand = req.domain_rand == true
    state.orderCadence = math.max(0.05, tonumber(req.order_cadence) or 0.2)
    state.maxTime = math.max(1.0, tonumber(req.max_time) or 35.0)
    state.decisionDt = math.max(0.1, tonumber(req.decision_dt) or 0.5)
    state.heroPolicyMode = tostring(req.hero_policy_mode or "external")
    state.heroPolicyPath = req.hero_policy_path
    state.hordePolicyMode = tostring(req.horde_policy_mode or "baseline")
    state.hordePolicyPath = req.horde_policy_path
    state.controlledHeroPids = (type(req.controlled_hero_pids) == "table") and req.controlled_hero_pids or { 0, 1, 2, 3 }
    state.controlledBackend = tostring(req.controlled_backend or ((state.heroPolicyMode == "external") and "external" or "lua_policy"))

    if state.aud then state.aud:uninstall(); state.aud = nil end
    if not state.runtime then
        state.runtime = Runtime.create({
            repoRoot = ROOT, seed = seed, profile = req.profile or "inner_3840",
            domainRand = state.domainRand, orderCadence = state.orderCadence,
            scenario = state.scenario, act = state.act, densityMode = state.densityMode,
            teamPreset = state.teamPreset, heroes = state.heroes, giftMode = state.giftMode,
        })
        state.heroBots = HeroBots.new({ strategy = state.heroStrategy })
        state.hordeBridge = HordePolicyBridge.new({
            mode = state.hordePolicyMode, policyPath = state.hordePolicyPath, syncMode = "live_decide", obsNoiseStd = 0.0,
        })
        state.hordeBridge:attach(state.runtime, { mode = state.hordePolicyMode, policyPath = state.hordePolicyPath, obsNoiseStd = 0.0 })
        state.heroBridge = HeroPolicyBridge.new({
            mode = state.heroPolicyMode, policyPath = state.heroPolicyPath, syncMode = "live_decide",
            controlledHeroPids = state.controlledHeroPids, controlledBackend = state.controlledBackend,
            heroStrategy = state.heroStrategy, useBridgeScripted = true, obsNoiseStd = 0.0, heroBots = state.heroBots,
        })
        state.heroBridge:attach(state.runtime, {
            mode = state.heroPolicyMode, policyPath = state.heroPolicyPath,
            controlledHeroPids = state.controlledHeroPids, controlledBackend = state.controlledBackend,
            heroStrategy = state.heroStrategy, obsMode = "v3_55", obsNoiseStd = 0.0,
        })
    else
        pcall(state.hordeBridge.detach, state.hordeBridge)
        pcall(state.heroBridge.detach, state.heroBridge)
        state.runtime:reset({
            seed = seed, domainRand = state.domainRand, orderCadence = state.orderCadence,
            scenario = state.scenario, act = state.act, densityMode = state.densityMode,
            teamPreset = state.teamPreset, heroes = state.heroes, giftMode = state.giftMode,
        })
        state.heroBots:reset({ strategy = state.heroStrategy })
        state.hordeBridge:attach(state.runtime, { mode = state.hordePolicyMode, policyPath = state.hordePolicyPath, obsNoiseStd = 0.0 })
        state.heroBridge:attach(state.runtime, {
            mode = state.heroPolicyMode, policyPath = state.heroPolicyPath,
            controlledHeroPids = state.controlledHeroPids, controlledBackend = state.controlledBackend,
            heroStrategy = state.heroStrategy, obsMode = "v3_55", obsNoiseStd = 0.0,
        })
    end
    ensureDensityLimits(state.runtime, state.act, state.densityMode)
    if req.audit == true then
        state.aud = makeAuditor(state.runtime)
        state.aud:install()
    end

    local pendingDraftList = runInitialDraftStage()
    if req.gift_choices and next(state.pendingDraft) ~= nil then
        applyPendingDrafts(req.gift_choices)
        pendingDraftList = {}
    end

    state.elapsed = 0.0
    state.done = false
    state.outcome = "running"
    state.prevDeaths = state.runtime.heroDeaths or 0
    state.lastProgressAt = 0.0
    state.lastDmg = 0.0
    state.lastKills = 0
    return pendingDraftList
end

local function handleReset(req)
    local pendingDraftList = setupEpisode(req)
    local warmGuard = 0
    while warmGuard < 160 do
        local _, ae, ab = countAlive(state.runtime)
        if ae > 0 or ab > 0 then break end
        advanceSlice(0.05)
        warmGuard = warmGuard + 1
    end
    state.done, state.outcome = evaluateOutcome()
    local pack = state.heroBridge:stepRewardAndCollect(state.runtime, { includeRewards = false, includeDeadThisStep = false })
    local resp = {
        ok = true, time = round6(state.elapsed), done = state.done, outcome = state.outcome,
        global_obs = pack.global_obs, agents = pack.agents, metrics = collectMetrics(0),
    }
    if #pendingDraftList > 0 then resp.pending_draft = json.array(pendingDraftList) end
    return resp
end

local function handleStep(req)
    if state.pendingDraft and next(state.pendingDraft) ~= nil then applyPendingDrafts(req.gift_choices) end
    if state.heroPolicyMode == "external" or (state.heroPolicyMode == "mixed" and state.controlledBackend == "external") then
        state.heroBridge:setExternalActions(req.actions or {})
    end
    local dt = tonumber(req.dt) or state.decisionDt
    local deathsBefore = state.runtime.heroDeaths or 0
    if not state.done then
        advanceSlice(math.max(0.05, dt))
        state.done, state.outcome = evaluateOutcome()
    end
    local deathsNow = state.runtime.heroDeaths or 0
    local deathsDelta = math.max(0, deathsNow - deathsBefore)
    local pack = state.heroBridge:stepRewardAndCollect(state.runtime, { includeRewards = true, includeDeadThisStep = true })
    return {
        ok = true, time = round6(state.elapsed), done = state.done, outcome = state.outcome,
        global_obs = pack.global_obs, agents = pack.agents, metrics = collectMetrics(deathsDelta),
    }
end

local function handleEvalPkg9(req)
    req.audit = true
    setupEpisode(req)
    local nextDecAt = state.decisionDt
    while not state.done do
        advanceSlice(0.1)
        if state.elapsed >= nextDecAt - 1e-6 then
            state.heroBridge:stepRewardAndCollect(state.runtime, { includeRewards = true })
            nextDecAt = nextDecAt + state.decisionDt
        end
        state.done, state.outcome = evaluateOutcome()
    end
    state.heroBridge:stepRewardAndCollect(state.runtime, { includeRewards = true })
    if state.aud then state.aud:flushPendingJaunts() end
    local m = collectMetrics(0)
    if state.aud then state.aud:uninstall(); state.aud = nil end
    return { ok = true, outcome = state.outcome, metrics = m }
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
            sendJson({ ok = true, pong = true })
        elseif req.cmd == "reset" or req.cmd == "step" or req.cmd == "eval_pkg9" then
            local okRun, resp = xpcall(function()
                if req.cmd == "reset" then return handleReset(req)
                elseif req.cmd == "step" then return handleStep(req)
                else return handleEvalPkg9(req) end
            end, debug.traceback)
            if okRun then sendJson(resp) else sendJson({ ok = false, error = tostring(resp):gsub("[\r\n]+", " | ") }) end
        else
            sendJson({ ok = false, error = "unknown_cmd: " .. tostring(req.cmd) })
        end
    end
end
"""


class Pkg9HeroPool:
    def __init__(self, num_workers: int, worker_script: Path, request_timeout: float = 120.0) -> None:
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
            pong = w.send({"cmd": "ping"})
            if not pong.get("ok"):
                raise RuntimeError(f"Pkg9 hero worker ping failed: {pong}")
        self.executor = ThreadPoolExecutor(max_workers=self.num_workers)

    def reset_subset(self, idxs: Sequence[int], cfgs: Sequence[Mapping[str, Any]]) -> dict[int, dict[str, Any]]:
        def _do(i: int, cfg: Mapping[str, Any]) -> dict[str, Any]:
            p = dict(cfg)
            p["cmd"] = "reset"
            return self.workers[i].send(p)

        futs = {i: self.executor.submit(_do, i, cfg) for i, cfg in zip(idxs, cfgs)}
        return {i: f.result() for i, f in futs.items()}

    def step_all(
        self,
        actions_list: Sequence[Mapping[str, int]],
        draft_choices: Sequence[Mapping[str, int] | None],
        dt: float,
    ) -> list[dict[str, Any]]:
        def _do(i: int) -> dict[str, Any]:
            p: dict[str, Any] = {"cmd": "step", "actions": dict(actions_list[i]), "dt": float(dt)}
            if draft_choices[i]:
                p["gift_choices"] = dict(draft_choices[i])
            return self.workers[i].send(p)

        futs = [self.executor.submit(_do, i) for i in range(self.num_workers)]
        return [f.result() for f in futs]

    def close(self) -> None:
        self.executor.shutdown(wait=True)
        for w in self.workers:
            w.close()


@dataclass
class HeroEpAcc:
    seed: int
    scenario: str
    preset: str
    outcome: str = "running"
    sim_time: float = 0.0
    raw_rew_sum: float = 0.0
    shaped_rew_sum: float = 0.0
    agent_steps: int = 0
    action_counts: list[int] = field(default_factory=lambda: [0] * ACT_DIM)
    draft_records: list[Any] = field(default_factory=list)
    metrics: dict[str, Any] = field(default_factory=dict)

    def record(self, resp: Mapping[str, Any], raw_rews: Sequence[float], shaped_rews: Sequence[float], acts: Mapping[str, int]) -> None:
        self.outcome = str(resp.get("outcome", self.outcome))
        self.sim_time = float(resp.get("time", self.sim_time))
        for rr, sr in zip(raw_rews, shaped_rews):
            self.raw_rew_sum += float(rr)
            self.shaped_rew_sum += float(sr)
            self.agent_steps += 1
        for a in acts.values():
            if 0 <= int(a) < ACT_DIM:
                self.action_counts[int(a)] += 1
        m = resp.get("metrics")
        if isinstance(m, Mapping):
            self.metrics = dict(m)

    def finalize(self) -> dict[str, Any]:
        denom = max(1, self.agent_steps)
        ac_tot = max(1, sum(self.action_counts))
        return {
            "seed": self.seed,
            "scenario": self.scenario,
            "preset": self.preset,
            "outcome": self.outcome,
            "wiped": 1.0 if self.outcome.lower() == "wipe" else 0.0,
            "victory": 1.0 if self.outcome.lower() == "victory" else 0.0,
            "duration_s": float(self.metrics.get("duration_s", self.sim_time)),
            "raw_mean_reward": self.raw_rew_sum / denom,
            "shaped_mean_reward": self.shaped_rew_sum / denom,
            "hero_deaths": float(self.metrics.get("hero_deaths", 0.0)),
            "enemy_kills": float(self.metrics.get("enemy_kills", 0.0)),
            "damage_dealt": float(self.metrics.get("total_damage_dealt", 0.0)),
            "ability_casts": float(self.metrics.get("ability_casts", 0.0)),
            "hazard_exposure": float(self.metrics.get("hazard_exposure_rate", 0.0)),
            "runtime_errors": int(self.metrics.get("runtime_error_count", 0)),
            "chen_illegal_succeeded": int(self.metrics.get("chen_tame_illegal_succeeded", 0)),
            "boss_cc_leaked": int(self.metrics.get("boss_cc_leaked", 0)),
            "action_counts": list(self.action_counts),
            "action_dist": [round(c / ac_tot, 4) for c in self.action_counts],
        }


def _sample_train_cfg(
    *,
    ep_id: int,
    horde_gen3: Path,
    max_time: float,
    decision_dt: float,
    rng: random.Random,
) -> dict[str, Any]:
    scenario = rng.choice(TRAIN_SCENARIO_POOL)
    preset = rng.choice(TRAIN_PRESET_POOL)
    strat = rng.choice(HERO_STRATEGIES)
    k = rng.choice((2, 4, 4, 4))
    controlled = sorted(rng.sample([0, 1, 2, 3], k))
    use_gen3_horde = (ep_id % 2 == 1)
    gift_mode = "all4" if (ep_id % 2 == 0) else "draft"
    cfg: dict[str, Any] = {
        "seed": TRAIN_SEED_BASE + ep_id,
        "scenario": scenario,
        "act": ENCOUNTER_ACT_MAP[scenario],
        "density_mode": "pkg9",
        "team_preset": preset,
        "heroes": list(TEAM_PRESETS[preset]),
        "gift_mode": gift_mode,
        "hero_strategy": strat,
        "domain_rand": True,
        "order_cadence": 0.2,
        "max_time": float(max_time),
        "decision_dt": float(decision_dt),
        "hero_policy_mode": "external" if k == 4 else "mixed",
        "controlled_hero_pids": controlled,
        "controlled_backend": "external",
        "horde_policy_mode": "lua_policy" if use_gen3_horde else "baseline",
    }
    if use_gen3_horde:
        cfg["horde_policy_path"] = str(horde_gen3.resolve()).replace("\\", "/")
    return cfg


def _run_validation_pkg9(
    pool: Pkg9HeroPool,
    *,
    actor: HeroActorV3 | None,
    draft_net: GiftDraftNet | None,
    hero_mode: str,
    hero_lua_path: Path | None,
    horde_gen3: Path,
    max_time: float,
    decision_dt: float,
) -> tuple[dict[str, Any], float]:
    if actor is not None:
        actor.eval()
    if draft_net is not None:
        draft_net.eval()

    rows: list[dict[str, Any]] = []
    n_w = pool.num_workers
    for start in range(0, len(VAL_CASES), n_w):
        chunk = list(VAL_CASES[start : start + n_w])
        idxs = list(range(len(chunk)))
        cfgs = []
        for seed, preset, scen, opp in chunk:
            c: dict[str, Any] = {
                "seed": int(seed),
                "scenario": scen,
                "act": ENCOUNTER_ACT_MAP[scen],
                "density_mode": "pkg9",
                "team_preset": preset,
                "heroes": list(TEAM_PRESETS[preset]),
                "gift_mode": "all4",
                "hero_strategy": "balanced",
                "domain_rand": False,
                "order_cadence": 0.2,
                "max_time": float(max_time),
                "decision_dt": float(decision_dt),
                "audit": True,
                "hero_policy_mode": hero_mode,
                "controlled_hero_pids": [0, 1, 2, 3],
                "controlled_backend": "external" if hero_mode == "external" else "lua_policy",
                "horde_policy_mode": "baseline" if opp == "baseline" else "lua_policy",
            }
            if opp == "gen3":
                c["horde_policy_path"] = str(horde_gen3.resolve()).replace("\\", "/")
            if hero_lua_path is not None and hero_mode == "lua_policy":
                c["hero_policy_path"] = str(hero_lua_path.resolve()).replace("\\", "/")
            cfgs.append(c)

        if hero_mode == "lua_policy":
            def _run_lua(i: int, cfg: Mapping[str, Any]) -> dict[str, Any]:
                p = dict(cfg)
                p["cmd"] = "eval_pkg9"
                return pool.workers[i].send(p)
            futs = [pool.executor.submit(_run_lua, i, cfg) for i, cfg in enumerate(cfgs)]
            for (seed, preset, scen, _opp), f in zip(chunk, futs):
                r = f.result()
                m = r["metrics"]
                ac_raw = m.get("action_counts") or {}
                ac = [int(round(float(ac_raw.get(str(k), ac_raw.get(k, 0))))) for k in range(ACT_DIM)]
                rows.append({
                    "seed": seed, "preset": preset, "scenario": scen, "outcome": r["outcome"],
                    "wiped": 1.0 if r["outcome"] == "wipe" else 0.0,
                    "hero_deaths": float(m.get("hero_deaths", 0.0)),
                    "enemy_kills": float(m.get("enemy_kills", 0.0)),
                    "damage_dealt": float(m.get("total_damage_dealt", 0.0)),
                    "raw_mean_reward": float(m.get("mean_reward", 0.0)),
                    "hazard_exposure": float(m.get("hazard_exposure_rate", 0.0)),
                    "runtime_errors": int(m.get("runtime_error_count", 0)),
                    "chen_illegal_succeeded": int(m.get("chen_tame_illegal_succeeded", 0)),
                    "boss_cc_leaked": int(m.get("boss_cc_leaked", 0)),
                    "action_counts": ac,
                })
        else:
            assert actor is not None
            resps = pool.reset_subset(idxs, cfgs)
            obs_w = {i: _extract_controlled_obs_v3(resps[i]) for i in idxs}
            mask_w = {i: _extract_controlled_masks(resps[i]) for i in idxs}
            done_w = {i: bool(resps[i].get("done", False)) for i in idxs}
            last_m = {i: dict(resps[i].get("metrics") or {}) for i in idxs}
            last_out = {i: str(resps[i].get("outcome", "running")) for i in idxs}
            act_cnt = {i: [0] * ACT_DIM for i in idxs}
            while not all(done_w.values()):
                active = [i for i in idxs if not done_w[i]]
                acts_by_i: dict[int, dict[str, int]] = {i: {} for i in active}
                fo, fm, fk = [], [], []
                for i in active:
                    for hid, ovec in obs_w[i].items():
                        fo.append(ovec)
                        fm.append(mask_w[i].get(hid, np.ones((ACT_DIM,), dtype=np.float32)))
                        fk.append((i, hid))
                if fo:
                    with torch.no_grad():
                        gt, _, _, _ = actor.get_action_and_log_prob(
                            torch.from_numpy(np.stack(fo, axis=0).astype(np.float32, copy=False)),
                            action_mask=torch.from_numpy(np.stack(fm, axis=0).astype(np.float32, copy=False)),
                            deterministic=True,
                        )
                    for (i, hid), aid in zip(fk, gt.tolist()):
                        acts_by_i[i][hid] = int(aid)
                        act_cnt[i][int(aid)] += 1

                def _step_i(i: int) -> dict[str, Any]:
                    return pool.workers[i].send({"cmd": "step", "actions": acts_by_i[i], "dt": float(decision_dt)})

                futs = {i: pool.executor.submit(_step_i, i) for i in active}
                for i, f in futs.items():
                    r = f.result()
                    last_m[i] = dict(r.get("metrics") or {})
                    last_out[i] = str(r.get("outcome", "running"))
                    if bool(r.get("done", False)):
                        done_w[i] = True
                    else:
                        obs_w[i] = _extract_controlled_obs_v3(r)
                        mask_w[i] = _extract_controlled_masks(r)
            for i, (seed, preset, scen, _opp) in zip(idxs, chunk):
                m = last_m[i]
                rows.append({
                    "seed": seed, "preset": preset, "scenario": scen, "outcome": last_out[i],
                    "wiped": 1.0 if last_out[i] == "wipe" else 0.0,
                    "hero_deaths": float(m.get("hero_deaths", 0.0)),
                    "enemy_kills": float(m.get("enemy_kills", 0.0)),
                    "damage_dealt": float(m.get("total_damage_dealt", 0.0)),
                    "raw_mean_reward": float(m.get("mean_reward", 0.0)),
                    "hazard_exposure": float(m.get("hazard_exposure_rate", 0.0)),
                    "runtime_errors": int(m.get("runtime_error_count", 0)),
                    "chen_illegal_succeeded": int(m.get("chen_tame_illegal_succeeded", 0)),
                    "boss_cc_leaked": int(m.get("boss_cc_leaked", 0)),
                    "action_counts": act_cnt[i],
                })

    ac_sum = [sum(r["action_counts"][k] for r in rows) for k in range(ACT_DIM)]
    ac_tot = max(1, sum(ac_sum))
    wipe_rate = float(np.mean([r["wiped"] for r in rows]))
    deaths = float(np.mean([r["hero_deaths"] for r in rows]))
    kills = float(np.mean([r["enemy_kills"] for r in rows]))
    dmg = float(np.mean([r["damage_dealt"] for r in rows]))
    rew = float(np.mean([r["raw_mean_reward"] for r in rows]))
    errs = int(sum(r["runtime_errors"] for r in rows))
    chen_bad = int(sum(r["chen_illegal_succeeded"] for r in rows))
    boss_leak = int(sum(r["boss_cc_leaked"] for r in rows))
    score = (1.0 - wipe_rate) * 0.55 - deaths * 0.12 + (dmg / 45000.0) * 0.30 + rew * 0.50
    summary = {
        "episodes": len(rows),
        "wipe_rate": round(wipe_rate, 4),
        "hero_deaths": round(deaths, 3),
        "enemy_kills": round(kills, 2),
        "damage_dealt": round(dmg, 1),
        "raw_mean_reward": round(rew, 5),
        "hazard_exposure": round(float(np.mean([r["hazard_exposure"] for r in rows])), 4),
        "runtime_errors": errs,
        "chen_illegal_succeeded": chen_bad,
        "boss_cc_leaked": boss_leak,
        "action_dist": [round(c / ac_tot, 3) for c in ac_sum],
        "val_score": round(score, 5),
    }
    if errs > 0 or chen_bad > 0 or boss_leak > 0:
        score -= 100.0
    return summary, score


def _build_eval_cases() -> list[dict[str, Any]]:
    cases = []
    idx = 0
    for preset in EVAL_PRESETS:
        for scen in EVAL_SCENARIOS:
            for seed in UNSEEN_EVAL_SEEDS:
                cases.append({
                    "ep_idx": idx,
                    "seed": int(seed),
                    "preset": preset,
                    "scenario": scen,
                    "act": ENCOUNTER_ACT_MAP[scen],
                    "mixed_pids": [0, 1] if (idx % 2 == 0) else [2, 3],
                })
                idx += 1
    assert len(cases) == 48
    return cases


def _run_unseen_mode(
    pool: Pkg9HeroPool,
    *,
    mode_name: str,
    cases: Sequence[Mapping[str, Any]],
    hero_gen2: Path,
    hero_gen3: Path,
    hero_pkg9: Path,
    max_time: float,
    decision_dt: float,
) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    n_w = pool.num_workers
    for start in range(0, len(cases), n_w):
        chunk = list(cases[start : start + n_w])
        reqs = []
        for c in chunk:
            r: dict[str, Any] = {
                "cmd": "eval_pkg9",
                "seed": int(c["seed"]),
                "scenario": str(c["scenario"]),
                "act": int(c["act"]),
                "density_mode": "pkg9",
                "team_preset": str(c["preset"]),
                "heroes": list(TEAM_PRESETS[str(c["preset"])]),
                "gift_mode": "all4",
                "hero_strategy": "balanced",
                "domain_rand": False,
                "order_cadence": 0.2,
                "max_time": float(max_time),
                "decision_dt": float(decision_dt),
                "horde_policy_mode": "baseline",
            }
            if mode_name == "scripted_heroes":
                r["hero_policy_mode"] = "scripted"
            elif mode_name == "gen2_pkg8c":
                r["hero_policy_mode"] = "lua_policy"
                r["hero_policy_path"] = str(hero_gen2.resolve()).replace("\\", "/")
            elif mode_name == "gen3_pkg8c":
                r["hero_policy_mode"] = "lua_policy"
                r["hero_policy_path"] = str(hero_gen3.resolve()).replace("\\", "/")
            elif mode_name == "pkg9_v1":
                r["hero_policy_mode"] = "lua_policy"
                r["hero_policy_path"] = str(hero_pkg9.resolve()).replace("\\", "/")
            elif mode_name == "mixed_2pkg9_2scripted":
                r["hero_policy_mode"] = "mixed"
                r["hero_policy_path"] = str(hero_pkg9.resolve()).replace("\\", "/")
                r["controlled_hero_pids"] = list(c["mixed_pids"])
                r["controlled_backend"] = "lua_policy"
            else:
                raise ValueError(f"Unknown eval mode: {mode_name}")
            reqs.append(r)

        futs = [pool.executor.submit(pool.workers[i].send, reqs[i]) for i in range(len(reqs))]
        for c, f in zip(chunk, futs):
            resp = f.result()
            m = resp["metrics"]
            ac_raw = m.get("action_counts") or {}
            ac = [int(round(float(ac_raw.get(str(k), ac_raw.get(k, 0))))) for k in range(ACT_DIM)]
            rows.append({
                "ep_idx": int(c["ep_idx"]),
                "seed": int(c["seed"]),
                "preset": str(c["preset"]),
                "scenario": str(c["scenario"]),
                "act": int(c["act"]),
                "outcome": str(resp["outcome"]),
                "wiped": 1.0 if str(resp["outcome"]) == "wipe" else 0.0,
                "victory": 1.0 if str(resp["outcome"]) == "victory" else 0.0,
                "duration_s": float(m.get("duration_s", 0.0)),
                "peak_live_enemies": int(m.get("peak_live_enemies", 0)),
                "live_cap": int(m.get("live_cap", 0)),
                "hero_deaths": float(m.get("hero_deaths", 0.0)),
                "enemy_kills": float(m.get("enemy_kills", 0.0)),
                "damage_dealt": float(m.get("total_damage_dealt", 0.0)),
                "ability_casts": float(m.get("ability_casts", 0.0)),
                "hazard_exposure": float(m.get("hazard_exposure_rate", 0.0)),
                "mean_reward": float(m.get("mean_reward", 0.0)),
                "obs_dim": int(m.get("obs_dim", 0)),
                "puck_orb_casts": int(m.get("puck_orb_casts", 0)),
                "puck_jaunt_casts": int(m.get("puck_jaunt_casts", 0)),
                "puck_jaunt_total_disp": float(m.get("puck_jaunt_total_disp", 0.0)),
                "puck_jaunt_max_disp": float(m.get("puck_jaunt_max_disp", 0.0)),
                "chen_tame_attempts": int(m.get("chen_tame_attempts", 0)),
                "chen_tame_legal": int(m.get("chen_tame_legal", 0)),
                "chen_tame_illegal_attempts": int(m.get("chen_tame_illegal_attempts", 0)),
                "chen_tame_legal_succeeded": int(m.get("chen_tame_legal_succeeded", 0)),
                "chen_tame_illegal_succeeded": int(m.get("chen_tame_illegal_succeeded", 0)),
                "boss_cc_blocked": int(m.get("boss_cc_blocked", 0)),
                "boss_cc_leaked": int(m.get("boss_cc_leaked", 0)),
                "runtime_errors": int(m.get("runtime_error_count", 0)),
                "action_counts": ac,
            })
    rows.sort(key=lambda x: x["ep_idx"])
    return rows


def _summarize_hero_mode(rows: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    ac_sum = [sum(int(r["action_counts"][k]) for r in rows) for k in range(ACT_DIM)]
    ac_tot = max(1, sum(ac_sum))
    puck_rows = [r for r in rows if r["preset"] == "v1_classic"]
    chen_rows = [r for r in rows if r["preset"] == "v4_control_burst"]
    by_preset: dict[str, Any] = {}
    for p in EVAL_PRESETS:
        pr = [r for r in rows if r["preset"] == p]
        by_preset[p] = {
            "n": len(pr),
            "wipe_rate": round(float(np.mean([r["wiped"] for r in pr])), 4),
            "hero_deaths": round(float(np.mean([r["hero_deaths"] for r in pr])), 3),
            "enemy_kills": round(float(np.mean([r["enemy_kills"] for r in pr])), 2),
            "damage_dealt": round(float(np.mean([r["damage_dealt"] for r in pr])), 1),
            "mean_reward": round(float(np.mean([r["mean_reward"] for r in pr])), 5),
        }
    by_scenario: dict[str, Any] = {}
    for sc in EVAL_SCENARIOS:
        sr = [r for r in rows if r["scenario"] == sc]
        by_scenario[sc] = {
            "n": len(sr),
            "wipe_rate": round(float(np.mean([r["wiped"] for r in sr])), 4),
            "hero_deaths": round(float(np.mean([r["hero_deaths"] for r in sr])), 3),
            "enemy_kills": round(float(np.mean([r["enemy_kills"] for r in sr])), 2),
            "damage_dealt": round(float(np.mean([r["damage_dealt"] for r in sr])), 1),
            "mean_reward": round(float(np.mean([r["mean_reward"] for r in sr])), 5),
        }
    return {
        "episodes": len(rows),
        "runtime_errors": int(sum(r["runtime_errors"] for r in rows)),
        "wipe_rate": _mean_se([r["wiped"] for r in rows]),
        "hero_deaths": _mean_se([r["hero_deaths"] for r in rows]),
        "enemy_kills": _mean_se([r["enemy_kills"] for r in rows]),
        "damage_dealt": _mean_se([r["damage_dealt"] for r in rows]),
        "ability_casts": _mean_se([r["ability_casts"] for r in rows]),
        "hazard_exposure": _mean_se([r["hazard_exposure"] for r in rows]),
        "mean_reward": _mean_se([r["mean_reward"] for r in rows]),
        "peak_live_enemies": _mean_se([r["peak_live_enemies"] for r in rows]),
        "action_distribution": [round(c / ac_tot, 4) for c in ac_sum],
        "puck_focus_v1_classic": {
            "n": len(puck_rows),
            "orb_casts_mean": round(float(np.mean([r["puck_orb_casts"] for r in puck_rows])), 3) if puck_rows else 0.0,
            "jaunt_casts_mean": round(float(np.mean([r["puck_jaunt_casts"] for r in puck_rows])), 3) if puck_rows else 0.0,
            "jaunt_total_disp_mean": round(float(np.mean([r["puck_jaunt_total_disp"] for r in puck_rows])), 1) if puck_rows else 0.0,
            "jaunt_max_disp_mean": round(float(np.mean([r["puck_jaunt_max_disp"] for r in puck_rows])), 1) if puck_rows else 0.0,
        },
        "chen_focus_v4_control_burst": {
            "n": len(chen_rows),
            "tame_attempts_total": int(sum(r["chen_tame_attempts"] for r in chen_rows)),
            "tame_legal_attempts_total": int(sum(r["chen_tame_legal"] for r in chen_rows)),
            "tame_illegal_attempts_total": int(sum(r["chen_tame_illegal_attempts"] for r in chen_rows)),
            "tame_legal_succeeded_mean": round(float(np.mean([r["chen_tame_legal_succeeded"] for r in chen_rows])), 3) if chen_rows else 0.0,
            "tame_illegal_succeeded_total": int(sum(r["chen_tame_illegal_succeeded"] for r in rows)),
        },
        "boss_cc_blocked_total": int(sum(r["boss_cc_blocked"] for r in rows)),
        "boss_cc_leaked_total": int(sum(r["boss_cc_leaked"] for r in rows)),
        "by_preset": by_preset,
        "by_scenario": by_scenario,
    }


def _check_pure_lua_forbidden(lua_path: Path) -> None:
    text = lua_path.read_text(encoding="utf-8")
    code_body = "\n".join(ln for ln in text.splitlines() if not ln.lstrip().startswith("--"))
    m = FORBIDDEN_RE.search(code_body)
    if m:
        raise AssertionError(f"Forbidden token in {lua_path}: {m.group(0)!r}")
    if "ffi" in code_body:
        raise AssertionError(f"Forbidden 'ffi' token in {lua_path}")


def train_and_eval(args: argparse.Namespace) -> dict[str, Any]:
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    torch.set_num_threads(min(4, os.cpu_count() or 1))

    base_ckpt_path = Path(args.base_checkpoint).expanduser().resolve()
    horde_gen2 = Path(args.horde_gen2_path).expanduser().resolve()
    horde_gen3 = Path(args.horde_gen3_path).expanduser().resolve()
    hero_gen1 = Path(args.hero_gen1_path).expanduser().resolve()
    hero_gen2 = Path(args.hero_gen2_path).expanduser().resolve()
    hero_gen3 = Path(args.hero_gen3_path).expanduser().resolve()
    for p in (base_ckpt_path, horde_gen2, horde_gen3, hero_gen1, hero_gen2, hero_gen3):
        if not p.is_file():
            raise FileNotFoundError(f"Required input missing: {p}")

    actor = HeroActorV3(obs_dim=OBS_DIM_V3, act_dim=ACT_DIM, hidden=HERO_HIDDEN_V3)
    critic = CentralHeroCriticV3(local_dim=OBS_DIM_V3, global_dim=GLOBAL_DIM, hidden=HERO_HIDDEN_V3)
    draft_net = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=32)

    base_ckpt = torch.load(base_ckpt_path, map_location="cpu", weights_only=False)
    actor.load_state_dict(base_ckpt.get("best_actor_state_dict") or base_ckpt["actor_state_dict"], strict=True)
    critic.load_state_dict(base_ckpt["critic_state_dict"], strict=True)
    draft_net.load_state_dict(base_ckpt.get("best_draft_state_dict") or base_ckpt["draft_state_dict"], strict=True)
    draft_baseline = float(base_ckpt.get("draft_baseline", 0.0))
    print(f"[HERO-PKG9] Warm-started 55-D model from {base_ckpt_path.name}", flush=True)

    optimizer = torch.optim.Adam(list(actor.parameters()) + list(critic.parameters()), lr=args.lr, eps=1e-5)
    draft_opt = torch.optim.Adam(draft_net.parameters(), lr=args.draft_lr, eps=1e-5)

    rng = random.Random(args.seed + 911)
    t_start = time.perf_counter()
    next_ep_id = 0
    total_env_steps = 0
    total_transitions = 0
    history: list[dict[str, Any]] = []
    val_history: list[dict[str, Any]] = []

    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
    best_draft_sd = {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()}
    best_update = 0
    best_val_score = -float("inf")

    with tempfile.TemporaryDirectory(prefix="wc_hero_pkg9_wrk_") as td:
        worker_script = Path(td) / "pkg9_hero_worker.lua"
        worker_script.write_text(PKG9_HERO_WORKER_LUA, encoding="utf-8", newline="\n")

        pool = Pkg9HeroPool(num_workers=args.num_workers, worker_script=worker_script)
        try:
            # Validation baseline for frozen Gen-3 warm-start
            val_gen3, val_gen3_score = _run_validation_pkg9(
                pool, actor=actor, draft_net=draft_net, hero_mode="external", hero_lua_path=None,
                horde_gen3=horde_gen3, max_time=args.eval_max_time, decision_dt=args.decision_dt,
            )
            best_val_score = val_gen3_score
            val_history.append({"update": 0, "label": "gen3_warmstart_val", **val_gen3})
            print(
                f"[HERO-PKG9][VAL GEN3] wipe={val_gen3['wipe_rate']:.2f} deaths={val_gen3['hero_deaths']:.2f} "
                f"dmg={val_gen3['damage_dealt']:.0f} rew={val_gen3['raw_mean_reward']:.4f} "
                f"score={val_gen3_score:.4f} acts={val_gen3['action_dist']}",
                flush=True,
            )

            def _init_workers():
                nonlocal next_ep_id
                cfgs = []
                for _ in range(args.num_workers):
                    cfgs.append(_sample_train_cfg(
                        ep_id=next_ep_id, horde_gen3=horde_gen3, max_time=args.max_time,
                        decision_dt=args.decision_dt, rng=rng,
                    ))
                    next_ep_id += 1
                resps = pool.reset_subset(list(range(args.num_workers)), cfgs)
                obs_w = [_extract_controlled_obs_v3(resps[w]) for w in range(args.num_workers)]
                mask_w = [_extract_controlled_masks(resps[w]) for w in range(args.num_workers)]
                glob_w = [_parse_global_obs(resps[w]) for w in range(args.num_workers)]
                live_w = [int((resps[w].get("metrics") or {}).get("live_enemies", 0)) for w in range(args.num_workers)]
                trajs: list[dict[str, list[StepRecord]]] = [{} for _ in range(args.num_workers)]
                accs: list[HeroEpAcc] = []
                p_dc: list[dict[str, int] | None] = []
                for w, cfg in enumerate(cfgs):
                    acc = HeroEpAcc(seed=cfg["seed"], scenario=cfg["scenario"], preset=cfg["team_preset"])
                    dc, drs = _extract_draft_records(resps[w], draft_net, deterministic=False)
                    acc.draft_records.extend(drs)
                    accs.append(acc)
                    p_dc.append(dc if dc else None)
                return obs_w, mask_w, glob_w, live_w, trajs, accs, p_dc

            obs_w, mask_w, glob_w, live_w, active_traj, ep_acc, pending_dc = _init_workers()

            for upd in range(1, args.updates + 1):
                u0 = time.perf_counter()
                frac = float(upd - 1) / float(max(1, args.updates - 1))
                ent_coef = args.ent_start + frac * (args.ent_end - args.ent_start)
                cur_lr = args.lr * (1.0 - 0.70 * frac)
                for pg in optimizer.param_groups:
                    pg["lr"] = cur_lr

                actor.eval()
                critic.eval()
                b_obs, b_mask, b_glob, b_act, b_lp, b_adv, b_ret, b_val = [], [], [], [], [], [], [], []
                completed_eps: list[dict[str, Any]] = []
                ep_draft_data: list[tuple[list[Any], float]] = []

                def _flush(w: int, hid: str, boot_val: float) -> None:
                    seg = active_traj[w].pop(hid, None)
                    if not seg:
                        return
                    advs, rets = compute_gae_for_segment(seg, bootstrap_value=boot_val, gamma=args.gamma, gae_lambda=args.gae_lambda)
                    for rec, a, rt in zip(seg, advs, rets):
                        b_obs.append(rec.obs)
                        b_mask.append(rec.mask)
                        b_glob.append(rec.global_obs)
                        b_act.append(rec.action)
                        b_lp.append(rec.log_prob)
                        b_adv.append(a)
                        b_ret.append(rt)
                        b_val.append(rec.value)

                for _ in range(args.steps_per_update):
                    fo, fm, fg, fk = [], [], [], []
                    for w in range(args.num_workers):
                        g = glob_w[w]
                        for hid, ovec in obs_w[w].items():
                            fo.append(ovec)
                            fm.append(mask_w[w].get(hid, np.ones((ACT_DIM,), dtype=np.float32)))
                            fg.append(g)
                            fk.append((w, hid))

                    acts_list: list[dict[str, int]] = [{} for _ in range(args.num_workers)]
                    pending: list[dict[str, tuple[np.ndarray, np.ndarray, np.ndarray, int, float, float, int]]] = [
                        {} for _ in range(args.num_workers)
                    ]
                    if fo:
                        with torch.no_grad():
                            at, lpt, _, _ = actor.get_action_and_log_prob(
                                torch.from_numpy(np.stack(fo, axis=0).astype(np.float32, copy=False)),
                                action_mask=torch.from_numpy(np.stack(fm, axis=0).astype(np.float32, copy=False)),
                                deterministic=False,
                            )
                            vt = critic(
                                torch.from_numpy(np.stack(fo, axis=0).astype(np.float32, copy=False)),
                                torch.from_numpy(np.stack(fg, axis=0).astype(np.float32, copy=False)),
                            )
                        for idx, (w, hid) in enumerate(fk):
                            aid = int(at[idx].item())
                            acts_list[w][hid] = aid
                            pending[w][hid] = (fo[idx], fm[idx], fg[idx], aid, float(lpt[idx].item()), float(vt[idx].item()), live_w[w])

                    dc_send = [pending_dc[w] for w in range(args.num_workers)]
                    pending_dc = [None for _ in range(args.num_workers)]
                    resps = pool.step_all(acts_list, dc_send, args.decision_dt)
                    total_env_steps += args.num_workers

                    trunc_keys, trunc_obs, trunc_glob = [], [], []
                    done_ws = []
                    for w in range(args.num_workers):
                        r = resps[w]
                        dc, drs = _extract_draft_records(r, draft_net, deterministic=False)
                        if dc:
                            pending_dc[w] = dc
                        if drs:
                            ep_acc[w].draft_records.extend(drs)
                        ep_done = bool(r.get("done", False))
                        outcome = str(r.get("outcome", "running"))
                        ep_trunc = ep_done and outcome.lower() in _TRUNCATION_OUTCOMES
                        next_glob = _parse_global_obs(r)
                        m = r.get("metrics") or {}
                        next_live = int(m.get("live_enemies", 0))
                        deaths_step = int(m.get("deaths_this_step", 0))
                        raw_agents = r.get("agents") or {}

                        raw_rews, shaped_rews = [], []
                        next_o_map, next_m_map = {}, {}
                        for hid, (op, mp, gp, ap, lpp, vp, prev_live) in pending[w].items():
                            ent = raw_agents.get(hid)
                            if ent is None:
                                active_traj[w].setdefault(hid, []).append(StepRecord(op, mp, gp, ap, lpp, 0.0, vp))
                                _flush(w, hid, 0.0)
                                continue
                            alive = bool(ent.get("alive", True))
                            o_curr = _parse_hero_obs_v3(ent, hid) if alive else None
                            comp = ent.get("metrics") or {}
                            s_rew, r_rew = compute_pkg9_shaped_reward(
                                raw_metrics=comp,
                                o_prev=op,
                                o_curr=o_curr,
                                alive_now=alive,
                                outcome=outcome,
                                live_enemies=max(prev_live, next_live),
                                deaths_this_step=deaths_step,
                            )
                            raw_rews.append(r_rew)
                            shaped_rews.append(s_rew)
                            active_traj[w].setdefault(hid, []).append(StepRecord(op, mp, gp, ap, lpp, s_rew, vp))
                            if not alive:
                                _flush(w, hid, 0.0)
                            elif ep_done:
                                if ep_trunc and o_curr is not None:
                                    trunc_keys.append((w, hid))
                                    trunc_obs.append(o_curr)
                                    trunc_glob.append(next_glob)
                                else:
                                    _flush(w, hid, 0.0)
                            elif o_curr is not None:
                                next_o_map[hid] = o_curr
                                next_m_map[hid] = _parse_hero_mask(ent, hid)

                        if not ep_done:
                            for hid in sorted(str(k) for k in raw_agents.keys()):
                                if hid in pending[w]:
                                    continue
                                ent = raw_agents[hid]
                                if isinstance(ent, Mapping) and bool(ent.get("alive", True)) and bool(ent.get("controlled", True)):
                                    next_o_map[hid] = _parse_hero_obs_v3(ent, hid)
                                    next_m_map[hid] = _parse_hero_mask(ent, hid)

                        ep_acc[w].record(r, raw_rews, shaped_rews, acts_list[w])
                        if ep_done:
                            done_ws.append(w)
                        else:
                            obs_w[w] = next_o_map
                            mask_w[w] = next_m_map
                            glob_w[w] = next_glob
                            live_w[w] = next_live

                    if trunc_keys:
                        with torch.no_grad():
                            tv = critic(
                                torch.from_numpy(np.stack(trunc_obs, axis=0).astype(np.float32, copy=False)),
                                torch.from_numpy(np.stack(trunc_glob, axis=0).astype(np.float32, copy=False)),
                            ).numpy()
                        for idx, (w, hid) in enumerate(trunc_keys):
                            _flush(w, hid, float(tv[idx]))

                    if done_ws:
                        r_cfgs = []
                        for w in done_ws:
                            for stale in list(active_traj[w].keys()):
                                _flush(w, stale, 0.0)
                            es = ep_acc[w].finalize()
                            completed_eps.append(es)
                            if ep_acc[w].draft_records:
                                out_bonus = 0.35 if es["victory"] > 0.5 else (-0.45 if es["wiped"] > 0.5 else 0.05)
                                d_ret = es["raw_mean_reward"] + out_bonus - 0.10 * es["hero_deaths"]
                                ep_draft_data.append((list(ep_acc[w].draft_records), float(d_ret)))
                            r_cfgs.append(_sample_train_cfg(
                                ep_id=next_ep_id, horde_gen3=horde_gen3, max_time=args.max_time,
                                decision_dt=args.decision_dt, rng=rng,
                            ))
                            next_ep_id += 1
                        r_resps = pool.reset_subset(done_ws, r_cfgs)
                        for w, cfg in zip(done_ws, r_cfgs):
                            rr = r_resps[w]
                            obs_w[w] = _extract_controlled_obs_v3(rr)
                            mask_w[w] = _extract_controlled_masks(rr)
                            glob_w[w] = _parse_global_obs(rr)
                            live_w[w] = int((rr.get("metrics") or {}).get("live_enemies", 0))
                            active_traj[w] = {}
                            acc = HeroEpAcc(seed=cfg["seed"], scenario=cfg["scenario"], preset=cfg["team_preset"])
                            dc, drs = _extract_draft_records(rr, draft_net, deterministic=False)
                            pending_dc[w] = dc if dc else None
                            acc.draft_records.extend(drs)
                            ep_acc[w] = acc

                # Tail bootstrap
                tk, to, tg = [], [], []
                for w in range(args.num_workers):
                    for hid, seg in list(active_traj[w].items()):
                        if not seg:
                            continue
                        o = obs_w[w].get(hid)
                        if o is None:
                            _flush(w, hid, 0.0)
                        else:
                            tk.append((w, hid))
                            to.append(o)
                            tg.append(glob_w[w])
                if tk:
                    with torch.no_grad():
                        tv = critic(
                            torch.from_numpy(np.stack(to, axis=0).astype(np.float32, copy=False)),
                            torch.from_numpy(np.stack(tg, axis=0).astype(np.float32, copy=False)),
                        ).numpy()
                    for idx, (w, hid) in enumerate(tk):
                        _flush(w, hid, float(tv[idx]))
                for w in range(args.num_workers):
                    active_traj[w].clear()

                batch = _collate_rollout(b_obs, b_mask, b_glob, b_act, b_lp, b_adv, b_ret, b_val)
                if batch is None or len(batch) == 0:
                    continue
                total_transitions += len(batch)

                ppo_stats = ppo_update_heroes_v3(
                    actor, critic, optimizer, batch,
                    clip_eps=args.clip_eps, vf_coef=args.vf_coef, ent_coef=ent_coef,
                    max_grad_norm=args.max_grad_norm, ppo_epochs=args.ppo_epochs, minibatch_size=args.minibatch_size,
                )
                draft_baseline, draft_loss = reinforce_update_draft(
                    draft_net, draft_opt, ep_draft_data, baseline=draft_baseline, ent_coef=0.01, max_grad_norm=args.max_grad_norm
                )

                tr_wipe = float(np.mean([e["wiped"] for e in completed_eps])) if completed_eps else None
                tr_deaths = float(np.mean([e["hero_deaths"] for e in completed_eps])) if completed_eps else None
                tr_rew = float(np.mean([e["raw_mean_reward"] for e in completed_eps])) if completed_eps else None
                rec = {
                    "update": int(upd),
                    "elapsed_s": round(time.perf_counter() - t_start, 2),
                    "update_s": round(time.perf_counter() - u0, 2),
                    "transitions": len(batch),
                    "lr": round(cur_lr, 6),
                    "ent_coef": round(ent_coef, 5),
                    "completed_episodes": len(completed_eps),
                    "train_wipe_rate": round(tr_wipe, 4) if tr_wipe is not None else None,
                    "train_hero_deaths": round(tr_deaths, 3) if tr_deaths is not None else None,
                    "train_raw_rew": round(tr_rew, 5) if tr_rew is not None else None,
                    "draft_loss": round(float(draft_loss), 4),
                    "ppo": ppo_stats,
                }
                history.append(rec)

                if upd == 1 or upd % 4 == 0 or upd == args.updates:
                    print(
                        f"[HERO-PKG9] upd {upd:02d}/{args.updates} | trans={len(batch):4d} ent={ppo_stats['entropy']:.3f} "
                        f"kl={ppo_stats['approx_kl']:.4f} ev={ppo_stats['explained_var']:+.2f} | "
                        f"eps={len(completed_eps)} wipe={tr_wipe} d={tr_deaths} rew={tr_rew} | t={rec['elapsed_s']:.1f}s",
                        flush=True,
                    )

                if upd % args.eval_every == 0 or upd == args.updates:
                    vs, vscore = _run_validation_pkg9(
                        pool, actor=actor, draft_net=draft_net, hero_mode="external", hero_lua_path=None,
                        horde_gen3=horde_gen3, max_time=args.eval_max_time, decision_dt=args.decision_dt,
                    )
                    is_best = vscore > best_val_score
                    if is_best:
                        best_val_score = vscore
                        best_update = upd
                        best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                        best_draft_sd = {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()}
                    val_history.append({"update": int(upd), "is_best": bool(is_best), **vs})
                    print(
                        f"[HERO-PKG9][VAL upd={upd:02d}] wipe={vs['wipe_rate']:.2f} deaths={vs['hero_deaths']:.2f} "
                        f"dmg={vs['damage_dealt']:.0f} rew={vs['raw_mean_reward']:.4f} score={vscore:.4f} "
                        f"acts={vs['action_dist']} {'*BEST*' if is_best else ''} (best@{best_update}={best_val_score:.4f})",
                        flush=True,
                    )
                    if upd < args.updates:
                        obs_w, mask_w, glob_w, live_w, active_traj, ep_acc, pending_dc = _init_workers()

            # Save best checkpoint & export pure Lua
            actor.load_state_dict(best_actor_sd, strict=True)
            draft_net.load_state_dict(best_draft_sd, strict=True)
            meta = {
                "algorithm": "MAPPO_CTDE_HERO_GIFT_PKG9_V1_55D",
                "version": "pkg9_v1_warmstart",
                "warm_start_from": str(base_ckpt_path.name),
                "density_mode": "pkg9",
                "seed": int(args.seed),
                "updates": int(args.updates),
                "best_update": int(best_update),
                "best_eval_score": round(float(best_val_score), 5),
                "obs_dim": OBS_DIM_V3,
                "global_dim": GLOBAL_DIM,
                "act_dim": ACT_DIM,
                "draft_feat_dim": DRAFT_FEAT_DIM,
                "hidden": list(HERO_HIDDEN_V3),
                "draft_hidden": 32,
                "train_scenarios": sorted(set(TRAIN_SCENARIO_POOL)),
                "eval_scenarios": list(EVAL_SCENARIOS),
                "team_presets": list(ALL_5_PRESETS),
                "hero_order_18": list(HERO_ORDER_18),
                "horde_opponents": ["baseline", "exported_horde_policy_gen3.lua"],
            }
            ckpt_out = save_v3_checkpoint(
                Path(args.checkpoint_out),
                actor=actor, critic=critic, draft_net=draft_net, draft_baseline=draft_baseline,
                metadata=meta, optimizer=optimizer, draft_optimizer=draft_opt,
                best_actor_sd=best_actor_sd, best_draft_sd=best_draft_sd,
            )
            lua_out = export_hero_v3_policy_to_lua(best_actor_sd, best_draft_sd, Path(args.export_lua_out), metadata=meta)
            _check_pure_lua_forbidden(lua_out)

            # Verification checks (numerical parity, sandbox, real rl_worker.lua 55-D & step_sync parity, seed 14)
            print("[HERO-PKG9] Verifying export parity, sandbox, 55-D compat, step_sync parity, seed 14...", flush=True)
            num_parity = verify_hero_v3_python_lua_parity(actor, draft_net, lua_out, num_samples=200, seed=19991, atol=1e-5)
            sbx = scan_forbidden_tokens_and_sandbox(lua_out)
            obs_compat = verify_obs55_equivalence_and_legacy_compat(gen1_path=hero_gen1, gen2_path=hero_gen2, gen3_path=lua_out)
            step_sync = verify_step_sync_parity_v3(actor=actor, draft_net=draft_net, gen3_path=lua_out, horde_gen2=horde_gen2)
            seed14 = _check_v3_seed14_no_softlock(gen3_path=lua_out, horde_gen2=horde_gen2)
            print(
                f"[HERO-PKG9][VERIFY] actor_diff={num_parity['max_abs_diff']:.3e} ({num_parity['argmax_matches']}/200) "
                f"draft_diff={num_parity['draft_max_abs_diff']:.3e} ({num_parity['draft_argmax_matches']}/200) "
                f"obs55_diff={obs_compat['obs55_py_vs_lua_max_abs_diff']} seed14={seed14['outcome']}",
                flush=True,
            )

            # Unseen paired-seed evaluation (48 episodes/mode x 5 modes = 240 episodes)
            eval_cases = _build_eval_cases()
            eval_modes = ("scripted_heroes", "gen2_pkg8c", "gen3_pkg8c", "pkg9_v1", "mixed_2pkg9_2scripted")
            raw_by_mode: dict[str, list[dict[str, Any]]] = {}
            summary_by_mode: dict[str, dict[str, Any]] = {}
            eval_t0 = time.perf_counter()
            for mn in eval_modes:
                mt0 = time.perf_counter()
                rows = _run_unseen_mode(
                    pool, mode_name=mn, cases=eval_cases,
                    hero_gen2=hero_gen2, hero_gen3=hero_gen3, hero_pkg9=lua_out,
                    max_time=args.eval_max_time, decision_dt=args.decision_dt,
                )
                raw_by_mode[mn] = rows
                summary_by_mode[mn] = _summarize_hero_mode(rows)
                sm = summary_by_mode[mn]
                print(
                    f"[HERO-PKG9][EVAL] {mn:22s} | wipe={sm['wipe_rate']['mean']*100:5.1f}% "
                    f"deaths={sm['hero_deaths']['mean']:.2f} dmg={sm['damage_dealt']['mean']:.0f} "
                    f"kills={sm['enemy_kills']['mean']:.1f} rew={sm['mean_reward']['mean']:.4f} "
                    f"chenBad={sm['chen_focus_v4_control_burst']['tame_illegal_succeeded_total']} "
                    f"err={sm['runtime_errors']} acts={sm['action_distribution']} t={time.perf_counter()-mt0:.1f}s",
                    flush=True,
                )
        finally:
            pool.close()

    def _pair(a: str, b: str) -> dict[str, dict[str, float]]:
        ar, br = raw_by_mode[a], raw_by_mode[b]
        return {
            k: _paired_ci_stats([float(x[k]) for x in ar], [float(x[k]) for x in br])
            for k in ("wiped", "hero_deaths", "damage_dealt", "enemy_kills", "ability_casts", "hazard_exposure", "mean_reward")
        }

    report: dict[str, Any] = {
        "track": "P2-F3_allied_heroes_pkg9_v1",
        "algorithm": "MAPPO_CTDE_HERO_GIFT_PKG9_V1_55D",
        "warm_start_from": str(base_ckpt_path.relative_to(REPO_ROOT)).replace("\\", "/"),
        "density_mode": "pkg9",
        "architecture": {
            "actor": f"{OBS_DIM_V3}->{HERO_HIDDEN_V3[0]}->{HERO_HIDDEN_V3[1]}->{ACT_DIM} (Tanh)",
            "critic": f"{OBS_DIM_V3 + GLOBAL_DIM}->{HERO_HIDDEN_V3[0]}->{HERO_HIDDEN_V3[1]}->1 (Tanh)",
            "draft": f"{DRAFT_FEAT_DIM}->32->1 (Tanh)",
            "obs_dim": OBS_DIM_V3,
            "act_dim": ACT_DIM,
            "hero_order_18": list(HERO_ORDER_18),
        },
        "reward_shaping": {
            "combat_weight": 0.90,
            "survival_dodge_weight": 1.65,
            "teamwork_role_weight": 1.40,
            "ability_impact_weight": 1.60,
            "extra_death_penalty": -0.40,
            "extra_wipe_penalty": -0.60,
            "crowd_hp_preservation_bonus": 0.03,
            "crowd_reposition_separation_scale": 0.10,
            "crowd_close_lowhp_penalty": -0.08,
            "ally_rescue_bonus": 0.06,
            "raw_ability_cast_count_reward": 0.0,
        },
        "training": {
            "seed": int(args.seed),
            "updates": int(args.updates),
            "steps_per_update": int(args.steps_per_update),
            "num_workers": int(args.num_workers),
            "max_time": float(args.max_time),
            "lr": float(args.lr),
            "draft_lr": float(args.draft_lr),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "total_env_steps": int(total_env_steps),
            "total_agent_transitions": int(total_transitions),
            "wall_time_s": round(time.perf_counter() - t_start, 2),
            "best_update": int(best_update),
            "best_val_score": round(float(best_val_score), 5),
            "checkpoint_pt": str(ckpt_out.relative_to(REPO_ROOT)).replace("\\", "/"),
            "exported_lua": str(lua_out.relative_to(REPO_ROOT)).replace("\\", "/"),
            "train_scenarios_weighted": list(TRAIN_SCENARIO_POOL),
            "train_presets_weighted": list(TRAIN_PRESET_POOL),
            "horde_opponents": ["baseline", "exported_horde_policy_gen3.lua"],
            "val_cases": [{"seed": s, "preset": p, "scenario": sc, "opp": o} for s, p, sc, o in VAL_CASES],
            "val_history": val_history,
            "history": history,
        },
        "verification": {
            "numerical_parity": num_parity,
            "forbidden_tokens_and_sandbox": sbx,
            "obs55_equivalence_and_legacy_compat": obs_compat,
            "step_sync_parity": step_sync,
            "v3_magic_summon_seed14_check": seed14,
        },
        "unseen_evaluation": {
            "unseen_seeds": list(UNSEEN_EVAL_SEEDS),
            "presets": list(EVAL_PRESETS),
            "scenarios": list(EVAL_SCENARIOS),
            "opponent": "baseline",
            "gift_mode": "all4",
            "max_time": float(args.eval_max_time),
            "episodes_per_mode": len(eval_cases),
            "total_episodes": len(eval_cases) * len(eval_modes),
            "wall_seconds": round(time.perf_counter() - eval_t0, 2),
            "summary": summary_by_mode,
            "paired_deltas": {
                "pkg9_v1_minus_scripted": _pair("pkg9_v1", "scripted_heroes"),
                "pkg9_v1_minus_gen3": _pair("pkg9_v1", "gen3_pkg8c"),
                "pkg9_v1_minus_gen2": _pair("pkg9_v1", "gen2_pkg8c"),
                "mixed_minus_scripted": _pair("mixed_2pkg9_2scripted", "scripted_heroes"),
                "gen3_minus_scripted": _pair("gen3_pkg8c", "scripted_heroes"),
            },
        },
    }
    _assert_finite(report)
    report_out = Path(args.report_out).expanduser().resolve()
    report_out.parent.mkdir(parents=True, exist_ok=True)
    report_out.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8", newline="\n")
    print(f"[HERO-PKG9][DONE] Saved {report_out} (total wall={time.perf_counter()-t_start:.1f}s)", flush=True)
    return report


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Allied Heroes Package 9 Fine-Tuning Trainer (Track P2-F3)")
    p.add_argument("--seed", type=int, default=2027)
    p.add_argument("--updates", type=int, default=24)
    p.add_argument("--steps-per-update", type=int, default=64)
    p.add_argument("--num-workers", type=int, default=3)
    p.add_argument("--max-time", type=float, default=35.0)
    p.add_argument("--eval-max-time", type=float, default=35.0)
    p.add_argument("--decision-dt", type=float, default=0.5)
    p.add_argument("--gamma", type=float, default=0.96)
    p.add_argument("--gae-lambda", type=float, default=0.95)
    p.add_argument("--clip-eps", type=float, default=0.15)
    p.add_argument("--vf-coef", type=float, default=0.5)
    p.add_argument("--ent-start", type=float, default=0.025)
    p.add_argument("--ent-end", type=float, default=0.004)
    p.add_argument("--max-grad-norm", type=float, default=0.5)
    p.add_argument("--lr", type=float, default=2.5e-4)
    p.add_argument("--draft-lr", type=float, default=1.5e-3)
    p.add_argument("--ppo-epochs", type=int, default=3)
    p.add_argument("--minibatch-size", type=int, default=128)
    p.add_argument("--eval-every", type=int, default=4)
    p.add_argument("--base-checkpoint", type=str, default=str(DEFAULT_BASE_CKPT))
    p.add_argument("--horde-gen2-path", type=str, default=str(DEFAULT_HORDE_GEN2))
    p.add_argument("--horde-gen3-path", type=str, default=str(DEFAULT_HORDE_GEN3))
    p.add_argument("--hero-gen1-path", type=str, default=str(DEFAULT_HERO_GEN1))
    p.add_argument("--hero-gen2-path", type=str, default=str(DEFAULT_HERO_GEN2))
    p.add_argument("--hero-gen3-path", type=str, default=str(DEFAULT_HERO_GEN3))
    p.add_argument("--checkpoint-out", type=str, default=str(DEFAULT_CKPT_OUT))
    p.add_argument("--export-lua-out", type=str, default=str(DEFAULT_LUA_OUT))
    p.add_argument("--report-out", type=str, default=str(DEFAULT_REPORT_OUT))
    return p.parse_args()


if __name__ == "__main__":
    train_and_eval(parse_args())
