"""PyTorch CTDE MAPPO trainer for Winter Coop Allied Heroes + 3x3 Gift Draft Policy.

Trains:
  - Decentralized shared actor ``HeroActor(44 -> 64 -> 64 -> 10, Tanh)``
  - Training-only centralized critic ``CentralHeroCritic([44 || 10] -> 64 -> 64 -> 1, Tanh)``
  - Episodic REINFORCE gift draft scorer ``GiftDraftNet(12 -> 32 -> 1, Tanh)``

Exports BOTH ``HeroActor`` and ``GiftDraftNet`` into a single zero-dependency pure
Lua 5.1 / LuaJIT module (``simulation/lua/exported_hero_policy.lua``) with automated
PyTorch-vs-LuaJIT numerical parity verification (``< 1e-5``, ``200/200`` argmax).

Follows ``simulation/docs/STAGE4_CONTRACT.md`` §5-§6.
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
import subprocess
import tempfile
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical
import torch.nn.functional as F

try:
    from .export_policy_lua import _fmt_float, _format_lua_array_1d, _format_lua_value
    from .luajit_bridge import ParallelLuaJITPool, discover_luajit_exe
    from .winter_coop_env import HERO_STRATEGIES, _TRUNCATION_OUTCOMES, _validate_vector
except ImportError:
    from export_policy_lua import _fmt_float, _format_lua_array_1d, _format_lua_value
    from luajit_bridge import ParallelLuaJITPool, discover_luajit_exe
    from winter_coop_env import HERO_STRATEGIES, _TRUNCATION_OUTCOMES, _validate_vector

OBS_DIM = 44
ACT_DIM = 10
GLOBAL_DIM = 10
DRAFT_FEAT_DIM = 12

TEAM_PRESETS: dict[str, tuple[str, ...]] = {
    "v2_core": (
        "npc_dota_hero_sven",
        "npc_dota_hero_drow_ranger",
        "npc_dota_hero_wisp",
        "npc_dota_hero_pudge",
    ),
    "v1_classic": (
        "npc_dota_hero_juggernaut",
        "npc_dota_hero_puck",
        "npc_dota_hero_bounty_hunter",
        "npc_dota_hero_sven",
    ),
    "v3_magic_summon": (
        "npc_dota_hero_lich",
        "npc_dota_hero_lycan",
        "npc_dota_hero_techies",
        "npc_dota_hero_brewmaster",
    ),
    "v4_control_burst": (
        "npc_dota_hero_chen",
        "npc_dota_hero_earth_spirit",
        "npc_dota_hero_templar_assassin",
        "npc_dota_hero_faceless_void",
    ),
    "v5_skirmish": (
        "npc_dota_hero_primal_beast",
        "npc_dota_hero_batrider",
        "npc_dota_hero_silencer",
        "npc_dota_hero_sven",
    ),
}

DEFAULT_SCENARIOS: tuple[str, ...] = ("trolls", "forest", "bears", "ogre_duo", "enigma")

HERO_REWARD_KEYS: tuple[str, ...] = (
    "r_combat_progress",
    "r_survival_dodge",
    "r_teamwork_role",
    "r_ability_usage",
)

HERO_BEHAVIOR_KEYS: tuple[str, ...] = (
    "hazard_dodge_rate",
    "hazard_exposure_rate",
    "ability_casts",
    "ally_heals_or_peels",
    "hero_deaths",
    "enemy_kills",
    "victory",
)

ALL_HERO_METRIC_KEYS: tuple[str, ...] = HERO_REWARD_KEYS + HERO_BEHAVIOR_KEYS

DEFAULT_WORKER_SCRIPT = Path(__file__).resolve().parent.parent / "lua" / "rl_worker.lua"
DEFAULT_HORDE_POLICY = Path(__file__).resolve().parent.parent / "lua" / "exported_horde_policy.lua"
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


class HeroActor(nn.Module):
    """Decentralized shared hero actor: ``44 -> H1 [Tanh] -> H2 [Tanh] -> 10``."""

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
        action_mask: torch.Tensor | None = None,
        *,
        deterministic: bool = False,
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
        logits = self.forward(obs)
        if not torch.all(torch.isfinite(logits)):
            raise RuntimeError("HeroActor produced non-finite logits.")
        if action_mask is not None:
            valid = action_mask > 0.5
            # Guard against all-zero masks by allowing action 8 (REGROUP_TEAM) if row is empty
            empty = ~valid.any(dim=-1, keepdim=True)
            if empty.any():
                valid = valid.clone()
                valid[:, 8:9] = valid[:, 8:9] | empty
            logits = logits.masked_fill(~valid, -1e9)
        dist = Categorical(logits=logits)
        if action is None:
            action = torch.argmax(logits, dim=-1) if deterministic else dist.sample()
        return action, dist.log_prob(action), dist.entropy(), logits


class CentralHeroCritic(nn.Module):
    """Training-only CTDE centralized critic: ``[local (44) || global (10)] -> H1 -> H2 -> 1``."""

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
            raise RuntimeError("CentralHeroCritic produced non-finite values.")
        return val


class GiftDraftNet(nn.Module):
    """Candidate scorer for 3x3 gift drafts: ``12 -> H [Tanh] -> 1`` per option."""

    def __init__(self, feat_dim: int = DRAFT_FEAT_DIM, hidden: int = 32) -> None:
        super().__init__()
        self.feat_dim = int(feat_dim)
        self.hidden = int(hidden)
        self.net = nn.Sequential(
            nn.Linear(self.feat_dim, self.hidden),
            nn.Tanh(),
            nn.Linear(self.hidden, 1),
        )
        _orthogonal_init_mlp(self.net, hidden_gain=math.sqrt(2.0), output_gain=0.1)

    def forward(self, cand_feats: torch.Tensor) -> torch.Tensor:
        """Score candidate feature tensor of shape ``(..., K, feat_dim) -> (..., K)``."""
        scores = self.net(cand_feats).squeeze(-1)
        if not torch.all(torch.isfinite(scores)):
            raise RuntimeError("GiftDraftNet produced non-finite scores.")
        return scores

    def pick_action_and_log_prob(
        self,
        cand_feats: torch.Tensor,
        chosen_idx: torch.Tensor | None = None,
        *,
        deterministic: bool = False,
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
        scores = self.forward(cand_feats)
        dist = Categorical(logits=scores)
        if chosen_idx is None:
            chosen_idx = torch.argmax(scores, dim=-1) if deterministic else dist.sample()
        return chosen_idx, dist.log_prob(chosen_idx), dist.entropy(), scores


def _to_np_f32(val: Any, name: str) -> np.ndarray:
    if isinstance(val, torch.Tensor):
        arr = val.detach().cpu().to(dtype=torch.float32).numpy()
    else:
        arr = np.asarray(val, dtype=np.float32)
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"Non-finite values in {name!r}.")
    return arr


def export_hero_policy_to_lua(
    actor_state_dict: Mapping[str, Any],
    draft_state_dict: Mapping[str, Any],
    output_lua_path: str | os.PathLike[str],
    metadata: Mapping[str, Any] | None = None,
) -> Path:
    """Export HeroActor (44->H1->H2->10) and GiftDraftNet (12->DH->1) to pure Lua 5.1/LuaJIT."""
    w1 = _to_np_f32(actor_state_dict["net.0.weight"], "actor.net.0.weight")
    b1 = _to_np_f32(actor_state_dict["net.0.bias"], "actor.net.0.bias")
    w2 = _to_np_f32(actor_state_dict["net.2.weight"], "actor.net.2.weight")
    b2 = _to_np_f32(actor_state_dict["net.2.bias"], "actor.net.2.bias")
    w3 = _to_np_f32(actor_state_dict["net.4.weight"], "actor.net.4.weight")
    b3 = _to_np_f32(actor_state_dict["net.4.bias"], "actor.net.4.bias")

    if w1.shape[1] != OBS_DIM:
        raise ValueError(f"Expected actor input dim {OBS_DIM}, got {w1.shape[1]}")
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

    lua_source = f"""-- Auto-generated by simulation/python/train_heroes_mappo.py
-- Frozen contract: simulation/docs/STAGE4_CONTRACT.md §5-§6
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero I/O, zero dynamic table allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..{ACT_DIM}]); copy if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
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

local OBS_DIM = {OBS_DIM}
local H1 = {h1}
local H2 = {h2}
local ACT_DIM = {ACT_DIM}
local DRAFT_FEAT_DIM = {DRAFT_FEAT_DIM}
local DH = {dh}

-- Actor row-major weights: W1[H1 x {OBS_DIM}], W2[H2 x H1], W3[{ACT_DIM} x H2]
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

--- Compute action logits[1..{ACT_DIM}] from 1-based observation table obs[1..{OBS_DIM}].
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


def verify_hero_python_lua_parity(
    actor_module: HeroActor,
    draft_module: GiftDraftNet,
    lua_path: str | os.PathLike[str],
    num_samples: int = 200,
    seed: int = 12345,
    *,
    atol: float = 1e-5,
    luajit_exe: str | os.PathLike[str] | None = None,
) -> dict[str, Any]:
    """Verify numerical parity for BOTH HeroActor and GiftDraftNet against exported Lua."""
    lua_file = Path(lua_path).expanduser().resolve()
    if not lua_file.is_file():
        raise FileNotFoundError(f"Exported Lua hero policy not found: {lua_file}")
    exe = discover_luajit_exe(luajit_exe)
    rng = np.random.default_rng(seed)

    # Actor test inputs
    obs = np.empty((num_samples, OBS_DIM), dtype=np.float32)
    half = num_samples // 2
    obs[:half] = rng.uniform(-1.5, 1.5, size=(half, OBS_DIM)).astype(np.float32)
    obs[half:] = np.clip(
        rng.normal(0.0, 0.85, size=(num_samples - half, OBS_DIM)), -2.0, 2.0
    ).astype(np.float32)
    if num_samples >= 3:
        obs[0].fill(0.0)
        obs[1].fill(1.0)
        obs[2].fill(-1.0)

    # Draft candidate test inputs: (num_samples, 3, DRAFT_FEAT_DIM)
    draft_cands = rng.uniform(-0.5, 1.5, size=(num_samples, 3, DRAFT_FEAT_DIM)).astype(np.float32)
    if num_samples >= 2:
        draft_cands[0].fill(0.0)
        draft_cands[1].fill(1.0)

    actor_was_train = actor_module.training
    draft_was_train = draft_module.training
    actor_module.eval()
    draft_module.eval()
    try:
        with torch.no_grad():
            py_logits = actor_module(torch.from_numpy(obs)).detach().cpu().numpy()
            py_draft_scores = draft_module(torch.from_numpy(draft_cands)).detach().cpu().numpy()
    finally:
        if actor_was_train:
            actor_module.train()
        if draft_was_train:
            draft_module.train()

    lua_path_escaped = str(lua_file).replace("\\", "\\\\").replace('"', '\\"')
    harness_code = f"""
local policy = dofile("{lua_path_escaped}")
assert(policy.OBS_DIM == {OBS_DIM}, "OBS_DIM mismatch")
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
        assert(idx == {OBS_DIM}, "actor expected {OBS_DIM} floats, got " .. tostring(idx))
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

    with tempfile.TemporaryDirectory(prefix="wc_hero_lua_parity_") as tmp_dir:
        harness_path = Path(tmp_dir) / "verify_hero_parity.lua"
        harness_path.write_text(harness_code, encoding="utf-8", newline="\n")
        popen_kwargs: dict[str, Any] = {
            "input": stdin_payload,
            "text": True,
            "encoding": "utf-8",
            "capture_output": True,
            "timeout": 60.0,
        }
        create_no_window = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and create_no_window:
            popen_kwargs["creationflags"] = create_no_window
        proc = subprocess.run([exe, str(harness_path)], **popen_kwargs)
        if proc.returncode != 0:
            raise RuntimeError(
                f"LuaJIT hero parity verification failed (rc={proc.returncode}):\n{proc.stderr}"
            )

    out_lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    actor_rows = [ln.split() for ln in out_lines if ln.startswith("A ")]
    draft_rows = [ln.split() for ln in out_lines if ln.startswith("D ")]
    if len(actor_rows) != num_samples or len(draft_rows) != num_samples:
        raise RuntimeError(
            f"Expected {num_samples} actor & draft rows, got {len(actor_rows)} & {len(draft_rows)}"
        )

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
        raise AssertionError(f"Python/LuaJIT hero policy parity FAILED: {report}")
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
class DraftRecord:
    cand_feats: np.ndarray  # shape (3, 12)
    chosen_idx: int
    log_prob: float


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


def _parse_hero_obs(entry: Mapping[str, Any], hid: str) -> np.ndarray:
    if "obs" not in entry:
        raise ValueError(f"Hero entry {hid!r} missing required 'obs' field.")
    return _validate_vector(entry["obs"], OBS_DIM, f"obs[{hid}]", low=-2.0, high=2.0)


def _parse_hero_mask(entry: Mapping[str, Any], hid: str) -> np.ndarray:
    raw = entry.get("action_mask")
    if raw is None:
        return np.ones((ACT_DIM,), dtype=np.float32)
    return _validate_vector(raw, ACT_DIM, f"action_mask[{hid}]", low=0.0, high=1.0)


def _extract_controlled_obs(resp: Mapping[str, Any]) -> dict[str, np.ndarray]:
    raw_agents = resp.get("agents")
    if not isinstance(raw_agents, Mapping):
        raise ValueError("Worker response missing dict 'agents' field.")
    out: dict[str, np.ndarray] = {}
    for hid in sorted(str(k) for k in raw_agents.keys()):
        entry = raw_agents[hid]
        if not isinstance(entry, Mapping):
            raise ValueError(f"Hero entry for {hid!r} must be a dict.")
        if bool(entry.get("alive", True)) and bool(entry.get("controlled", True)):
            out[hid] = _parse_hero_obs(entry, hid)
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


def _is_truncated_outcome(done: bool, outcome: str) -> bool:
    return done and outcome.lower() in _TRUNCATION_OUTCOMES


def _next_disjoint_seed(
    base_seed: int,
    counter: int,
    *,
    forbidden_start: int = 5000,
    forbidden_end: int = 5299,
) -> int:
    # Monotonic collision-free skip over the reserved validation/test seed band [5000..5299].
    span = forbidden_end - forbidden_start + 1
    candidate = int(base_seed) + int(counter)
    if candidate >= forbidden_start:
        candidate += span
    return candidate


def _sample_dr_cadence(rng: random.Random) -> float:
    return round(rng.uniform(0.2, 0.6), 2)


def compute_gae_for_segment(
    segment: Sequence[StepRecord],
    *,
    bootstrap_value: float,
    gamma: float,
    gae_lambda: float,
) -> tuple[list[float], list[float]]:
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


def _extract_draft_records(
    resp: Mapping[str, Any],
    draft_net: GiftDraftNet,
    *,
    deterministic: bool = False,
) -> tuple[dict[str, int], list[DraftRecord]]:
    """Score optional pending 3x3 draft candidates returned by the LuaJIT worker."""
    pending = resp.get("pending_draft") or resp.get("draft_requests")
    if not isinstance(pending, Sequence) or isinstance(pending, (str, bytes)):
        return {}, []
    choices: dict[str, int] = {}
    records: list[DraftRecord] = []
    was_train = draft_net.training
    draft_net.eval()
    try:
        for item in pending:
            if not isinstance(item, Mapping):
                continue
            hid = str(item.get("hero_id", ""))
            feats = item.get("features")
            if not hid or not isinstance(feats, Sequence) or len(feats) < 2:
                continue
            arr = np.asarray(feats, dtype=np.float32)
            if arr.ndim != 2 or arr.shape[1] != DRAFT_FEAT_DIM or not np.all(np.isfinite(arr)):
                continue
            with torch.no_grad():
                idx_t, lp_t, _, _ = draft_net.pick_action_and_log_prob(
                    torch.from_numpy(arr), deterministic=deterministic
                )
            chosen = int(idx_t.item())
            choices[hid] = chosen
            if arr.shape[0] == 3:
                records.append(DraftRecord(cand_feats=arr, chosen_idx=chosen, log_prob=float(lp_t.item())))
    finally:
        if was_train:
            draft_net.train()
    return choices, records


@dataclass
class EpisodeAccumulator:
    seed: int
    scenario: str
    team_preset: str
    hero_strategy: str
    horde_mode: str
    mixed_learned_count: int
    env_steps: int = 0
    agent_steps: int = 0
    total_reward: float = 0.0
    action_counts: list[int] = field(default_factory=lambda: [0] * ACT_DIM)
    metric_sums: dict[str, float] = field(default_factory=dict)
    metric_counts: dict[str, int] = field(default_factory=dict)
    final_resp_metrics: dict[str, float] = field(default_factory=dict)
    sim_time: float = 0.0
    outcome: str = "running"
    draft_records: list[DraftRecord] = field(default_factory=list)

    def _add_metric(self, key: str, value: Any) -> None:
        if _is_finite_number(value):
            fval = float(value)
            self.metric_sums[key] = self.metric_sums.get(key, 0.0) + fval
            self.metric_counts[key] = self.metric_counts.get(key, 0) + 1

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
        else:
            raw_agents = resp.get("agents") or {}
            if isinstance(raw_agents, Mapping):
                for entry in raw_agents.values():
                    if isinstance(entry, Mapping) and bool(entry.get("controlled", True)):
                        rew = entry.get("reward", 0.0)
                        if _is_finite_number(rew):
                            self.agent_steps += 1
                            self.total_reward += float(rew)

        if submitted_actions:
            for act in submitted_actions.values():
                if 0 <= int(act) < ACT_DIM:
                    self.action_counts[int(act)] += 1

        raw_agents = resp.get("agents") or {}
        if isinstance(raw_agents, Mapping):
            for entry in raw_agents.values():
                if not isinstance(entry, Mapping):
                    continue
                um = entry.get("metrics")
                if isinstance(um, Mapping):
                    for key in HERO_REWARD_KEYS:
                        if key in um:
                            self._add_metric(key, um[key])

        rm = resp.get("metrics")
        if isinstance(rm, Mapping):
            for key in ALL_HERO_METRIC_KEYS:
                if key in rm:
                    val = rm[key]
                    if isinstance(val, bool):
                        val = 1.0 if val else 0.0
                    if _is_finite_number(val):
                        self.final_resp_metrics[key] = float(val)
            if bool(resp.get("done", False)) and "mean_reward" in rm and _is_finite_number(rm["mean_reward"]):
                self.final_resp_metrics["mean_reward"] = float(rm["mean_reward"])
            if bool(resp.get("done", False)) and isinstance(rm.get("action_counts"), Mapping):
                rc = rm["action_counts"]
                parsed = [0] * ACT_DIM
                has_any = False
                for i in range(ACT_DIM):
                    v = rc.get(str(i), rc.get(i))
                    if _is_finite_number(v):
                        parsed[i] = int(round(float(v)))
                        has_any = True
                if has_any and sum(parsed) > 0:
                    self.action_counts = parsed

    def finalize(self) -> dict[str, Any]:
        mean_rew = self.total_reward / float(self.agent_steps) if self.agent_steps > 0 else 0.0
        metrics: dict[str, float | None] = {}
        for key in HERO_REWARD_KEYS:
            if self.metric_counts.get(key, 0) > 0:
                metrics[key] = self.metric_sums[key] / float(self.metric_counts[key])
            elif key in self.final_resp_metrics:
                metrics[key] = self.final_resp_metrics[key]
            else:
                metrics[key] = None
        for key in HERO_BEHAVIOR_KEYS:
            metrics[key] = self.final_resp_metrics.get(key)

        win = 1.0 if self.outcome.lower() == "victory" else float(self.final_resp_metrics.get("victory", 0.0))
        metrics["victory"] = win
        total_act = sum(self.action_counts)
        return {
            "seed": int(self.seed),
            "scenario": self.scenario,
            "team_preset": self.team_preset,
            "hero_strategy": self.hero_strategy,
            "horde_mode": self.horde_mode,
            "mixed_learned_count": int(self.mixed_learned_count),
            "outcome": self.outcome,
            "victory": bool(win >= 0.5),
            "sim_time": float(self.sim_time),
            "env_steps": int(self.env_steps),
            "agent_steps": int(self.agent_steps),
            "total_reward": float(self.total_reward),
            "mean_step_reward": float(mean_rew),
            "metrics": metrics,
            "action_counts": list(self.action_counts) if total_act > 0 else None,
            "action_distribution": (
                [float(c) / float(total_act) for c in self.action_counts] if total_act > 0 else None
            ),
            "draft_count": len(self.draft_records),
        }


def aggregate_hero_episodes(episodes: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    if not episodes:
        return {"num_episodes": 0}

    def _mean(vals: Sequence[float]) -> float | None:
        return float(sum(vals) / len(vals)) if vals else None

    metric_means: dict[str, float | None] = {}
    for key in ALL_HERO_METRIC_KEYS:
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
    asum = sum(total_counts)
    outcomes: dict[str, int] = {}
    for ep in episodes:
        o = str(ep.get("outcome", "unknown"))
        outcomes[o] = outcomes.get(o, 0) + 1

    return {
        "num_episodes": len(episodes),
        "mean_step_reward": _mean([float(ep["mean_step_reward"]) for ep in episodes]),
        "mean_episode_reward": _mean([float(ep["total_reward"]) for ep in episodes]),
        "win_rate": _mean([1.0 if ep.get("victory") else 0.0 for ep in episodes]),
        "mean_sim_time": _mean([float(ep["sim_time"]) for ep in episodes]),
        "outcomes": outcomes,
        "metrics": metric_means,
        "action_counts": total_counts if (has_actions and asum > 0) else None,
        "action_distribution": (
            [float(c) / float(asum) for c in total_counts] if (has_actions and asum > 0) else None
        ),
    }


def _sample_episode_config(
    *,
    ep_id: int,
    train_seed: int,
    scenarios: Sequence[str],
    team_presets: Sequence[str],
    domain_rand: bool,
    base_cadence: float,
    max_time: float,
    horde_policy_path: Path | None,
    rng: random.Random,
    eval_mode: bool = False,
) -> tuple[dict[str, Any], int]:
    ep_seed = _next_disjoint_seed(train_seed, ep_id)
    scenario = scenarios[ep_id % len(scenarios)]
    preset = team_presets[(ep_id // max(1, len(scenarios))) % len(team_presets)]
    strat = HERO_STRATEGIES[ep_id % len(HERO_STRATEGIES)]

    if eval_mode:
        controlled = [0, 1, 2, 3]
        policy_mode = "external"
        horde_mode = "lua_policy" if (horde_policy_path and (ep_id % 2 == 1)) else "baseline"
        cadence = base_cadence
        dr = False
    else:
        # Train across 1, 2, 3, or 4 learned heroes for robust human-AI mixed teams!
        k_choices = (1, 2, 3, 4)
        k = k_choices[rng.randrange(len(k_choices))]
        controlled = sorted(rng.sample([0, 1, 2, 3], k))
        policy_mode = "external" if k == 4 else "mixed"
        # Mix Gen-0 baseline HordeAI and Gen-1 learned exported_horde_policy.lua!
        use_gen1 = horde_policy_path is not None and rng.random() < 0.5
        horde_mode = "lua_policy" if use_gen1 else "baseline"
        cadence = _sample_dr_cadence(rng) if domain_rand else base_cadence
        dr = domain_rand

    cfg: dict[str, Any] = {
        "seed": ep_seed,
        "train_side": "heroes",
        "scenario": str(scenario),
        "team_preset": str(preset),
        "heroes": list(TEAM_PRESETS[preset]),
        "gift_mode": "draft",
        "hero_strategy": str(strat),
        "domain_rand": bool(dr),
        "order_cadence": float(cadence),
        "max_time": float(max_time),
        "policy_mode": policy_mode,
        "controlled_hero_pids": controlled,
        "controlled_backend": "external",
        "horde_policy_mode": horde_mode,
    }
    if horde_mode == "lua_policy" and horde_policy_path is not None:
        cfg["horde_policy_path"] = str(horde_policy_path)
    return cfg, len(controlled)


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


def ppo_update_heroes(
    actor: HeroActor,
    critic: CentralHeroCritic,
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
                raise RuntimeError(f"Non-finite hero PPO loss: pi={policy_loss.item()}, vf={value_loss.item()}")

            optimizer.zero_grad(set_to_none=True)
            loss.backward()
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
        "policy_loss": float(sum(pi_losses) / len(pi_losses)),
        "value_loss": float(sum(vf_losses) / len(vf_losses)),
        "entropy": float(sum(entropies) / len(entropies)),
        "approx_kl": float(sum(approx_kls) / len(approx_kls)),
        "explained_var": float(explained_var),
    }


def reinforce_update_draft(
    draft_net: GiftDraftNet,
    draft_opt: torch.optim.Optimizer,
    ep_drafts: Sequence[tuple[list[DraftRecord], float]],
    *,
    baseline: float,
    ent_coef: float = 0.01,
    max_grad_norm: float = 0.5,
) -> tuple[float, float]:
    """Update GiftDraftNet via episodic-return REINFORCE with moving baseline."""
    samples: list[tuple[np.ndarray, int, float]] = []
    returns_seen: list[float] = []
    for recs, ep_ret in ep_drafts:
        if not recs:
            continue
        returns_seen.append(float(ep_ret))
        adv = float(ep_ret) - float(baseline)
        for r in recs:
            samples.append((r.cand_feats, r.chosen_idx, adv))

    if not samples:
        return baseline, 0.0

    draft_net.train()
    cands_t = torch.from_numpy(np.stack([s[0] for s in samples], axis=0).astype(np.float32, copy=False))
    idxs_t = torch.tensor([s[1] for s in samples], dtype=torch.int64)
    advs_t = torch.tensor([s[2] for s in samples], dtype=torch.float32)

    _, log_probs, ent, _ = draft_net.pick_action_and_log_prob(cands_t, chosen_idx=idxs_t)
    loss = -(log_probs * advs_t).mean() - ent_coef * ent.mean()
    if not torch.isfinite(loss):
        raise RuntimeError("Non-finite GiftDraftNet REINFORCE loss.")

    draft_opt.zero_grad(set_to_none=True)
    loss.backward()
    nn.utils.clip_grad_norm_(draft_net.parameters(), max_grad_norm)
    draft_opt.step()

    mean_ret = float(sum(returns_seen) / len(returns_seen))
    new_baseline = 0.9 * float(baseline) + 0.1 * mean_ret
    return new_baseline, float(loss.item())


def save_hero_checkpoint(
    path: str | Path,
    *,
    actor: HeroActor,
    critic: CentralHeroCritic,
    draft_net: GiftDraftNet,
    draft_baseline: float,
    metadata: Mapping[str, Any],
    optimizer: torch.optim.Optimizer | None = None,
    draft_optimizer: torch.optim.Optimizer | None = None,
    best_actor_state_dict: Mapping[str, torch.Tensor] | None = None,
    best_draft_state_dict: Mapping[str, torch.Tensor] | None = None,
) -> Path:
    out_path = Path(path).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    payload: dict[str, Any] = {
        "actor_state_dict": {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()},
        "critic_state_dict": {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()},
        "draft_state_dict": {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()},
        "draft_baseline": float(draft_baseline),
        "algorithm": "MAPPO_CTDE_HERO_GIFT",
        "metadata": dict(metadata),
    }
    if best_actor_state_dict is not None:
        payload["best_actor_state_dict"] = {k: v.detach().cpu().clone() for k, v in best_actor_state_dict.items()}
    if best_draft_state_dict is not None:
        payload["best_draft_state_dict"] = {k: v.detach().cpu().clone() for k, v in best_draft_state_dict.items()}
    if optimizer is not None:
        payload["optimizer_state_dict"] = optimizer.state_dict()
    if draft_optimizer is not None:
        payload["draft_optimizer_state_dict"] = draft_optimizer.state_dict()
    torch.save(payload, out_path)
    return out_path


def load_hero_checkpoint(
    path: str | Path,
    *,
    actor: HeroActor,
    critic: CentralHeroCritic | None = None,
    draft_net: GiftDraftNet | None = None,
    optimizer: torch.optim.Optimizer | None = None,
    draft_optimizer: torch.optim.Optimizer | None = None,
) -> dict[str, Any]:
    ckpt_path = Path(path).expanduser().resolve()
    if not ckpt_path.is_file():
        raise FileNotFoundError(f"Hero checkpoint not found: {ckpt_path}")
    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=True)
    if not isinstance(ckpt, Mapping):
        raise TypeError(f"Checkpoint must be a mapping, got {type(ckpt).__name__}")
    actor.load_state_dict(ckpt["actor_state_dict"], strict=True)
    if critic is not None and "critic_state_dict" in ckpt:
        critic.load_state_dict(ckpt["critic_state_dict"], strict=True)
    if draft_net is not None and "draft_state_dict" in ckpt:
        draft_net.load_state_dict(ckpt["draft_state_dict"], strict=True)
    if optimizer is not None and "optimizer_state_dict" in ckpt:
        optimizer.load_state_dict(ckpt["optimizer_state_dict"])
    if draft_optimizer is not None and "draft_optimizer_state_dict" in ckpt:
        draft_optimizer.load_state_dict(ckpt["draft_optimizer_state_dict"])
    return dict(ckpt)


def _run_hero_eval(
    pool: ParallelLuaJITPool,
    *,
    actor: HeroActor,
    draft_net: GiftDraftNet,
    eval_seeds: Sequence[int],
    scenarios: Sequence[str],
    team_presets: Sequence[str],
    max_time: float,
    order_cadence: float,
    horde_policy_path: Path | None,
) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    actor.eval()
    draft_net.eval()
    episodes: list[dict[str, Any]] = []
    num_w = len(pool)
    rng = random.Random(9001)

    for start in range(0, len(eval_seeds), num_w):
        batch_seeds = list(eval_seeds[start : start + num_w])
        active = len(batch_seeds)
        cfgs: list[dict[str, Any]] = []
        counts: list[int] = []
        for i, seed in enumerate(batch_seeds):
            cfg, k = _sample_episode_config(
                ep_id=start + i,
                train_seed=seed,
                scenarios=scenarios,
                team_presets=team_presets,
                domain_rand=False,
                base_cadence=order_cadence,
                max_time=max_time,
                horde_policy_path=horde_policy_path,
                rng=rng,
                eval_mode=True,
            )
            cfg["seed"] = int(seed)
            cfgs.append(cfg)
            counts.append(k)

        resps = _reset_subset(pool, list(range(active)), cfgs)
        obs_by_w: dict[int, dict[str, np.ndarray]] = {}
        mask_by_w: dict[int, dict[str, np.ndarray]] = {}
        acc_by_w: dict[int, EpisodeAccumulator] = {}
        done_flags: dict[int, bool] = {}
        pending_draft_w: dict[int, dict[str, int]] = {}

        for w in range(active):
            obs_by_w[w] = _extract_controlled_obs(resps[w])
            mask_by_w[w] = _extract_controlled_masks(resps[w])
            d_choices, d_recs = _extract_draft_records(resps[w], draft_net, deterministic=True)
            if d_choices:
                pending_draft_w[w] = d_choices
            acc_by_w[w] = EpisodeAccumulator(
                seed=int(cfgs[w]["seed"]),
                scenario=str(cfgs[w]["scenario"]),
                team_preset=str(cfgs[w]["team_preset"]),
                hero_strategy=str(cfgs[w]["hero_strategy"]),
                horde_mode=str(cfgs[w]["horde_policy_mode"]),
                mixed_learned_count=counts[w],
            )
            acc_by_w[w].draft_records.extend(d_recs)
            done_flags[w] = bool(resps[w].get("done", False))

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
                    greedy = greedy_t.tolist()
                for (w, hid), act_id in zip(flat_keys, greedy):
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
                d_choices, d_recs = _extract_draft_records(r, draft_net, deterministic=True)
                if d_choices:
                    pending_draft_w[w] = d_choices
                if d_recs:
                    acc_by_w[w].draft_records.extend(d_recs)
                acc_by_w[w].record_step(r, submitted_actions=acts_by_w[w])
                if bool(r.get("done", False)):
                    done_flags[w] = True
                    obs_by_w[w] = {}
                    mask_by_w[w] = {}
                else:
                    obs_by_w[w] = _extract_controlled_obs(r)
                    mask_by_w[w] = _extract_controlled_masks(r)

        for w in range(active):
            episodes.append(acc_by_w[w].finalize())

    return aggregate_hero_episodes(episodes), episodes


def _parse_csv(spec: str, allowed: Sequence[str] | None = None) -> list[str]:
    items = [tok.strip() for tok in spec.split(",") if tok.strip()]
    if allowed is not None:
        allowed_set = set(allowed)
        for it in items:
            if it not in allowed_set:
                raise ValueError(f"Unsupported value {it!r}; allowed: {sorted(allowed_set)}")
    if not items:
        raise ValueError("Empty list argument.")
    return items


def _parse_eval_seeds(spec: str) -> list[int]:
    spec = spec.strip()
    if ".." in spec:
        l, r = spec.split("..", 1)
        return list(range(int(l), int(r) + 1))
    return [int(t.strip()) for t in spec.split(",") if t.strip()]


def train(args: argparse.Namespace) -> dict[str, Any]:
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)
    if args.torch_threads > 0:
        torch.set_num_threads(int(args.torch_threads))

    scenarios = _parse_csv(args.scenarios)
    team_presets = _parse_csv(args.team_presets, allowed=tuple(TEAM_PRESETS.keys()))
    eval_seeds = _parse_eval_seeds(args.eval_seeds)

    horde_policy_path: Path | None = None
    if args.horde_policy_path:
        p = Path(args.horde_policy_path).expanduser().resolve()
        if not p.is_file():
            raise FileNotFoundError(f"Specified --horde-policy-path does not exist: {p}")
        horde_policy_path = p

    hidden = (int(args.hidden_dim), int(args.hidden_dim))
    actor = HeroActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=hidden)
    critic = CentralHeroCritic(local_dim=OBS_DIM, global_dim=GLOBAL_DIM, hidden=hidden)
    draft_net = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=int(args.draft_hidden_dim))

    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=float(args.lr),
        eps=1e-5,
    )
    draft_opt = torch.optim.Adam(draft_net.parameters(), lr=float(args.draft_lr), eps=1e-5)

    start_update = 1
    total_env_steps = 0
    total_transitions = 0
    draft_baseline = 0.0
    best_eval_score: float | None = None
    best_update: int | None = None
    best_actor_sd: dict[str, torch.Tensor] | None = None
    best_draft_sd: dict[str, torch.Tensor] | None = None
    history: list[dict[str, Any]] = []
    eval_history: list[dict[str, Any]] = []

    next_ep_idx = [0]
    if args.resume_from:
        ckpt = load_hero_checkpoint(
            args.resume_from,
            actor=actor,
            critic=critic,
            draft_net=draft_net,
            optimizer=optimizer,
            draft_optimizer=draft_opt,
        )
        meta = ckpt.get("metadata") or {}
        start_update = int(meta.get("updates", 0)) + 1
        total_env_steps = int(meta.get("trained_env_steps", 0))
        total_transitions = int(meta.get("trained_steps", 0))
        draft_baseline = float(ckpt.get("draft_baseline", 0.0))
        next_ep_idx[0] = int(meta.get("next_ep_idx", start_update * int(args.num_workers) * 4))
        if meta.get("best_eval_score") is not None:
            best_eval_score = float(meta["best_eval_score"])
            best_update = meta.get("best_update")
            if "best_actor_state_dict" in ckpt and "best_draft_state_dict" in ckpt:
                best_actor_sd = {k: v.detach().cpu().clone() for k, v in ckpt["best_actor_state_dict"].items()}
                best_draft_sd = {k: v.detach().cpu().clone() for k, v in ckpt["best_draft_state_dict"].items()}
            else:
                sib_best = Path(args.resume_from).expanduser().resolve()
                sib_best = sib_best.with_name(sib_best.stem + "_best" + sib_best.suffix)
                if sib_best.is_file():
                    b_ckpt = torch.load(sib_best, map_location="cpu", weights_only=True)
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in b_ckpt["actor_state_dict"].items()}
                    best_draft_sd = {k: v.detach().cpu().clone() for k, v in b_ckpt["draft_state_dict"].items()}
                else:
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_draft_sd = {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()}
        print(f"[HERO-MAPPO] Resumed from {args.resume_from} at update {start_update} (next_ep_idx={next_ep_idx[0]})")

    ckpt_out = Path(args.checkpoint_out).expanduser().resolve()
    best_ckpt_out = ckpt_out.with_name(ckpt_out.stem + "_best" + ckpt_out.suffix)
    metrics_out = Path(args.metrics_out).expanduser().resolve()

    # Deterministic, non-repeating RNG stream offset across resumes.
    rng = random.Random(int(args.seed) + 11411 + (start_update - 1) * 7919)
    t_start = time.perf_counter()

    end_update = start_update + int(args.updates) - 1
    with ParallelLuaJITPool(
        num_workers=args.num_workers,
        worker_script=args.worker_script,
        workdir=args.workdir,
        luajit_exe=args.luajit_exe,
        request_timeout=args.request_timeout,
    ) as pool:
        def _init_workers() -> tuple[
            list[dict[str, np.ndarray]],
            list[dict[str, np.ndarray]],
            list[np.ndarray],
            list[dict[str, list[StepRecord]]],
            list[EpisodeAccumulator],
            list[dict[str, int]],
        ]:
            cfgs: list[dict[str, Any]] = []
            counts: list[int] = []
            for _ in range(args.num_workers):
                ep_id = next_ep_idx[0]
                next_ep_idx[0] += 1
                cfg, k = _sample_episode_config(
                    ep_id=ep_id,
                    train_seed=args.seed,
                    scenarios=scenarios,
                    team_presets=team_presets,
                    domain_rand=args.domain_rand,
                    base_cadence=args.order_cadence,
                    max_time=args.max_time,
                    horde_policy_path=horde_policy_path,
                    rng=rng,
                )
                cfgs.append(cfg)
                counts.append(k)
            resps = pool.reset_all(cfgs)
            obs_w = [_extract_controlled_obs(r) for r in resps]
            mask_w = [_extract_controlled_masks(r) for r in resps]
            glob_w = [_parse_global_obs(r) for r in resps]
            trajs: list[dict[str, list[StepRecord]]] = [{} for _ in range(args.num_workers)]
            accs: list[EpisodeAccumulator] = []
            pending_choices: list[dict[str, int]] = []
            for w, (cfg, r, k) in enumerate(zip(cfgs, resps, counts)):
                acc = EpisodeAccumulator(
                    seed=int(cfg["seed"]),
                    scenario=str(cfg["scenario"]),
                    team_preset=str(cfg["team_preset"]),
                    hero_strategy=str(cfg["hero_strategy"]),
                    horde_mode=str(cfg["horde_policy_mode"]),
                    mixed_learned_count=k,
                )
                d_choices, d_recs = _extract_draft_records(r, draft_net, deterministic=False)
                acc.draft_records.extend(d_recs)
                accs.append(acc)
                pending_choices.append(d_choices)
            return obs_w, mask_w, glob_w, trajs, accs, pending_choices

        obs_by_w, mask_by_w, global_by_w, active_traj, ep_acc, pending_draft_choices = _init_workers()

        for update in range(start_update, end_update + 1):
            u_start = time.perf_counter()
            frac = float(update - start_update) / float(max(1, args.updates - 1))
            ent_coef = args.ent_start + frac * (args.ent_end - args.ent_start)
            cur_lr = args.lr * (1.0 - 0.9 * frac) if args.anneal_lr else float(args.lr)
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
            ep_draft_data: list[tuple[list[DraftRecord], float]] = []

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

                # Step workers (forwarding pending gift draft choices when requested by worker)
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
                    d_choices, d_recs = _extract_draft_records(resp, draft_net, deterministic=False)
                    if d_choices:
                        pending_draft_choices[w] = d_choices
                    if d_recs:
                        ep_acc[w].draft_records.extend(d_recs)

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
                            raise ValueError(f"Non-finite hero reward for {hid}: {rew}")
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
                                trunc_obs.append(_parse_hero_obs(entry, hid))
                                trunc_glob.append(next_glob)
                            else:
                                _flush(w, hid, 0.0)
                        else:
                            next_obs_map[hid] = _parse_hero_obs(entry, hid)
                            next_mask_map[hid] = _parse_hero_mask(entry, hid)

                    if not ep_done:
                        for hid in sorted(str(k) for k in raw_agents.keys()):
                            if hid in pending[w]:
                                continue
                            entry = raw_agents[hid]
                            if isinstance(entry, Mapping) and bool(entry.get("alive", True)) and bool(entry.get("controlled", True)):
                                next_obs_map[hid] = _parse_hero_obs(entry, hid)
                                next_mask_map[hid] = _parse_hero_mask(entry, hid)

                    ep_acc[w].record_step(
                        resp, submitted_actions=actions_list[w], counted_rewards=counted_rew
                    )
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
                    reset_cfgs: list[dict[str, Any]] = []
                    reset_counts: list[int] = []
                    for w in done_workers:
                        for stale_hid in list(active_traj[w].keys()):
                            _flush(w, stale_hid, 0.0)
                        ep_sum = ep_acc[w].finalize()
                        completed_eps.append(ep_sum)
                        if ep_acc[w].draft_records:
                            # Length- and controlled-count-normalized draft return (no stalling bias!)
                            mean_sr = float(ep_sum.get("mean_step_reward") or 0.0)
                            won = bool(ep_sum.get("victory", False))
                            wiped = str(ep_sum.get("outcome", "")).lower() == "wipe"
                            out_bonus = 0.35 if won else (-0.25 if wiped else -0.10)
                            deaths_pen = 0.06 * float(ep_sum.get("hero_deaths") or 0.0)
                            norm_draft_ret = mean_sr + out_bonus - deaths_pen
                            ep_draft_data.append((list(ep_acc[w].draft_records), float(norm_draft_ret)))
                        ep_id = next_ep_idx[0]
                        next_ep_idx[0] += 1
                        cfg, k = _sample_episode_config(
                            ep_id=ep_id,
                            train_seed=args.seed,
                            scenarios=scenarios,
                            team_presets=team_presets,
                            domain_rand=args.domain_rand,
                            base_cadence=args.order_cadence,
                            max_time=args.max_time,
                            horde_policy_path=horde_policy_path,
                            rng=rng,
                        )
                        reset_cfgs.append(cfg)
                        reset_counts.append(k)
                    r_resps = _reset_subset(pool, done_workers, reset_cfgs)
                    for w, cfg, k in zip(done_workers, reset_cfgs, reset_counts):
                        rr = r_resps[w]
                        obs_by_w[w] = _extract_controlled_obs(rr)
                        mask_by_w[w] = _extract_controlled_masks(rr)
                        global_by_w[w] = _parse_global_obs(rr)
                        active_traj[w] = {}
                        acc = EpisodeAccumulator(
                            seed=int(cfg["seed"]),
                            scenario=str(cfg["scenario"]),
                            team_preset=str(cfg["team_preset"]),
                            hero_strategy=str(cfg["hero_strategy"]),
                            horde_mode=str(cfg["horde_policy_mode"]),
                            mixed_learned_count=k,
                        )
                        dc, drs = _extract_draft_records(rr, draft_net, deterministic=False)
                        pending_draft_choices[w] = dc
                        acc.draft_records.extend(drs)
                        ep_acc[w] = acc

            # Bootstrap surviving rollout tail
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
                print(f"[HERO-MAPPO] upd {update:03d}: 0 transitions, skipping step")
                continue

            ppo_stats = ppo_update_heroes(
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

            ep_sum_all = aggregate_hero_episodes(completed_eps)
            u_elapsed = time.perf_counter() - u_start
            total_elapsed = time.perf_counter() - t_start
            record = {
                "update": update,
                "elapsed_s": round(total_elapsed, 3),
                "update_s": round(u_elapsed, 3),
                "env_steps": env_steps_upd,
                "transitions": transitions,
                "lr": cur_lr,
                "ent_coef": ent_coef,
                "draft_baseline": round(draft_baseline, 4),
                "draft_loss": round(draft_loss, 4),
                "ppo": ppo_stats,
                "completed_episodes": ep_sum_all,
            }
            history.append(record)
            print(
                f"[HERO-MAPPO] upd {update:03d}/{end_update:03d} | trans={transitions:4d} | "
                f"pi={ppo_stats['policy_loss']:+.4f} vf={ppo_stats['value_loss']:.4f} "
                f"ent={ppo_stats['entropy']:.3f} ev={ppo_stats['explained_var']:+.2f} | "
                f"draft_loss={draft_loss:+.4f} | eps={len(completed_eps):2d} "
                f"rew={ep_sum_all.get('mean_step_reward')} | t={total_elapsed:.1f}s"
            )

            should_eval = args.eval_every > 0 and eval_seeds and ((update % args.eval_every == 0) or update == end_update)
            if should_eval:
                eval_sum, eval_eps = _run_hero_eval(
                    pool,
                    actor=actor,
                    draft_net=draft_net,
                    eval_seeds=eval_seeds,
                    scenarios=scenarios,
                    team_presets=team_presets,
                    max_time=args.max_time,
                    order_cadence=args.order_cadence,
                    horde_policy_path=horde_policy_path,
                )
                eval_score = eval_sum.get("mean_step_reward")
                eval_history.append(
                    {"update": update, "total_transitions": total_transitions, "summary": eval_sum, "episodes": eval_eps}
                )
                if eval_score is not None and (best_eval_score is None or float(eval_score) > best_eval_score):
                    best_eval_score = float(eval_score)
                    best_update = update
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_draft_sd = {k: v.detach().cpu().clone() for k, v in draft_net.state_dict().items()}
                    best_meta = {
                        "algorithm": "MAPPO_CTDE_HERO_GIFT",
                        "seed": int(args.seed),
                        "trained_steps": int(total_transitions),
                        "trained_env_steps": int(total_env_steps),
                        "updates": int(update),
                        "best_update": int(update),
                        "best_eval_score": float(best_eval_score),
                        "scenarios": list(scenarios),
                        "team_presets": list(team_presets),
                        "obs_dim": OBS_DIM,
                        "global_dim": GLOBAL_DIM,
                        "act_dim": ACT_DIM,
                        "draft_feat_dim": DRAFT_FEAT_DIM,
                        "next_ep_idx": int(next_ep_idx[0]),
                    }
                    save_hero_checkpoint(
                        best_ckpt_out,
                        actor=actor,
                        critic=critic,
                        draft_net=draft_net,
                        draft_baseline=draft_baseline,
                        metadata=best_meta,
                        optimizer=optimizer,
                        draft_optimizer=draft_opt,
                        best_actor_state_dict=best_actor_sd,
                        best_draft_state_dict=best_draft_sd,
                    )
                if update < end_update:
                    obs_by_w, mask_by_w, global_by_w, active_traj, ep_acc, pending_draft_choices = _init_workers()

    final_meta = {
        "algorithm": "MAPPO_CTDE_HERO_GIFT",
        "seed": int(args.seed),
        "trained_steps": int(total_transitions),
        "trained_env_steps": int(total_env_steps),
        "updates": int(end_update),
        "best_update": int(best_update) if best_update is not None else None,
        "best_eval_score": float(best_eval_score) if best_eval_score is not None else None,
        "next_ep_idx": int(next_ep_idx[0]),
        "scenarios": list(scenarios),
        "team_presets": list(team_presets),
        "obs_dim": OBS_DIM,
        "global_dim": GLOBAL_DIM,
        "act_dim": ACT_DIM,
        "draft_feat_dim": DRAFT_FEAT_DIM,
        "hidden": [hidden[0], hidden[1]],
        "draft_hidden": int(args.draft_hidden_dim),
    }
    saved_final = save_hero_checkpoint(
        ckpt_out,
        actor=actor,
        critic=critic,
        draft_net=draft_net,
        draft_baseline=draft_baseline,
        metadata=final_meta,
        optimizer=optimizer,
        draft_optimizer=draft_opt,
        best_actor_state_dict=best_actor_sd,
        best_draft_state_dict=best_draft_sd,
    )

    export_info: dict[str, Any] | None = None
    if args.export_lua_out:
        chosen_actor_sd = best_actor_sd if best_actor_sd is not None else actor.state_dict()
        chosen_draft_sd = best_draft_sd if best_draft_sd is not None else draft_net.state_dict()
        export_meta = dict(final_meta)
        export_meta["exported_source"] = f"best@{best_update}" if best_actor_sd is not None else f"final@{end_update}"
        exported_path = export_hero_policy_to_lua(
            chosen_actor_sd, chosen_draft_sd, args.export_lua_out, metadata=export_meta
        )
        p_actor = HeroActor(obs_dim=OBS_DIM, act_dim=ACT_DIM, hidden=hidden)
        p_actor.load_state_dict(chosen_actor_sd, strict=True)
        p_draft = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=int(args.draft_hidden_dim))
        p_draft.load_state_dict(chosen_draft_sd, strict=True)
        parity = verify_hero_python_lua_parity(
            p_actor, p_draft, exported_path, num_samples=200, seed=12345, atol=1e-5, luajit_exe=args.luajit_exe
        )
        export_info = {"lua_path": str(exported_path), "parity": parity}
        print(
            f"[EXPORT-HERO] path={exported_path} actor_diff={parity['max_abs_diff']:.3e} "
            f"({parity['argmax_matches']}/{parity['num_samples']}) "
            f"draft_diff={parity['draft_max_abs_diff']:.3e} "
            f"({parity['draft_argmax_matches']}/{parity['num_samples']})"
        )

    report = {
        "config": vars(args),
        "summary": {
            "wall_time_s": round(time.perf_counter() - t_start, 3),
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
    metrics_out.write_text(json.dumps(report, indent=2, default=str), encoding="utf-8", newline="\n")
    return report


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="PyTorch CTDE MAPPO trainer for Winter Coop Allied Heroes + Gift Draft Policy."
    )
    parser.add_argument("--scenarios", default=",".join(DEFAULT_SCENARIOS))
    parser.add_argument("--team-presets", default="v2_core,v1_classic")
    parser.add_argument("--updates", type=int, default=40)
    parser.add_argument("--steps-per-update", type=int, default=64)
    parser.add_argument("--num-workers", type=int, default=4)
    parser.add_argument("--seed", type=int, default=404)
    parser.add_argument(
        "--domain-rand",
        dest="domain_rand",
        action=argparse.BooleanOptionalAction,
        default=True,
    )
    parser.add_argument("--order-cadence", type=float, default=0.2)
    parser.add_argument("--max-time", type=float, default=60.0)
    parser.add_argument("--gamma", type=float, default=0.92)
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--clip-eps", type=float, default=0.2)
    parser.add_argument("--vf-coef", type=float, default=0.5)
    parser.add_argument("--ent-start", type=float, default=0.03)
    parser.add_argument("--ent-end", type=float, default=0.01)
    parser.add_argument("--max-grad-norm", type=float, default=0.5)
    parser.add_argument("--lr", type=float, default=1e-3)
    parser.add_argument("--draft-lr", type=float, default=3e-3)
    parser.add_argument(
        "--anneal-lr",
        dest="anneal_lr",
        action=argparse.BooleanOptionalAction,
        default=True,
    )
    parser.add_argument("--ppo-epochs", type=int, default=4)
    parser.add_argument("--minibatch-size", type=int, default=256)
    parser.add_argument("--hidden-dim", type=int, default=64)
    parser.add_argument("--draft-hidden-dim", type=int, default=32)
    parser.add_argument("--eval-every", type=int, default=5)
    parser.add_argument("--eval-seeds", default="5000..5003")
    parser.add_argument("--torch-threads", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("--request-timeout", type=float, default=60.0)
    parser.add_argument("--worker-script", default=str(DEFAULT_WORKER_SCRIPT))
    parser.add_argument("--workdir", default=str(DEFAULT_WORKDIR))
    parser.add_argument("--luajit-exe", default=None)
    parser.add_argument("--horde-policy-path", default=str(DEFAULT_HORDE_POLICY))
    parser.add_argument("--resume-from", default=None)
    parser.add_argument(
        "--checkpoint-out",
        default=str(DEFAULT_ARTIFACTS_DIR / "checkpoints" / "hero_mappo.pt"),
    )
    parser.add_argument(
        "--metrics-out",
        default=str(DEFAULT_ARTIFACTS_DIR / "checkpoints" / "hero_mappo_metrics.json"),
    )
    parser.add_argument(
        "--export-lua-out",
        default=str(Path(__file__).resolve().parent.parent / "lua" / "exported_hero_policy.lua"),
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
    train(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
