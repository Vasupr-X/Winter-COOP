"""Track 6A-2 v2: MirrorCopies Real-Dominant 18-Hero Imitation Trainer & Exporter.

Pipeline (simulation/docs/STAGE6_CONTRACT.md, Track 6A-2):
  1. Invokes ``simulation/lua/mirror_demo_collector.lua --collect`` via LuaJIT to gather
     real multi-style hero demonstrations across ALL 18 active beta heroes, ALL 5 team presets,
     and 6 real hero controllers (>= 75% hero_controller rows, <= 25% synthetic_live anchors;
     strictly disjoint seeds: train 100..2999 | val 6150..6165 | test 6200..6215 NEVER touched).
  2. Trains ``MirrorBCNet: 32 -> 64 -> 64 -> 8`` (Tanh activations) with inverse-sqrt
     clamped class weights ([0.7, 2.0]) in masked CE + gentler KL anchor:
     ``Loss = CE_weighted_masked(y, logits) + 0.15 * KL(p_profile || p_policy)``.
  3. Logs train/val accuracy, weighted & unweighted masked NLL (CE), KL, and TVD per epoch.
  4. Saves best checkpoint to ``simulation/artifacts/mirror_policy_checkpoint.pt``.
  5. Exports zero-dependency pure-Lua ``simulation/lua/exported_mirror_policy.lua`` exposing
     ``M.forward(obs)``, ``M.probs(obs, mask, temp)``, ``M.act(obs, mask)``, and
     ``M.act_sample(obs, mask, rng_u, temp)`` for deterministic-PRNG calibrated sampling (T=0.85).
  6. Verifies Python <-> LuaJIT numerical export parity (``max_abs_diff < 1e-5``,
     ``200/200`` argmax match, ``200/200`` sampled match at T=0.85, 0 forbidden tokens).
  7. Runs ``mirror_demo_collector.lua --eval`` on unseen seeds ``6200..6215`` comparing
     unmodified baseline ``mirror_copies.lua`` vs trained ``exported_mirror_policy.lua``
     (T=0.85 deterministic sampling + argmax comparison) across real_hero_bots & synthetic_4style.
  8. Writes ``simulation/artifacts/mirror_imitation_report.json`` with ``source_counts``,
     ``hero_coverage_count``, per-action distributions, mean +/- SE, paired deltas, and
     ``runtime_errors == 0``.
"""

from __future__ import annotations

import argparse
import json
import math
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import time
from typing import Any

import numpy as np
import torch
from torch import nn
import torch.nn.functional as F

try:
    from .luajit_bridge import discover_luajit_exe
except ImportError:
    from luajit_bridge import discover_luajit_exe

OBS_DIM = 32
ACT_DIM = 8
KL_WEIGHT = 0.15
CLASS_WEIGHT_MIN = 0.7
CLASS_WEIGHT_MAX = 2.0
DEFAULT_TEMPERATURE = 0.85
MIN_REAL_FRACTION = 0.75
FORBIDDEN_LUA_TOKENS = ("ffi", "io.open", "os.execute", "require(", "loadfile(", "dofile(")
NEG_INF = -1e9

ACTIONS = [
    "engage_melee",
    "kite_range",
    "cast_damage",
    "cast_control",
    "cast_defensive",
    "peel_ally",
    "retreat_low_hp",
    "hold_attack",
]


def detect_repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


def set_seed(seed: int) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)


class MirrorBCNet(nn.Module):
    """Style-conditioned Behavioral Cloning MLP: 32 -> 64 -> 64 -> 8 (Tanh)."""

    def __init__(self, obs_dim: int = OBS_DIM, h1: int = 64, h2: int = 64, act_dim: int = ACT_DIM) -> None:
        super().__init__()
        self.obs_dim = obs_dim
        self.h1 = h1
        self.h2 = h2
        self.act_dim = act_dim
        self.fc1 = nn.Linear(obs_dim, h1)
        self.fc2 = nn.Linear(h1, h2)
        self.fc3 = nn.Linear(h2, act_dim)
        self._init_weights()

    def _init_weights(self) -> None:
        for layer in (self.fc1, self.fc2):
            nn.init.orthogonal_(layer.weight, gain=math.sqrt(2.0))
            nn.init.zeros_(layer.bias)
        nn.init.orthogonal_(self.fc3.weight, gain=0.1)
        nn.init.zeros_(self.fc3.bias)

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        x = torch.tanh(self.fc1(obs))
        x = torch.tanh(self.fc2(x))
        return self.fc3(x)


def compute_class_weights(
    targets: np.ndarray,
    num_classes: int = ACT_DIM,
    w_min: float = CLASS_WEIGHT_MIN,
    w_max: float = CLASS_WEIGHT_MAX,
) -> tuple[torch.Tensor, dict[str, float]]:
    """Compute inverse-sqrt class weights clamped to [w_min, w_max]."""
    counts = np.bincount(targets.astype(np.int64), minlength=num_classes).astype(np.float64)
    total = float(counts.sum())
    mean_c = max(1.0, total / float(num_classes))
    raw = np.sqrt(mean_c / np.maximum(counts, 1.0))
    clamped = np.clip(raw, w_min, w_max).astype(np.float32)
    weight_dict = {ACTIONS[i]: float(clamped[i]) for i in range(num_classes)}
    return torch.from_numpy(clamped), weight_dict


def compute_losses_and_metrics(
    logits: torch.Tensor,
    mask: torch.Tensor,
    targets: torch.Tensor,
    profile_dist: torch.Tensor,
    kl_weight: float = KL_WEIGHT,
    class_weights: torch.Tensor | None = None,
) -> tuple[torch.Tensor, dict[str, float]]:
    """Compute weighted masked CE, unweighted CE, KL(p_profile || p_policy), total loss, accuracy, and TVD."""
    bool_mask = mask > 0.5
    masked_logits = logits.masked_fill(~bool_mask, NEG_INF)
    log_probs = F.log_softmax(masked_logits, dim=-1)
    probs = torch.exp(log_probs)

    ce_loss = F.nll_loss(log_probs, targets, weight=class_weights)
    ce_unweighted = F.nll_loss(log_probs, targets)

    p_masked = torch.where(bool_mask, torch.clamp(profile_dist, min=0.0), torch.zeros_like(profile_dist))
    p_sum = p_masked.sum(dim=-1, keepdim=True)
    # Fallback uniform over legal actions if a row somehow sums to 0
    legal_cnt = bool_mask.to(p_masked.dtype).sum(dim=-1, keepdim=True).clamp(min=1.0)
    uniform_legal = bool_mask.to(p_masked.dtype) / legal_cnt
    p_target = torch.where(p_sum > 1e-12, p_masked / p_sum.clamp(min=1e-12), uniform_legal)

    safe_p = torch.clamp(p_target, min=1e-12)
    kl_terms = torch.where(
        p_target > 1e-12,
        p_target * (torch.log(safe_p) - log_probs),
        torch.zeros_like(p_target),
    )
    kl_loss = kl_terms.sum(dim=-1).mean()
    total_loss = ce_loss + kl_weight * kl_loss

    preds = masked_logits.argmax(dim=-1)
    acc = (preds == targets).to(torch.float32).mean()
    tvd = 0.5 * torch.abs(probs - p_target).sum(dim=-1).mean()

    metrics = {
        "loss": float(total_loss.item()),
        "ce": float(ce_loss.item()),
        "ce_unweighted": float(ce_unweighted.item()),
        "kl": float(kl_loss.item()),
        "acc": float(acc.item()),
        "tvd": float(tvd.item()),
    }
    return total_loss, metrics


def run_subprocess_json(cmd: list[str], cwd: Path, label: str) -> dict[str, Any]:
    print(f"[6A-2] Running {label}: {' '.join(cmd)}", flush=True)
    t0 = time.perf_counter()
    proc = subprocess.run(
        cmd,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    dt = time.perf_counter() - t0
    if proc.returncode != 0:
        raise RuntimeError(
            f"{label} failed (exit={proc.returncode}, {dt:.2f}s)\n"
            f"STDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
        )
    # Last non-empty JSON line printed by Lua script (ignore Winter init log lines)
    lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    json_line = None
    for ln in reversed(lines):
        if ln.startswith("{") and ln.endswith("}"):
            json_line = ln
            break
    if json_line is None:
        raise RuntimeError(f"{label} produced no JSON output.\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}")
    payload = json.loads(json_line)
    print(f"[6A-2] {label} completed in {dt:.2f}s", flush=True)
    return payload


def load_dataset(jsonl_path: Path) -> tuple[dict[str, dict[str, np.ndarray]], dict[str, Any]]:
    splits_raw: dict[str, dict[str, list[Any]]] = {
        "train": {"obs": [], "mask": [], "target": [], "profile_dist": [], "seed": [], "style": [], "hero": [], "source": []},
        "val": {"obs": [], "mask": [], "target": [], "profile_dist": [], "seed": [], "style": [], "hero": [], "source": []},
    }
    total_rows = 0
    with jsonl_path.open("r", encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            row = json.loads(line)
            split = row["split"]
            if split not in splits_raw:
                raise ValueError(f"Unexpected split in dataset: {split!r}")
            obs = row["obs"]
            mask = row["mask"]
            tgt = int(row["target_action"])
            pdist = row["profile_dist"]
            seed = int(row["seed"])

            assert len(obs) == OBS_DIM, f"Expected obs dim {OBS_DIM}, got {len(obs)}"
            assert len(mask) == ACT_DIM, f"Expected mask dim {ACT_DIM}, got {len(mask)}"
            assert len(pdist) == ACT_DIM, f"Expected profile_dist dim {ACT_DIM}, got {len(pdist)}"
            assert 0 <= tgt < ACT_DIM, f"Invalid target_action: {tgt}"
            assert mask[tgt] > 0.5, f"Illegal target_action {tgt} under mask {mask}"
            assert not (6200 <= seed <= 6215), f"Test seed leak detected in dataset: {seed}"
            if split == "train":
                assert 100 <= seed <= 2999, f"Train seed out of range 100..2999: {seed}"
            else:
                assert 6150 <= seed <= 6165, f"Val seed out of range 6150..6165: {seed}"

            bucket = splits_raw[split]
            bucket["obs"].append(obs)
            bucket["mask"].append(mask)
            bucket["target"].append(tgt)
            bucket["profile_dist"].append(pdist)
            bucket["seed"].append(seed)
            bucket["style"].append(row.get("style_id", "unknown"))
            bucket["hero"].append(row.get("hero", "unknown"))
            bucket["source"].append(row.get("source", "unknown"))
            total_rows += 1

    train_seeds = sorted(set(splits_raw["train"]["seed"]))
    val_seeds = sorted(set(splits_raw["val"]["seed"]))
    assert set(train_seeds).isdisjoint(set(val_seeds)), "Train/val seed overlap!"

    datasets: dict[str, dict[str, np.ndarray]] = {}
    for split, b in splits_raw.items():
        obs_arr = np.asarray(b["obs"], dtype=np.float32)
        mask_arr = np.asarray(b["mask"], dtype=np.float32)
        tgt_arr = np.asarray(b["target"], dtype=np.int64)
        pdist_arr = np.asarray(b["profile_dist"], dtype=np.float32)
        assert np.all(np.isfinite(obs_arr)), f"Non-finite obs in {split}"
        assert np.all(np.isfinite(mask_arr)), f"Non-finite mask in {split}"
        assert np.all(np.isfinite(pdist_arr)), f"Non-finite profile_dist in {split}"
        assert np.all((obs_arr >= -2.0 - 1e-6) & (obs_arr <= 2.0 + 1e-6)), f"obs out of [-2,2] in {split}"
        assert np.all(mask_arr.sum(axis=1) >= 1.0), f"Empty mask found in {split}"
        datasets[split] = {
            "obs": obs_arr,
            "mask": mask_arr,
            "target": tgt_arr,
            "profile_dist": pdist_arr,
        }

    def count_values(vals: list[str]) -> dict[str, int]:
        out: dict[str, int] = {}
        for v in vals:
            out[v] = out.get(v, 0) + 1
        return dict(sorted(out.items()))

    def count_actions(vals: list[int]) -> dict[str, int]:
        out = {a: 0 for a in ACTIONS}
        for v in vals:
            out[ACTIONS[v]] += 1
        return out

    train_sources = count_values(splits_raw["train"]["source"])
    val_sources = count_values(splits_raw["val"]["source"])
    tr_n = max(1, len(splits_raw["train"]["target"]))
    va_n = max(1, len(splits_raw["val"]["target"]))
    tot_n = max(1, total_rows)
    tr_hc = int(train_sources.get("hero_controller", 0))
    va_hc = int(val_sources.get("hero_controller", 0))
    tr_sy = int(train_sources.get("synthetic_live", 0))
    va_sy = int(val_sources.get("synthetic_live", 0))
    heroes_covered = sorted(set(splits_raw["train"]["hero"]) | set(splits_raw["val"]["hero"]))

    source_counts = {
        "train": {
            "hero_controller": tr_hc,
            "synthetic_live": tr_sy,
            "hero_controller_fraction": float(tr_hc / tr_n),
            "synthetic_live_fraction": float(tr_sy / tr_n),
        },
        "val": {
            "hero_controller": va_hc,
            "synthetic_live": va_sy,
            "hero_controller_fraction": float(va_hc / va_n),
            "synthetic_live_fraction": float(va_sy / va_n),
        },
        "total": {
            "hero_controller": tr_hc + va_hc,
            "synthetic_live": tr_sy + va_sy,
            "hero_controller_fraction": float((tr_hc + va_hc) / tot_n),
            "synthetic_live_fraction": float((tr_sy + va_sy) / tot_n),
        },
    }

    summary = {
        "total_records": total_rows,
        "train_records": len(splits_raw["train"]["target"]),
        "val_records": len(splits_raw["val"]["target"]),
        "train_seeds": train_seeds,
        "val_seeds": val_seeds,
        "test_seeds_excluded": "6200..6215",
        "source_counts": source_counts,
        "hero_coverage_count": len(heroes_covered),
        "heroes_covered": heroes_covered,
        "train_sources": train_sources,
        "val_sources": val_sources,
        "train_heroes": count_values(splits_raw["train"]["hero"]),
        "val_heroes": count_values(splits_raw["val"]["hero"]),
        "train_styles": count_values(splits_raw["train"]["style"]),
        "val_styles": count_values(splits_raw["val"]["style"]),
        "train_actions": count_actions(splits_raw["train"]["target"]),
        "val_actions": count_actions(splits_raw["val"]["target"]),
    }
    return datasets, summary


def _fmt_float(x: float) -> str:
    v = float(x)
    if v == 0.0:
        return "0.0"
    return f"{v:.9g}"


def _format_lua_array_1d(arr: np.ndarray, *, indent: str = "    ", per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    lines = ["{"]
    for start in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[start : start + per_line])
        suffix = "," if start + per_line < len(flat) else ""
        lines.append(f"{indent}{chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _format_lua_meta_value(value: Any, indent_level: int = 1) -> str:
    indent = "    " * indent_level
    inner = "    " * (indent_level + 1)
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        if not math.isfinite(value):
            raise ValueError(f"Non-finite metadata float: {value}")
        return f"{value:.9g}"
    if isinstance(value, str):
        esc = value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        return f'"{esc}"'
    if isinstance(value, dict):
        items = list(value.items())
        if not items:
            return "{}"
        lines = ["{"]
        for i, (k, v) in enumerate(items):
            comma = "," if i < len(items) - 1 else ""
            lines.append(f"{inner}{k} = {_format_lua_meta_value(v, indent_level + 1)}{comma}")
        lines.append(f"{indent}}}")
        return "\n".join(lines)
    if isinstance(value, (list, tuple)):
        return "{ " + ", ".join(_format_lua_meta_value(v, indent_level + 1) for v in value) + " }"
    raise TypeError(f"Unsupported metadata type: {type(value).__name__}")


def export_mirror_policy_lua(model: MirrorBCNet, output_path: Path, metadata: dict[str, Any]) -> Path:
    w1 = model.fc1.weight.detach().cpu().to(torch.float32).numpy()
    b1 = model.fc1.bias.detach().cpu().to(torch.float32).numpy()
    w2 = model.fc2.weight.detach().cpu().to(torch.float32).numpy()
    b2 = model.fc2.bias.detach().cpu().to(torch.float32).numpy()
    w3 = model.fc3.weight.detach().cpu().to(torch.float32).numpy()
    b3 = model.fc3.bias.detach().cpu().to(torch.float32).numpy()

    for name, arr in (("W1", w1), ("B1", b1), ("W2", w2), ("B2", b2), ("W3", w3), ("B3", b3)):
        if not np.all(np.isfinite(arr)):
            raise ValueError(f"Non-finite values in exported tensor {name}")

    zeros_h1 = ", ".join(["0.0"] * model.h1)
    zeros_h2 = ", ".join(["0.0"] * model.h2)
    zeros_out = ", ".join(["0.0"] * model.act_dim)
    actions_lua = ", ".join(f'"{a}"' for a in ACTIONS)

    lua_code = f"""-- Auto-generated by simulation/python/train_mirror_imitation.py
-- Frozen contract: simulation/docs/STAGE6_CONTRACT.md (Track 6A-2)
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero Python, zero I/O, zero GC per call.
-- Note: M.forward(obs) and M.probs(obs, mask) return reused scratch tables; copy if retaining.

local M = {{}}

M.OBS_DIM = {model.obs_dim}
M.ACT_DIM = {model.act_dim}
M.HIDDEN = {{ {model.h1}, {model.h2} }}
M.DEFAULT_TEMP = {DEFAULT_TEMPERATURE}
M.ACTIONS = {{ {actions_lua} }}
M.METADATA = {_format_lua_meta_value(metadata)}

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

local OBS_DIM = {model.obs_dim}
local H1 = {model.h1}
local H2 = {model.h2}
local ACT_DIM = {model.act_dim}

-- Row-major weights: W1[{model.h1} x {model.obs_dim}], W2[{model.h2} x {model.h1}], W3[{model.act_dim} x {model.h2}]
local W1 = {_format_lua_array_1d(w1, per_line=8)}

local B1 = {_format_lua_array_1d(b1, per_line=8)}

local W2 = {_format_lua_array_1d(w2, per_line=8)}

local B2 = {_format_lua_array_1d(b2, per_line=8)}

local W3 = {_format_lua_array_1d(w3, per_line=8)}

local B3 = {_format_lua_array_1d(b3, per_line=8)}

local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}
local _probs = {{ {zeros_out} }}

local function isLegal(mask, i)
    if mask == nil then return true end
    local mv = mask[i]
    if mv == true then return true end
    return type(mv) == "number" and mv > 0.5
end

--- Compute raw logits for a 1-based 32-D observation table.
--- Returns reused _logits[1..8] table.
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

--- Compute masked softmax probabilities in reused _probs[1..8] table.
--- Optional temp defaults to 1.0 (matches PyTorch softmax(masked_logits)).
function M.probs(obs, mask, temp)
    local t = temp
    if type(t) ~= "number" or t ~= t then t = 1.0 end
    if t < 1e-3 then t = 1e-3 end
    local invT = 1.0 / t
    local logits = M.forward(obs)
    local maxVal = -1e30
    for i = 1, ACT_DIM do
        if isLegal(mask, i) then
            local v = logits[i]
            if v > maxVal then maxVal = v end
        end
    end
    local sumExp = 0.0
    for i = 1, ACT_DIM do
        if isLegal(mask, i) then
            local d = (logits[i] - maxVal) * invT
            if d < -60.0 then d = -60.0 end
            local e = exp(d)
            _probs[i] = e
            sumExp = sumExp + e
        else
            _probs[i] = 0.0
        end
    end
    if sumExp > 0.0 then
        for i = 1, ACT_DIM do
            _probs[i] = _probs[i] / sumExp
        end
    end
    return _probs
end

--- Deterministic masked argmax action selection.
--- Returns 0-based action index (0..7) and reused _logits[1..8] table.
function M.act(obs, mask)
    local logits = M.forward(obs)
    local bestIdx = nil
    local bestVal = -1e30
    for i = 1, ACT_DIM do
        if isLegal(mask, i) then
            local v = logits[i]
            if bestIdx == nil or v > bestVal then
                bestVal = v
                bestIdx = i
            end
        end
    end
    if bestIdx == nil then
        bestIdx = 8 -- hold_attack safety fallback
    end
    return bestIdx - 1, logits
end

--- Deterministic temperature-calibrated categorical sampling using caller-provided rng_u in [0, 1).
--- Returns 0-based action index (0..7) and reused _logits[1..8] table.
function M.act_sample(obs, mask, rng_u, temp)
    local t = temp
    if type(t) ~= "number" or t ~= t then t = M.DEFAULT_TEMP end
    local probs = M.probs(obs, mask, t)
    local u = rng_u
    if type(u) ~= "number" or u ~= u then u = 0.5 end
    if u < 0.0 then u = 0.0 end
    if u >= 1.0 then u = 1.0 - 1e-12 end
    local acc = 0.0
    local lastLegal = nil
    for i = 1, ACT_DIM do
        if isLegal(mask, i) then
            local p = probs[i]
            if p > 0.0 then
                lastLegal = i
                acc = acc + p
                if u < acc then
                    return i - 1, _logits
                end
            end
        end
    end
    if lastLegal ~= nil then
        return lastLegal - 1, _logits
    end
    for i = ACT_DIM, 1, -1 do
        if isLegal(mask, i) then return i - 1, _logits end
    end
    return 7, _logits
end

return M
"""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(lua_code, encoding="utf-8")
    return output_path


def verify_lua_export_parity(
    model: MirrorBCNet,
    lua_policy_path: Path,
    luajit_exe: str,
    num_tests: int = 200,
    seed: int = 20261228,
    sample_temp: float = DEFAULT_TEMPERATURE,
) -> dict[str, Any]:
    """Compare PyTorch vs exported pure-Lua module (forward, probs, act, act_sample) + forbidden token scan."""
    code_lines = [
        ln for ln in lua_policy_path.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")
    ]
    code_body = "\n".join(code_lines)
    found_forbidden = [tok for tok in FORBIDDEN_LUA_TOKENS if tok in code_body]
    if found_forbidden:
        raise AssertionError(f"Exported Lua contains forbidden tokens: {found_forbidden}")

    rng = np.random.default_rng(seed)
    obs = rng.uniform(-2.0, 2.0, size=(num_tests, OBS_DIM)).astype(np.float32)
    masks = rng.integers(0, 2, size=(num_tests, ACT_DIM)).astype(np.int32)
    rng_us = rng.uniform(0.0, 1.0, size=(num_tests,)).astype(np.float64)
    # Mirror.scoreActions guarantees engage_melee(0), kite_range(1), hold_attack(7) always legal
    masks[:, 0] = 1
    masks[:, 1] = 1
    masks[:, 7] = 1

    model.eval()
    inv_t = 1.0 / max(1e-3, float(sample_temp))
    with torch.no_grad():
        obs_t = torch.from_numpy(obs)
        mask_t = torch.from_numpy(masks.astype(np.float32))
        raw_logits = model(obs_t)
        pt_logits = raw_logits.cpu().numpy()
        masked_t = raw_logits.masked_fill(mask_t <= 0.5, NEG_INF)
        pt_actions = masked_t.argmax(dim=-1).cpu().numpy()
        pt_probs = F.softmax(masked_t, dim=-1).cpu().numpy()

        masked_t_f64 = raw_logits.to(torch.float64).masked_fill(mask_t <= 0.5, -1e18)
        pt_probs_temp_t = F.softmax(masked_t_f64 * inv_t, dim=-1)
        pt_probs_temp = pt_probs_temp_t.cpu().numpy()
        pt_sampled = []
        for k in range(num_tests):
            u = float(min(max(rng_us[k], 0.0), 1.0 - 1e-12))
            acc = 0.0
            chosen = 7
            last_legal = None
            for i in range(ACT_DIM):
                if masks[k, i] > 0:
                    p = float(pt_probs_temp[k, i])
                    if p > 0.0:
                        last_legal = i
                        acc += p
                        if u < acc:
                            chosen = i
                            break
            else:
                chosen = last_legal if last_legal is not None else 7
            pt_sampled.append(chosen)
        pt_sampled_arr = np.asarray(pt_sampled, dtype=np.int64)

    with tempfile.TemporaryDirectory(prefix="wc_mirror_parity_") as tmpdir:
        tmp = Path(tmpdir)
        in_path = tmp / "inputs.txt"
        out_path = tmp / "outputs.txt"
        driver_path = tmp / "driver.lua"

        with in_path.open("w", encoding="utf-8") as fh:
            for k in range(num_tests):
                obs_str = " ".join(f"{float(v):.9g}" for v in obs[k])
                mask_str = " ".join(str(int(m)) for m in masks[k])
                fh.write(f"{obs_str} | {mask_str} | {rng_us[k]:.12g}\n")

        lua_norm = str(lua_policy_path.resolve()).replace("\\", "/")
        in_norm = str(in_path.resolve()).replace("\\", "/")
        out_norm = str(out_path.resolve()).replace("\\", "/")
        driver_code = f"""
local pol = dofile("{lua_norm}")
local fin = assert(io.open("{in_norm}", "r"))
local fout = assert(io.open("{out_norm}", "w"))
local temp = {float(sample_temp):.9g}
for line in fin:lines() do
    local obsPart, maskPart, uPart = line:match("^(.-)%s*|%s*(.-)%s*|%s*(.-)$")
    local obs, mask = {{}}, {{}}
    for tok in obsPart:gmatch("%S+") do obs[#obs + 1] = tonumber(tok) end
    for tok in maskPart:gmatch("%S+") do mask[#mask + 1] = tonumber(tok) end
    local rngU = tonumber(uPart)
    local act, logits = pol.act(obs, mask)
    local parts = {{ tostring(act), "0" }}
    for i = 1, 8 do parts[#parts + 1] = string.format("%.9g", logits[i]) end
    local probs = pol.probs(obs, mask)
    for i = 1, 8 do parts[#parts + 1] = string.format("%.9g", probs[i]) end
    local sAct = pol.act_sample(obs, mask, rngU, temp)
    parts[2] = tostring(sAct)
    local sProbs = pol.probs(obs, mask, temp)
    for i = 1, 8 do parts[#parts + 1] = string.format("%.9g", sProbs[i]) end
    fout:write(table.concat(parts, " "), "\\n")
end
fin:close()
fout:close()
"""
        driver_path.write_text(driver_code, encoding="utf-8")
        proc = subprocess.run(
            [luajit_exe, str(driver_path)],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            encoding="utf-8",
            check=False,
        )
        if proc.returncode != 0:
            raise RuntimeError(
                f"Parity LuaJIT run failed (exit={proc.returncode}):\n"
                f"STDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
            )

        lua_actions = []
        lua_sampled = []
        lua_logits = []
        lua_probs = []
        lua_probs_temp = []
        for line in out_path.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            vals = line.strip().split()
            assert len(vals) == 2 + 8 + 8 + 8, f"Unexpected parity output width: {len(vals)}"
            lua_actions.append(int(vals[0]))
            lua_sampled.append(int(vals[1]))
            lua_logits.append([float(v) for v in vals[2:10]])
            lua_probs.append([float(v) for v in vals[10:18]])
            lua_probs_temp.append([float(v) for v in vals[18:26]])

    lua_actions_arr = np.asarray(lua_actions, dtype=np.int64)
    lua_sampled_arr = np.asarray(lua_sampled, dtype=np.int64)
    lua_logits_arr = np.asarray(lua_logits, dtype=np.float32)
    lua_probs_arr = np.asarray(lua_probs, dtype=np.float32)
    lua_probs_temp_arr = np.asarray(lua_probs_temp, dtype=np.float64)

    assert lua_logits_arr.shape == pt_logits.shape
    max_abs_diff = float(np.max(np.abs(lua_logits_arr - pt_logits)))
    probs_max_abs_diff = float(np.max(np.abs(lua_probs_arr - pt_probs)))
    sampled_probs_max_abs_diff = float(np.max(np.abs(lua_probs_temp_arr - pt_probs_temp)))
    argmax_matches = int(np.sum(lua_actions_arr == pt_actions))
    sampled_matches = int(np.sum(lua_sampled_arr == pt_sampled_arr))
    passed = bool(
        max_abs_diff < 1e-5
        and probs_max_abs_diff < 1e-5
        and sampled_probs_max_abs_diff < 1e-5
        and argmax_matches == num_tests
        and sampled_matches == num_tests
        and len(found_forbidden) == 0
    )

    result = {
        "num_tests": int(num_tests),
        "max_abs_diff": max_abs_diff,
        "probs_max_abs_diff": probs_max_abs_diff,
        "argmax_matches": argmax_matches,
        "argmax_match_rate": float(argmax_matches / num_tests),
        "sampled_temp": float(sample_temp),
        "sampled_probs_max_abs_diff": sampled_probs_max_abs_diff,
        "sampled_action_matches": sampled_matches,
        "sampled_action_match_rate": float(sampled_matches / num_tests),
        "forbidden_tokens_found": len(found_forbidden),
        "tolerance": 1e-5,
        "passed": passed,
    }
    if not passed:
        raise AssertionError(f"Lua export parity FAILED: {json.dumps(result)}")
    return result


def assert_all_finite(obj: Any, path: str = "root") -> None:
    if isinstance(obj, bool) or obj is None or isinstance(obj, str) or isinstance(obj, int):
        return
    if isinstance(obj, float):
        if not math.isfinite(obj):
            raise ValueError(f"Non-finite float at {path}: {obj}")
        return
    if isinstance(obj, dict):
        for k, v in obj.items():
            assert_all_finite(v, f"{path}.{k}")
        return
    if isinstance(obj, (list, tuple)):
        for i, v in enumerate(obj):
            assert_all_finite(v, f"{path}[{i}]")
        return


def train_model(
    datasets: dict[str, dict[str, np.ndarray]],
    epochs: int,
    batch_size: int,
    lr: float,
    kl_weight: float,
    seed: int,
    class_weight_min: float = CLASS_WEIGHT_MIN,
    class_weight_max: float = CLASS_WEIGHT_MAX,
) -> tuple[MirrorBCNet, list[dict[str, float]], dict[str, Any], dict[str, float]]:
    set_seed(seed)
    device = torch.device("cpu")
    model = MirrorBCNet().to(device)
    optimizer = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=max(1, epochs))

    cw_tensor, cw_dict = compute_class_weights(
        datasets["train"]["target"],
        num_classes=ACT_DIM,
        w_min=class_weight_min,
        w_max=class_weight_max,
    )
    cw_tensor = cw_tensor.to(device)
    print(f"[6A-2] Inverse-sqrt class weights [{class_weight_min}, {class_weight_max}]: {json.dumps(cw_dict)}", flush=True)

    tr_obs = torch.from_numpy(datasets["train"]["obs"]).to(device)
    tr_mask = torch.from_numpy(datasets["train"]["mask"]).to(device)
    tr_tgt = torch.from_numpy(datasets["train"]["target"]).to(device)
    tr_pdist = torch.from_numpy(datasets["train"]["profile_dist"]).to(device)

    va_obs = torch.from_numpy(datasets["val"]["obs"]).to(device)
    va_mask = torch.from_numpy(datasets["val"]["mask"]).to(device)
    va_tgt = torch.from_numpy(datasets["val"]["target"]).to(device)
    va_pdist = torch.from_numpy(datasets["val"]["profile_dist"]).to(device)

    n_train = tr_obs.shape[0]
    history: list[dict[str, float]] = []
    best_val_loss = float("inf")
    best_epoch = 0
    best_state: dict[str, torch.Tensor] | None = None
    best_val_metrics: dict[str, float] = {}

    for epoch in range(1, epochs + 1):
        model.train()
        perm = torch.randperm(n_train, device=device)
        tr_loss_sum = 0.0
        tr_ce_sum = 0.0
        tr_ce_uw_sum = 0.0
        tr_kl_sum = 0.0
        tr_acc_sum = 0.0
        tr_tvd_sum = 0.0
        seen = 0

        for start in range(0, n_train, batch_size):
            idx = perm[start : start + batch_size]
            bs = int(idx.shape[0])
            optimizer.zero_grad()
            logits = model(tr_obs[idx])
            loss, m = compute_losses_and_metrics(
                logits, tr_mask[idx], tr_tgt[idx], tr_pdist[idx],
                kl_weight=kl_weight, class_weights=cw_tensor,
            )
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), max_norm=2.0)
            optimizer.step()

            tr_loss_sum += m["loss"] * bs
            tr_ce_sum += m["ce"] * bs
            tr_ce_uw_sum += m["ce_unweighted"] * bs
            tr_kl_sum += m["kl"] * bs
            tr_acc_sum += m["acc"] * bs
            tr_tvd_sum += m["tvd"] * bs
            seen += bs

        scheduler.step()

        model.eval()
        with torch.no_grad():
            va_logits = model(va_obs)
            _, vm = compute_losses_and_metrics(
                va_logits, va_mask, va_tgt, va_pdist,
                kl_weight=kl_weight, class_weights=cw_tensor,
            )

        rec = {
            "epoch": epoch,
            "lr": float(optimizer.param_groups[0]["lr"]),
            "train_loss": tr_loss_sum / max(1, seen),
            "train_ce": tr_ce_sum / max(1, seen),
            "train_ce_unweighted": tr_ce_uw_sum / max(1, seen),
            "train_kl": tr_kl_sum / max(1, seen),
            "train_acc": tr_acc_sum / max(1, seen),
            "train_tvd": tr_tvd_sum / max(1, seen),
            "val_loss": vm["loss"],
            "val_ce": vm["ce"],
            "val_ce_unweighted": vm["ce_unweighted"],
            "val_kl": vm["kl"],
            "val_acc": vm["acc"],
            "val_tvd": vm["tvd"],
        }
        history.append(rec)

        if vm["loss"] < best_val_loss:
            best_val_loss = vm["loss"]
            best_epoch = epoch
            best_val_metrics = dict(rec)
            best_state = {k: v.detach().cpu().clone() for k, v in model.state_dict().items()}

        if epoch == 1 or epoch % 5 == 0 or epoch == epochs:
            print(
                f"[6A-2] ep={epoch:02d}/{epochs} "
                f"tr(loss={rec['train_loss']:.4f} ce={rec['train_ce']:.4f} ce_uw={rec['train_ce_unweighted']:.4f} "
                f"kl={rec['train_kl']:.4f} acc={rec['train_acc']:.3f} tvd={rec['train_tvd']:.3f}) "
                f"va(loss={rec['val_loss']:.4f} ce={rec['val_ce']:.4f} ce_uw={rec['val_ce_unweighted']:.4f} "
                f"kl={rec['val_kl']:.4f} acc={rec['val_acc']:.3f} tvd={rec['val_tvd']:.3f})",
                flush=True,
            )

    assert best_state is not None
    model.load_state_dict(best_state)
    best_info = {
        "best_epoch": best_epoch,
        "best_val_loss": best_val_loss,
        "best_metrics": best_val_metrics,
    }
    return model, history, best_info, cw_dict


def main() -> int:
    parser = argparse.ArgumentParser(description="Train MirrorCopies style-conditioned BC+KL policy (Track 6A-2).")
    parser.add_argument("--epochs", type=int, default=45)
    parser.add_argument("--batch-size", type=int, default=128)
    parser.add_argument("--lr", type=float, default=2e-3)
    parser.add_argument("--kl-weight", type=float, default=KL_WEIGHT)
    parser.add_argument("--class-weight-min", type=float, default=CLASS_WEIGHT_MIN)
    parser.add_argument("--class-weight-max", type=float, default=CLASS_WEIGHT_MAX)
    parser.add_argument("--temperature", type=float, default=DEFAULT_TEMPERATURE)
    parser.add_argument("--min-real-frac", type=float, default=MIN_REAL_FRACTION)
    parser.add_argument("--seed", type=int, default=602)
    parser.add_argument("--skip-collect", action="store_true")
    parser.add_argument("--skip-eval", action="store_true")
    parser.add_argument("--demos-path", type=str, default=None)
    parser.add_argument("--checkpoint-path", type=str, default=None)
    parser.add_argument("--lua-out", type=str, default=None)
    parser.add_argument("--report-out", type=str, default=None)
    parser.add_argument("--eval-seed-start", type=int, default=6200)
    parser.add_argument("--eval-seed-end", type=int, default=6215)
    parser.add_argument("--collect-duration", type=float, default=22.0)
    parser.add_argument("--synth-duration", type=float, default=18.0)
    parser.add_argument("--synth-record-gap", type=float, default=0.35)
    parser.add_argument("--eval-duration", type=float, default=25.0)
    args = parser.parse_args()

    repo_root = detect_repo_root()
    sim_dir = repo_root / "simulation"
    collector_lua = sim_dir / "lua" / "mirror_demo_collector.lua"
    demos_path = Path(args.demos_path) if args.demos_path else (sim_dir / "runs" / "mirror_demos.jsonl")
    ckpt_path = Path(args.checkpoint_path) if args.checkpoint_path else (sim_dir / "artifacts" / "mirror_policy_checkpoint.pt")
    lua_out = Path(args.lua_out) if args.lua_out else (sim_dir / "lua" / "exported_mirror_policy.lua")
    report_out = Path(args.report_out) if args.report_out else (sim_dir / "artifacts" / "mirror_imitation_report.json")
    luajit_exe = discover_luajit_exe()

    collect_summary: dict[str, Any] = {}
    if not args.skip_collect:
        demos_path.parent.mkdir(parents=True, exist_ok=True)
        collect_summary = run_subprocess_json(
            [
                luajit_exe,
                str(collector_lua),
                "--collect",
                "--out",
                str(demos_path),
                "--duration",
                str(args.collect_duration),
                "--synth-duration",
                str(args.synth_duration),
                "--synth-record-gap",
                str(args.synth_record_gap),
            ],
            cwd=repo_root,
            label="mirror_demo_collector --collect",
        )
        assert collect_summary.get("runtime_errors", 1) == 0, f"Collector errors: {collect_summary}"

    assert demos_path.is_file(), f"Demo dataset not found: {demos_path}"
    datasets, dataset_summary = load_dataset(demos_path)
    sc = dataset_summary["source_counts"]
    print(
        f"[6A-2] Loaded dataset: total={dataset_summary['total_records']} "
        f"train={dataset_summary['train_records']} (real={sc['train']['hero_controller_fraction']:.1%}) "
        f"val={dataset_summary['val_records']} (real={sc['val']['hero_controller_fraction']:.1%}) "
        f"heroes={dataset_summary['hero_coverage_count']}/18",
        flush=True,
    )
    assert sc["train"]["hero_controller_fraction"] >= args.min_real_frac, (
        f"Train real hero_controller fraction too low: {sc['train']}"
    )
    assert sc["val"]["hero_controller_fraction"] >= args.min_real_frac, (
        f"Val real hero_controller fraction too low: {sc['val']}"
    )
    if not args.skip_collect:
        assert dataset_summary["hero_coverage_count"] == 18, (
            f"Expected 18/18 hero coverage, got {dataset_summary['hero_coverage_count']}: "
            f"{dataset_summary['heroes_covered']}"
        )

    model, history, best_info, class_weights_dict = train_model(
        datasets=datasets,
        epochs=args.epochs,
        batch_size=args.batch_size,
        lr=args.lr,
        kl_weight=args.kl_weight,
        seed=args.seed,
        class_weight_min=args.class_weight_min,
        class_weight_max=args.class_weight_max,
    )

    ckpt_path.parent.mkdir(parents=True, exist_ok=True)
    export_meta = {
        "algorithm": "MirrorBCNet_WeightedMaskedCE_KL",
        "obs_dim": OBS_DIM,
        "act_dim": ACT_DIM,
        "hidden": [64, 64],
        "kl_weight": float(args.kl_weight),
        "class_weight_min": float(args.class_weight_min),
        "class_weight_max": float(args.class_weight_max),
        "default_temperature": float(args.temperature),
        "epochs": int(args.epochs),
        "best_epoch": int(best_info["best_epoch"]),
        "best_val_loss": float(best_info["best_val_loss"]),
        "best_val_acc": float(best_info["best_metrics"]["val_acc"]),
        "best_val_tvd": float(best_info["best_metrics"]["val_tvd"]),
        "seed": int(args.seed),
        "train_records": int(dataset_summary["train_records"]),
        "val_records": int(dataset_summary["val_records"]),
        "hero_coverage_count": int(dataset_summary["hero_coverage_count"]),
        "train_real_fraction": float(sc["train"]["hero_controller_fraction"]),
    }
    torch.save(
        {
            "state_dict": model.state_dict(),
            "metadata": export_meta,
            "class_weights": class_weights_dict,
            "best_info": best_info,
            "history": history,
        },
        str(ckpt_path),
    )

    export_mirror_policy_lua(model, lua_out, export_meta)
    parity = verify_lua_export_parity(
        model, lua_out, luajit_exe, num_tests=200, sample_temp=args.temperature
    )
    print(
        f"[6A-2] Export parity PASSED: max_abs_diff={parity['max_abs_diff']:.3e}, "
        f"probs_diff={parity['probs_max_abs_diff']:.3e}, "
        f"s_probs_diff={parity['sampled_probs_max_abs_diff']:.3e}, "
        f"argmax={parity['argmax_matches']}/{parity['num_tests']}, "
        f"sample@T={args.temperature}={parity['sampled_action_matches']}/{parity['num_tests']}, "
        f"forbidden={parity['forbidden_tokens_found']}",
        flush=True,
    )

    eval_summary: dict[str, Any] = {}
    if not args.skip_eval:
        eval_summary = run_subprocess_json(
            [
                luajit_exe,
                str(collector_lua),
                "--eval",
                "--mode",
                "both",
                "--policy",
                str(lua_out),
                "--temperature",
                str(args.temperature),
                "--seed-start",
                str(args.eval_seed_start),
                "--seed-end",
                str(args.eval_seed_end),
                "--duration",
                str(args.eval_duration),
            ],
            cwd=repo_root,
            label=f"mirror_demo_collector --eval (unseen {args.eval_seed_start}..{args.eval_seed_end})",
        )
        assert eval_summary.get("runtime_errors", 1) == 0, f"Eval errors: {eval_summary}"

    report = {
        "track": "6A-2-v2",
        "system": "MirrorCopies_Style_Conditioned_Imitation_18Hero_RealDominant",
        "architecture": "32 -> 64 (tanh) -> 64 (tanh) -> 8",
        "loss_formula": f"inverse_sqrt_weighted_masked_CE[{args.class_weight_min},{args.class_weight_max}] + {args.kl_weight} * KL(p_profile || p_policy)",
        "source_counts": sc,
        "hero_coverage_count": int(dataset_summary["hero_coverage_count"]),
        "heroes_covered": dataset_summary["heroes_covered"],
        "artifacts": {
            "demos_jsonl": str(demos_path.relative_to(repo_root)).replace("\\", "/") if demos_path.is_relative_to(repo_root) else str(demos_path),
            "checkpoint_pt": str(ckpt_path.relative_to(repo_root)).replace("\\", "/") if ckpt_path.is_relative_to(repo_root) else str(ckpt_path),
            "exported_lua": str(lua_out.relative_to(repo_root)).replace("\\", "/") if lua_out.is_relative_to(repo_root) else str(lua_out),
            "report_json": str(report_out.relative_to(repo_root)).replace("\\", "/") if report_out.is_relative_to(repo_root) else str(report_out),
        },
        "training_config": {
            "seed": args.seed,
            "epochs": args.epochs,
            "batch_size": args.batch_size,
            "lr": args.lr,
            "kl_weight": args.kl_weight,
            "class_weight_mode": "inverse_sqrt_clamped",
            "class_weight_clamp": [float(args.class_weight_min), float(args.class_weight_max)],
            "class_weights": class_weights_dict,
            "sampling_mode": "sample",
            "sampling_temperature": float(args.temperature),
            "optimizer": "AdamW(weight_decay=1e-4) + CosineAnnealingLR",
        },
        "collect_summary": collect_summary,
        "dataset_summary": dataset_summary,
        "best_validation": best_info,
        "epoch_history": history,
        "export_parity": parity,
        "unseen_evaluation": eval_summary,
        "runtime_errors": int(collect_summary.get("runtime_errors", 0)) + int(eval_summary.get("runtime_errors", 0)),
    }

    assert_all_finite(report)
    report_out.parent.mkdir(parents=True, exist_ok=True)
    report_out.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"[6A-2] Report written to {report_out}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
