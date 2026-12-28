"""Gen-3 18-Hero Identity-Aware Allied Hero CTDE MAPPO Trainer & 12x5 Evaluation Suite.

Addresses the Stage 6B basis collision (M4) where 18 heroes were aliased onto 7 slots
by introducing lossless 55-D hero identity observations (OBS_DIM_V3 = 55):
  - heroes 1..7  (sven..bounty_hunter) -> obs[0..6]   (Lua 1..7)
  - heroes 8..18 (lich..silencer)      -> obs[44..54] (Lua 45..55), obs[0..6] = 0.0
  - obs[7..43] (Lua 8..44) identical to the 44-D contract

Architecture:
  - HeroActorV3:        55 -> 96 -> 96 -> 10 (Tanh, orthogonal init, strict 10-action mask)
  - CentralHeroCriticV3: 65 ([55 || 10]) -> 96 -> 96 -> 1 (Tanh, orthogonal init)
  - GiftDraftNet:       12 -> 32 -> 1 (Tanh, length- & hero-count-normalized REINFORCE)

Trains across ALL 5 team presets (18/18 active beta heroes) and ALL 12 scenarios
(9 normal + 3 bosses: ogre_duo, enigma, razor) against a diverse Horde opponent mix
(baseline, exported_horde_policy_gen2.lua, exported_horde_policy_gen3.lua) with
Domain Randomization, 3x3 Gift Draft, independent actor & critic gradient clipping (0.5),
and entropy annealing (0.030 -> 0.006).

Exports zero-dependency pure Lua ``simulation/lua/exported_hero_policy_gen3.lua`` and
runs:
  - Numerical parity (< 1e-5 max_abs_diff, 200/200 actor & draft argmax parity)
  - Forbidden-token regex scan + restricted Lua sandbox load/inference test
  - 18-hero Python vs Lua 55-D observation equivalence (0.0 diff)
  - Legacy Gen-1 & Gen-2 44-D backwards compatibility check
  - Exact step_sync Python-vs-Lua trajectory parity (0.0 diff)
  - v3_magic_summon seed 14 trolls softlock regression check
  - Disjoint 12x5 unseen evaluation (seeds 6900..6911, 60 eps/mode = 240 total eps)

Writes ``simulation/artifacts/hero_gen3_report.json``.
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
import subprocess
import sys
import tempfile
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical
import torch.nn.functional as F

THIS_DIR = Path(__file__).resolve().parent
if str(THIS_DIR) not in sys.path:
    sys.path.insert(0, str(THIS_DIR))

from export_policy_lua import _fmt_float, _format_lua_array_1d, _format_lua_value
from luajit_bridge import LuaJITWorker, ParallelLuaJITPool, discover_luajit_exe
from train_heroes_mappo import (
    ACT_DIM,
    DRAFT_FEAT_DIM,
    GLOBAL_DIM,
    GiftDraftNet,
    TEAM_PRESETS,
    compute_gae_for_segment,
    reinforce_update_draft,
    _extract_draft_records,
    _parse_global_obs,
    _parse_hero_mask,
    _reset_subset,
    _sample_dr_cadence,
)
from winter_coop_env import HERO_STRATEGIES, _TRUNCATION_OUTCOMES, _validate_vector

OBS_DIM_LEGACY = 44
OBS_DIM_V3 = 55
HERO_HIDDEN_V3 = (96, 96)
DRAFT_HIDDEN_V3 = 32

HERO_ORDER_18: tuple[str, ...] = (
    "sven",
    "drow_ranger",
    "wisp",
    "pudge",
    "juggernaut",
    "puck",
    "bounty_hunter",
    "lich",
    "lycan",
    "techies",
    "brewmaster",
    "chen",
    "earth_spirit",
    "templar_assassin",
    "faceless_void",
    "primal_beast",
    "batrider",
    "silencer",
)

HERO_ID_18: dict[str, int] = {name: idx + 1 for idx, name in enumerate(HERO_ORDER_18)}

ALL_12_SCENARIOS: tuple[str, ...] = (
    "trolls",
    "forest",
    "bears",
    "mechanical",
    "wolf",
    "ghost",
    "stone",
    "winged",
    "meepo",
    "ogre_duo",
    "enigma",
    "razor",
)

ALL_5_PRESETS: tuple[str, ...] = (
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
)

VAL_CASES: tuple[tuple[int, str, str, str], ...] = (
    (6850, "v1_classic", "meepo", "gen2"),
    (6851, "v2_core", "ogre_duo", "baseline"),
    (6852, "v3_magic_summon", "trolls", "gen3"),
    (6853, "v4_control_burst", "enigma", "gen2"),
    (6854, "v5_skirmish", "razor", "gen3"),
)

UNSEEN_SEEDS: tuple[int, ...] = tuple(range(6900, 6912))  # 12 seeds x 5 presets = 60 eps/mode

FORBIDDEN_LUA_TOKENS: tuple[str, ...] = (
    "ffi",
    "io",
    "os",
    "require",
    "loadfile",
    "dofile",
    "loadstring",
)

DEFAULT_WORKDIR = THIS_DIR.parents[1]
DEFAULT_SIM_LUA = THIS_DIR.parent / "lua"
DEFAULT_WORKER_SCRIPT = DEFAULT_SIM_LUA / "rl_worker.lua"
DEFAULT_ARTIFACTS_DIR = THIS_DIR.parent / "artifacts"
DEFAULT_GEN_DIR = DEFAULT_ARTIFACTS_DIR / "generations"
DEFAULT_HORDE_GEN2 = DEFAULT_SIM_LUA / "exported_horde_policy_gen2.lua"
DEFAULT_HORDE_GEN3 = DEFAULT_SIM_LUA / "exported_horde_policy_gen3.lua"
DEFAULT_HERO_GEN1 = DEFAULT_SIM_LUA / "exported_hero_policy.lua"
DEFAULT_HERO_GEN2 = DEFAULT_SIM_LUA / "exported_hero_policy_gen2.lua"
DEFAULT_HERO_GEN3_OUT = DEFAULT_SIM_LUA / "exported_hero_policy_gen3.lua"
DEFAULT_CKPT_OUT = DEFAULT_GEN_DIR / "heroes_gen3_18hero_id.pt"
DEFAULT_BEST_CKPT_OUT = DEFAULT_GEN_DIR / "heroes_gen3_18hero_id_best.pt"
DEFAULT_REPORT_OUT = DEFAULT_ARTIFACTS_DIR / "hero_gen3_report.json"

HERO_REWARD_KEYS: tuple[str, ...] = (
    "r_combat_progress",
    "r_survival_dodge",
    "r_teamwork_role",
    "r_ability_usage",
)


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


def upgrade_obs_44_to_55(obs_vec: Sequence[float] | np.ndarray, hero_kind: str) -> np.ndarray:
    """Losslessly convert a 44-D observation + hero_kind into the canonical 55-D vector.

    Matches ``hero_policy_bridge.lua`` bit-for-bit when ``obsDim == 55``.
    """
    arr = np.asarray(obs_vec, dtype=np.float32)
    if arr.shape == (OBS_DIM_V3,):
        if not np.all(np.isfinite(arr)):
            raise ValueError("Non-finite value in 55-D observation.")
        return arr.copy()
    if arr.shape != (OBS_DIM_LEGACY,):
        raise ValueError(f"Expected 44-D or 55-D obs, got shape {arr.shape}")
    if hero_kind not in HERO_ID_18:
        raise ValueError(f"Unknown hero_kind {hero_kind!r}; expected one of {HERO_ORDER_18}")
    if not np.all(np.isfinite(arr)):
        raise ValueError("Non-finite value in 44-D observation.")

    out = np.zeros((OBS_DIM_V3,), dtype=np.float32)
    out[:OBS_DIM_LEGACY] = arr
    out[:7] = 0.0
    id18 = HERO_ID_18[hero_kind]
    if id18 <= 7:
        out[id18 - 1] = 1.0
    else:
        out[37 + id18 - 1] = 1.0
    return out


class HeroActorV3(nn.Module):
    """Decentralized 18-hero identity-aware actor: ``55 -> 96 -> 96 -> 10`` (Tanh)."""

    def __init__(
        self,
        obs_dim: int = OBS_DIM_V3,
        act_dim: int = ACT_DIM,
        hidden: tuple[int, int] = HERO_HIDDEN_V3,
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
        action_mask: torch.Tensor | None = None,
        *,
        deterministic: bool = False,
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
        logits = self.forward(obs)
        if not torch.all(torch.isfinite(logits)):
            raise RuntimeError("HeroActorV3 produced non-finite logits.")
        if action_mask is not None:
            valid = action_mask > 0.5
            empty = ~valid.any(dim=-1, keepdim=True)
            if empty.any():
                valid = valid.clone()
                valid[:, 8:9] = valid[:, 8:9] | empty
            logits = logits.masked_fill(~valid, -1e9)
        dist = Categorical(logits=logits)
        if action is None:
            action = torch.argmax(logits, dim=-1) if deterministic else dist.sample()
        return action, dist.log_prob(action), dist.entropy(), logits


class CentralHeroCriticV3(nn.Module):
    """Training-only CTDE centralized critic: ``[local (55) || global (10)] -> 96 -> 96 -> 1``."""

    def __init__(
        self,
        local_dim: int = OBS_DIM_V3,
        global_dim: int = GLOBAL_DIM,
        hidden: tuple[int, int] = HERO_HIDDEN_V3,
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
            raise RuntimeError("CentralHeroCriticV3 produced non-finite values.")
        return val


def _to_np_f32(val: Any, name: str) -> np.ndarray:
    if isinstance(val, torch.Tensor):
        arr = val.detach().cpu().to(dtype=torch.float32).numpy()
    else:
        arr = np.asarray(val, dtype=np.float32)
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"Non-finite values in {name!r}.")
    return arr


def _strip_lua_comments(src: str) -> str:
    src = re.sub(r"--\[\[.*?\]\]", "", src, flags=re.S)
    src = re.sub(r"--[^\n]*", "", src)
    return src


def scan_forbidden_tokens_and_sandbox(lua_path: Path, *, luajit_exe: str | None = None) -> dict[str, Any]:
    """Scan exported Lua source for forbidden globals and verify restricted-sandbox execution."""
    text = lua_path.read_text(encoding="utf-8")
    raw_hits: dict[str, int] = {}
    code_only = _strip_lua_comments(text)
    code_hits: dict[str, int] = {}
    for tok in FORBIDDEN_LUA_TOKENS:
        pat = re.compile(rf"\b{re.escape(tok)}\b")
        c_raw = len(pat.findall(text))
        c_code = len(pat.findall(code_only))
        if c_raw > 0:
            raw_hits[tok] = c_raw
        if c_code > 0:
            code_hits[tok] = c_code
    if code_hits or raw_hits:
        raise AssertionError(f"Forbidden Lua tokens found in {lua_path}: raw={raw_hits}, code={code_hits}")

    exe = discover_luajit_exe(luajit_exe)
    lua_escaped = str(lua_path.resolve()).replace("\\", "\\\\").replace('"', '\\"')
    probe = f"""
local chunk, err = loadfile("{lua_escaped}")
assert(chunk, "loadfile failed: " .. tostring(err))
local env = {{
    math = {{ exp = math.exp, tanh = math.tanh }},
    table = table,
    tonumber = tonumber,
    tostring = tostring,
    ipairs = ipairs,
    pairs = pairs,
    type = type,
    next = next,
}}
setfenv(chunk, env)
local M = chunk()
assert(type(M) == "table", "module must return table")
assert(M.OBS_DIM == {OBS_DIM_V3}, "OBS_DIM must be {OBS_DIM_V3}")
assert(M.ACT_DIM == {ACT_DIM}, "ACT_DIM must be {ACT_DIM}")
assert(M.DRAFT_FEAT_DIM == {DRAFT_FEAT_DIM}, "DRAFT_FEAT_DIM must be {DRAFT_FEAT_DIM}")
local obs = {{}}
for i = 1, {OBS_DIM_V3} do obs[i] = 0.0 end
obs[45] = 1.0
obs[8] = 0.9
obs[9] = 0.8
local mask = {{ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 }}
local act, logits = M.act(obs, mask)
assert(type(act) == "number" and act >= 0 and act < {ACT_DIM}, "invalid action")
for j = 1, {ACT_DIM} do
    assert(type(logits[j]) == "number" and logits[j] == logits[j], "non-finite logit")
end
local cands = {{
    {{ 1, 1, 0.75, 0, 0, 0, 1, 1, 0.33, 0, 1, 0 }},
    {{ 1, 0, 0.25, 0, 0, 0, 1, 1, 0.33, 0, 1, 0 }},
    {{ 0, 0, 0.0,  1, 0, 0, 1, 1, 0.33, 0, 1, 0 }},
}}
local pick, scores = M.pickGift(cands)
assert(type(pick) == "number" and pick >= 0 and pick < 3, "invalid draft pick")
for k = 1, 3 do
    assert(type(scores[k]) == "number" and scores[k] == scores[k], "non-finite draft score")
end
print("SANDBOX_OK", act, pick)
"""
    with tempfile.TemporaryDirectory(prefix="wc_hero_gen3_sbx_") as td:
        p = Path(td) / "sbx.lua"
        p.write_text(probe, encoding="utf-8", newline="\n")
        kwargs: dict[str, Any] = {
            "text": True,
            "encoding": "utf-8",
            "capture_output": True,
            "timeout": 30.0,
        }
        cnw = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and cnw:
            kwargs["creationflags"] = cnw
        proc = subprocess.run([exe, str(p)], **kwargs)
    if proc.returncode != 0 or "SANDBOX_OK" not in proc.stdout:
        raise AssertionError(f"Sandbox check failed rc={proc.returncode}\nstdout={proc.stdout}\nstderr={proc.stderr}")
    return {"forbidden_hits_raw": raw_hits, "forbidden_hits_code": code_hits, "sandbox_ok": True}


def export_hero_v3_policy_to_lua(
    actor_state_dict: Mapping[str, Any],
    draft_state_dict: Mapping[str, Any],
    output_lua_path: str | os.PathLike[str],
    metadata: Mapping[str, Any] | None = None,
) -> Path:
    """Export HeroActorV3 (55->H1->H2->10) and GiftDraftNet (12->DH->1) to pure Lua 5.1/LuaJIT."""
    w1 = _to_np_f32(actor_state_dict["net.0.weight"], "actor.net.0.weight")
    b1 = _to_np_f32(actor_state_dict["net.0.bias"], "actor.net.0.bias")
    w2 = _to_np_f32(actor_state_dict["net.2.weight"], "actor.net.2.weight")
    b2 = _to_np_f32(actor_state_dict["net.2.bias"], "actor.net.2.bias")
    w3 = _to_np_f32(actor_state_dict["net.4.weight"], "actor.net.4.weight")
    b3 = _to_np_f32(actor_state_dict["net.4.bias"], "actor.net.4.bias")

    if w1.shape[1] != OBS_DIM_V3:
        raise ValueError(f"Expected actor input dim {OBS_DIM_V3}, got {w1.shape[1]}")
    if w3.shape[0] != ACT_DIM:
        raise ValueError(f"Expected actor output dim {ACT_DIM}, got {w3.shape[0]}")
    if w2.shape[1] != w1.shape[0] or w3.shape[1] != w2.shape[0]:
        raise ValueError("Incompatible actor hidden layer shapes.")

    dw1 = _to_np_f32(draft_state_dict["net.0.weight"], "draft.net.0.weight")
    db1 = _to_np_f32(draft_state_dict["net.0.bias"], "draft.net.0.bias")
    dw2 = _to_np_f32(draft_state_dict["net.2.weight"], "draft.net.2.weight")
    db2 = _to_np_f32(draft_state_dict["net.2.bias"], "draft.net.2.bias")

    if dw1.shape[1] != DRAFT_FEAT_DIM:
        raise ValueError(f"Expected draft input dim {DRAFT_FEAT_DIM}, got {dw1.shape[1]}")
    if dw2.shape[0] != 1 or dw2.shape[1] != dw1.shape[0]:
        raise ValueError(f"Incompatible draft layer shapes: {dw1.shape}, {dw2.shape}")

    h1, h2 = int(w1.shape[0]), int(w2.shape[0])
    dh = int(dw1.shape[0])
    meta_clean = dict(metadata) if metadata else {}

    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_out = ", ".join(["0.0"] * ACT_DIM)
    zeros_dh = ", ".join(["0.0"] * dh)

    # Note: keep comments free of restricted global names (no FFI/IO/OS/etc tokens).
    lua_source = f"""-- Auto-generated by simulation/python/train_heroes_gen3.py
-- Gen-3 18-Hero Identity-Aware Allied Hero Policy (OBS_DIM = {OBS_DIM_V3})
-- Pure Lua 5.1 / LuaJIT module: zero external bindings, zero dynamic table allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..{ACT_DIM}]); copy if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM_V3}
M.ACT_DIM = {ACT_DIM}
M.DRAFT_FEAT_DIM = {DRAFT_FEAT_DIM}
M.HIDDEN = {{ {h1}, {h2} }}
M.DRAFT_HIDDEN = {dh}
M.METADATA = {_format_lua_value(meta_clean, indent_level=0)}

local exp = math.exp
local tanh = math.tanh
if not tanh then
    tanh = function(x)
        if x >= 20.0 then return 1.0 end
        if x <= -20.0 then return -1.0 end
        local e2 = exp(2.0 * x)
        return (e2 - 1.0) / (e2 + 1.0)
    end
end

local OBS_DIM = {OBS_DIM_V3}
local H1 = {h1}
local H2 = {h2}
local ACT_DIM = {ACT_DIM}
local DRAFT_FEAT_DIM = {DRAFT_FEAT_DIM}
local DH = {dh}

-- Actor row-major weights: W1[H1 x {OBS_DIM_V3}], W2[H2 x H1], W3[{ACT_DIM} x H2]
local W1 = {_format_lua_array_1d(w1, per_line=8)}

local B1 = {_format_lua_array_1d(b1, per_line=8)}

local W2 = {_format_lua_array_1d(w2, per_line=8)}

local B2 = {_format_lua_array_1d(b2, per_line=8)}

local W3 = {_format_lua_array_1d(w3, per_line=8)}

local B3 = {_format_lua_array_1d(b3, per_line=8)}

-- GiftDraftNet row-major weights: DW1[DH x {DRAFT_FEAT_DIM}], DW2[1 x DH]
local DW1 = {_format_lua_array_1d(dw1, per_line=8)}

local DB1 = {_format_lua_array_1d(db1, per_line=8)}

local DW2 = {_format_lua_array_1d(dw2, per_line=8)}

local DB2 = {_fmt_float(float(db2[0]))}

-- Preallocated scratch buffers (zero GC per inference call)
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}
local _dh = {{ {zeros_dh} }}
local _d_scores = {{ 0.0, 0.0, 0.0 }}

--- Compute action logits[1..{ACT_DIM}] from 1-based observation table obs[1..{OBS_DIM_V3}].
function M.forward(obs)
    local rowOffset = 0
    for j = 1, H1 do
        local acc = B1[j]
        for i = 1, OBS_DIM do
            acc = acc + W1[rowOffset + i] * (obs[i] or 0.0)
        end
        _h1[j] = tanh(acc)
        rowOffset = rowOffset + OBS_DIM
    end

    rowOffset = 0
    for j = 1, H2 do
        local acc = B2[j]
        for i = 1, H1 do
            acc = acc + W2[rowOffset + i] * _h1[i]
        end
        _h2[j] = tanh(acc)
        rowOffset = rowOffset + H1
    end

    rowOffset = 0
    for j = 1, ACT_DIM do
        local acc = B3[j]
        for i = 1, H2 do
            acc = acc + W3[rowOffset + i] * _h2[i]
        end
        _logits[j] = acc
        rowOffset = rowOffset + H2
    end

    return _logits
end

--- Deterministic greedy hero action selection with optional legality mask (1-based Lua array).
--- Returns 0-based action_id (0..{ACT_DIM - 1}) and reused logits[1..{ACT_DIM}] table.
function M.act(obs, mask)
    local logits = M.forward(obs)
    local bestIdx = nil
    local bestVal = -1e30
    for i = 1, ACT_DIM do
        if mask == nil or (mask[i] ~= nil and mask[i] > 0.5) then
            local v = logits[i]
            if bestIdx == nil or v > bestVal then
                bestVal = v
                bestIdx = i
            end
        end
    end
    if bestIdx == nil then
        bestIdx = 1
        bestVal = logits[1]
        for i = 2, ACT_DIM do
            local v = logits[i]
            if v > bestVal then
                bestVal = v
                bestIdx = i
            end
        end
    end
    return bestIdx - 1, logits
end

local function scoreOneCandidate(feat)
    local rowOffset = 0
    for j = 1, DH do
        local acc = DB1[j]
        for i = 1, DRAFT_FEAT_DIM do
            acc = acc + DW1[rowOffset + i] * (feat[i] or 0.0)
        end
        _dh[j] = tanh(acc)
        rowOffset = rowOffset + DRAFT_FEAT_DIM
    end
    local out = DB2
    for i = 1, DH do
        out = out + DW2[i] * _dh[i]
    end
    return out
end

--- Score a list of candidate gift feature vectors (each length {DRAFT_FEAT_DIM}).
--- Returns reused _d_scores table (1-based).
function M.scoreGiftCandidates(candFeats)
    local n = candFeats and #candFeats or 0
    for k = 1, n do
        _d_scores[k] = scoreOneCandidate(candFeats[k])
    end
    for k = n + 1, #_d_scores do
        _d_scores[k] = nil
    end
    return _d_scores
end

--- Deterministic greedy 3x3 gift draft selection.
--- Returns 0-based candidate index (0..n-1) and reused scores table.
function M.pickGift(candFeats)
    local n = candFeats and #candFeats or 0
    if n <= 0 then return 0, _d_scores end
    local scores = M.scoreGiftCandidates(candFeats)
    local bestIdx = 1
    local bestVal = scores[1]
    for k = 2, n do
        local v = scores[k]
        if v > bestVal then
            bestVal = v
            bestIdx = k
        end
    end
    return bestIdx - 1, scores
end

return M
"""
    out_path = Path(output_lua_path).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(lua_source, encoding="utf-8", newline="\n")
    return out_path


def verify_hero_v3_python_lua_parity(
    actor_module: HeroActorV3,
    draft_module: GiftDraftNet,
    lua_path: str | os.PathLike[str],
    num_samples: int = 200,
    seed: int = 12345,
    *,
    atol: float = 1e-5,
    luajit_exe: str | os.PathLike[str] | None = None,
) -> dict[str, Any]:
    """Verify numerical parity for HeroActorV3 (55-D) and GiftDraftNet (12-D) against Lua."""
    lua_file = Path(lua_path).expanduser().resolve()
    if not lua_file.is_file():
        raise FileNotFoundError(f"Exported Lua hero policy not found: {lua_file}")
    exe = discover_luajit_exe(luajit_exe)
    rng = np.random.default_rng(seed)

    obs = np.empty((num_samples, OBS_DIM_V3), dtype=np.float32)
    half = num_samples // 2
    obs[:half] = rng.uniform(-1.5, 1.5, size=(half, OBS_DIM_V3)).astype(np.float32)
    obs[half:] = np.clip(
        rng.normal(0.0, 0.85, size=(num_samples - half, OBS_DIM_V3)), -2.0, 2.0
    ).astype(np.float32)
    if num_samples >= 21:
        obs[0].fill(0.0)
        obs[1].fill(1.0)
        obs[2].fill(-1.0)
        for idx, hname in enumerate(HERO_ORDER_18):
            row = np.zeros((OBS_DIM_LEGACY,), dtype=np.float32)
            row[7:44] = rng.uniform(0.0, 1.0, size=(37,)).astype(np.float32)
            obs[3 + idx] = upgrade_obs_44_to_55(row, hname)

    draft_cands = rng.uniform(-0.5, 1.5, size=(num_samples, 3, DRAFT_FEAT_DIM)).astype(np.float32)
    if num_samples >= 2:
        draft_cands[0].fill(0.0)
        draft_cands[1].fill(1.0)

    actor_module.eval()
    draft_module.eval()
    with torch.no_grad():
        py_logits = actor_module(torch.from_numpy(obs)).detach().cpu().numpy()
        py_draft_scores = draft_module(torch.from_numpy(draft_cands)).detach().cpu().numpy()

    lua_path_escaped = str(lua_file).replace("\\", "\\\\").replace('"', '\\"')
    harness_code = f"""
local policy = dofile("{lua_path_escaped}")
assert(policy.OBS_DIM == {OBS_DIM_V3}, "OBS_DIM mismatch")
assert(policy.ACT_DIM == {ACT_DIM}, "ACT_DIM mismatch")
assert(policy.DRAFT_FEAT_DIM == {DRAFT_FEAT_DIM}, "DRAFT_FEAT_DIM mismatch")

for line in io.stdin:lines() do
    local tag = line:sub(1, 2)
    if tag == "A " then
        local obs = {{}}
        local idx = 0
        for tok in string.gmatch(line:sub(3), "%S+") do
            idx = idx + 1
            obs[idx] = tonumber(tok)
        end
        assert(idx == {OBS_DIM_V3}, "actor expected {OBS_DIM_V3} floats, got " .. tostring(idx))
        local act, logits = policy.act(obs)
        local out = {{ "A", tostring(act) }}
        for j = 1, {ACT_DIM} do
            out[j + 2] = string.format("%.17g", logits[j])
        end
        io.write(table.concat(out, " "), "\\n")
    elseif tag == "D " then
        local vals = {{}}
        local idx = 0
        for tok in string.gmatch(line:sub(3), "%S+") do
            idx = idx + 1
            vals[idx] = tonumber(tok)
        end
        assert(idx == {3 * DRAFT_FEAT_DIM}, "draft expected {3 * DRAFT_FEAT_DIM} floats, got " .. tostring(idx))
        local cands = {{ {{}}, {{}}, {{}} }}
        for k = 1, 3 do
            for i = 1, {DRAFT_FEAT_DIM} do
                cands[k][i] = vals[(k - 1) * {DRAFT_FEAT_DIM} + i]
            end
        end
        local pick, scores = policy.pickGift(cands)
        local out = {{ "D", tostring(pick) }}
        for k = 1, 3 do
            out[k + 2] = string.format("%.17g", scores[k])
        end
        io.write(table.concat(out, " "), "\\n")
    end
end
io.flush()
"""
    payload_lines = [
        "A " + " ".join(f"{float(v):.9g}" for v in row) for row in obs
    ] + [
        "D " + " ".join(f"{float(v):.9g}" for v in c.reshape(-1)) for c in draft_cands
    ]
    stdin_payload = "\n".join(payload_lines) + "\n"

    with tempfile.TemporaryDirectory(prefix="wc_hero_v3_parity_") as tmp_dir:
        harness_path = Path(tmp_dir) / "verify_v3_parity.lua"
        harness_path.write_text(harness_code, encoding="utf-8", newline="\n")
        kwargs: dict[str, Any] = {
            "input": stdin_payload,
            "text": True,
            "encoding": "utf-8",
            "capture_output": True,
            "timeout": 60.0,
        }
        cnw = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and cnw:
            kwargs["creationflags"] = cnw
        proc = subprocess.run([exe, str(harness_path)], **kwargs)
        if proc.returncode != 0:
            raise RuntimeError(f"LuaJIT v3 parity failed rc={proc.returncode}:\n{proc.stderr}")

    out_lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    actor_rows = [ln.split() for ln in out_lines if ln.startswith("A ")]
    draft_rows = [ln.split() for ln in out_lines if ln.startswith("D ")]
    if len(actor_rows) != num_samples or len(draft_rows) != num_samples:
        raise RuntimeError(f"Expected {num_samples} rows, got {len(actor_rows)} & {len(draft_rows)}")

    lua_acts = np.array([int(r[1]) for r in actor_rows], dtype=np.int64)
    lua_logits = np.array([[float(x) for x in r[2:]] for r in actor_rows], dtype=np.float64)
    actor_diffs = np.abs(py_logits.astype(np.float64) - lua_logits)
    actor_max_diff = float(np.max(actor_diffs))
    actor_mean_diff = float(np.mean(actor_diffs))
    py_acts = np.argmax(py_logits, axis=1)
    actor_matches = int(np.sum(py_acts == lua_acts))

    lua_picks = np.array([int(r[1]) for r in draft_rows], dtype=np.int64)
    lua_d_scores = np.array([[float(x) for x in r[2:]] for r in draft_rows], dtype=np.float64)
    draft_diffs = np.abs(py_draft_scores.astype(np.float64) - lua_d_scores)
    draft_max_diff = float(np.max(draft_diffs))
    draft_mean_diff = float(np.mean(draft_diffs))
    py_picks = np.argmax(py_draft_scores, axis=1)
    draft_matches = int(np.sum(py_picks == lua_picks))

    passed = (
        actor_max_diff < atol
        and actor_matches == num_samples
        and draft_max_diff < atol
        and draft_matches == num_samples
    )
    report = {
        "num_samples": int(num_samples),
        "seed": int(seed),
        "atol": float(atol),
        "max_abs_diff": actor_max_diff,
        "mean_abs_diff": actor_mean_diff,
        "argmax_matches": actor_matches,
        "argmax_agreement": float(actor_matches) / float(num_samples),
        "draft_max_abs_diff": draft_max_diff,
        "draft_mean_abs_diff": draft_mean_diff,
        "draft_argmax_matches": draft_matches,
        "draft_argmax_agreement": float(draft_matches) / float(num_samples),
        "passed": bool(passed),
    }
    if not passed:
        raise AssertionError(f"Python/LuaJIT Gen-3 hero parity FAILED: {report}")
    return report


@dataclass
class StepRecord:
    obs: np.ndarray
    mask: np.ndarray
    global_obs: np.ndarray
    action: int
    log_prob: float
    reward: float
    value: float


@dataclass
class RolloutBatch:
    obs: torch.Tensor
    masks: torch.Tensor
    global_obs: torch.Tensor
    actions: torch.Tensor
    log_probs: torch.Tensor
    advantages: torch.Tensor
    returns: torch.Tensor
    values: torch.Tensor

    def __len__(self) -> int:
        return int(self.actions.shape[0])


def _parse_hero_obs_v3(entry: Mapping[str, Any], hid: str) -> np.ndarray:
    if "obs" not in entry:
        raise ValueError(f"Hero entry {hid!r} missing required 'obs' field.")
    raw = entry["obs"]
    if len(raw) == OBS_DIM_V3:
        return _validate_vector(raw, OBS_DIM_V3, f"obs55[{hid}]", low=-2.0, high=2.0)
    obs44 = _validate_vector(raw, OBS_DIM_LEGACY, f"obs44[{hid}]", low=-2.0, high=2.0)
    hero_kind = str(entry.get("role") or "")
    return upgrade_obs_44_to_55(obs44, hero_kind)


def _extract_controlled_obs_v3(resp: Mapping[str, Any]) -> dict[str, np.ndarray]:
    raw_agents = resp.get("agents")
    if not isinstance(raw_agents, Mapping):
        raise ValueError("Worker response missing dict 'agents' field.")
    out: dict[str, np.ndarray] = {}
    for hid in sorted(str(k) for k in raw_agents.keys()):
        entry = raw_agents[hid]
        if not isinstance(entry, Mapping):
            raise ValueError(f"Hero entry for {hid!r} must be a dict.")
        if bool(entry.get("alive", True)) and bool(entry.get("controlled", True)):
            out[hid] = _parse_hero_obs_v3(entry, hid)
    return out


def _extract_controlled_masks(resp: Mapping[str, Any]) -> dict[str, np.ndarray]:
    raw_agents = resp.get("agents")
    if not isinstance(raw_agents, Mapping):
        return {}
    out: dict[str, np.ndarray] = {}
    for hid in sorted(str(k) for k in raw_agents.keys()):
        entry = raw_agents[hid]
        if isinstance(entry, Mapping) and bool(entry.get("alive", True)) and bool(entry.get("controlled", True)):
            out[hid] = _parse_hero_mask(entry, hid)
    return out


def _next_disjoint_seed(base_seed: int, counter: int) -> int:
    # Strictly avoid legacy validation/test bands [5000..5299] and Gen-2/3 bands [6600..6999].
    candidate = int(base_seed) + int(counter)
    if 5000 <= candidate <= 5299:
        candidate += 300
    if 6600 <= candidate <= 6999:
        candidate += 400
    return candidate


def _is_truncated_outcome(done: bool, outcome: str) -> bool:
    return done and outcome.lower() in _TRUNCATION_OUTCOMES


def _collate_rollout(
    obs_list: list[np.ndarray],
    mask_list: list[np.ndarray],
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
        masks=torch.from_numpy(np.stack(mask_list, axis=0).astype(np.float32, copy=False)),
        global_obs=torch.from_numpy(np.stack(global_list, axis=0).astype(np.float32, copy=False)),
        actions=torch.tensor(action_list, dtype=torch.int64),
        log_probs=torch.tensor(log_prob_list, dtype=torch.float32),
        advantages=torch.tensor(adv_list, dtype=torch.float32),
        returns=torch.tensor(ret_list, dtype=torch.float32),
        values=torch.tensor(val_list, dtype=torch.float32),
    )


def _is_finite_number(val: Any) -> bool:
    if isinstance(val, bool):
        return False
    if isinstance(val, (int, float, np.integer, np.floating)):
        return math.isfinite(float(val))
    return False


@dataclass
class EpisodeAccumulator:
    seed: int
    scenario: str
    team_preset: str
    hero_strategy: str
    horde_label: str
    mixed_learned_count: int
    env_steps: int = 0
    agent_steps: int = 0
    total_reward: float = 0.0
    action_counts: list[int] = field(default_factory=lambda: [0] * ACT_DIM)
    final_metrics: dict[str, float] = field(default_factory=dict)
    sim_time: float = 0.0
    outcome: str = "running"
    draft_records: list[Any] = field(default_factory=list)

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
        if counted_rewards is not None:
            for rew in counted_rewards.values():
                self.agent_steps += 1
                self.total_reward += float(rew)
        if submitted_actions:
            for act in submitted_actions.values():
                if 0 <= int(act) < ACT_DIM:
                    self.action_counts[int(act)] += 1
        rm = resp.get("metrics")
        if isinstance(rm, Mapping):
            for key in (
                "hazard_dodge_rate",
                "hazard_exposure_rate",
                "ability_casts",
                "ally_heals_or_peels",
                "hero_deaths",
                "enemy_kills",
                "runtime_error_count",
                "victory",
            ):
                if key in rm:
                    val = rm[key]
                    if isinstance(val, bool):
                        val = 1.0 if val else 0.0
                    if _is_finite_number(val):
                        self.final_metrics[key] = float(val)
            if bool(resp.get("done", False)) and isinstance(rm.get("action_counts"), Mapping):
                rc = rm["action_counts"]
                parsed = [0] * ACT_DIM
                for i in range(ACT_DIM):
                    v = rc.get(str(i), rc.get(i))
                    if _is_finite_number(v):
                        parsed[i] = int(round(float(v)))
                if sum(parsed) > 0:
                    self.action_counts = parsed

    def finalize(self) -> dict[str, Any]:
        mean_rew = self.total_reward / float(self.agent_steps) if self.agent_steps > 0 else 0.0
        won = self.outcome.lower() == "victory" or float(self.final_metrics.get("victory", 0.0)) >= 0.5
        asum = sum(self.action_counts)
        return {
            "seed": int(self.seed),
            "scenario": self.scenario,
            "team_preset": self.team_preset,
            "hero_strategy": self.hero_strategy,
            "horde_label": self.horde_label,
            "mixed_learned_count": int(self.mixed_learned_count),
            "outcome": self.outcome,
            "victory": bool(won),
            "sim_time": float(self.sim_time),
            "env_steps": int(self.env_steps),
            "agent_steps": int(self.agent_steps),
            "total_reward": float(self.total_reward),
            "mean_step_reward": float(mean_rew),
            "hero_deaths": float(self.final_metrics.get("hero_deaths", 0.0)),
            "enemy_kills": float(self.final_metrics.get("enemy_kills", 0.0)),
            "ability_casts": float(self.final_metrics.get("ability_casts", 0.0)),
            "hazard_exposure": float(self.final_metrics.get("hazard_exposure_rate", 0.0)),
            "runtime_errors": int(round(self.final_metrics.get("runtime_error_count", 0.0))),
            "action_counts": list(self.action_counts),
            "action_distribution": [float(c) / float(asum) for c in self.action_counts] if asum > 0 else [0.0] * ACT_DIM,
        }


def _aggregate_eps(episodes: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    if not episodes:
        return {"num_episodes": 0}
    n = float(len(episodes))
    counts = [0] * ACT_DIM
    outcomes: dict[str, int] = {}
    for ep in episodes:
        o = str(ep.get("outcome", "unknown"))
        outcomes[o] = outcomes.get(o, 0) + 1
        ac = ep.get("action_counts") or []
        if len(ac) == ACT_DIM:
            for i in range(ACT_DIM):
                counts[i] += int(ac[i])
    asum = sum(counts)
    return {
        "num_episodes": len(episodes),
        "mean_step_reward": sum(float(ep["mean_step_reward"]) for ep in episodes) / n,
        "victory_rate": sum(1.0 if ep["victory"] else 0.0 for ep in episodes) / n,
        "hero_deaths": sum(float(ep["hero_deaths"]) for ep in episodes) / n,
        "enemy_kills": sum(float(ep["enemy_kills"]) for ep in episodes) / n,
        "ability_casts": sum(float(ep["ability_casts"]) for ep in episodes) / n,
        "hazard_exposure": sum(float(ep["hazard_exposure"]) for ep in episodes) / n,
        "runtime_errors": sum(int(ep["runtime_errors"]) for ep in episodes),
        "outcomes": outcomes,
        "action_counts": counts,
        "action_distribution": [round(float(c) / float(asum), 4) for c in counts] if asum > 0 else [0.0] * ACT_DIM,
    }


def _mean_se(values: Sequence[float]) -> dict[str, float]:
    arr = np.asarray(list(values), dtype=np.float64)
    n = len(arr)
    if n == 0:
        return {"mean": 0.0, "se": 0.0}
    mean = float(np.mean(arr))
    se = float(np.std(arr, ddof=1) / math.sqrt(n)) if n > 1 else 0.0
    return {"mean": round(mean, 5), "se": round(se, 5)}


def _paired_delta(a_vals: Sequence[float], b_vals: Sequence[float]) -> dict[str, float]:
    a = np.asarray(list(a_vals), dtype=np.float64)
    b = np.asarray(list(b_vals), dtype=np.float64)
    if len(a) != len(b) or len(a) == 0:
        raise ValueError("Paired delta requires equal non-empty sequences.")
    d = a - b
    mean = float(np.mean(d))
    se = float(np.std(d, ddof=1) / math.sqrt(len(d))) if len(d) > 1 else 0.0
    t_stat = (mean / se) if se > 1e-12 else 0.0
    return {"mean": round(mean, 5), "se": round(se, 5), "t_stat": round(t_stat, 2)}


def _sample_train_config(
    *,
    ep_id: int,
    train_seed: int,
    horde_gen2: Path,
    horde_gen3: Path,
    domain_rand: bool,
    base_cadence: float,
    max_time: float,
    rng: random.Random,
) -> tuple[dict[str, Any], int, str]:
    ep_seed = _next_disjoint_seed(train_seed, ep_id)
    scenario = ALL_12_SCENARIOS[ep_id % len(ALL_12_SCENARIOS)]
    preset = ALL_5_PRESETS[(ep_id // len(ALL_12_SCENARIOS)) % len(ALL_5_PRESETS)]
    strat = HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)]

    # Mixed 1/2/3/4 controlled heroes (weighted slightly toward full 4-bot teams).
    k_choices = (1, 2, 3, 4, 4)
    k = k_choices[rng.randrange(len(k_choices))]
    controlled = sorted(rng.sample([0, 1, 2, 3], k))
    policy_mode = "external" if k == 4 else "mixed"

    # Diverse Horde opponent mix: baseline, Gen-2, Gen-3 (uniform rotation across epochs).
    opp_slot = (ep_id + (ep_id // 60)) % 3
    if opp_slot == 0:
        horde_mode, horde_path, horde_label = "baseline", None, "baseline"
    elif opp_slot == 1:
        horde_mode, horde_path, horde_label = "lua_policy", horde_gen2, "gen2"
    else:
        horde_mode, horde_path, horde_label = "lua_policy", horde_gen3, "gen3"

    cadence = _sample_dr_cadence(rng) if domain_rand else base_cadence
    cfg: dict[str, Any] = {
        "seed": ep_seed,
        "train_side": "heroes",
        "scenario": scenario,
        "team_preset": preset,
        "heroes": list(TEAM_PRESETS[preset]),
        "gift_mode": "draft",
        "hero_strategy": strat,
        "domain_rand": bool(domain_rand),
        "order_cadence": float(cadence),
        "max_time": float(max_time),
        "policy_mode": policy_mode,
        "controlled_hero_pids": controlled,
        "controlled_backend": "external",
        "horde_policy_mode": horde_mode,
    }
    if horde_path is not None:
        cfg["horde_policy_path"] = str(horde_path)
    return cfg, len(controlled), horde_label


def ppo_update_heroes_v3(
    actor: HeroActorV3,
    critic: CentralHeroCriticV3,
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
    actor.train()
    critic.train()
    n = len(batch)
    adv = batch.advantages
    if n > 1:
        adv = (adv - adv.mean()) / (adv.std(unbiased=False) + 1e-8)

    with torch.no_grad():
        ret_var = float(torch.var(batch.returns, unbiased=False).item())
        explained_var = (
            1.0 - float(torch.var(batch.returns - batch.values, unbiased=False).item()) / ret_var
            if ret_var > 1e-8
            else 0.0
        )

    actor_params = list(actor.parameters())
    critic_params = list(critic.parameters())
    pi_losses: list[float] = []
    vf_losses: list[float] = []
    entropies: list[float] = []
    approx_kls: list[float] = []

    mb_size = max(1, min(int(minibatch_size), n))
    for _ in range(ppo_epochs):
        perm = torch.randperm(n)
        for start in range(0, n, mb_size):
            idx = perm[start : start + mb_size]
            b_obs = batch.obs[idx]
            b_mask = batch.masks[idx]
            b_glob = batch.global_obs[idx]
            b_act = batch.actions[idx]
            b_old_lp = batch.log_probs[idx]
            b_adv = adv[idx]
            b_ret = batch.returns[idx]

            _, new_lp, entropy, _ = actor.get_action_and_log_prob(b_obs, action=b_act, action_mask=b_mask)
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
                raise RuntimeError(f"Non-finite Gen-3 PPO loss: pi={policy_loss.item()}, vf={value_loss.item()}")

            optimizer.zero_grad(set_to_none=True)
            loss.backward()
            # Independent actor & critic gradient clipping
            nn.utils.clip_grad_norm_(actor_params, max_grad_norm)
            nn.utils.clip_grad_norm_(critic_params, max_grad_norm)
            optimizer.step()

            with torch.no_grad():
                approx_kl = ((ratio - 1.0) - log_ratio).mean().item()
            pi_losses.append(float(policy_loss.item()))
            vf_losses.append(float(value_loss.item()))
            entropies.append(float(ent_mean.item()))
            approx_kls.append(float(approx_kl))

    return {
        "policy_loss": round(float(sum(pi_losses) / len(pi_losses)), 5),
        "value_loss": round(float(sum(vf_losses) / len(vf_losses)), 5),
        "entropy": round(float(sum(entropies) / len(entropies)), 5),
        "approx_kl": round(float(sum(approx_kls) / len(approx_kls)), 5),
        "explained_var": round(float(explained_var), 4),
    }


def _run_validation_v3(
    pool: ParallelLuaJITPool,
    *,
    actor: HeroActorV3,
    draft_net: GiftDraftNet,
    horde_gen2: Path,
    horde_gen3: Path,
    max_time: float,
    order_cadence: float,
) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    actor.eval()
    draft_net.eval()
    active = len(VAL_CASES)
    cfgs: list[dict[str, Any]] = []
    labels: list[str] = []
    for i, (seed, preset, scenario, opp) in enumerate(VAL_CASES):
        cfg: dict[str, Any] = {
            "seed": int(seed),
            "train_side": "heroes",
            "scenario": scenario,
            "team_preset": preset,
            "heroes": list(TEAM_PRESETS[preset]),
            "gift_mode": "draft",
            "hero_strategy": HERO_STRATEGIES[i % len(HERO_STRATEGIES)],
            "domain_rand": False,
            "order_cadence": float(order_cadence),
            "max_time": float(max_time),
            "policy_mode": "external",
            "controlled_hero_pids": [0, 1, 2, 3],
            "controlled_backend": "external",
            "horde_policy_mode": "baseline" if opp == "baseline" else "lua_policy",
        }
        if opp == "gen2":
            cfg["horde_policy_path"] = str(horde_gen2)
        elif opp == "gen3":
            cfg["horde_policy_path"] = str(horde_gen3)
        cfgs.append(cfg)
        labels.append(opp)

    resps = _reset_subset(pool, list(range(active)), cfgs)
    obs_by_w = {w: _extract_controlled_obs_v3(resps[w]) for w in range(active)}
    mask_by_w = {w: _extract_controlled_masks(resps[w]) for w in range(active)}
    acc_by_w: dict[int, EpisodeAccumulator] = {}
    pending_draft_w: dict[int, dict[str, int]] = {}
    done_flags = {w: bool(resps[w].get("done", False)) for w in range(active)}

    for w in range(active):
        dc, drs = _extract_draft_records(resps[w], draft_net, deterministic=True)
        if dc:
            pending_draft_w[w] = dc
        acc = EpisodeAccumulator(
            seed=int(cfgs[w]["seed"]),
            scenario=str(cfgs[w]["scenario"]),
            team_preset=str(cfgs[w]["team_preset"]),
            hero_strategy=str(cfgs[w]["hero_strategy"]),
            horde_label=labels[w],
            mixed_learned_count=4,
        )
        acc.draft_records.extend(drs)
        acc_by_w[w] = acc

    while not all(done_flags.values()):
        pending_w = [w for w in range(active) if not done_flags[w]]
        flat_obs: list[np.ndarray] = []
        flat_mask: list[np.ndarray] = []
        flat_keys: list[tuple[int, str]] = []
        acts_by_w: dict[int, dict[str, int]] = {w: {} for w in pending_w}
        for w in pending_w:
            for hid, ovec in obs_by_w[w].items():
                flat_obs.append(ovec)
                flat_mask.append(mask_by_w[w].get(hid, np.ones((ACT_DIM,), dtype=np.float32)))
                flat_keys.append((w, hid))
        if flat_obs:
            obs_t = torch.from_numpy(np.stack(flat_obs, axis=0).astype(np.float32, copy=False))
            mask_t = torch.from_numpy(np.stack(flat_mask, axis=0).astype(np.float32, copy=False))
            with torch.no_grad():
                greedy_t, _, _, _ = actor.get_action_and_log_prob(obs_t, action_mask=mask_t, deterministic=True)
            for (w, hid), act_id in zip(flat_keys, greedy_t.tolist()):
                acts_by_w[w][hid] = int(act_id)

        with ThreadPoolExecutor(max_workers=len(pending_w)) as exc:
            futs = {}
            for w in pending_w:
                extra: dict[str, Any] = {}
                dc = pending_draft_w.pop(w, None)
                if dc:
                    extra["gift_choices"] = dc
                futs[w] = exc.submit(pool.step_one, w, acts_by_w[w], mode="external", **extra)
            step_resps = {w: f.result() for w, f in futs.items()}

        for w in pending_w:
            r = step_resps[w]
            dc, drs = _extract_draft_records(r, draft_net, deterministic=True)
            if dc:
                pending_draft_w[w] = dc
            if drs:
                acc_by_w[w].draft_records.extend(drs)
            raw_agents = r.get("agents") or {}
            counted_rew: dict[str, float] = {}
            for hid in acts_by_w[w]:
                ent = raw_agents.get(hid)
                if isinstance(ent, Mapping):
                    counted_rew[hid] = float(ent.get("reward", 0.0))
            acc_by_w[w].record_step(r, submitted_actions=acts_by_w[w], counted_rewards=counted_rew)
            if bool(r.get("done", False)):
                done_flags[w] = True
                obs_by_w[w] = {}
                mask_by_w[w] = {}
            else:
                obs_by_w[w] = _extract_controlled_obs_v3(r)
                mask_by_w[w] = _extract_controlled_masks(r)

    eps = [acc_by_w[w].finalize() for w in range(active)]
    return _aggregate_eps(eps), eps


def save_v3_checkpoint(
    path: Path,
    *,
    actor: HeroActorV3,
    critic: CentralHeroCriticV3,
    draft_net: GiftDraftNet,
    draft_baseline: float,
    metadata: Mapping[str, Any],
    optimizer: torch.optim.Optimizer,
    draft_optimizer: torch.optim.Optimizer,
    best_actor_sd: Mapping[str, torch.Tensor] | None,
    best_draft_sd: Mapping[str, torch.Tensor] | None,
) -> Path:
    out_path = path.expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    payload: dict[str, Any] = {
        "actor_state_dict": {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()},
        "critic_state_dict": {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()},
        "draft_state_dict": {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()},
        "draft_baseline": float(draft_baseline),
        "algorithm": "MAPPO_CTDE_HERO_GIFT_V3_55D",
        "metadata": dict(metadata),
        "optimizer_state_dict": optimizer.state_dict(),
        "draft_optimizer_state_dict": draft_optimizer.state_dict(),
    }
    if best_actor_sd is not None:
        payload["best_actor_state_dict"] = {k: v.detach().cpu().clone() for k, v in best_actor_sd.items()}
    if best_draft_sd is not None:
        payload["best_draft_state_dict"] = {k: v.detach().cpu().clone() for k, v in best_draft_sd.items()}
    torch.save(payload, out_path)
    return out_path


def verify_obs55_equivalence_and_legacy_compat(
    *,
    gen1_path: Path,
    gen2_path: Path,
    gen3_path: Path,
    luajit_exe: str | None = None,
) -> dict[str, Any]:
    """Verify:
      1) Legacy Gen-1 & Gen-2 policies remain 44-D in rl_worker.lua.
      2) Gen-3 policy yields exact 55-D observations matching upgrade_obs_44_to_55 (0.0 diff)
         across ALL 18 active beta heroes (all 5 presets).
    """
    compat_results: dict[str, Any] = {}
    with LuaJITWorker(DEFAULT_WORKER_SCRIPT, workdir=DEFAULT_WORKDIR, luajit_exe=luajit_exe) as w:
        for label, ppath, expected_dim in (
            ("gen1_44d", gen1_path, OBS_DIM_LEGACY),
            ("gen2_44d", gen2_path, OBS_DIM_LEGACY),
            ("gen3_55d", gen3_path, OBS_DIM_V3),
        ):
            r = w.send(
                {
                    "cmd": "reset",
                    "seed": 6890,
                    "train_side": "heroes",
                    "scenario": "trolls",
                    "team_preset": "v3_magic_summon",
                    "heroes": list(TEAM_PRESETS["v3_magic_summon"]),
                    "gift_mode": "draft",
                    "policy_mode": "lua_policy",
                    "hero_policy_path": str(ppath),
                    "sync_mode": "step_sync",
                }
            )
            if not r.get("ok"):
                raise AssertionError(f"Compat reset failed for {label}: {r}")
            dims = {hid: len(ent["obs"]) for hid, ent in (r.get("agents") or {}).items()}
            if not dims or any(d != expected_dim for d in dims.values()):
                raise AssertionError(f"{label} expected obs dim {expected_dim}, got {dims}")
            sr = w.send({"cmd": "step", "mode": "lua_policy", "policy_path": str(ppath), "sync_mode": "step_sync"})
            if not sr.get("ok"):
                raise AssertionError(f"Compat step failed for {label}: {sr}")
            compat_results[label] = {"expected_dim": expected_dim, "observed_dims": dims, "ok": True}

        # Check all 18 heroes across all 5 presets: external 44-D upgraded == lua_policy 55-D (exact 0.0 diff).
        seen_heroes: set[str] = set()
        max_diff = 0.0
        for preset in ALL_5_PRESETS:
            r_ext = w.send(
                {
                    "cmd": "reset",
                    "seed": 6891,
                    "train_side": "heroes",
                    "scenario": "trolls",
                    "team_preset": preset,
                    "heroes": list(TEAM_PRESETS[preset]),
                    "gift_mode": "none",
                    "policy_mode": "external",
                    "sync_mode": "step_sync",
                }
            )
            r_lua = w.send(
                {
                    "cmd": "reset",
                    "seed": 6891,
                    "train_side": "heroes",
                    "scenario": "trolls",
                    "team_preset": preset,
                    "heroes": list(TEAM_PRESETS[preset]),
                    "gift_mode": "none",
                    "policy_mode": "lua_policy",
                    "hero_policy_path": str(gen3_path),
                    "sync_mode": "step_sync",
                }
            )
            for hid in sorted(r_ext["agents"].keys()):
                e_ext = r_ext["agents"][hid]
                e_lua = r_lua["agents"][hid]
                kind = str(e_ext["role"])
                assert kind == str(e_lua["role"]), f"Hero role mismatch: {kind} vs {e_lua['role']}"
                obs44 = np.asarray(e_ext["obs"], dtype=np.float32)
                obs55_py = upgrade_obs_44_to_55(obs44, kind)
                obs55_lua = np.asarray(e_lua["obs"], dtype=np.float32)
                assert obs44.shape == (OBS_DIM_LEGACY,)
                assert obs55_lua.shape == (OBS_DIM_V3,)
                # Check lossless unique one-hot
                onehot_sum = float(np.sum(obs55_lua[:7]) + np.sum(obs55_lua[44:55]))
                assert abs(onehot_sum - 1.0) < 1e-6, f"Onehot sum != 1 for {kind}: {onehot_sum}"
                diff = float(np.max(np.abs(obs55_py - obs55_lua)))
                max_diff = max(max_diff, diff)
                if diff != 0.0:
                    raise AssertionError(f"55-D mismatch for {preset}/{hid}/{kind}: max_diff={diff}")
                seen_heroes.add(kind)

    assert len(seen_heroes) == 18, f"Expected all 18 heroes tested, got {len(seen_heroes)}: {sorted(seen_heroes)}"
    return {
        "backwards_compat": compat_results,
        "heroes_checked": len(seen_heroes),
        "obs55_py_vs_lua_max_abs_diff": max_diff,
        "passed": True,
    }


def verify_step_sync_parity_v3(
    *,
    actor: HeroActorV3,
    draft_net: GiftDraftNet,
    gen3_path: Path,
    horde_gen2: Path,
    luajit_exe: str | None = None,
    max_steps: int = 80,
) -> dict[str, Any]:
    """Verify exact 0.0 step_sync trajectory diff between Python external (55-D) and Lua gen3 (55-D)."""
    actor.eval()
    draft_net.eval()
    cases = (
        ("v3_magic_summon", "trolls", 6880),
        ("v4_control_burst", "enigma", 6881),
        ("v5_skirmish", "razor", 6882),
        ("v1_classic", "meepo", 6883),
    )
    results: dict[str, Any] = {}
    with LuaJITWorker(DEFAULT_WORKER_SCRIPT, workdir=DEFAULT_WORKDIR, luajit_exe=luajit_exe) as w_ext, \
         LuaJITWorker(DEFAULT_WORKER_SCRIPT, workdir=DEFAULT_WORKDIR, luajit_exe=luajit_exe) as w_lua:
        for preset, scenario, seed in cases:
            base = {
                "cmd": "reset",
                "seed": seed,
                "train_side": "heroes",
                "scenario": scenario,
                "team_preset": preset,
                "heroes": list(TEAM_PRESETS[preset]),
                "gift_mode": "draft",
                "hero_strategy": "balanced",
                "domain_rand": False,
                "order_cadence": 0.2,
                "max_time": 40.0,
                "sync_mode": "step_sync",
                "horde_policy_mode": "lua_policy",
                "horde_policy_path": str(horde_gen2),
            }
            r_ext = w_ext.send({**base, "policy_mode": "external"})
            # Score pending draft with Python GiftDraftNet deterministically (must match Lua pickGift).
            ext_draft_choices, _ = _extract_draft_records(r_ext, draft_net, deterministic=True)
            if ext_draft_choices:
                r_ext = w_ext.send({**base, "policy_mode": "external", "gift_choices": ext_draft_choices})
            r_lua = w_lua.send({**base, "policy_mode": "lua_policy", "hero_policy_path": str(gen3_path)})
            max_obs_diff = 0.0
            max_rew_diff = 0.0
            max_glob_diff = 0.0
            steps = 0
            while not (r_ext.get("done") or r_lua.get("done")) and steps < max_steps:
                # Compare obs55 and global_obs
                g_diff = float(np.max(np.abs(np.asarray(r_ext["global_obs"]) - np.asarray(r_lua["global_obs"]))))
                max_glob_diff = max(max_glob_diff, g_diff)
                acts: dict[str, int] = {}
                for hid in sorted(r_ext["agents"].keys()):
                    ee = r_ext["agents"][hid]
                    el = r_lua["agents"][hid]
                    if bool(ee.get("alive", True)):
                        o55_py = upgrade_obs_44_to_55(ee["obs"], str(ee["role"]))
                        o55_lua = np.asarray(el["obs"], dtype=np.float32)
                        max_obs_diff = max(max_obs_diff, float(np.max(np.abs(o55_py - o55_lua))))
                        mask = _parse_hero_mask(ee, hid)
                        with torch.no_grad():
                            act_t, _, _, _ = actor.get_action_and_log_prob(
                                torch.from_numpy(o55_py[None, :]),
                                action_mask=torch.from_numpy(mask[None, :]),
                                deterministic=True,
                            )
                        acts[hid] = int(act_t.item())
                r_ext = w_ext.send({"cmd": "step", "mode": "external", "actions": acts, "sync_mode": "step_sync"})
                r_lua = w_lua.send({"cmd": "step", "mode": "lua_policy", "policy_path": str(gen3_path), "sync_mode": "step_sync"})
                steps += 1
                for hid in sorted(r_ext["agents"].keys()):
                    re_ = float(r_ext["agents"][hid].get("reward", 0.0))
                    rl_ = float(r_lua["agents"][hid].get("reward", 0.0))
                    max_rew_diff = max(max_rew_diff, abs(re_ - rl_))
            if max_obs_diff != 0.0 or max_rew_diff != 0.0 or max_glob_diff != 0.0 or r_ext["outcome"] != r_lua["outcome"]:
                raise AssertionError(
                    f"step_sync parity FAILED on {preset}/{scenario}: "
                    f"obs={max_obs_diff}, rew={max_rew_diff}, glob={max_glob_diff}, "
                    f"outcomes={r_ext['outcome']} vs {r_lua['outcome']}"
                )
            results[f"{preset}/{scenario}"] = {
                "seed": seed,
                "steps": steps,
                "outcome": r_ext["outcome"],
                "max_obs_diff": max_obs_diff,
                "max_rew_diff": max_rew_diff,
                "max_glob_diff": max_glob_diff,
                "passed": True,
            }
    return results


def _build_unseen_eval_cases() -> list[dict[str, Any]]:
    """Balanced Graeco-Latin 12x5 unseen suite: every (preset, scenario) pair appears exactly once."""
    cases: list[dict[str, Any]] = []
    for s_idx, seed in enumerate(UNSEEN_SEEDS):
        for p_idx, preset in enumerate(ALL_5_PRESETS):
            scenario = ALL_12_SCENARIOS[(s_idx + p_idx) % len(ALL_12_SCENARIOS)]
            ep_idx = s_idx * len(ALL_5_PRESETS) + p_idx
            cases.append(
                {
                    "ep_idx": ep_idx,
                    "seed": int(seed),
                    "preset": preset,
                    "scenario": scenario,
                    "hero_strategy": HERO_STRATEGIES[ep_idx % len(HERO_STRATEGIES)],
                    "mixed_pids": [0, 1] if (ep_idx % 2 == 0) else [2, 3],
                }
            )
    assert len(cases) == 60
    return cases


def _run_eval_suite_mode(
    pool: ParallelLuaJITPool,
    *,
    mode_name: str,
    cases: Sequence[Mapping[str, Any]],
    horde_gen2: Path,
    hero_gen2: Path,
    hero_gen3: Path,
    max_time: float,
    order_cadence: float,
) -> list[dict[str, Any]]:
    results: list[dict[str, Any]] = []
    num_w = len(pool)
    for start in range(0, len(cases), num_w):
        chunk = list(cases[start : start + num_w])
        with ThreadPoolExecutor(max_workers=len(chunk)) as exc:
            futs = []
            for w_idx, c in enumerate(chunk):
                req: dict[str, Any] = {
                    "cmd": "eval_policy",
                    "seed": int(c["seed"]),
                    "train_side": "heroes",
                    "scenario": str(c["scenario"]),
                    "team_preset": str(c["preset"]),
                    "heroes": list(TEAM_PRESETS[str(c["preset"])]),
                    "gift_mode": "draft",
                    "hero_strategy": str(c["hero_strategy"]),
                    "domain_rand": False,
                    "order_cadence": float(order_cadence),
                    "max_time": float(max_time),
                    "sync_mode": "live_decide",
                    "horde_policy_mode": "lua_policy",
                    "horde_policy_path": str(horde_gen2),
                }
                if mode_name == "scripted_heroes":
                    req["hero_policy_mode"] = "scripted"
                elif mode_name == "gen2_heroes_lua":
                    req["hero_policy_mode"] = "lua_policy"
                    req["hero_policy_path"] = str(hero_gen2)
                elif mode_name == "gen3_heroes_lua":
                    req["hero_policy_mode"] = "lua_policy"
                    req["hero_policy_path"] = str(hero_gen3)
                elif mode_name == "mixed_2gen3_2scripted":
                    req["hero_policy_mode"] = "mixed"
                    req["hero_policy_path"] = str(hero_gen3)
                    req["controlled_hero_pids"] = list(c["mixed_pids"])
                    req["controlled_backend"] = "lua_policy"
                else:
                    raise ValueError(f"Unknown eval mode: {mode_name}")
                futs.append((c, exc.submit(pool.workers[w_idx].send, req)))
            for c, fut in futs:
                resp = fut.result()
                if not resp.get("ok"):
                    raise RuntimeError(f"eval_policy failed ({mode_name}, {c}): {resp}")
                m = resp.get("metrics") or {}
                s = resp.get("summary") or {}
                ac_raw = m.get("action_counts") or {}
                ac = [int(round(float(ac_raw.get(str(i), ac_raw.get(i, 0.0))))) for i in range(ACT_DIM)]
                results.append(
                    {
                        "ep_idx": int(c["ep_idx"]),
                        "seed": int(c["seed"]),
                        "preset": str(c["preset"]),
                        "scenario": str(c["scenario"]),
                        "outcome": str(resp.get("outcome", s.get("outcome", "unknown"))),
                        "victory": 1.0 if str(resp.get("outcome", "")).lower() == "victory" else 0.0,
                        "mean_reward": float(m.get("mean_reward", 0.0)),
                        "hero_deaths": float(m.get("hero_deaths", s.get("hero_deaths", 0.0))),
                        "enemy_kills": float(m.get("enemy_kills", s.get("enemy_kills", 0.0))),
                        "ability_casts": float(m.get("ability_casts", s.get("abilities_cast", 0.0))),
                        "hazard_exposure": float(m.get("hazard_exposure_rate", 0.0)),
                        "runtime_errors": int(round(float(m.get("runtime_error_count", 0.0)))),
                        "duration_s": float(s.get("duration_s", resp.get("time", 0.0))),
                        "action_counts": ac,
                    }
                )
    results.sort(key=lambda x: x["ep_idx"])
    return results


def _summarize_mode_results(rows: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    counts = [0] * ACT_DIM
    outcomes: dict[str, int] = {}
    for r in rows:
        o = str(r["outcome"])
        outcomes[o] = outcomes.get(o, 0) + 1
        for i in range(ACT_DIM):
            counts[i] += int(r["action_counts"][i])
    asum = sum(counts)
    by_preset: dict[str, dict[str, float]] = {}
    for preset in ALL_5_PRESETS:
        pr = [r for r in rows if r["preset"] == preset]
        if pr:
            by_preset[preset] = {
                "mean_reward": round(float(np.mean([r["mean_reward"] for r in pr])), 5),
                "victory_rate": round(float(np.mean([r["victory"] for r in pr])), 4),
                "hero_deaths": round(float(np.mean([r["hero_deaths"] for r in pr])), 3),
                "enemy_kills": round(float(np.mean([r["enemy_kills"] for r in pr])), 2),
            }
    by_scenario: dict[str, dict[str, float]] = {}
    for scen in ALL_12_SCENARIOS:
        sr = [r for r in rows if r["scenario"] == scen]
        if sr:
            by_scenario[scen] = {
                "mean_reward": round(float(np.mean([r["mean_reward"] for r in sr])), 5),
                "victory_rate": round(float(np.mean([r["victory"] for r in sr])), 4),
                "hero_deaths": round(float(np.mean([r["hero_deaths"] for r in sr])), 3),
                "enemy_kills": round(float(np.mean([r["enemy_kills"] for r in sr])), 2),
            }
    return {
        "episodes": len(rows),
        "runtime_errors": sum(int(r["runtime_errors"]) for r in rows),
        "outcomes": outcomes,
        "mean_reward": _mean_se([r["mean_reward"] for r in rows]),
        "victory_rate": _mean_se([r["victory"] for r in rows]),
        "hero_deaths": _mean_se([r["hero_deaths"] for r in rows]),
        "enemy_kills": _mean_se([r["enemy_kills"] for r in rows]),
        "ability_casts": _mean_se([r["ability_casts"] for r in rows]),
        "hazard_exposure": _mean_se([r["hazard_exposure"] for r in rows]),
        "action_distribution": [round(float(c) / float(asum), 4) for c in counts] if asum > 0 else [0.0] * ACT_DIM,
        "by_preset": by_preset,
        "by_scenario": by_scenario,
    }


def _check_v3_seed14_no_softlock(
    *,
    gen3_path: Path,
    horde_gen2: Path,
    luajit_exe: str | None = None,
) -> dict[str, Any]:
    with LuaJITWorker(DEFAULT_WORKER_SCRIPT, workdir=DEFAULT_WORKDIR, luajit_exe=luajit_exe) as w:
        resp = w.send(
            {
                "cmd": "eval_policy",
                "seed": 14,
                "train_side": "heroes",
                "scenario": "trolls",
                "team_preset": "v3_magic_summon",
                "heroes": list(TEAM_PRESETS["v3_magic_summon"]),
                "gift_mode": "draft",
                "hero_strategy": "balanced",
                "domain_rand": False,
                "order_cadence": 0.2,
                "max_time": 75.0,
                "sync_mode": "live_decide",
                "hero_policy_mode": "lua_policy",
                "hero_policy_path": str(gen3_path),
                "horde_policy_mode": "lua_policy",
                "horde_policy_path": str(horde_gen2),
            }
        )
    if not resp.get("ok"):
        raise AssertionError(f"v3_magic_summon seed 14 check failed: {resp}")
    outcome = str(resp.get("outcome", "unknown"))
    rt_err = int(round(float((resp.get("metrics") or {}).get("runtime_error_count", 0.0))))
    if outcome.lower() == "softlock" or rt_err > 0:
        raise AssertionError(f"v3_magic_summon seed 14 regressed: outcome={outcome}, runtime_errors={rt_err}")
    return {
        "seed": 14,
        "preset": "v3_magic_summon",
        "scenario": "trolls",
        "outcome": outcome,
        "duration_s": float((resp.get("summary") or {}).get("duration_s", resp.get("time", 0.0))),
        "enemy_kills": int(round(float((resp.get("metrics") or {}).get("enemy_kills", 0.0)))),
        "hero_deaths": int(round(float((resp.get("metrics") or {}).get("hero_deaths", 0.0)))),
        "ability_casts": int(round(float((resp.get("metrics") or {}).get("ability_casts", 0.0)))),
        "runtime_errors": rt_err,
        "passed": True,
    }


def train_and_evaluate(args: argparse.Namespace) -> dict[str, Any]:
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    if args.torch_threads > 0:
        torch.set_num_threads(int(args.torch_threads))

    horde_gen2 = Path(args.horde_gen2_path).expanduser().resolve()
    horde_gen3 = Path(args.horde_gen3_path).expanduser().resolve()
    hero_gen1 = Path(args.hero_gen1_path).expanduser().resolve()
    hero_gen2 = Path(args.hero_gen2_path).expanduser().resolve()
    for req_p in (horde_gen2, horde_gen3, hero_gen1, hero_gen2):
        if not req_p.is_file():
            raise FileNotFoundError(f"Required policy file not found: {req_p}")

    ckpt_out = Path(args.checkpoint_out).expanduser().resolve()
    best_ckpt_out = Path(args.best_checkpoint_out).expanduser().resolve()
    lua_out = Path(args.export_lua_out).expanduser().resolve()
    report_out = Path(args.report_out).expanduser().resolve()

    actor = HeroActorV3(obs_dim=OBS_DIM_V3, act_dim=ACT_DIM, hidden=HERO_HIDDEN_V3)
    critic = CentralHeroCriticV3(local_dim=OBS_DIM_V3, global_dim=GLOBAL_DIM, hidden=HERO_HIDDEN_V3)
    draft_net = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=DRAFT_HIDDEN_V3)

    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=float(args.lr),
        eps=1e-5,
    )
    draft_opt = torch.optim.Adam(draft_net.parameters(), lr=float(args.draft_lr), eps=1e-5)

    rng = random.Random(int(args.seed) + 31337)
    next_ep_idx = 0
    total_env_steps = 0
    total_transitions = 0
    draft_baseline = 0.0
    best_eval_score: float | None = None
    best_update: int | None = None
    best_actor_sd: dict[str, torch.Tensor] | None = None
    best_draft_sd: dict[str, torch.Tensor] | None = None
    history: list[dict[str, Any]] = []
    val_history: list[dict[str, Any]] = []

    t_start = time.perf_counter()
    print(
        f"[HERO-GEN3] Starting 55-D 18-hero MAPPO | updates={args.updates} workers={args.num_workers} "
        f"steps={args.steps_per_update} hidden={HERO_HIDDEN_V3} ent={args.ent_start}->{args.ent_end}",
        flush=True,
    )

    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=DEFAULT_WORKER_SCRIPT,
        workdir=DEFAULT_WORKDIR,
        luajit_exe=args.luajit_exe,
        request_timeout=args.request_timeout,
    ) as pool:
        def _init_workers():
            nonlocal next_ep_idx
            cfgs, counts, labels = [], [], []
            for _ in range(args.num_workers):
                cfg, k, lbl = _sample_train_config(
                    ep_id=next_ep_idx,
                    train_seed=args.seed,
                    horde_gen2=horde_gen2,
                    horde_gen3=horde_gen3,
                    domain_rand=args.domain_rand,
                    base_cadence=args.order_cadence,
                    max_time=args.max_time,
                    rng=rng,
                )
                next_ep_idx += 1
                cfgs.append(cfg)
                counts.append(k)
                labels.append(lbl)
            resps = pool.reset_all(cfgs)
            obs_w = [_extract_controlled_obs_v3(r) for r in resps]
            mask_w = [_extract_controlled_masks(r) for r in resps]
            glob_w = [_parse_global_obs(r) for r in resps]
            trajs: list[dict[str, list[StepRecord]]] = [{} for _ in range(args.num_workers)]
            accs: list[EpisodeAccumulator] = []
            pending_dc: list[dict[str, int]] = []
            for cfg, r, k, lbl in zip(cfgs, resps, counts, labels):
                acc = EpisodeAccumulator(
                    seed=int(cfg["seed"]),
                    scenario=str(cfg["scenario"]),
                    team_preset=str(cfg["team_preset"]),
                    hero_strategy=str(cfg["hero_strategy"]),
                    horde_label=lbl,
                    mixed_learned_count=k,
                )
                dc, drs = _extract_draft_records(r, draft_net, deterministic=False)
                acc.draft_records.extend(drs)
                accs.append(acc)
                pending_dc.append(dc)
            return obs_w, mask_w, glob_w, trajs, accs, pending_dc

        obs_by_w, mask_by_w, global_by_w, active_traj, ep_acc, pending_draft_choices = _init_workers()

        for update in range(1, int(args.updates) + 1):
            u_start = time.perf_counter()
            frac = float(update - 1) / float(max(1, int(args.updates) - 1))
            ent_coef = args.ent_start + frac * (args.ent_end - args.ent_start)
            cur_lr = float(args.lr) * (1.0 - 0.85 * frac) if args.anneal_lr else float(args.lr)
            for pg in optimizer.param_groups:
                pg["lr"] = cur_lr

            actor.eval()
            critic.eval()
            buf_obs: list[np.ndarray] = []
            buf_mask: list[np.ndarray] = []
            buf_glob: list[np.ndarray] = []
            buf_act: list[int] = []
            buf_lp: list[float] = []
            buf_adv: list[float] = []
            buf_ret: list[float] = []
            buf_val: list[float] = []
            completed_eps: list[dict[str, Any]] = []
            ep_draft_data: list[tuple[list[Any], float]] = []

            def _flush(w: int, hid: str, boot_val: float) -> None:
                seg = active_traj[w].pop(hid, None)
                if not seg:
                    return
                advs, rets = compute_gae_for_segment(
                    seg, bootstrap_value=boot_val, gamma=args.gamma, gae_lambda=args.gae_lambda
                )
                for rec, a, rt in zip(seg, advs, rets):
                    buf_obs.append(rec.obs)
                    buf_mask.append(rec.mask)
                    buf_glob.append(rec.global_obs)
                    buf_act.append(rec.action)
                    buf_lp.append(rec.log_prob)
                    buf_adv.append(a)
                    buf_ret.append(rt)
                    buf_val.append(rec.value)

            env_steps_upd = 0
            for _ in range(args.steps_per_update):
                flat_obs: list[np.ndarray] = []
                flat_mask: list[np.ndarray] = []
                flat_glob: list[np.ndarray] = []
                flat_keys: list[tuple[int, str]] = []
                for w in range(args.num_workers):
                    g = global_by_w[w]
                    for hid, ovec in obs_by_w[w].items():
                        flat_obs.append(ovec)
                        flat_mask.append(mask_by_w[w].get(hid, np.ones((ACT_DIM,), dtype=np.float32)))
                        flat_glob.append(g)
                        flat_keys.append((w, hid))

                actions_list: list[dict[str, int]] = [{} for _ in range(args.num_workers)]
                pending: list[dict[str, tuple[np.ndarray, np.ndarray, np.ndarray, int, float, float]]] = [
                    {} for _ in range(args.num_workers)
                ]
                if flat_obs:
                    obs_t = torch.from_numpy(np.stack(flat_obs, axis=0).astype(np.float32, copy=False))
                    mask_t = torch.from_numpy(np.stack(flat_mask, axis=0).astype(np.float32, copy=False))
                    glob_t = torch.from_numpy(np.stack(flat_glob, axis=0).astype(np.float32, copy=False))
                    with torch.no_grad():
                        act_t, lp_t, _, _ = actor.get_action_and_log_prob(obs_t, action_mask=mask_t, deterministic=False)
                        val_t = critic(obs_t, glob_t)
                    acts_np = act_t.numpy()
                    lps_np = lp_t.numpy()
                    vals_np = val_t.numpy()
                    for idx, (w, hid) in enumerate(flat_keys):
                        a_id = int(acts_np[idx])
                        actions_list[w][hid] = a_id
                        pending[w][hid] = (
                            flat_obs[idx],
                            flat_mask[idx],
                            flat_glob[idx],
                            a_id,
                            float(lps_np[idx]),
                            float(vals_np[idx]),
                        )

                with ThreadPoolExecutor(max_workers=args.num_workers) as exc:
                    futs = []
                    for w in range(args.num_workers):
                        extra: dict[str, Any] = {}
                        if pending_draft_choices[w]:
                            extra["gift_choices"] = pending_draft_choices[w]
                            pending_draft_choices[w] = {}
                        futs.append(exc.submit(pool.step_one, w, actions_list[w], **extra))
                    responses = [f.result() for f in futs]
                env_steps_upd += args.num_workers

                trunc_keys: list[tuple[int, str]] = []
                trunc_obs: list[np.ndarray] = []
                trunc_glob: list[np.ndarray] = []
                done_workers: list[int] = []

                for w in range(args.num_workers):
                    resp = responses[w]
                    dc, drs = _extract_draft_records(resp, draft_net, deterministic=False)
                    if dc:
                        pending_draft_choices[w] = dc
                    if drs:
                        ep_acc[w].draft_records.extend(drs)

                    ep_done = bool(resp.get("done", False))
                    ep_trunc = _is_truncated_outcome(ep_done, str(resp.get("outcome", "running")))
                    next_glob = _parse_global_obs(resp)
                    raw_agents = resp.get("agents") or {}
                    counted_rew: dict[str, float] = {}
                    next_obs_map: dict[str, np.ndarray] = {}
                    next_mask_map: dict[str, np.ndarray] = {}

                    for hid, (o_prev, m_prev, g_prev, a_prev, lp_prev, v_prev) in pending[w].items():
                        entry = raw_agents.get(hid)
                        if entry is None:
                            counted_rew[hid] = 0.0
                            active_traj[w].setdefault(hid, []).append(
                                StepRecord(o_prev, m_prev, g_prev, a_prev, lp_prev, 0.0, v_prev)
                            )
                            _flush(w, hid, 0.0)
                            continue
                        rew = float(entry.get("reward", 0.0))
                        if not math.isfinite(rew):
                            raise ValueError(f"Non-finite reward for {hid}: {rew}")
                        counted_rew[hid] = rew
                        alive = bool(entry.get("alive", True))
                        active_traj[w].setdefault(hid, []).append(
                            StepRecord(o_prev, m_prev, g_prev, a_prev, lp_prev, rew, v_prev)
                        )
                        if not alive:
                            _flush(w, hid, 0.0)
                        elif ep_done:
                            if ep_trunc:
                                trunc_keys.append((w, hid))
                                trunc_obs.append(_parse_hero_obs_v3(entry, hid))
                                trunc_glob.append(next_glob)
                            else:
                                _flush(w, hid, 0.0)
                        else:
                            next_obs_map[hid] = _parse_hero_obs_v3(entry, hid)
                            next_mask_map[hid] = _parse_hero_mask(entry, hid)

                    if not ep_done:
                        for hid in sorted(str(k) for k in raw_agents.keys()):
                            if hid in pending[w]:
                                continue
                            entry = raw_agents[hid]
                            if isinstance(entry, Mapping) and bool(entry.get("alive", True)) and bool(entry.get("controlled", True)):
                                next_obs_map[hid] = _parse_hero_obs_v3(entry, hid)
                                next_mask_map[hid] = _parse_hero_mask(entry, hid)

                    ep_acc[w].record_step(resp, submitted_actions=actions_list[w], counted_rewards=counted_rew)
                    if ep_done:
                        done_workers.append(w)
                    else:
                        obs_by_w[w] = next_obs_map
                        mask_by_w[w] = next_mask_map
                        global_by_w[w] = next_glob

                if trunc_keys:
                    t_o = torch.from_numpy(np.stack(trunc_obs, axis=0).astype(np.float32, copy=False))
                    t_g = torch.from_numpy(np.stack(trunc_glob, axis=0).astype(np.float32, copy=False))
                    with torch.no_grad():
                        t_v = critic(t_o, t_g).numpy()
                    for idx, (w, hid) in enumerate(trunc_keys):
                        _flush(w, hid, float(t_v[idx]))

                if done_workers:
                    reset_cfgs, reset_counts, reset_labels = [], [], []
                    for w in done_workers:
                        for stale_hid in list(active_traj[w].keys()):
                            _flush(w, stale_hid, 0.0)
                        ep_sum = ep_acc[w].finalize()
                        completed_eps.append(ep_sum)
                        if ep_acc[w].draft_records:
                            # Length- and hero-count-normalized draft return
                            mean_sr = float(ep_sum.get("mean_step_reward") or 0.0)
                            won = bool(ep_sum.get("victory", False))
                            wiped = str(ep_sum.get("outcome", "")).lower() == "wipe"
                            out_bonus = 0.35 if won else (-0.25 if wiped else -0.10)
                            deaths_pen = 0.06 * float(ep_sum.get("hero_deaths") or 0.0)
                            norm_ret = mean_sr + out_bonus - deaths_pen
                            ep_draft_data.append((list(ep_acc[w].draft_records), float(norm_ret)))
                        cfg, k, lbl = _sample_train_config(
                            ep_id=next_ep_idx,
                            train_seed=args.seed,
                            horde_gen2=horde_gen2,
                            horde_gen3=horde_gen3,
                            domain_rand=args.domain_rand,
                            base_cadence=args.order_cadence,
                            max_time=args.max_time,
                            rng=rng,
                        )
                        next_ep_idx += 1
                        reset_cfgs.append(cfg)
                        reset_counts.append(k)
                        reset_labels.append(lbl)
                    r_resps = _reset_subset(pool, done_workers, reset_cfgs)
                    for w, cfg, k, lbl in zip(done_workers, reset_cfgs, reset_counts, reset_labels):
                        rr = r_resps[w]
                        obs_by_w[w] = _extract_controlled_obs_v3(rr)
                        mask_by_w[w] = _extract_controlled_masks(rr)
                        global_by_w[w] = _parse_global_obs(rr)
                        active_traj[w] = {}
                        acc = EpisodeAccumulator(
                            seed=int(cfg["seed"]),
                            scenario=str(cfg["scenario"]),
                            team_preset=str(cfg["team_preset"]),
                            hero_strategy=str(cfg["hero_strategy"]),
                            horde_label=lbl,
                            mixed_learned_count=k,
                        )
                        dc, drs = _extract_draft_records(rr, draft_net, deterministic=False)
                        pending_draft_choices[w] = dc
                        acc.draft_records.extend(drs)
                        ep_acc[w] = acc

            tail_keys: list[tuple[int, str]] = []
            tail_obs: list[np.ndarray] = []
            tail_glob: list[np.ndarray] = []
            for w in range(args.num_workers):
                g = global_by_w[w]
                for hid, seg in active_traj[w].items():
                    if not seg:
                        continue
                    o = obs_by_w[w].get(hid)
                    if o is None:
                        _flush(w, hid, 0.0)
                        continue
                    tail_keys.append((w, hid))
                    tail_obs.append(o)
                    tail_glob.append(g)
            if tail_keys:
                t_o = torch.from_numpy(np.stack(tail_obs, axis=0).astype(np.float32, copy=False))
                t_g = torch.from_numpy(np.stack(tail_glob, axis=0).astype(np.float32, copy=False))
                with torch.no_grad():
                    t_v = critic(t_o, t_g).numpy()
                for idx, (w, hid) in enumerate(tail_keys):
                    _flush(w, hid, float(t_v[idx]))
            for w in range(args.num_workers):
                active_traj[w].clear()

            batch = _collate_rollout(buf_obs, buf_mask, buf_glob, buf_act, buf_lp, buf_adv, buf_ret, buf_val)
            transitions = len(batch) if batch is not None else 0
            total_env_steps += env_steps_upd
            total_transitions += transitions
            if batch is None or transitions == 0:
                continue

            ppo_stats = ppo_update_heroes_v3(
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
            draft_baseline, draft_loss = reinforce_update_draft(
                draft_net,
                draft_opt,
                ep_draft_data,
                baseline=draft_baseline,
                ent_coef=0.01,
                max_grad_norm=args.max_grad_norm,
            )

            ep_sum_all = _aggregate_eps(completed_eps)
            total_elapsed = time.perf_counter() - t_start
            history.append(
                {
                    "update": update,
                    "elapsed_s": round(total_elapsed, 2),
                    "update_s": round(time.perf_counter() - u_start, 2),
                    "env_steps": env_steps_upd,
                    "transitions": transitions,
                    "lr": round(cur_lr, 6),
                    "ent_coef": round(ent_coef, 5),
                    "draft_baseline": round(draft_baseline, 4),
                    "draft_loss": round(draft_loss, 4),
                    "ppo": ppo_stats,
                    "completed_episodes": len(completed_eps),
                    "train_mean_rew": round(float(ep_sum_all.get("mean_step_reward", 0.0)), 5) if completed_eps else None,
                    "train_win_rate": round(float(ep_sum_all.get("victory_rate", 0.0)), 4) if completed_eps else None,
                }
            )
            if update == 1 or update % 5 == 0 or update == int(args.updates):
                print(
                    f"[HERO-GEN3] upd {update:02d}/{args.updates} | trans={transitions:4d} | "
                    f"ent={ppo_stats['entropy']:.3f} ev={ppo_stats['explained_var']:+.2f} "
                    f"pi={ppo_stats['policy_loss']:+.4f} vf={ppo_stats['value_loss']:.4f} | "
                    f"eps={len(completed_eps):2d} rew={ep_sum_all.get('mean_step_reward')} | t={total_elapsed:.1f}s",
                    flush=True,
                )

            if (update % args.eval_every == 0) or update == int(args.updates):
                val_sum, val_eps = _run_validation_v3(
                    pool,
                    actor=actor,
                    draft_net=draft_net,
                    horde_gen2=horde_gen2,
                    horde_gen3=horde_gen3,
                    max_time=args.max_time,
                    order_cadence=args.order_cadence,
                )
                val_score = float(val_sum.get("mean_step_reward", 0.0))
                val_history.append({"update": update, "summary": val_sum, "episodes": val_eps})
                print(
                    f"[HERO-GEN3][VAL] upd={update:02d} rew={val_score:.5f} "
                    f"win={val_sum.get('victory_rate'):.2f} deaths={val_sum.get('hero_deaths'):.2f} "
                    f"kills={val_sum.get('enemy_kills'):.1f} casts={val_sum.get('ability_casts'):.1f} "
                    f"haz={val_sum.get('hazard_exposure'):.3f} acts={val_sum.get('action_distribution')}",
                    flush=True,
                )
                if best_eval_score is None or val_score > best_eval_score:
                    best_eval_score = val_score
                    best_update = update
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_draft_sd = {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()}
                    best_meta = {
                        "algorithm": "MAPPO_CTDE_HERO_GIFT_V3_55D",
                        "seed": int(args.seed),
                        "updates": int(update),
                        "best_update": int(update),
                        "best_eval_score": float(best_eval_score),
                        "obs_dim": OBS_DIM_V3,
                        "global_dim": GLOBAL_DIM,
                        "act_dim": ACT_DIM,
                        "draft_feat_dim": DRAFT_FEAT_DIM,
                        "hidden": list(HERO_HIDDEN_V3),
                        "draft_hidden": DRAFT_HIDDEN_V3,
                        "scenarios": list(ALL_12_SCENARIOS),
                        "team_presets": list(ALL_5_PRESETS),
                        "hero_order_18": list(HERO_ORDER_18),
                    }
                    save_v3_checkpoint(
                        best_ckpt_out,
                        actor=actor,
                        critic=critic,
                        draft_net=draft_net,
                        draft_baseline=draft_baseline,
                        metadata=best_meta,
                        optimizer=optimizer,
                        draft_optimizer=draft_opt,
                        best_actor_sd=best_actor_sd,
                        best_draft_sd=best_draft_sd,
                    )
                if update < int(args.updates):
                    obs_by_w, mask_by_w, global_by_w, active_traj, ep_acc, pending_draft_choices = _init_workers()

    train_wall_s = time.perf_counter() - t_start
    final_meta = {
        "algorithm": "MAPPO_CTDE_HERO_GIFT_V3_55D",
        "seed": int(args.seed),
        "trained_steps": int(total_transitions),
        "trained_env_steps": int(total_env_steps),
        "updates": int(args.updates),
        "best_update": int(best_update) if best_update is not None else int(args.updates),
        "best_eval_score": float(best_eval_score) if best_eval_score is not None else 0.0,
        "obs_dim": OBS_DIM_V3,
        "global_dim": GLOBAL_DIM,
        "act_dim": ACT_DIM,
        "draft_feat_dim": DRAFT_FEAT_DIM,
        "hidden": list(HERO_HIDDEN_V3),
        "draft_hidden": DRAFT_HIDDEN_V3,
        "scenarios": list(ALL_12_SCENARIOS),
        "team_presets": list(ALL_5_PRESETS),
        "hero_order_18": list(HERO_ORDER_18),
        "val_seeds": [c[0] for c in VAL_CASES],
        "unseen_seeds": list(UNSEEN_SEEDS),
        "ent_start": float(args.ent_start),
        "ent_end": float(args.ent_end),
        "max_grad_norm": float(args.max_grad_norm),
        "horde_opponents": ["baseline", "exported_horde_policy_gen2.lua", "exported_horde_policy_gen3.lua"],
        "exported_source": f"best@{best_update}" if best_actor_sd is not None else f"final@{args.updates}",
    }
    saved_final = save_v3_checkpoint(
        ckpt_out,
        actor=actor,
        critic=critic,
        draft_net=draft_net,
        draft_baseline=draft_baseline,
        metadata=final_meta,
        optimizer=optimizer,
        draft_optimizer=draft_opt,
        best_actor_sd=best_actor_sd,
        best_draft_sd=best_draft_sd,
    )

    chosen_actor_sd = best_actor_sd if best_actor_sd is not None else actor.state_dict()
    chosen_draft_sd = best_draft_sd if best_draft_sd is not None else draft_net.state_dict()
    exported_lua = export_hero_v3_policy_to_lua(chosen_actor_sd, chosen_draft_sd, lua_out, metadata=final_meta)

    p_actor = HeroActorV3(obs_dim=OBS_DIM_V3, act_dim=ACT_DIM, hidden=HERO_HIDDEN_V3)
    p_actor.load_state_dict(chosen_actor_sd, strict=True)
    p_draft = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=DRAFT_HIDDEN_V3)
    p_draft.load_state_dict(chosen_draft_sd, strict=True)

    print("[HERO-GEN3] Verifying export parity, sandbox, 55-D obs equivalence, legacy compat, step_sync, and seed 14...", flush=True)
    num_parity = verify_hero_v3_python_lua_parity(
        p_actor, p_draft, exported_lua, num_samples=200, seed=12345, atol=1e-5, luajit_exe=args.luajit_exe
    )
    sandbox_check = scan_forbidden_tokens_and_sandbox(exported_lua, luajit_exe=args.luajit_exe)
    obs_compat_check = verify_obs55_equivalence_and_legacy_compat(
        gen1_path=hero_gen1, gen2_path=hero_gen2, gen3_path=exported_lua, luajit_exe=args.luajit_exe
    )
    step_sync_check = verify_step_sync_parity_v3(
        actor=p_actor, draft_net=p_draft, gen3_path=exported_lua, horde_gen2=horde_gen2, luajit_exe=args.luajit_exe
    )
    seed14_check = _check_v3_seed14_no_softlock(
        gen3_path=exported_lua, horde_gen2=horde_gen2, luajit_exe=args.luajit_exe
    )
    print(
        f"[HERO-GEN3][VERIFY] actor_diff={num_parity['max_abs_diff']:.3e} ({num_parity['argmax_matches']}/200) "
        f"draft_diff={num_parity['draft_max_abs_diff']:.3e} ({num_parity['draft_argmax_matches']}/200) "
        f"sandbox=OK obs55_diff={obs_compat_check['obs55_py_vs_lua_max_abs_diff']} "
        f"seed14={seed14_check['outcome']} ({seed14_check['duration_s']}s)",
        flush=True,
    )

    # Disjoint 12x5 unseen evaluation (seeds 6900..6911, 60 episodes/mode = 240 total episodes)
    eval_t0 = time.perf_counter()
    cases = _build_unseen_eval_cases()
    modes = ("scripted_heroes", "gen2_heroes_lua", "gen3_heroes_lua", "mixed_2gen3_2scripted")
    raw_by_mode: dict[str, list[dict[str, Any]]] = {}
    summary_by_mode: dict[str, dict[str, Any]] = {}
    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=DEFAULT_WORKER_SCRIPT,
        workdir=DEFAULT_WORKDIR,
        luajit_exe=args.luajit_exe,
        request_timeout=args.request_timeout,
    ) as eval_pool:
        for mname in modes:
            mt0 = time.perf_counter()
            rows = _run_eval_suite_mode(
                eval_pool,
                mode_name=mname,
                cases=cases,
                horde_gen2=horde_gen2,
                hero_gen2=hero_gen2,
                hero_gen3=exported_lua,
                max_time=args.eval_max_time,
                order_cadence=args.order_cadence,
            )
            raw_by_mode[mname] = rows
            summary_by_mode[mname] = _summarize_mode_results(rows)
            sm = summary_by_mode[mname]
            print(
                f"[HERO-GEN3][EVAL] {mname:22s} | rew={sm['mean_reward']['mean']:.5f} "
                f"win={sm['victory_rate']['mean']:.3f} deaths={sm['hero_deaths']['mean']:.2f} "
                f"kills={sm['enemy_kills']['mean']:.2f} casts={sm['ability_casts']['mean']:.2f} "
                f"haz={sm['hazard_exposure']['mean']:.4f} errs={sm['runtime_errors']} "
                f"wall={time.perf_counter()-mt0:.1f}s",
                flush=True,
            )

    delta_metrics = ("mean_reward", "victory_rate", "hero_deaths", "enemy_kills", "ability_casts", "hazard_exposure")
    metric_key_map = {"victory_rate": "victory"}

    def _compute_deltas(a_name: str, b_name: str) -> dict[str, dict[str, float]]:
        ar = raw_by_mode[a_name]
        br = raw_by_mode[b_name]
        out: dict[str, dict[str, float]] = {}
        for dm in delta_metrics:
            rk = metric_key_map.get(dm, dm)
            out[dm] = _paired_delta([r[rk] for r in ar], [r[rk] for r in br])
        return out

    paired_deltas = {
        "gen3_minus_scripted": _compute_deltas("gen3_heroes_lua", "scripted_heroes"),
        "gen3_minus_gen2": _compute_deltas("gen3_heroes_lua", "gen2_heroes_lua"),
        "mixed_gen3_minus_scripted": _compute_deltas("mixed_2gen3_2scripted", "scripted_heroes"),
    }

    report = {
        "model": "heroes_gen3_18hero_id",
        "architecture": {
            "actor": f"{OBS_DIM_V3}->{HERO_HIDDEN_V3[0]}->{HERO_HIDDEN_V3[1]}->{ACT_DIM} (Tanh)",
            "critic": f"{OBS_DIM_V3 + GLOBAL_DIM}->{HERO_HIDDEN_V3[0]}->{HERO_HIDDEN_V3[1]}->1 (Tanh)",
            "draft": f"{DRAFT_FEAT_DIM}->{DRAFT_HIDDEN_V3}->1 (Tanh)",
            "obs_dim": OBS_DIM_V3,
            "legacy_obs_dim_supported": OBS_DIM_LEGACY,
            "hero_order_18": list(HERO_ORDER_18),
        },
        "training": {
            "seed": int(args.seed),
            "updates": int(args.updates),
            "steps_per_update": int(args.steps_per_update),
            "num_workers": int(args.num_workers),
            "domain_rand": bool(args.domain_rand),
            "max_time": float(args.max_time),
            "lr": float(args.lr),
            "draft_lr": float(args.draft_lr),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "max_grad_norm": float(args.max_grad_norm),
            "total_env_steps": int(total_env_steps),
            "total_agent_transitions": int(total_transitions),
            "wall_time_s": round(train_wall_s, 2),
            "best_update": best_update,
            "best_eval_score": round(best_eval_score, 5) if best_eval_score is not None else None,
            "final_checkpoint": str(saved_final),
            "best_checkpoint": str(best_ckpt_out) if best_actor_sd is not None else None,
            "exported_lua": str(exported_lua),
            "horde_opponents": ["baseline", "exported_horde_policy_gen2.lua", "exported_horde_policy_gen3.lua"],
            "history": history,
            "val_cases": [{"seed": s, "preset": p, "scenario": sc, "horde": h} for s, p, sc, h in VAL_CASES],
            "val_history": val_history,
        },
        "verification": {
            "numerical_parity": num_parity,
            "forbidden_tokens_and_sandbox": sandbox_check,
            "obs55_equivalence_and_legacy_compat": obs_compat_check,
            "step_sync_parity": step_sync_check,
            "v3_magic_summon_seed14_check": seed14_check,
        },
        "unseen_evaluation": {
            "design": "balanced_graeco_latin_12x5 (every (preset, scenario) pair exactly once per mode)",
            "unseen_seeds": list(UNSEEN_SEEDS),
            "presets": list(ALL_5_PRESETS),
            "scenarios": list(ALL_12_SCENARIOS),
            "opponent": "exported_horde_policy_gen2.lua",
            "gift_mode": "draft",
            "max_time": float(args.eval_max_time),
            "episodes_per_mode": len(cases),
            "total_episodes": len(cases) * len(modes),
            "wall_seconds": round(time.perf_counter() - eval_t0, 2),
            "summary": summary_by_mode,
            "paired_deltas": paired_deltas,
        },
    }

    report_out.parent.mkdir(parents=True, exist_ok=True)
    report_out.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8", newline="\n")
    print(f"[HERO-GEN3] Report written to {report_out} (total wall={time.perf_counter()-t_start:.1f}s)", flush=True)
    return report


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="Gen-3 18-Hero Identity-Aware Allied Hero MAPPO Trainer (55-D).")
    p.add_argument("--seed", type=int, default=707)
    p.add_argument("--updates", type=int, default=70)
    p.add_argument("--steps-per-update", type=int, default=48)
    p.add_argument("--num-workers", type=int, default=6)
    p.add_argument("--domain-rand", dest="domain_rand", action=argparse.BooleanOptionalAction, default=True)
    p.add_argument("--order-cadence", type=float, default=0.2)
    p.add_argument("--max-time", type=float, default=60.0)
    p.add_argument("--eval-max-time", type=float, default=60.0)
    p.add_argument("--gamma", type=float, default=0.92)
    p.add_argument("--gae-lambda", type=float, default=0.95)
    p.add_argument("--clip-eps", type=float, default=0.2)
    p.add_argument("--vf-coef", type=float, default=0.5)
    p.add_argument("--ent-start", type=float, default=0.030)
    p.add_argument("--ent-end", type=float, default=0.006)
    p.add_argument("--max-grad-norm", type=float, default=0.5)
    p.add_argument("--lr", type=float, default=8e-4)
    p.add_argument("--draft-lr", type=float, default=3e-3)
    p.add_argument("--anneal-lr", dest="anneal_lr", action=argparse.BooleanOptionalAction, default=True)
    p.add_argument("--ppo-epochs", type=int, default=4)
    p.add_argument("--minibatch-size", type=int, default=256)
    p.add_argument("--eval-every", type=int, default=10)
    p.add_argument("--torch-threads", type=int, default=min(4, os.cpu_count() or 1))
    p.add_argument("--request-timeout", type=float, default=90.0)
    p.add_argument("--luajit-exe", default=None)
    p.add_argument("--horde-gen2-path", default=str(DEFAULT_HORDE_GEN2))
    p.add_argument("--horde-gen3-path", default=str(DEFAULT_HORDE_GEN3))
    p.add_argument("--hero-gen1-path", default=str(DEFAULT_HERO_GEN1))
    p.add_argument("--hero-gen2-path", default=str(DEFAULT_HERO_GEN2))
    p.add_argument("--checkpoint-out", default=str(DEFAULT_CKPT_OUT))
    p.add_argument("--best-checkpoint-out", default=str(DEFAULT_BEST_CKPT_OUT))
    p.add_argument("--export-lua-out", default=str(DEFAULT_HERO_GEN3_OUT))
    p.add_argument("--report-out", default=str(DEFAULT_REPORT_OUT))
    return p


def main(argv: list[str] | None = None) -> int:
    args = build_arg_parser().parse_args(argv)
    train_and_evaluate(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
