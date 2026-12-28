#!/usr/bin/env python3
"""Package 9 HordeAI CTDE MAPPO Trainer, Pure-Lua Exporter & Unseen 9-Encounter Benchmark (Track P2-F2).

Key design points:
  1. Uses 32-D Package 9 obsV2 (non-saturated log1p nearby allies, scaled hero attackers/wounded,
     live_density_ratio, encounter_archetype_swarm, encounter_archetype_ranged_caster,
     local_congestion_ratio) without modifying legacy 28-D behavior.
  2. Trains exclusively via dedicated simulation/lua/horde_pkg9_worker.lua (rl_worker.lua untouched).
  3. Trains across ALL 9 normal encounters (Act I/II/III Package 9 densities + 15% legacy retention),
     ALL 5 team presets (v1_classic..v5_skirmish), gift_mode all4/draft, and diverse opponents
     (scripted strategies + frozen Gen-2/Gen-3 Hero Lua policies).
  4. Anti-collapse objective: adaptive entropy coef (0.030..0.065), marginal action entropy bonus,
     bilateral FLANK_LEFT/FLANK_RIGHT symmetry loss, and gentle encounter-conditional JSD loss.
  5. Exports zero-dependency pure Lua to simulation/lua/exported_horde_policy_pkg9_v1.lua,
     verifies PyTorch<->LuaJIT numerical parity (<1e-5, 100% argmax), restricted-sandbox purity,
     and exact step_sync trajectory parity (hash_match, diff==0.0).
  6. Evaluates baseline, gen1_pkg8c, gen2_pkg8c, gen3_pkg8c, and pkg9_v1 on strictly disjoint
     unseen paired seeds (13001..13003, 9 enc x 3 seeds = 27 episodes/policy = 135 episodes)
     reporting BOTH legacy v1 reward (apples-to-apples) and density-scaled v2 reward, full
     9-action distributions, H_norm, dominant share, pairwise cross-encounter JSD/L1, paired
     deltas + 95% Student-t CIs, and runtime_errors.
"""

from __future__ import annotations

import argparse
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
import hashlib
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

from luajit_bridge import LuaJITWorker, ParallelLuaJITPool, discover_luajit_exe

OBS_DIM = 32
GLOBAL_DIM = 8
ACT_DIM = 9

REPO_ROOT = THIS_DIR.parents[1]
SIM_DIR = THIS_DIR.parent
LUA_DIR = SIM_DIR / "lua"
ARTIFACTS_DIR = SIM_DIR / "artifacts"
GEN_DIR = ARTIFACTS_DIR / "generations"

WORKER_LUA = LUA_DIR / "horde_pkg9_worker.lua"
DEFAULT_OUT_PT = GEN_DIR / "horde_pkg9_v1.pt"
DEFAULT_OUT_LUA = LUA_DIR / "exported_horde_policy_pkg9_v1.lua"
DEFAULT_OUT_REPORT = ARTIFACTS_DIR / "horde_pkg9_report.json"

HERO_GEN2_LUA = LUA_DIR / "exported_hero_policy_gen2.lua"
HERO_GEN3_LUA = LUA_DIR / "exported_hero_policy_gen3.lua"

FROZEN_POLICIES: list[tuple[str, str, Path | None]] = [
    ("baseline", "baseline", None),
    ("gen1_pkg8c", "lua_policy", LUA_DIR / "exported_horde_policy.lua"),
    ("gen2_pkg8c", "lua_policy", LUA_DIR / "exported_horde_policy_gen2.lua"),
    ("gen3_pkg8c", "lua_policy", LUA_DIR / "exported_horde_policy_gen3.lua"),
]

# Act stratification matching simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md §2.
ALL_9_ENCOUNTERS: tuple[tuple[str, int], ...] = (
    ("wolf", 1),
    ("ghost", 1),
    ("trolls", 1),
    ("bears", 2),
    ("stone", 2),
    ("winged", 2),
    ("mechanical", 3),
    ("meepo", 3),
    ("forest", 3),
)
ENC_NAMES: tuple[str, ...] = tuple(e for e, _ in ALL_9_ENCOUNTERS)
ENC_TO_IDX: dict[str, int] = {e: i for i, e in enumerate(ENC_NAMES)}

ALL_5_PRESETS: tuple[str, ...] = (
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
)

HERO_STRATEGIES: tuple[str, ...] = (
    "balanced",
    "deathball",
    "kiting_split",
    "aggressive_focus",
)

ACTION_NAMES: list[str] = [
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

# Disjoint seed splits (never overlap Pkg8c 5000..6999 or Pkg9 zero-shot 9001..9506).
TRAIN_BASE_SEED = 10000
VAL_SEEDS: tuple[int, ...] = (12001,)
UNSEEN_EVAL_SEEDS: tuple[int, ...] = (13001, 13002, 13003)

GEN3_REF_JSD_BITS = 0.0462

T_CRIT_95 = {
    1: 12.7062, 2: 4.3027, 3: 3.1824, 4: 2.7764, 5: 2.5706,
    6: 2.4469, 7: 2.3646, 8: 2.3060, 9: 2.2622, 10: 2.2281,
    11: 2.2010, 12: 2.1788, 13: 2.1604, 14: 2.1448, 15: 2.1314,
    16: 2.1199, 17: 2.1098, 18: 2.1009, 19: 2.0930, 20: 2.0860,
    21: 2.0796, 22: 2.0739, 23: 2.0687, 24: 2.0639, 25: 2.0595,
    26: 2.0555, 27: 2.0518, 28: 2.0484, 29: 2.0452, 30: 2.0423,
}

FORBIDDEN_LUA_RE = re.compile(
    r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load)\b\s*[\(\.]"
)


# ---------------------------------------------------------------------------
# Statistics & Diversity Helpers
# ---------------------------------------------------------------------------

def t_crit(df: int) -> float:
    if df <= 0:
        return 0.0
    if df in T_CRIT_95:
        return T_CRIT_95[df]
    z = 1.959963984540054
    return z + (z**3 + z) / (4.0 * df)


def summarize(vals: Sequence[float]) -> dict[str, Any]:
    clean = [float(v) for v in vals if math.isfinite(float(v))]
    n = len(clean)
    if n == 0:
        return {"n": 0, "mean": 0.0, "std": 0.0, "se": 0.0, "ci95_lo": 0.0, "ci95_hi": 0.0}
    mean = sum(clean) / n
    if n == 1:
        r = round(mean, 6)
        return {"n": 1, "mean": r, "std": 0.0, "se": 0.0, "ci95_lo": r, "ci95_hi": r}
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
    }


def paired_delta(pairs: Sequence[tuple[float, float]]) -> dict[str, Any]:
    diffs = [float(a) - float(b) for a, b in pairs if math.isfinite(float(a)) and math.isfinite(float(b))]
    n = len(diffs)
    if n == 0:
        return {
            "n": 0, "delta_mean": 0.0, "paired_std": 0.0, "paired_se": 0.0,
            "ci95_lo": 0.0, "ci95_hi": 0.0, "paired_t": 0.0, "a_wins": 0, "b_wins": 0, "ties": 0,
        }
    mean = sum(diffs) / n
    a_wins = sum(1 for d in diffs if d > 1e-9)
    b_wins = sum(1 for d in diffs if d < -1e-9)
    ties = n - a_wins - b_wins
    if n == 1:
        r = round(mean, 6)
        return {
            "n": 1, "delta_mean": r, "paired_std": 0.0, "paired_se": 0.0,
            "ci95_lo": r, "ci95_hi": r, "paired_t": 0.0, "a_wins": a_wins, "b_wins": b_wins, "ties": ties,
        }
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


def action_dist_stats(counts: Sequence[int]) -> dict[str, Any]:
    total = sum(int(c) for c in counts)
    if total <= 0:
        return {
            "total": 0,
            "counts": {ACTION_NAMES[i]: 0 for i in range(ACT_DIM)},
            "probs": {ACTION_NAMES[i]: 0.0 for i in range(ACT_DIM)},
            "probs_vec": [0.0] * ACT_DIM,
            "shannon_entropy_bits": 0.0,
            "normalized_entropy": 0.0,
            "dominant_action": "NONE",
            "dominant_share": 0.0,
            "collapse_flag": False,
        }
    probs = [int(c) / total for c in counts]
    h_bits = -sum(p * math.log2(p) for p in probs if p > 0.0)
    h_norm = h_bits / math.log2(ACT_DIM)
    dom_i = max(range(ACT_DIM), key=lambda i: probs[i])
    return {
        "total": int(total),
        "counts": {ACTION_NAMES[i]: int(counts[i]) for i in range(ACT_DIM)},
        "probs": {ACTION_NAMES[i]: round(probs[i], 6) for i in range(ACT_DIM)},
        "probs_vec": [round(p, 6) for p in probs],
        "shannon_entropy_bits": round(h_bits, 6),
        "normalized_entropy": round(h_norm, 6),
        "dominant_action": ACTION_NAMES[dom_i],
        "dominant_share": round(probs[dom_i], 6),
        "collapse_flag": bool(probs[dom_i] >= 0.55 or h_norm < 0.55),
    }


def _kl_bits(p: Sequence[float], q: Sequence[float]) -> float:
    return sum(pi * math.log2(pi / qi) for pi, qi in zip(p, q) if pi > 0.0 and qi > 0.0)


def jsd_bits(p: Sequence[float], q: Sequence[float]) -> float:
    sp, sq = sum(p), sum(q)
    if sp <= 0.0 or sq <= 0.0:
        return 0.0
    pn = [x / sp for x in p]
    qn = [x / sq for x in q]
    m = [0.5 * (a + b) for a, b in zip(pn, qn)]
    return max(0.0, min(1.0, 0.5 * _kl_bits(pn, m) + 0.5 * _kl_bits(qn, m)))


def l1_dist(p: Sequence[float], q: Sequence[float]) -> float:
    sp, sq = sum(p), sum(q)
    if sp <= 0.0 or sq <= 0.0:
        return 0.0
    pn = [x / sp for x in p]
    qn = [x / sq for x in q]
    return sum(abs(a - b) for a, b in zip(pn, qn))


def cross_encounter_divergence(per_enc_counts: Mapping[str, Sequence[int]]) -> dict[str, Any]:
    names = [e for e in ENC_NAMES if e in per_enc_counts and sum(per_enc_counts[e]) > 0]
    jsds: list[float] = []
    l1s: list[float] = []
    min_pair: tuple[str, str, float] | None = None
    max_pair: tuple[str, str, float] | None = None
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            ei, ej = names[i], names[j]
            jv = jsd_bits(per_enc_counts[ei], per_enc_counts[ej])
            lv = l1_dist(per_enc_counts[ei], per_enc_counts[ej])
            jsds.append(jv)
            l1s.append(lv)
            if min_pair is None or jv < min_pair[2]:
                min_pair = (ei, ej, jv)
            if max_pair is None or jv > max_pair[2]:
                max_pair = (ei, ej, jv)
    if not jsds:
        return {"pairs": 0, "mean_jsd_bits": 0.0, "min_jsd_bits": 0.0, "max_jsd_bits": 0.0, "mean_l1": 0.0}
    return {
        "pairs": len(jsds),
        "mean_jsd_bits": round(sum(jsds) / len(jsds), 6),
        "min_jsd_bits": round(min(jsds), 6),
        "max_jsd_bits": round(max(jsds), 6),
        "mean_l1": round(sum(l1s) / len(l1s), 6),
        "min_pair": {"a": min_pair[0], "b": min_pair[1], "jsd_bits": round(min_pair[2], 6)} if min_pair else None,
        "max_pair": {"a": max_pair[0], "b": max_pair[1], "jsd_bits": round(max_pair[2], 6)} if max_pair else None,
    }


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


# ---------------------------------------------------------------------------
# Networks (32-D Actor, 40-D Centralized Critic)
# ---------------------------------------------------------------------------

def _orthogonal_init(seq: nn.Sequential, *, hidden_gain: float = math.sqrt(2.0), output_gain: float = 0.01) -> None:
    layers = [m for m in seq if isinstance(m, nn.Linear)]
    for idx, layer in enumerate(layers):
        nn.init.orthogonal_(layer.weight, gain=(output_gain if idx == len(layers) - 1 else hidden_gain))
        nn.init.constant_(layer.bias, 0.0)


class HordeActor32(nn.Module):
    def __init__(self, obs_dim: int = OBS_DIM, act_dim: int = ACT_DIM, hidden: tuple[int, int] = (64, 64)) -> None:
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
        _orthogonal_init(self.net, hidden_gain=math.sqrt(2.0), output_gain=0.01)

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
            raise RuntimeError("HordeActor32 produced non-finite logits.")
        dist = Categorical(logits=logits)
        if action is None:
            action = torch.argmax(logits, dim=-1) if deterministic else dist.sample()
        return action, dist.log_prob(action), dist.entropy(), logits


class CentralCritic32(nn.Module):
    def __init__(self, local_dim: int = OBS_DIM, global_dim: int = GLOBAL_DIM, hidden: tuple[int, int] = (64, 64)) -> None:
        super().__init__()
        h1, h2 = int(hidden[0]), int(hidden[1])
        self.local_dim = int(local_dim)
        self.global_dim = int(global_dim)
        self.net = nn.Sequential(
            nn.Linear(self.local_dim + self.global_dim, h1),
            nn.Tanh(),
            nn.Linear(h1, h2),
            nn.Tanh(),
            nn.Linear(h2, 1),
        )
        _orthogonal_init(self.net, hidden_gain=math.sqrt(2.0), output_gain=1.0)

    def forward(self, local_obs: torch.Tensor, global_obs: torch.Tensor) -> torch.Tensor:
        val = self.net(torch.cat([local_obs, global_obs], dim=-1)).squeeze(-1)
        if not torch.all(torch.isfinite(val)):
            raise RuntimeError("CentralCritic32 produced non-finite values.")
        return val


# ---------------------------------------------------------------------------
# Pure-Lua Exporter (32 -> 64 -> 64 -> 9) & Parity Verification
# ---------------------------------------------------------------------------

def _fmt_float(x: float) -> str:
    v = float(x)
    if v == 0.0:
        return "0.0"
    return f"{v:.9g}"


def _format_lua_array(arr: np.ndarray, *, per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    if not np.all(np.isfinite(flat)):
        raise ValueError("Non-finite float in exported weights.")
    lines = ["{"]
    for start in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[start : start + per_line])
        suffix = "," if start + per_line < len(flat) else ""
        lines.append(f"    {chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _format_lua_val(val: Any, indent_level: int = 0) -> str:
    indent = "    " * indent_level
    inner = "    " * (indent_level + 1)
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, int):
        return str(val)
    if isinstance(val, float):
        if not math.isfinite(val):
            raise ValueError(f"Non-finite metadata float: {val!r}")
        return f"{val:.9g}"
    if isinstance(val, str):
        esc = val.replace("\\", "\\\\").replace('"', '\\"').replace("\r", "\\r").replace("\n", "\\n")
        return f'"{esc}"'
    if val is None:
        return "nil"
    if isinstance(val, Mapping):
        if not val:
            return "{}"
        lines = ["{"]
        items = list(val.items())
        for i, (k, v) in enumerate(items):
            ks = str(k)
            lkey = ks if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", ks) else f"[{_format_lua_val(ks)}]"
            comma = "," if i < len(items) - 1 else ""
            lines.append(f"{inner}{lkey} = {_format_lua_val(v, indent_level + 1)}{comma}")
        lines.append(f"{indent}}}")
        return "\n".join(lines)
    if isinstance(val, (list, tuple)):
        if not val:
            return "{}"
        return "{ " + ", ".join(_format_lua_val(v, indent_level + 1) for v in val) + " }"
    if isinstance(val, (np.integer, np.floating, np.bool_)):
        return _format_lua_val(val.item(), indent_level)
    raise TypeError(f"Unsupported metadata type: {type(val).__name__}")


def export_actor32_to_lua(
    actor_state_dict: Mapping[str, Any],
    output_path: Path,
    metadata: Mapping[str, Any],
) -> Path:
    w1 = actor_state_dict["net.0.weight"].detach().cpu().to(torch.float32).numpy()
    b1 = actor_state_dict["net.0.bias"].detach().cpu().to(torch.float32).numpy()
    w2 = actor_state_dict["net.2.weight"].detach().cpu().to(torch.float32).numpy()
    b2 = actor_state_dict["net.2.bias"].detach().cpu().to(torch.float32).numpy()
    w3 = actor_state_dict["net.4.weight"].detach().cpu().to(torch.float32).numpy()
    b3 = actor_state_dict["net.4.bias"].detach().cpu().to(torch.float32).numpy()

    assert w1.shape[1] == OBS_DIM and w3.shape[0] == ACT_DIM
    h1, h2 = int(w1.shape[0]), int(w2.shape[0])
    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_out = ", ".join(["0.0"] * ACT_DIM)

    lua_src = f"""-- Auto-generated by simulation/python/train_horde_pkg9.py
-- Package 9 HordeAI 32-D obsV2 policy (Track P2-F2).
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero I/O, zero dynamic table allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..9]); copy values if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
M.OBS_VERSION = 2
M.ACT_DIM = {ACT_DIM}
M.HIDDEN = {{ {h1}, {h2} }}
M.USE_NORM = false
M.METADATA = {_format_lua_val(metadata, 0)}

local tanh = math.tanh
local exp = math.exp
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

-- Row-major weights: W1[H1 x OBS_DIM], W2[H2 x H1], W3[ACT_DIM x H2]
local W1 = {_format_lua_array(w1)}

local B1 = {_format_lua_array(b1)}

local W2 = {_format_lua_array(w2)}

local B2 = {_format_lua_array(b2)}

local W3 = {_format_lua_array(w3)}

local B3 = {_format_lua_array(b3)}

-- Preallocated scratch buffers (zero GC per inference call)
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}

--- Compute action logits[1..9] from 1-based observation table obs[1..32].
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

--- Deterministic greedy action selection.
--- Returns 0-based action_id (0..8) and reused logits[1..9] table.
function M.act(obs)
    local logits = M.forward(obs)
    local bestIdx = 1
    local bestVal = logits[1]
    for i = 2, ACT_DIM do
        local v = logits[i]
        if v > bestVal then
            bestVal = v
            bestIdx = i
        end
    end
    return bestIdx - 1, logits
end

return M
"""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(lua_src, encoding="utf-8", newline="\n")
    return output_path


def verify_lua_purity_and_sandbox(lua_path: Path) -> dict[str, Any]:
    src = lua_path.read_text(encoding="utf-8")
    code_body = "\n".join(ln for ln in src.splitlines() if not ln.lstrip().startswith("--"))
    bad_match = FORBIDDEN_LUA_RE.search(code_body)
    has_ffi = "ffi" in code_body
    exe = discover_luajit_exe()
    escaped = str(lua_path.resolve()).replace("\\", "\\\\").replace('"', '\\"')
    harness = f"""
local env = {{ math = math, ipairs = ipairs, pairs = pairs, tonumber = tonumber, tostring = tostring, type = type }}
local chunk, err = loadfile("{escaped}")
assert(chunk, "loadfile failed: " .. tostring(err))
setfenv(chunk, env)
local pol = chunk()
assert(type(pol) == "table" and pol.OBS_DIM == {OBS_DIM} and pol.ACT_DIM == {ACT_DIM}, "bad dims")
local obs = {{}}
for i = 1, {OBS_DIM} do obs[i] = ((i % 5) - 2) * 0.25 end
local a, logits = pol.act(obs)
assert(type(a) == "number" and a >= 0 and a < {ACT_DIM}, "bad action")
for j = 1, {ACT_DIM} do
    assert(type(logits[j]) == "number" and logits[j] == logits[j], "non-finite logit")
end
io.write("SANDBOX_OK act=" .. tostring(a) .. "\\n")
"""
    with tempfile.TemporaryDirectory(prefix="wc_pkg9_sb_") as td:
        hp = Path(td) / "sb.lua"
        hp.write_text(harness, encoding="utf-8", newline="\n")
        kw: dict[str, Any] = {"text": True, "encoding": "utf-8", "capture_output": True, "timeout": 30.0}
        if os.name == "nt":
            kw["creationflags"] = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        proc = subprocess.run([exe, str(hp)], **kw)
    passed = (bad_match is None) and (not has_ffi) and (proc.returncode == 0) and ("SANDBOX_OK" in proc.stdout)
    return {
        "passed": passed,
        "forbidden_regex_match": bad_match.group(0) if bad_match else None,
        "contains_ffi": has_ffi,
        "returncode": int(proc.returncode),
        "stdout": proc.stdout.strip(),
        "stderr": proc.stderr.strip(),
    }


def verify_python_lua_parity32(
    actor: HordeActor32,
    lua_path: Path,
    *,
    num_samples: int = 200,
    seed: int = 20261228,
    atol: float = 1e-5,
) -> dict[str, Any]:
    exe = discover_luajit_exe()
    rng = np.random.default_rng(seed)
    obs = np.empty((num_samples, OBS_DIM), dtype=np.float32)
    half = num_samples // 2
    obs[:half] = rng.uniform(-1.5, 1.5, size=(half, OBS_DIM)).astype(np.float32)
    obs[half:] = np.clip(rng.normal(0.0, 0.85, size=(num_samples - half, OBS_DIM)), -2.0, 2.0).astype(np.float32)
    obs[0].fill(0.0)
    obs[1].fill(1.0)
    obs[2].fill(-1.0)
    # Realistic edge case: density=1.45, swarm=1.0, rc=0.99, congestion=1.0
    obs[3, 28:32] = [1.45, 1.0, 0.99, 1.0]

    actor.eval()
    with torch.no_grad():
        py_logits = actor(torch.from_numpy(obs)).detach().cpu().numpy()

    escaped = str(lua_path.resolve()).replace("\\", "\\\\").replace('"', '\\"')
    harness = f"""
local pol = dofile("{escaped}")
assert(pol.OBS_DIM == {OBS_DIM} and pol.ACT_DIM == {ACT_DIM}, "dim mismatch")
for line in io.stdin:lines() do
    local obs = {{}}
    local idx = 0
    for tok in string.gmatch(line, "%S+") do
        idx = idx + 1
        obs[idx] = tonumber(tok)
    end
    assert(idx == {OBS_DIM}, "bad obs len " .. tostring(idx))
    local act, logits = pol.act(obs)
    local out = {{ tostring(act) }}
    for j = 1, {ACT_DIM} do out[j + 1] = string.format("%.17g", logits[j]) end
    io.write(table.concat(out, " "), "\\n")
end
io.flush()
"""
    payload = "\n".join(" ".join(f"{float(v):.9g}" for v in row) for row in obs) + "\n"
    with tempfile.TemporaryDirectory(prefix="wc_pkg9_par_") as td:
        hp = Path(td) / "par.lua"
        hp.write_text(harness, encoding="utf-8", newline="\n")
        kw: dict[str, Any] = {
            "input": payload, "text": True, "encoding": "utf-8", "capture_output": True, "timeout": 30.0
        }
        if os.name == "nt":
            kw["creationflags"] = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        proc = subprocess.run([exe, str(hp)], **kw)
    if proc.returncode != 0:
        raise RuntimeError(f"LuaJIT parity run failed (rc={proc.returncode}): {proc.stderr}")

    lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    if len(lines) != num_samples:
        raise RuntimeError(f"Expected {num_samples} lines, got {len(lines)}")
    lua_acts = np.empty((num_samples,), dtype=np.int64)
    lua_logits = np.empty((num_samples, ACT_DIM), dtype=np.float64)
    for i, ln in enumerate(lines):
        parts = ln.split()
        lua_acts[i] = int(parts[0])
        lua_logits[i] = [float(x) for x in parts[1:]]

    diffs = np.abs(py_logits.astype(np.float64) - lua_logits)
    max_abs = float(np.max(diffs))
    mean_abs = float(np.mean(diffs))
    py_acts = np.argmax(py_logits, axis=1)
    matches = int(np.sum(py_acts == lua_acts))
    passed = (max_abs < atol) and (matches == num_samples)
    if not passed:
        raise AssertionError(f"Parity FAILED: max_abs={max_abs:.3e}, matches={matches}/{num_samples}")
    return {
        "num_samples": num_samples,
        "seed": seed,
        "atol": atol,
        "max_abs_diff": max_abs,
        "mean_abs_diff": mean_abs,
        "argmax_matches": matches,
        "argmax_agreement": float(matches) / num_samples,
        "passed": passed,
    }


def _step_digest(resp: Mapping[str, Any]) -> str:
    m = resp.get("metrics") or {}
    agents = resp.get("agents") or {}
    alive_ids = sorted(str(k) for k, v in agents.items() if isinstance(v, Mapping) and bool(v.get("alive", False)))
    ac = m.get("action_counts") or {}
    payload = {
        "t": round(float(resp.get("time", 0.0)), 4),
        "done": bool(resp.get("done", False)),
        "outcome": str(resp.get("outcome", "")),
        "alive": alive_ids,
        "dec": int(m.get("decisions", 0)),
        "rew": round(float(m.get("total_reward", 0.0)), 6),
        "ac": {str(k): int(ac[k]) for k in sorted(ac.keys())},
    }
    return json.dumps(payload, sort_keys=True, separators=(",", ":"), allow_nan=False)


def verify_step_sync_parity32(actor: HordeActor32, lua_path: Path) -> dict[str, Any]:
    cases = [
        {"seed": 13101, "scenario": "trolls", "act": 1, "team_preset": "v1_classic", "gift_mode": "all4"},
        {"seed": 13102, "scenario": "bears", "act": 2, "team_preset": "v2_core", "gift_mode": "all4"},
        {"seed": 13103, "scenario": "meepo", "act": 3, "team_preset": "v4_control_burst", "gift_mode": "all4"},
    ]
    actor.eval()
    results = []
    all_exact = True
    for spec in cases:
        common = {
            **spec,
            "density_mode": "pkg9",
            "hero_strategy": "balanced",
            "hero_policy_mode": "scripted",
            "obs_version": 2,
            "reward_version": 1,
            "domain_rand": False,
            "order_cadence": 0.2,
            "decision_dt": 0.5,
            "max_time": 25.0,
            "sync_mode": "step_sync",
        }
        with LuaJITWorker(WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as w_ext, \
             LuaJITWorker(WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as w_lua:
            h_ext = hashlib.sha256()
            r_ext = w_ext.reset(policy_mode="external", **common)
            h_ext.update(_step_digest(r_ext).encode("utf-8"))
            last_ext = r_ext
            steps_ext = 0
            while not bool(last_ext.get("done", False)) and steps_ext < 80:
                obs_map = _extract_alive_obs(last_ext)
                acts: dict[str, int] = {}
                if obs_map:
                    uids = sorted(obs_map.keys())
                    ot = torch.from_numpy(np.stack([obs_map[u] for u in uids], axis=0))
                    with torch.no_grad():
                        ga = torch.argmax(actor(ot), dim=-1).tolist()
                    acts = {u: int(a) for u, a in zip(uids, ga)}
                last_ext = w_ext.step(acts)
                h_ext.update(_step_digest(last_ext).encode("utf-8"))
                steps_ext += 1

            h_lua = hashlib.sha256()
            r_lua = w_lua.reset(policy_mode="lua_policy", policy_path=str(lua_path), **common)
            h_lua.update(_step_digest(r_lua).encode("utf-8"))
            last_lua = r_lua
            steps_lua = 0
            while not bool(last_lua.get("done", False)) and steps_lua < 80:
                last_lua = w_lua.step({})
                h_lua.update(_step_digest(last_lua).encode("utf-8"))
                steps_lua += 1

        eh = h_ext.hexdigest()[:16]
        lh = h_lua.hexdigest()[:16]
        me = last_ext.get("metrics") or {}
        ml = last_lua.get("metrics") or {}
        mean_diff = abs(float(me.get("mean_reward", 0.0)) - float(ml.get("mean_reward", 0.0)))
        tot_diff = abs(float(me.get("total_reward", 0.0)) - float(ml.get("total_reward", 0.0)))
        exact = (
            eh == lh
            and mean_diff == 0.0
            and tot_diff == 0.0
            and int(me.get("decisions", -1)) == int(ml.get("decisions", -2))
            and me.get("action_counts") == ml.get("action_counts")
            and int(ml.get("policy_load_count", 0)) == 1
            and int(ml.get("runtime_error_count", 0)) == 0
        )
        if not exact:
            all_exact = False
        results.append({
            "seed": spec["seed"],
            "scenario": spec["scenario"],
            "act": spec["act"],
            "team_preset": spec["team_preset"],
            "steps": steps_lua,
            "external_hash": eh,
            "lua_hash": lh,
            "hash_match": eh == lh,
            "mean_reward_diff": mean_diff,
            "total_reward_diff": tot_diff,
            "decisions": int(ml.get("decisions", 0)),
            "policy_load_count": int(ml.get("policy_load_count", 0)),
            "obs_dim": int(ml.get("obs_dim", 0)),
            "runtime_errors": int(ml.get("runtime_error_count", 0)),
            "exact_match": exact,
        })
    return {"exact_behavioral_parity": all_exact, "cases": results}


# ---------------------------------------------------------------------------
# Rollout Collection & PPO Update
# ---------------------------------------------------------------------------

def _extract_alive_obs(resp: Mapping[str, Any]) -> dict[str, np.ndarray]:
    out: dict[str, np.ndarray] = {}
    for uid, info in (resp.get("agents") or {}).items():
        if isinstance(info, Mapping) and bool(info.get("alive", False)):
            vec = np.asarray(info["obs"], dtype=np.float32)
            if vec.shape == (OBS_DIM,) and np.all(np.isfinite(vec)):
                out[str(uid)] = vec
    return out


def _extract_global(resp: Mapping[str, Any]) -> np.ndarray:
    g = np.asarray(resp["global_obs"], dtype=np.float32)
    if g.shape != (GLOBAL_DIM,) or not np.all(np.isfinite(g)):
        return np.zeros((GLOBAL_DIM,), dtype=np.float32)
    return g


def _build_train_cfg(ep_id: int, scenario: str, act: int, dr_rng: random.Random, *, max_time: float, base_seed: int) -> dict[str, Any]:
    seed = base_seed + ep_id
    preset = ALL_5_PRESETS[(ep_id + ENC_TO_IDX[scenario]) % len(ALL_5_PRESETS)]
    strat = HERO_STRATEGIES[(ep_id * 3 + ENC_TO_IDX[scenario]) % len(HERO_STRATEGIES)]
    gift_mode = "all4" if (ep_id % 2 == 0) else "draft"
    density_mode = "legacy" if (ep_id % 7 == 0) else "pkg9"

    # Diverse opponent league (scripted + Gen-2 Lua + Gen-3 Lua full/mixed)
    opp_slot = ep_id % 6
    cfg: dict[str, Any] = {
        "seed": seed,
        "scenario": scenario,
        "act": act,
        "density_mode": density_mode,
        "team_preset": preset,
        "gift_mode": gift_mode,
        "hero_strategy": strat,
        "obs_version": 2,
        "reward_version": 2,
        "domain_rand": True,
        "order_cadence": round(dr_rng.uniform(0.18, 0.35), 2),
        "decision_dt": round(dr_rng.uniform(0.35, 0.60), 2),
        "max_time": float(max_time),
        "policy_mode": "external",
        "sync_mode": "live_decide",
    }
    if opp_slot in (0, 1, 2):
        cfg["hero_policy_mode"] = "scripted"
    elif opp_slot == 3 and HERO_GEN2_LUA.is_file():
        cfg["hero_policy_mode"] = "lua_policy"
        cfg["hero_policy_path"] = str(HERO_GEN2_LUA)
    elif opp_slot == 4 and HERO_GEN3_LUA.is_file():
        cfg["hero_policy_mode"] = "lua_policy"
        cfg["hero_policy_path"] = str(HERO_GEN3_LUA)
    elif HERO_GEN3_LUA.is_file():
        cfg["hero_policy_mode"] = "mixed"
        cfg["hero_policy_path"] = str(HERO_GEN3_LUA)
        cfg["controlled_hero_pids"] = [0, 1] if (ep_id % 2 == 0) else [2, 3]
        cfg["controlled_backend"] = "lua_policy"
    else:
        cfg["hero_policy_mode"] = "scripted"
    return cfg


def collect_rollout(
    pool: ParallelLuaJITPool,
    actor: HordeActor32,
    critic: CentralCritic32,
    ep_cfgs: list[dict[str, Any]],
    *,
    gamma: float,
    gae_lambda: float,
) -> tuple[dict[str, torch.Tensor], dict[str, Any]]:
    actor.eval()
    critic.eval()
    n_w = len(pool)

    all_obs: list[np.ndarray] = []
    all_glob: list[np.ndarray] = []
    all_act: list[int] = []
    all_lp: list[float] = []
    all_val: list[float] = []
    all_adv: list[float] = []
    all_ret: list[float] = []
    all_enc: list[int] = []

    ep_rewards_v1: list[float] = []
    ep_rewards_v2: list[float] = []
    ep_clump: list[float] = []
    ep_spread: list[float] = []
    ep_haz_evade: list[float] = []
    ep_errors = 0
    action_tot = [0] * ACT_DIM

    def _finish_traj(traj: list[tuple[np.ndarray, np.ndarray, int, float, float, float]], bootstrap: float, enc_idx: int) -> None:
        if not traj:
            return
        gae = 0.0
        next_v = float(bootstrap)
        advs = [0.0] * len(traj)
        rets = [0.0] * len(traj)
        for t in range(len(traj) - 1, -1, -1):
            _, _, _, _, rew, val = traj[t]
            delta = rew + gamma * next_v - val
            gae = delta + gamma * gae_lambda * gae
            advs[t] = gae
            rets[t] = gae + val
            next_v = val
        for t, (o, g, a, lp, _, v) in enumerate(traj):
            all_obs.append(o)
            all_glob.append(g)
            all_act.append(a)
            all_lp.append(lp)
            all_val.append(v)
            all_adv.append(advs[t])
            all_ret.append(rets[t])
            all_enc.append(enc_idx)

    for start in range(0, len(ep_cfgs), n_w):
        chunk = ep_cfgs[start : start + n_w]
        active = list(range(len(chunk)))
        enc_indices = [ENC_TO_IDX[c["scenario"]] for c in chunk]

        with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
            resps = list(ex.map(lambda i: pool.workers[i].send({"cmd": "reset", **chunk[i]}), active))

        trajs: list[dict[str, list[tuple[np.ndarray, np.ndarray, int, float, float, float]]]] = [
            defaultdict(list) for _ in chunk
        ]
        pending_rec: list[dict[str, tuple[np.ndarray, np.ndarray, int, float, float]]] = [{} for _ in chunk]
        cur_obs = [_extract_alive_obs(r) for r in resps]
        cur_glob = [_extract_global(r) for r in resps]
        done = [bool(r.get("done", False)) for r in resps]
        outcomes = [str(r.get("outcome", "running")) for r in resps]
        last_metrics = [r.get("metrics") or {} for r in resps]

        guard = 0
        while any(not d for d in done) and guard < 120:
            guard += 1
            live_slots = [i for i, d in enumerate(done) if not d]

            # Batch action + value forward across all live units in live slots.
            flat_obs: list[np.ndarray] = []
            flat_glob: list[np.ndarray] = []
            slices: list[tuple[int, list[str], int, int]] = []
            for i in live_slots:
                uids = sorted(cur_obs[i].keys())
                s0 = len(flat_obs)
                g_i = cur_glob[i]
                for u in uids:
                    flat_obs.append(cur_obs[i][u])
                    flat_glob.append(g_i)
                slices.append((i, uids, s0, len(flat_obs)))

            actions_per_slot: dict[int, dict[str, int]] = {i: {} for i in live_slots}
            if flat_obs:
                obs_t = torch.from_numpy(np.stack(flat_obs, axis=0))
                glob_t = torch.from_numpy(np.stack(flat_glob, axis=0))
                with torch.no_grad():
                    act_t, lp_t, _, _ = actor.get_action_and_log_prob(obs_t, deterministic=False)
                    val_t = critic(obs_t, glob_t)
                act_np = act_t.numpy()
                lp_np = lp_t.numpy()
                val_np = val_t.numpy()

                for i, uids, s0, s1 in slices:
                    pending_rec[i] = {}
                    for k, uid in enumerate(uids):
                        idx = s0 + k
                        a = int(act_np[idx])
                        actions_per_slot[i][uid] = a
                        action_tot[a] += 1
                        pending_rec[i][uid] = (flat_obs[idx], flat_glob[idx], a, float(lp_np[idx]), float(val_np[idx]))
            else:
                for i in live_slots:
                    pending_rec[i] = {}

            with ThreadPoolExecutor(max_workers=len(live_slots)) as ex:
                step_resps = list(ex.map(
                    lambda i: pool.workers[i].send({"cmd": "step", "actions": actions_per_slot[i]}),
                    live_slots,
                ))

            for i, resp in zip(live_slots, step_resps):
                agents = resp.get("agents") or {}
                for uid, rec in pending_rec[i].items():
                    info = agents.get(uid)
                    if not isinstance(info, Mapping):
                        continue
                    rew = float(info.get("reward", 0.0))
                    if not math.isfinite(rew):
                        rew = 0.0
                    o, g, a, lp, v = rec
                    trajs[i][uid].append((o, g, a, lp, rew, v))
                    if not bool(info.get("alive", False)):
                        _finish_traj(trajs[i].pop(uid), 0.0, enc_indices[i])

                cur_obs[i] = _extract_alive_obs(resp)
                cur_glob[i] = _extract_global(resp)
                done[i] = bool(resp.get("done", False))
                outcomes[i] = str(resp.get("outcome", "running"))
                last_metrics[i] = resp.get("metrics") or {}

        # Bootstrap surviving agents on timeout; zero-bootstrap on terminal wipe/victory/softlock.
        for i in range(len(chunk)):
            ep_errors += int(last_metrics[i].get("runtime_error_count", 0))
            ep_rewards_v1.append(float(last_metrics[i].get("mean_reward_v1", 0.0)))
            ep_rewards_v2.append(float(last_metrics[i].get("mean_reward_v2", 0.0)))
            ep_clump.append(float(last_metrics[i].get("clumping_rate", 0.0)))
            ep_spread.append(float(last_metrics[i].get("mean_angular_spread", 0.0)))
            if int(last_metrics[i].get("hazard_opp_count", 0)) > 0:
                ep_haz_evade.append(float(last_metrics[i].get("hazard_evade_act_rate", 0.0)))

            is_trunc = outcomes[i] in ("timeout", "horizon", "max_time")
            rem_uids = sorted(trajs[i].keys())
            if is_trunc and rem_uids:
                b_obs = []
                b_glob = []
                b_uid_list = []
                for uid in rem_uids:
                    o_last = cur_obs[i].get(uid)
                    if o_last is not None:
                        b_obs.append(o_last)
                        b_glob.append(cur_glob[i])
                        b_uid_list.append(uid)
                boot_map: dict[str, float] = {}
                if b_obs:
                    with torch.no_grad():
                        bv = critic(
                            torch.from_numpy(np.stack(b_obs, axis=0)),
                            torch.from_numpy(np.stack(b_glob, axis=0)),
                        ).numpy()
                    boot_map = {u: float(v) for u, v in zip(b_uid_list, bv)}
                for uid in rem_uids:
                    _finish_traj(trajs[i].pop(uid), boot_map.get(uid, 0.0), enc_indices[i])
            else:
                for uid in rem_uids:
                    _finish_traj(trajs[i].pop(uid), 0.0, enc_indices[i])

    batch = {
        "obs": torch.from_numpy(np.stack(all_obs, axis=0)),
        "global_obs": torch.from_numpy(np.stack(all_glob, axis=0)),
        "actions": torch.tensor(all_act, dtype=torch.long),
        "log_probs": torch.tensor(all_lp, dtype=torch.float32),
        "values": torch.tensor(all_val, dtype=torch.float32),
        "advantages": torch.tensor(all_adv, dtype=torch.float32),
        "returns": torch.tensor(all_ret, dtype=torch.float32),
        "enc_ids": torch.tensor(all_enc, dtype=torch.long),
    }
    ad = action_dist_stats(action_tot)
    info = {
        "transitions": int(len(all_act)),
        "mean_reward_v1": float(np.mean(ep_rewards_v1)) if ep_rewards_v1 else 0.0,
        "mean_reward_v2": float(np.mean(ep_rewards_v2)) if ep_rewards_v2 else 0.0,
        "mean_clump": float(np.mean(ep_clump)) if ep_clump else 0.0,
        "mean_spread": float(np.mean(ep_spread)) if ep_spread else 0.0,
        "mean_haz_evade": float(np.mean(ep_haz_evade)) if ep_haz_evade else 0.0,
        "train_h_norm": ad["normalized_entropy"],
        "train_dom_action": ad["dominant_action"],
        "train_dom_share": ad["dominant_share"],
        "runtime_errors": int(ep_errors),
    }
    return batch, info


def ppo_update_anti_collapse(
    actor: HordeActor32,
    critic: CentralCritic32,
    optimizer: torch.optim.Optimizer,
    batch: dict[str, torch.Tensor],
    *,
    clip_eps: float,
    vf_coef: float,
    ent_coef: float,
    marg_ent_coef: float,
    lr_sym_coef: float,
    enc_jsd_coef: float,
    max_grad_norm: float,
    ppo_epochs: int,
    minibatch_size: int,
    max_samples_per_update: int = 12288,
) -> dict[str, float]:
    actor.train()
    critic.train()

    obs_all = batch["obs"]
    glob_all = batch["global_obs"]
    act_all = batch["actions"]
    lp_all = batch["log_probs"]
    val_all = batch["values"]
    adv_all = batch["advantages"]
    ret_all = batch["returns"]
    enc_all = batch["enc_ids"]

    n_total = obs_all.shape[0]
    if n_total > max_samples_per_update:
        keep = torch.randperm(n_total)[:max_samples_per_update]
        obs_all = obs_all[keep]
        glob_all = glob_all[keep]
        act_all = act_all[keep]
        lp_all = lp_all[keep]
        val_all = val_all[keep]
        adv_all = adv_all[keep]
        ret_all = ret_all[keep]
        enc_all = enc_all[keep]

    n = obs_all.shape[0]
    if n > 1:
        adv_norm = (adv_all - adv_all.mean()) / (adv_all.std(unbiased=False) + 1e-8)
    else:
        adv_norm = adv_all

    with torch.no_grad():
        rv = float(torch.var(ret_all, unbiased=False).item())
        exp_var = 1.0 - float(torch.var(ret_all - val_all, unbiased=False).item()) / rv if rv > 1e-8 else 0.0

    actor_params = list(actor.parameters())
    critic_params = list(critic.parameters())
    pi_ls, vf_ls, ent_ls, marg_ls, sym_ls, jsd_ls, kls = [], [], [], [], [], [], []
    eps = 1e-7

    mb = max(32, min(int(minibatch_size), n))
    for _ in range(ppo_epochs):
        perm = torch.randperm(n)
        for s in range(0, n, mb):
            idx = perm[s : s + mb]
            b_obs = obs_all[idx]
            b_glob = glob_all[idx]
            b_act = act_all[idx]
            b_old_lp = lp_all[idx]
            b_adv = adv_norm[idx]
            b_ret = ret_all[idx]
            b_enc = enc_all[idx]

            _, new_lp, entropy, logits = actor.get_action_and_log_prob(b_obs, action=b_act)
            probs = F.softmax(logits, dim=-1)
            ent_mean = entropy.mean()

            # 1. Marginal action entropy bonus + soft >0.38 share penalty (prevents dead actions & greedy collapse)
            p_marg = probs.mean(dim=0).clamp_min(eps)
            marg_ent = -(p_marg * torch.log(p_marg)).sum()
            max_share_pen = torch.sum(F.relu(p_marg - 0.38) ** 2)

            # 2. Bilateral FLANK_LEFT (1) vs FLANK_RIGHT (2) symmetry regularizer
            lr_asym = (p_marg[1] - p_marg[2]) ** 2

            # 3. Gentle encounter-conditional JSD loss (encourages distinct tactics across archetypes)
            present_encs = torch.unique(b_enc)
            if present_encs.numel() >= 2 and enc_jsd_coef > 0.0:
                enc_means = []
                for e_val in present_encs:
                    mask_e = (b_enc == e_val)
                    if int(mask_e.sum().item()) >= 8:
                        enc_means.append(probs[mask_e].mean(dim=0).clamp_min(eps))
                if len(enc_means) >= 2:
                    stack_p = torch.stack(enc_means, dim=0)
                    p_mix = stack_p.mean(dim=0).clamp_min(eps)
                    h_mix = -(p_mix * torch.log(p_mix)).sum()
                    h_cond = -(stack_p * torch.log(stack_p)).sum(dim=-1).mean()
                    # Hinge-capped generalized JSD (nats): stops pushing once encounters diverge by 0.20 nats (~0.29 bits)
                    # so PPO optimizes tactical reward cleanly instead of forcing disjoint single-action locks!
                    raw_jsd = torch.clamp(h_mix - h_cond, min=0.0)
                    enc_jsd = torch.clamp(raw_jsd, max=0.20)
                else:
                    raw_jsd = torch.zeros((), dtype=torch.float32)
                    enc_jsd = torch.zeros((), dtype=torch.float32)
            else:
                raw_jsd = torch.zeros((), dtype=torch.float32)
                enc_jsd = torch.zeros((), dtype=torch.float32)

            log_ratio = new_lp - b_old_lp
            ratio = torch.exp(torch.clamp(log_ratio, -20.0, 20.0))
            surr1 = ratio * b_adv
            surr2 = torch.clamp(ratio, 1.0 - clip_eps, 1.0 + clip_eps) * b_adv
            pi_loss = -torch.min(surr1, surr2).mean()

            new_val = critic(b_obs, b_glob)
            vf_loss = 0.5 * F.mse_loss(new_val, b_ret)

            loss = (
                pi_loss
                + vf_coef * vf_loss
                - ent_coef * ent_mean
                - marg_ent_coef * marg_ent
                + 1.0 * max_share_pen
                + lr_sym_coef * lr_asym
                - enc_jsd_coef * enc_jsd
            )
            if not torch.isfinite(loss):
                raise RuntimeError(f"Non-finite loss: pi={pi_loss.item()}, vf={vf_loss.item()}")

            optimizer.zero_grad(set_to_none=True)
            loss.backward()
            nn.utils.clip_grad_norm_(actor_params, max_grad_norm)
            nn.utils.clip_grad_norm_(critic_params, max_grad_norm)
            optimizer.step()

            with torch.no_grad():
                kl = float(((ratio - 1.0) - log_ratio).mean().item())
            pi_ls.append(float(pi_loss.item()))
            vf_ls.append(float(vf_loss.item()))
            ent_ls.append(float(ent_mean.item()))
            marg_ls.append(float(marg_ent.item()))
            sym_ls.append(float(lr_asym.item()))
            jsd_ls.append(float(raw_jsd.item()))
            kls.append(kl)

    mean_ent = float(np.mean(ent_ls))
    return {
        "policy_loss": float(np.mean(pi_ls)),
        "value_loss": float(np.mean(vf_ls)),
        "entropy_nats": mean_ent,
        "entropy_norm": mean_ent / math.log(ACT_DIM),
        "marg_entropy_nats": float(np.mean(marg_ls)),
        "lr_asym": float(np.mean(sym_ls)),
        "enc_jsd_nats": float(np.mean(jsd_ls)),
        "approx_kl": float(np.mean(kls)),
        "explained_var": float(exp_var),
    }


# ---------------------------------------------------------------------------
# Greedy Validation & Unseen Paired-Seed Evaluation
# ---------------------------------------------------------------------------

def _eval_actor_greedy_lua(
    actor: HordeActor32,
    seeds: Sequence[int],
    *,
    num_workers: int,
    max_time: float,
    team_preset: str = "v1_classic",
    temp_lua_path: Path,
) -> dict[str, Any]:
    """Export candidate actor to a temp Lua file and evaluate identically via live_decide."""
    export_actor32_to_lua(actor.state_dict(), temp_lua_path, {"stage": "val_candidate"})
    tasks = [
        {
            "cmd": "eval_policy",
            "seed": seed,
            "scenario": enc,
            "act": act,
            "density_mode": "pkg9",
            "team_preset": team_preset,
            "gift_mode": "all4",
            "hero_strategy": "balanced",
            "hero_policy_mode": "scripted",
            "horde_policy_mode": "lua_policy",
            "horde_policy_path": str(temp_lua_path),
            "obs_version": 2,
            "reward_version": 1,
            "decision_dt": 0.5,
            "max_time": max_time,
            "sync_mode": "live_decide",
        }
        for seed in seeds
        for enc, act in ALL_9_ENCOUNTERS
    ]
    with ParallelLuaJITPool(num_workers=min(num_workers, len(tasks)), worker_script=WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as pool:
        resps = []
        for start in range(0, len(tasks), pool.num_workers):
            chunk = tasks[start : start + pool.num_workers]
            with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
                resps.extend(ex.map(lambda idx: pool.workers[idx].send(chunk[idx]), range(len(chunk))))
    return _summarize_policy_episodes(tasks, resps)


def _summarize_policy_episodes(tasks: Sequence[Mapping[str, Any]], resps: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    tot_ac = [0] * ACT_DIM
    per_enc_ac: dict[str, list[int]] = {e: [0] * ACT_DIM for e in ENC_NAMES}
    per_enc_eps: dict[str, list[dict[str, Any]]] = defaultdict(list)
    episodes: list[dict[str, Any]] = []
    haz_opp_tot = 0
    haz_ev_tot = 0
    err_tot = 0

    for t, r in zip(tasks, resps):
        m = r.get("metrics") or {}
        enc = str(t["scenario"])
        raw_ac = m.get("action_counts") or {}
        ac = [int(raw_ac.get(str(a), 0)) for a in range(ACT_DIM)]
        for a in range(ACT_DIM):
            tot_ac[a] += ac[a]
            per_enc_ac[enc][a] += ac[a]
        haz_opp_tot += int(m.get("hazard_opp_count", 0))
        haz_ev_tot += int(m.get("hazard_evade_act_count", 0))
        errs = int(m.get("runtime_error_count", 0))
        err_tot += errs
        ep = {
            "seed": int(t["seed"]),
            "scenario": enc,
            "act": int(t["act"]),
            "team_preset": str(t["team_preset"]),
            "outcome": str(r.get("outcome", "unknown")),
            "duration_s": float(r.get("time", 0.0)),
            "peak_live_enemies": int(m.get("peak_live_enemies", 0)),
            "live_cap": int(m.get("live_cap", 0)),
            "decisions": int(m.get("decisions", 0)),
            "mean_reward_v1": float(m.get("mean_reward_v1", m.get("mean_reward", 0.0))),
            "mean_reward_v2": float(m.get("mean_reward_v2", m.get("mean_reward", 0.0))),
            "mean_angular_spread": float(m.get("mean_angular_spread", 0.0)),
            "clumping_rate": float(m.get("clumping_rate", 0.0)),
            "mean_local_congestion": float(m.get("mean_local_congestion", 0.0)),
            "role_fidelity": float(m.get("role_fidelity", 0.0)),
            "pressure_balance": float(m.get("pressure_balance", 1.0)),
            "hazard_exposure_rate": float(m.get("hazard_exposure_rate", 0.0)),
            "hazard_opp_count": int(m.get("hazard_opp_count", 0)),
            "hazard_evade_act_count": int(m.get("hazard_evade_act_count", 0)),
            "hazard_evade_act_rate": float(m.get("hazard_evade_act_rate", 0.0)),
            "stall_rate": float(m.get("stall_rate", 0.0)),
            "hero_deaths": int(m.get("hero_deaths", 0)),
            "enemy_kills": int(m.get("enemy_kills", 0)),
            "total_hero_dmg": float(m.get("total_hero_dmg", 0.0)),
            "baseline_fallbacks": int(m.get("baseline_fallbacks", 0)),
            "action_counts": ac,
            "runtime_errors": errs,
        }
        episodes.append(ep)
        per_enc_eps[enc].append(ep)

    ad = action_dist_stats(tot_ac)
    div = cross_encounter_divergence(per_enc_ac)
    per_enc_summary: dict[str, Any] = {}
    for enc, act in ALL_9_ENCOUNTERS:
        eps_e = per_enc_eps[enc]
        ead = action_dist_stats(per_enc_ac[enc])
        eh_opp = sum(x["hazard_opp_count"] for x in eps_e)
        eh_ev = sum(x["hazard_evade_act_count"] for x in eps_e)
        per_enc_summary[enc] = {
            "act": act,
            "n_episodes": len(eps_e),
            "peak_live_mean": summarize([x["peak_live_enemies"] for x in eps_e])["mean"],
            "mean_reward_v1": summarize([x["mean_reward_v1"] for x in eps_e]),
            "mean_reward_v2": summarize([x["mean_reward_v2"] for x in eps_e]),
            "mean_angular_spread": summarize([x["mean_angular_spread"] for x in eps_e])["mean"],
            "clumping_rate": summarize([x["clumping_rate"] for x in eps_e])["mean"],
            "role_fidelity": summarize([x["role_fidelity"] for x in eps_e])["mean"],
            "pressure_balance": summarize([x["pressure_balance"] for x in eps_e])["mean"],
            "hazard_exposure_rate": summarize([x["hazard_exposure_rate"] for x in eps_e])["mean"],
            "hazard_evade_act_rate": round(eh_ev / eh_opp, 6) if eh_opp > 0 else 0.0,
            "stall_rate": summarize([x["stall_rate"] for x in eps_e])["mean"],
            "hero_deaths": summarize([x["hero_deaths"] for x in eps_e])["mean"],
            "enemy_kills": summarize([x["enemy_kills"] for x in eps_e])["mean"],
            "action_dist": ead,
        }

    return {
        "n_episodes": len(episodes),
        "runtime_errors": err_tot,
        "peak_live_enemies": summarize([x["peak_live_enemies"] for x in episodes]),
        "mean_reward_v1": summarize([x["mean_reward_v1"] for x in episodes]),
        "mean_reward_v2": summarize([x["mean_reward_v2"] for x in episodes]),
        "mean_angular_spread": summarize([x["mean_angular_spread"] for x in episodes]),
        "clumping_rate": summarize([x["clumping_rate"] for x in episodes]),
        "mean_local_congestion": summarize([x["mean_local_congestion"] for x in episodes]),
        "role_fidelity": summarize([x["role_fidelity"] for x in episodes]),
        "pressure_balance": summarize([x["pressure_balance"] for x in episodes]),
        "hazard_exposure_rate": summarize([x["hazard_exposure_rate"] for x in episodes]),
        "hazard_opp_total": haz_opp_tot,
        "hazard_evade_act_total": haz_ev_tot,
        "hazard_evade_act_rate": round(haz_ev_tot / haz_opp_tot, 6) if haz_opp_tot > 0 else 0.0,
        "stall_rate": summarize([x["stall_rate"] for x in episodes]),
        "hero_deaths": summarize([x["hero_deaths"] for x in episodes]),
        "enemy_kills": summarize([x["enemy_kills"] for x in episodes]),
        "total_hero_dmg": summarize([x["total_hero_dmg"] for x in episodes]),
        "baseline_fallbacks": int(sum(x["baseline_fallbacks"] for x in episodes)),
        "action_dist": ad,
        "cross_encounter_divergence": div,
        "per_encounter": per_enc_summary,
        "episodes": episodes,
    }


def _eval_baseline_or_lua(
    label: str,
    mode: str,
    policy_path: Path | None,
    seeds: Sequence[int],
    *,
    num_workers: int,
    max_time: float,
    team_preset: str = "v1_classic",
    fresh_workers: bool = False,
) -> dict[str, Any]:
    tasks = [
        {
            "cmd": "eval_policy",
            "seed": seed,
            "scenario": enc,
            "act": act,
            "density_mode": "pkg9",
            "team_preset": team_preset,
            "gift_mode": "all4",
            "hero_strategy": "balanced",
            "hero_policy_mode": "scripted",
            "horde_policy_mode": mode,
            "horde_policy_path": str(policy_path) if policy_path else None,
            "obs_version": None,  # auto-detect: 28-D for gen1..3, 32-D for pkg9_v1, 1 for baseline
            "reward_version": 1,  # apples-to-apples primary reward (mean_reward_v2 also computed identically!)
            "decision_dt": 0.5,
            "max_time": max_time,
            "sync_mode": "live_decide",
        }
        for seed in seeds
        for enc, act in ALL_9_ENCOUNTERS
    ]
    if fresh_workers:
        def _one(task: dict[str, Any]) -> dict[str, Any]:
            with LuaJITWorker(WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as w:
                return w.send(task)
        with ThreadPoolExecutor(max_workers=max(1, min(num_workers, 4))) as ex:
            resps = list(ex.map(_one, tasks))
    else:
        with ParallelLuaJITPool(num_workers=min(num_workers, len(tasks)), worker_script=WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as pool:
            resps = []
            for start in range(0, len(tasks), pool.num_workers):
                chunk = tasks[start : start + pool.num_workers]
                with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
                    resps.extend(ex.map(lambda idx: pool.workers[idx].send(chunk[idx]), range(len(chunk))))
    summary = _summarize_policy_episodes(tasks, resps)
    summary["label"] = label
    summary["policy_mode"] = mode
    summary["policy_path"] = str(policy_path.relative_to(REPO_ROOT)).replace("\\", "/") if policy_path else None
    return summary


def evaluate_gates(cand_val: Mapping[str, Any], base_val: Mapping[str, Any]) -> tuple[dict[str, bool], int, float]:
    r1_c = float(cand_val["mean_reward_v1"]["mean"])
    r1_b = float(base_val["mean_reward_v1"]["mean"])
    r2_c = float(cand_val["mean_reward_v2"]["mean"])
    r2_b = float(base_val["mean_reward_v2"]["mean"])
    dom = float(cand_val["action_dist"]["dominant_share"])
    hn = float(cand_val["action_dist"]["normalized_entropy"])
    jsd = float(cand_val["cross_encounter_divergence"]["mean_jsd_bits"])
    haz_ev = float(cand_val["hazard_evade_act_rate"])
    probs = cand_val["action_dist"]["probs"]
    fl_p = float(probs.get("FLANK_LEFT_PRIMARY", 0.0))
    fr_p = float(probs.get("FLANK_RIGHT_PRIMARY", 0.0))
    cl_p = float(probs.get("SUPPORT_CLUSTER", 0.0))
    gates = {
        "beats_baseline_reward_v1": r1_c > r1_b,
        "beats_baseline_reward_v2": r2_c > r2_b,
        "dominant_share_lt_0_55": dom < 0.55,
        "h_norm_ge_0_55": hn >= 0.55,
        "jsd_gt_gen3_0_0462": jsd > GEN3_REF_JSD_BITS,
        "evade_hazard_active": haz_ev >= 0.05,
        "bilateral_flanks_active": (fl_p >= 0.02 and fr_p >= 0.02),
        "support_cluster_active": cl_p >= 0.02,
        "zero_runtime_errors": int(cand_val["runtime_errors"]) == 0,
    }
    passed_cnt = sum(1 for v in gates.values() if v)
    # Continuous score prioritizing tactical reward + genuine encounter individuality + non-collapse.
    score = (
        r2_c
        + 1.50 * (r1_c - r1_b)
        + 0.45 * min(jsd, 0.25)
        + 0.15 * min(hn, 0.85)
        + 0.25 * min(haz_ev, 0.40)
        + 0.10 * min(fl_p, fr_p, 0.12)
        + 0.05 * min(cl_p, 0.10)
        - 0.75 * max(0.0, dom - 0.50)
    )
    return gates, passed_cnt, float(score)


def _compute_paired_block(a: Mapping[str, Any], b: Mapping[str, Any]) -> dict[str, Any]:
    key_b = {(ep["seed"], ep["scenario"], ep["team_preset"]): ep for ep in b["episodes"]}
    metrics = (
        "mean_reward_v1",
        "mean_reward_v2",
        "mean_angular_spread",
        "clumping_rate",
        "mean_local_congestion",
        "role_fidelity",
        "pressure_balance",
        "hazard_exposure_rate",
        "stall_rate",
        "hero_deaths",
        "enemy_kills",
    )
    out: dict[str, Any] = {}
    for mk in metrics:
        pairs = []
        for ep in a["episodes"]:
            k = (ep["seed"], ep["scenario"], ep["team_preset"])
            if k in key_b:
                pairs.append((float(ep[mk]), float(key_b[k][mk])))
        out[mk] = paired_delta(pairs)
    return out


# ---------------------------------------------------------------------------
# Main Entrypoint
# ---------------------------------------------------------------------------

def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Train & evaluate HordeAI Package 9 32-D policy.")
    parser.add_argument("--updates", type=int, default=36, help="Number of PPO updates (default: 36).")
    parser.add_argument("--workers", type=int, default=3, help="Parallel LuaJIT workers for training (max 4).")
    parser.add_argument("--eval-workers", type=int, default=4, help="Parallel LuaJIT workers for eval (max 4).")
    parser.add_argument("--train-time", type=float, default=26.0, help="Episode horizon during training (s).")
    parser.add_argument("--val-time", type=float, default=30.0, help="Episode horizon during validation (s).")
    parser.add_argument("--eval-time", type=float, default=35.0, help="Episode horizon during final unseen eval (s).")
    parser.add_argument("--val-every", type=int, default=4, help="Validate every N updates.")
    parser.add_argument("--seed", type=int, default=20261228, help="PyTorch/Python RNG seed.")
    parser.add_argument("--lr-start", type=float, default=5e-4)
    parser.add_argument("--lr-end", type=float, default=1.5e-4)
    parser.add_argument("--ent-init", type=float, default=0.042)
    parser.add_argument("--ent-min", type=float, default=0.028)
    parser.add_argument("--ent-max", type=float, default=0.055)
    parser.add_argument("--target-h-norm", type=float, default=0.68)
    parser.add_argument("--marg-ent-coef", type=float, default=0.08)
    parser.add_argument("--lr-sym-coef", type=float, default=0.45)
    parser.add_argument("--enc-jsd-coef", type=float, default=0.06)
    parser.add_argument("--gamma", type=float, default=0.90)
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--ppo-epochs", type=int, default=4)
    parser.add_argument("--minibatch", type=int, default=512)
    parser.add_argument("--smoke", action="store_true", help="Fast smoke run (2 updates, short eval).")
    parser.add_argument("--out-pt", type=Path, default=DEFAULT_OUT_PT)
    parser.add_argument("--out-lua", type=Path, default=DEFAULT_OUT_LUA)
    parser.add_argument("--out-report", type=Path, default=DEFAULT_OUT_REPORT)
    args = parser.parse_args(argv)

    workers = max(1, min(4, int(args.workers)))
    eval_workers = max(1, min(4, int(args.eval_workers)))
    torch.set_num_threads(2)
    random.seed(args.seed)
    np.random.seed(args.seed)
    torch.manual_seed(args.seed)

    if args.smoke:
        args.updates = 2
        args.train_time = 12.0
        args.val_time = 12.0
        args.eval_time = 12.0
        args.val_every = 1

    t_start = time.time()
    print(f"[pkg9_horde] Starting training: updates={args.updates} workers={workers} eval_workers={eval_workers} train_time={args.train_time}s seed={args.seed}")
    sys.stdout.flush()

    # 1. Baseline validation anchor (12001, 9 encounters, pkg9 density)
    val_seeds = VAL_SEEDS
    base_val = _eval_baseline_or_lua(
        "baseline", "baseline", None, val_seeds,
        num_workers=eval_workers, max_time=args.val_time, fresh_workers=False,
    )
    print(
        f"[pkg9_horde] Val baseline (n={base_val['n_episodes']}): "
        f"r_v1={base_val['mean_reward_v1']['mean']:+.4f} "
        f"r_v2={base_val['mean_reward_v2']['mean']:+.4f} "
        f"spread={base_val['mean_angular_spread']['mean']:.3f} "
        f"clump={base_val['clumping_rate']['mean']:.3f} "
        f"errs={base_val['runtime_errors']}"
    )
    sys.stdout.flush()

    actor = HordeActor32()
    critic = CentralCritic32()
    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=args.lr_start,
        eps=1e-5,
    )
    dr_rng = random.Random(args.seed + 77)

    history: list[dict[str, Any]] = []
    best_tuple: tuple[int, float] | None = None
    best_actor_sd: dict[str, torch.Tensor] | None = None
    best_critic_sd: dict[str, torch.Tensor] | None = None
    best_update = 0
    best_val_summary: dict[str, Any] | None = None
    best_gates: dict[str, bool] | None = None
    total_transitions = 0
    total_episodes = 0
    ent_coef = float(args.ent_init)

    with tempfile.TemporaryDirectory(prefix="wc_pkg9_val_") as tmp_dir:
        tmp_val_lua = Path(tmp_dir) / "val_candidate.lua"
        with ParallelLuaJITPool(num_workers=workers, worker_script=WORKER_LUA, workdir=REPO_ROOT, request_timeout=120.0) as pool:
            for upd in range(1, args.updates + 1):
                u_t0 = time.time()
                frac = (upd - 1) / max(1, args.updates - 1)
                lr = args.lr_start + frac * (args.lr_end - args.lr_start)
                for pg in optimizer.param_groups:
                    pg["lr"] = lr

                # Balanced 9-encounter rollout (1 per encounter, shuffled order each update).
                enc_order = list(ALL_9_ENCOUNTERS)
                dr_rng.shuffle(enc_order)
                ep_cfgs = [
                    _build_train_cfg(total_episodes + idx, enc, act, dr_rng, max_time=args.train_time, base_seed=TRAIN_BASE_SEED)
                    for idx, (enc, act) in enumerate(enc_order)
                ]
                total_episodes += len(ep_cfgs)

                batch, r_info = collect_rollout(
                    pool, actor, critic, ep_cfgs, gamma=args.gamma, gae_lambda=args.gae_lambda
                )
                total_transitions += r_info["transitions"]

                u_info = ppo_update_anti_collapse(
                    actor,
                    critic,
                    optimizer,
                    batch,
                    clip_eps=0.20,
                    vf_coef=0.50,
                    ent_coef=ent_coef,
                    marg_ent_coef=args.marg_ent_coef,
                    lr_sym_coef=args.lr_sym_coef,
                    enc_jsd_coef=args.enc_jsd_coef,
                    max_grad_norm=0.50,
                    ppo_epochs=args.ppo_epochs,
                    minibatch_size=args.minibatch,
                )

                # Adaptive entropy feedback keeping exploration healthy (clamped inside [ent_min, ent_max]).
                h_err = float(args.target_h_norm) - float(u_info["entropy_norm"])
                ent_coef = float(max(args.ent_min, min(args.ent_max, ent_coef + 0.03 * h_err)))

                row: dict[str, Any] = {
                    "update": upd,
                    "wall_s": round(time.time() - u_t0, 2),
                    "lr": round(lr, 7),
                    "ent_coef": round(ent_coef, 5),
                    **r_info,
                    **u_info,
                }
                print(
                    f"[upd {upd:02d}/{args.updates:02d}] "
                    f"n={r_info['transitions']:5d} "
                    f"r1={r_info['mean_reward_v1']:+.3f} r2={r_info['mean_reward_v2']:+.3f} "
                    f"H={u_info['entropy_norm']:.3f} dom={r_info['train_dom_action'][:6]}:{r_info['train_dom_share']:.2f} "
                    f"jsd={u_info['enc_jsd_nats']:.3f} hzEv={r_info['mean_haz_evade']:.2f} "
                    f"ev={u_info['explained_var']:+.2f} entC={ent_coef:.3f} {row['wall_s']:.1f}s"
                )
                sys.stdout.flush()

                if upd % args.val_every == 0 or upd == args.updates:
                    cand_val = _eval_actor_greedy_lua(
                        actor, val_seeds, num_workers=eval_workers, max_time=args.val_time, temp_lua_path=tmp_val_lua
                    )
                    gates, g_cnt, score = evaluate_gates(cand_val, base_val)
                    row["val"] = {
                        "mean_reward_v1": cand_val["mean_reward_v1"]["mean"],
                        "mean_reward_v2": cand_val["mean_reward_v2"]["mean"],
                        "h_norm": cand_val["action_dist"]["normalized_entropy"],
                        "dominant_action": cand_val["action_dist"]["dominant_action"],
                        "dominant_share": cand_val["action_dist"]["dominant_share"],
                        "mean_jsd_bits": cand_val["cross_encounter_divergence"]["mean_jsd_bits"],
                        "mean_l1": cand_val["cross_encounter_divergence"]["mean_l1"],
                        "hazard_evade_act_rate": cand_val["hazard_evade_act_rate"],
                        "flank_l_prob": cand_val["action_dist"]["probs"]["FLANK_LEFT_PRIMARY"],
                        "flank_r_prob": cand_val["action_dist"]["probs"]["FLANK_RIGHT_PRIMARY"],
                        "cluster_prob": cand_val["action_dist"]["probs"]["SUPPORT_CLUSTER"],
                        "runtime_errors": cand_val["runtime_errors"],
                        "gates": gates,
                        "gates_passed": g_cnt,
                        "score": round(score, 6),
                    }
                    print(
                        f"  --> VAL@{upd:02d}: r1={cand_val['mean_reward_v1']['mean']:+.4f} "
                        f"r2={cand_val['mean_reward_v2']['mean']:+.4f} "
                        f"H={cand_val['action_dist']['normalized_entropy']:.3f} "
                        f"dom={cand_val['action_dist']['dominant_action'][:7]}:{cand_val['action_dist']['dominant_share']:.3f} "
                        f"JSD={cand_val['cross_encounter_divergence']['mean_jsd_bits']:.4f} "
                        f"FL={cand_val['action_dist']['probs']['FLANK_LEFT_PRIMARY']:.2f} "
                        f"FR={cand_val['action_dist']['probs']['FLANK_RIGHT_PRIMARY']:.2f} "
                        f"CL={cand_val['action_dist']['probs']['SUPPORT_CLUSTER']:.2f} "
                        f"HZ={cand_val['hazard_evade_act_rate']:.2f} "
                        f"gates={g_cnt}/{len(gates)} score={score:+.4f}"
                    )
                    sys.stdout.flush()

                    key = (g_cnt, score)
                    if best_tuple is None or key > best_tuple:
                        best_tuple = key
                        best_update = upd
                        best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                        best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                        best_val_summary = row["val"]
                        best_gates = gates

                history.append(row)

    assert best_actor_sd is not None and best_critic_sd is not None
    actor.load_state_dict(best_actor_sd)
    critic.load_state_dict(best_critic_sd)
    actor.eval()
    critic.eval()

    metadata: dict[str, Any] = {
        "algorithm": "MAPPO_CTDE_PKG9_ANTI_COLLAPSE",
        "version": "pkg9_v1",
        "obs_dim": OBS_DIM,
        "obs_version": 2,
        "global_dim": GLOBAL_DIM,
        "act_dim": ACT_DIM,
        "hidden": [64, 64],
        "seed": args.seed,
        "updates": args.updates,
        "best_update": best_update,
        "trained_episodes": total_episodes,
        "trained_transitions": total_transitions,
        "encounters": list(ENC_NAMES),
        "team_presets": list(ALL_5_PRESETS),
        "hero_strategies": list(HERO_STRATEGIES),
        "gamma": args.gamma,
        "gae_lambda": args.gae_lambda,
        "lr_start": args.lr_start,
        "lr_end": args.lr_end,
        "ent_init": args.ent_init,
        "ent_min": args.ent_min,
        "ent_max": args.ent_max,
        "marg_ent_coef": args.marg_ent_coef,
        "lr_sym_coef": args.lr_sym_coef,
        "enc_jsd_coef": args.enc_jsd_coef,
        "val_seeds": list(val_seeds),
        "unseen_eval_seeds": list(UNSEEN_EVAL_SEEDS),
        "val_gates_passed": int(best_tuple[0]) if best_tuple else 0,
        "val_score": round(float(best_tuple[1]), 6) if best_tuple else 0.0,
    }

    if args.smoke:
        print(f"[pkg9_horde] SMOKE PASS in {time.time() - t_start:.1f}s (best@{best_update}, gates={best_gates})")
        return 0

    # 2. Save checkpoint & export pure Lua
    args.out_pt.parent.mkdir(parents=True, exist_ok=True)
    torch.save(
        {
            "actor_state_dict": best_actor_sd,
            "critic_state_dict": best_critic_sd,
            "metadata": metadata,
            "best_val": best_val_summary,
            "history": history,
        },
        args.out_pt,
    )
    export_actor32_to_lua(best_actor_sd, args.out_lua, metadata)

    # 3. Verify purity, sandbox, numerical parity & exact step_sync parity
    purity = verify_lua_purity_and_sandbox(args.out_lua)
    num_parity = verify_python_lua_parity32(actor, args.out_lua)
    sync_parity = verify_step_sync_parity32(actor, args.out_lua)
    print(
        f"[pkg9_horde] Export verified: purity={purity['passed']} "
        f"num_parity={num_parity['passed']} (max_diff={num_parity['max_abs_diff']:.3e}, {num_parity['argmax_matches']}/{num_parity['num_samples']}) "
        f"step_sync={sync_parity['exact_behavioral_parity']}"
    )
    sys.stdout.flush()

    # 4. Disjoint unseen paired-seed evaluation: 5 policies x 9 encounters x 3 seeds = 135 episodes!
    eval_seeds = UNSEEN_EVAL_SEEDS
    policies_spec: list[tuple[str, str, Path | None]] = list(FROZEN_POLICIES) + [
        ("pkg9_v1", "lua_policy", args.out_lua),
    ]
    eval_results: dict[str, dict[str, Any]] = {}
    for label, mode, ppath in policies_spec:
        ep_t0 = time.time()
        res = _eval_baseline_or_lua(
            label, mode, ppath, eval_seeds,
            num_workers=eval_workers, max_time=args.eval_time, fresh_workers=True,
        )
        eval_results[label] = res
        print(
            f"[EVAL {label:10s}] r1={res['mean_reward_v1']['mean']:+.4f} "
            f"r2={res['mean_reward_v2']['mean']:+.4f} "
            f"spr={res['mean_angular_spread']['mean']:.3f} clp={res['clumping_rate']['mean']:.3f} "
            f"rol={res['role_fidelity']['mean']:.3f} prs={res['pressure_balance']['mean']:.3f} "
            f"hzE={res['hazard_exposure_rate']['mean']:.3f} hzA={res['hazard_evade_act_rate']:.3f} "
            f"H={res['action_dist']['normalized_entropy']:.3f} "
            f"dom={res['action_dist']['dominant_action'][:7]}:{res['action_dist']['dominant_share']:.3f} "
            f"JSD={res['cross_encounter_divergence']['mean_jsd_bits']:.4f} "
            f"L1={res['cross_encounter_divergence']['mean_l1']:.4f} "
            f"dth={res['hero_deaths']['mean']:.2f} err={res['runtime_errors']} ({time.time() - ep_t0:.1f}s)"
        )
        sys.stdout.flush()

    paired_deltas = {
        "pkg9_v1_minus_baseline": _compute_paired_block(eval_results["pkg9_v1"], eval_results["baseline"]),
        "pkg9_v1_minus_gen1_pkg8c": _compute_paired_block(eval_results["pkg9_v1"], eval_results["gen1_pkg8c"]),
        "pkg9_v1_minus_gen2_pkg8c": _compute_paired_block(eval_results["pkg9_v1"], eval_results["gen2_pkg8c"]),
        "pkg9_v1_minus_gen3_pkg8c": _compute_paired_block(eval_results["pkg9_v1"], eval_results["gen3_pkg8c"]),
        "gen3_pkg8c_minus_baseline": _compute_paired_block(eval_results["gen3_pkg8c"], eval_results["baseline"]),
    }

    p9_ev = eval_results["pkg9_v1"]
    base_ev = eval_results["baseline"]
    unseen_gates, unseen_gates_cnt, _ = evaluate_gates(p9_ev, base_ev)
    unseen_gates["jsd_gt_eval_gen3"] = (
        p9_ev["cross_encounter_divergence"]["mean_jsd_bits"]
        > eval_results["gen3_pkg8c"]["cross_encounter_divergence"]["mean_jsd_bits"]
    )

    report = {
        "schema": "wc_horde_pkg9_report_v1",
        "track": "P2-F2",
        "created_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "wall_time_s": round(time.time() - t_start, 2),
        "metadata": metadata,
        "best_validation": best_val_summary,
        "unseen_gates": unseen_gates,
        "unseen_gates_passed": sum(1 for v in unseen_gates.values() if v),
        "unseen_gates_total": len(unseen_gates),
        "lua_export": {
            "path": str(args.out_lua.relative_to(REPO_ROOT)).replace("\\", "/"),
            "checkpoint": str(args.out_pt.relative_to(REPO_ROOT)).replace("\\", "/"),
            "purity_and_sandbox": purity,
            "numerical_parity": num_parity,
            "step_sync_trajectory_parity": sync_parity,
        },
        "eval_protocol": {
            "seeds": list(eval_seeds),
            "encounters": [{"scenario": e, "act": a} for e, a in ALL_9_ENCOUNTERS],
            "density_mode": "pkg9",
            "team_preset": "v1_classic",
            "gift_mode": "all4",
            "hero_policy_mode": "scripted",
            "hero_strategy": "balanced",
            "max_time_s": args.eval_time,
            "decision_dt_s": 0.5,
            "episodes_per_policy": len(eval_seeds) * len(ALL_9_ENCOUNTERS),
            "total_episodes": len(eval_seeds) * len(ALL_9_ENCOUNTERS) * len(policies_spec),
            "worker_isolation": "fresh_worker_per_episode",
        },
        "training_history": history,
        "policies": {
            name: {k: v for k, v in data.items() if k != "episodes"}
            for name, data in eval_results.items()
        },
        "paired_deltas": paired_deltas,
        "raw_episodes": {name: data["episodes"] for name, data in eval_results.items()},
    }

    assert_all_finite(report)
    args.out_report.parent.mkdir(parents=True, exist_ok=True)
    args.out_report.write_text(
        json.dumps(report, indent=2, allow_nan=False) + "\n",
        encoding="utf-8",
    )
    print(f"[pkg9_horde] Wrote report: {args.out_report} (wall={report['wall_time_s']}s, unseen_gates={report['unseen_gates_passed']}/{report['unseen_gates_total']})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
