"""PyTorch CTDE MAPPO trainer for Winter Coop GreevilAI Evacuation Pack Coordination (Track 6A-3).

Trains a decentralized shared actor ``GreevilActor(22 -> 48 -> 48 -> 5, Tanh)`` paired
with a training-only centralized critic ``CentralGreevilCritic([22 || 8] -> 48 -> 48 -> 1, Tanh)``
across parallel LuaJIT evacuation workers (``simulation/lua/greevil_rl_worker.lua``).

Observation (22-D): STAGE6_CONTRACT.md 20-D base + C2 symmetry breaking
(``obs[21]=unit_parity`` in {-1, +1}, ``obs[22]=unit_slot_norm`` in [-1, +1]).

Implements Track 6A-3 from ``simulation/docs/STAGE6_CONTRACT.md``:
  - Train seeds: 100..2999
  - Validation seeds: 6300..6303
  - Strictly disjoint unseen test seeds: 6400..6415
  - Pure Lua 5.1 / LuaJIT export (zero FFI/I/O/GC) with numerical parity check
    (max_abs_diff < 1e-5, 200/200 argmax match).
  - Evaluates baseline, trained_greevil_lua_live (live_decide, zero fallbacks),
    trained_greevil_lua_step_sync, and trained_greevil_py (step_sync vs py parity).
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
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
    from .luajit_bridge import ParallelLuaJITPool, discover_luajit_exe
except ImportError:
    from luajit_bridge import ParallelLuaJITPool, discover_luajit_exe

OBS_DIM = 22
GLOBAL_DIM = 8
ACT_DIM = 5
HIDDEN = (48, 48)

ACTION_NAMES: tuple[str, ...] = (
    "PURSUE_NEAREST",
    "INTERCEPT_SAFE_ROOM",
    "FLANK_LEFT",
    "FLANK_RIGHT",
    "HARASS_RESCUER",
)

TRAIN_SEED_MIN = 100
TRAIN_SEED_MAX = 2999
VAL_SEEDS: tuple[int, ...] = tuple(range(6300, 6304))
TEST_SEEDS: tuple[int, ...] = tuple(range(6400, 6416))

DEFAULT_REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_WORKER_SCRIPT = DEFAULT_REPO_ROOT / "simulation" / "lua" / "greevil_rl_worker.lua"
DEFAULT_EXPORT_LUA = DEFAULT_REPO_ROOT / "simulation" / "lua" / "exported_greevil_policy.lua"
DEFAULT_ARTIFACTS_DIR = DEFAULT_REPO_ROOT / "simulation" / "artifacts"
DEFAULT_CHECKPOINT = DEFAULT_ARTIFACTS_DIR / "greevil_policy_checkpoint.pt"
DEFAULT_METRICS_JSON = DEFAULT_ARTIFACTS_DIR / "greevil_training_metrics.json"

SCALAR_METRIC_KEYS: tuple[str, ...] = (
    "latches_per_ep",
    "rescues",
    "old_year_deliveries",
    "heroes_delivered_unique",
    "avg_escape_delay_s",
    "intercept_alignment",
    "pack_angular_spread",
    "angular_crowding",
    "r_latch_success",
    "r_intercept_cutoff",
    "r_pack_spread",
    "r_rescuer_disrupt",
    "mean_step_reward",
    "duration_s",
    "invariant_violations",
    "unassigned_fallbacks",
    "runtime_errors",
)


def _seed_everything(seed: int) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)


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


class GreevilActor(nn.Module):
    """Decentralized shared actor: ``22 -> 48 [Tanh] -> 48 [Tanh] -> 5``."""

    def __init__(
        self,
        obs_dim: int = OBS_DIM,
        act_dim: int = ACT_DIM,
        hidden: tuple[int, int] = HIDDEN,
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
        *,
        deterministic: bool = False,
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor, torch.Tensor]:
        logits = self.forward(obs)
        if not torch.all(torch.isfinite(logits)):
            raise RuntimeError("GreevilActor produced non-finite logits.")
        dist = Categorical(logits=logits)
        if action is None:
            action = torch.argmax(logits, dim=-1) if deterministic else dist.sample()
        return action, dist.log_prob(action), dist.entropy(), logits


class CentralGreevilCritic(nn.Module):
    """Training-only CTDE centralized critic: ``[local (22) || global (8)] -> 48 -> 48 -> 1``."""

    def __init__(
        self,
        local_dim: int = OBS_DIM,
        global_dim: int = GLOBAL_DIM,
        hidden: tuple[int, int] = HIDDEN,
    ) -> None:
        super().__init__()
        h1, h2 = int(hidden[0]), int(hidden[1])
        self.net = nn.Sequential(
            nn.Linear(int(local_dim) + int(global_dim), h1),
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
            raise RuntimeError("CentralGreevilCritic produced non-finite values.")
        return val


@dataclass
class PendingDecision:
    obs: np.ndarray
    global_obs: np.ndarray
    action: int
    log_prob: float
    value: float


@dataclass
class StepRecord:
    obs: np.ndarray
    global_obs: np.ndarray
    action: int
    log_prob: float
    reward: float
    value: float


def _validate_vec(raw: Any, dim: int, label: str, low: float = -2.0, high: float = 2.0) -> np.ndarray:
    arr = np.asarray(raw, dtype=np.float32)
    if arr.shape != (dim,):
        raise ValueError(f"{label}: expected shape ({dim},), got {arr.shape}")
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"{label}: non-finite values detected: {arr}")
    if np.any(arr < low - 1e-4) or np.any(arr > high + 1e-4):
        raise ValueError(
            f"{label}: out of bounds [{low}, {high}]: min={float(arr.min()):.4f}, max={float(arr.max()):.4f}"
        )
    return np.clip(arr, low, high)


def _mean_se(values: Sequence[float]) -> dict[str, float]:
    arr = np.asarray(values, dtype=np.float64)
    if arr.size == 0:
        return {"mean": 0.0, "se": 0.0, "std": 0.0, "min": 0.0, "max": 0.0}
    mean = float(np.mean(arr))
    std = float(np.std(arr, ddof=1)) if arr.size > 1 else 0.0
    se = float(std / math.sqrt(arr.size)) if arr.size > 1 else 0.0
    return {
        "mean": mean,
        "se": se,
        "std": std,
        "min": float(np.min(arr)),
        "max": float(np.max(arr)),
    }


def _fmt_float(x: float) -> str:
    val = float(x)
    if val == 0.0:
        return "0.0"
    return f"{val:.9g}"


def _format_lua_array_1d(arr: np.ndarray, *, indent: str = "    ", per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    lines: list[str] = ["{"]
    for start in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[start : start + per_line])
        suffix = "," if start + per_line < len(flat) else ""
        lines.append(f"{indent}{chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _format_lua_value(value: Any, *, indent_level: int = 1) -> str:
    indent = "    " * indent_level
    inner_indent = "    " * (indent_level + 1)
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, np.integer)):
        return str(int(value))
    if isinstance(value, (float, np.floating)):
        fv = float(value)
        if not math.isfinite(fv):
            raise ValueError(f"Non-finite metadata float: {fv}")
        return f"{fv:.9g}"
    if isinstance(value, str):
        escaped = (
            value.replace("\\", "\\\\")
            .replace('"', '\\"')
            .replace("\r", "\\r")
            .replace("\n", "\\n")
            .replace("\t", "\\t")
        )
        return f'"{escaped}"'
    if value is None:
        return "nil"
    if isinstance(value, Mapping):
        if not value:
            return "{}"
        lines = ["{"]
        items = list(value.items())
        for idx, (k, v) in enumerate(items):
            key_str = str(k)
            if key_str.isidentifier():
                lua_key = key_str
            else:
                lua_key = f"[{_format_lua_value(key_str)}]"
            comma = "," if idx < len(items) - 1 else ""
            lines.append(
                f"{inner_indent}{lua_key} = {_format_lua_value(v, indent_level=indent_level + 1)}{comma}"
            )
        lines.append(f"{indent}}}")
        return "\n".join(lines)
    if isinstance(value, (list, tuple)):
        if not value:
            return "{}"
        return "{ " + ", ".join(_format_lua_value(v, indent_level=indent_level + 1) for v in value) + " }"
    raise TypeError(f"Unsupported metadata type for Lua export: {type(value).__name__}")


def export_greevil_actor_to_lua(
    actor: GreevilActor,
    output_lua_path: Path,
    metadata: Mapping[str, Any],
) -> Path:
    """Export GreevilActor (22 -> 48 [tanh] -> 48 [tanh] -> 5) to zero-dependency pure Lua 5.1/LuaJIT."""
    sd = actor.state_dict()
    w1 = sd["net.0.weight"].detach().cpu().to(torch.float32).numpy()
    b1 = sd["net.0.bias"].detach().cpu().to(torch.float32).numpy()
    w2 = sd["net.2.weight"].detach().cpu().to(torch.float32).numpy()
    b2 = sd["net.2.bias"].detach().cpu().to(torch.float32).numpy()
    w3 = sd["net.4.weight"].detach().cpu().to(torch.float32).numpy()
    b3 = sd["net.4.bias"].detach().cpu().to(torch.float32).numpy()

    h1 = int(w1.shape[0])
    h2 = int(w2.shape[0])
    assert w1.shape == (h1, OBS_DIM)
    assert w2.shape == (h2, h1)
    assert w3.shape == (ACT_DIM, h2)

    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_out = ", ".join(["0.0"] * ACT_DIM)

    lua_source = f"""-- Auto-generated by simulation/python/train_greevil_mappo.py
-- Track 6A-3: GreevilAI Evacuation Pack Coordination Policy (STAGE6_CONTRACT.md)
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero Python, zero I/O, zero GC allocation per call.
-- Note: M.forward(obs) returns reused scratch buffer (_logits[1..5]); copy values if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
M.ACT_DIM = {ACT_DIM}
M.HIDDEN = {{ {h1}, {h2} }}
M.USE_NORM = false
M.ACTION_NAMES = {{
    [0] = "PURSUE_NEAREST",
    [1] = "INTERCEPT_SAFE_ROOM",
    [2] = "FLANK_LEFT",
    [3] = "FLANK_RIGHT",
    [4] = "HARASS_RESCUER",
}}
M.METADATA = {_format_lua_value(dict(metadata), indent_level=0)}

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

-- Row-major weights: W1[H1 x OBS_DIM], W2[H2 x H1], W3[ACT_DIM x H2]
local W1 = {_format_lua_array_1d(w1, per_line=8)}

local B1 = {_format_lua_array_1d(b1, per_line=8)}

local W2 = {_format_lua_array_1d(w2, per_line=8)}

local B2 = {_format_lua_array_1d(b2, per_line=8)}

local W3 = {_format_lua_array_1d(w3, per_line=8)}

local B3 = {_format_lua_array_1d(b3, per_line=8)}

-- Preallocated scratch buffers (zero GC allocation per inference call)
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}

--- Compute action logits[1..5] from 1-based observation table obs[1..{OBS_DIM}].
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
--- Returns 0-based action_id (0..4) and reused logits[1..5] table.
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
    out_path = output_lua_path.expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(lua_source, encoding="utf-8", newline="\n")
    return out_path


def verify_python_lua_parity_greevil(
    actor: GreevilActor,
    lua_path: Path,
    *,
    num_samples: int = 200,
    seed: int = 24680,
    atol: float = 1e-5,
) -> dict[str, Any]:
    """Verify exact numerical parity between PyTorch GreevilActor and exported LuaJIT module."""
    exe = discover_luajit_exe()
    rng = np.random.default_rng(seed)
    obs = np.empty((num_samples, OBS_DIM), dtype=np.float32)
    half = num_samples // 2
    obs[:half] = rng.uniform(-1.5, 1.5, size=(half, OBS_DIM)).astype(np.float32)
    obs[half:] = np.clip(rng.normal(0.0, 0.85, size=(num_samples - half, OBS_DIM)), -2.0, 2.0).astype(
        np.float32
    )
    obs[0].fill(0.0)
    obs[1].fill(1.0)
    obs[2].fill(-1.0)

    was_training = actor.training
    actor.eval()
    try:
        with torch.no_grad():
            py_logits = actor(torch.from_numpy(obs)).detach().cpu().numpy()
    finally:
        if was_training:
            actor.train()

    lua_path_escaped = str(lua_path.resolve()).replace("\\", "\\\\").replace('"', '\\"')
    harness_code = f"""
local policy = dofile("{lua_path_escaped}")
assert(policy.OBS_DIM == {OBS_DIM}, "OBS_DIM mismatch")
assert(policy.ACT_DIM == {ACT_DIM}, "ACT_DIM mismatch")
for line in io.stdin:lines() do
    local obs = {{}}
    local idx = 0
    for tok in string.gmatch(line, "%S+") do
        idx = idx + 1
        obs[idx] = tonumber(tok)
    end
    assert(idx == {OBS_DIM}, "expected {OBS_DIM} floats, got " .. tostring(idx))
    local act, logits = policy.act(obs)
    local out = {{ tostring(act) }}
    for j = 1, {ACT_DIM} do
        out[j + 1] = string.format("%.17g", logits[j])
    end
    io.write(table.concat(out, " "), "\\n")
end
io.flush()
"""
    stdin_payload = "\n".join(" ".join(f"{float(v):.9g}" for v in row) for row in obs) + "\n"
    with tempfile.TemporaryDirectory(prefix="wc_greevil_parity_") as tmp_dir:
        harness = Path(tmp_dir) / "verify.lua"
        harness.write_text(harness_code, encoding="utf-8", newline="\n")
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
        proc = subprocess.run([exe, str(harness)], **popen_kwargs)
        if proc.returncode != 0:
            raise RuntimeError(f"LuaJIT parity check failed (rc={proc.returncode}): {proc.stderr}")

    out_lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    if len(out_lines) != num_samples:
        raise RuntimeError(f"Expected {num_samples} lines from LuaJIT, got {len(out_lines)}")

    lua_acts = np.empty((num_samples,), dtype=np.int64)
    lua_logits = np.empty((num_samples, ACT_DIM), dtype=np.float64)
    for i, line in enumerate(out_lines):
        parts = line.split()
        lua_acts[i] = int(parts[0])
        lua_logits[i] = [float(x) for x in parts[1:]]

    diffs = np.abs(py_logits.astype(np.float64) - lua_logits)
    max_abs_diff = float(np.max(diffs))
    mean_abs_diff = float(np.mean(diffs))
    py_acts = np.argmax(py_logits, axis=1)
    matches = int(np.sum(py_acts == lua_acts))
    report = {
        "num_samples": int(num_samples),
        "seed": int(seed),
        "atol": float(atol),
        "max_abs_diff": max_abs_diff,
        "mean_abs_diff": mean_abs_diff,
        "argmax_matches": matches,
        "argmax_agreement": float(matches) / float(num_samples),
        "passed": bool(max_abs_diff < atol and matches == num_samples),
    }
    if not report["passed"]:
        raise AssertionError(
            f"Export parity FAILED: max_abs_diff={max_abs_diff:.3e} (atol={atol}), "
            f"matches={matches}/{num_samples}"
        )
    return report


def _compute_gae(
    seg: Sequence[StepRecord],
    last_value: float,
    gamma: float,
    gae_lambda: float,
) -> tuple[list[float], list[float]]:
    n = len(seg)
    advs = [0.0] * n
    rets = [0.0] * n
    gae = 0.0
    next_val = float(last_value)
    for t in range(n - 1, -1, -1):
        delta = float(seg[t].reward) + gamma * next_val - float(seg[t].value)
        gae = delta + gamma * gae_lambda * gae
        advs[t] = gae
        rets[t] = gae + float(seg[t].value)
        next_val = float(seg[t].value)
    return advs, rets


def _select_actions_batch(
    actor: GreevilActor,
    critic: CentralGreevilCritic,
    responses: Sequence[Mapping[str, Any]],
    *,
    deterministic: bool = False,
) -> tuple[list[dict[str, int]], list[dict[str, PendingDecision]]]:
    entries: list[tuple[int, str, np.ndarray, np.ndarray]] = []
    for wi, resp in enumerate(responses):
        if bool(resp.get("done", False)):
            continue
        g_obs = _validate_vec(resp["global_obs"], GLOBAL_DIM, "global_obs", low=-2.0, high=2.0)
        raw_agents = resp.get("agents") or {}
        for gid in sorted(raw_agents.keys()):
            ag = raw_agents[gid]
            if bool(ag.get("free", False)):
                o = _validate_vec(ag["obs"], OBS_DIM, f"obs[{gid}]", low=-2.0, high=2.0)
                entries.append((wi, str(gid), o, g_obs))

    actions_list: list[dict[str, int]] = [{} for _ in responses]
    pending_list: list[dict[str, PendingDecision]] = [{} for _ in responses]
    if not entries:
        return actions_list, pending_list

    obs_t = torch.from_numpy(np.stack([e[2] for e in entries], axis=0))
    gobs_t = torch.from_numpy(np.stack([e[3] for e in entries], axis=0))
    with torch.no_grad():
        acts_t, logp_t, _, _ = actor.get_action_and_log_prob(obs_t, deterministic=deterministic)
        vals_t = critic(obs_t, gobs_t)

    acts_np = acts_t.cpu().numpy()
    logp_np = logp_t.cpu().numpy()
    vals_np = vals_t.cpu().numpy()
    for idx, (wi, gid, o, g_obs) in enumerate(entries):
        a = int(acts_np[idx])
        actions_list[wi][gid] = a
        pending_list[wi][gid] = PendingDecision(
            obs=o,
            global_obs=g_obs,
            action=a,
            log_prob=float(logp_np[idx]),
            value=float(vals_np[idx]),
        )
    return actions_list, pending_list


def _evaluate_episodes(
    pool: ParallelLuaJITPool,
    seeds: Sequence[int],
    *,
    mode: str,
    sync_mode: str = "live_decide",
    actor: GreevilActor | None = None,
    critic: CentralGreevilCritic | None = None,
    policy_path: Path | None = None,
    decision_dt: float = 0.2,
    max_time: float = 35.0,
) -> dict[str, Any]:
    """Evaluate a policy across exact paired seeds (baseline | external | lua_policy)."""
    seed_list = [int(s) for s in seeds]
    episodes: list[dict[str, Any]] = []
    n_workers = len(pool)

    for start in range(0, len(seed_list), n_workers):
        chunk = seed_list[start : start + n_workers]
        if mode in ("baseline", "lua_policy"):
            def _eval_one(i: int, s: int) -> dict[str, Any]:
                kwargs: dict[str, Any] = {
                    "seed": s,
                    "policy_mode": mode,
                    "sync_mode": sync_mode if mode == "lua_policy" else "live_decide",
                    "decision_dt": decision_dt,
                    "max_time": max_time,
                    "spawn_scatter": True,
                }
                if policy_path is not None and mode == "lua_policy":
                    kwargs["policy_path"] = str(policy_path.resolve())
                resp = pool.workers[i].eval_policy(**kwargs)
                m = dict(resp.get("metrics") or {})
                m["seed"] = s
                return m

            from concurrent.futures import ThreadPoolExecutor

            with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
                futs = [ex.submit(_eval_one, i, s) for i, s in enumerate(chunk)]
                episodes.extend(f.result() for f in futs)
        elif mode == "external":
            assert actor is not None and critic is not None
            # Run chunk in lockstep across chunk workers using greedy PyTorch actor
            active_workers = list(range(len(chunk)))
            from concurrent.futures import ThreadPoolExecutor

            with ThreadPoolExecutor(max_workers=len(chunk)) as ex:
                resps = list(
                    ex.map(
                        lambda pair: pool.workers[pair[0]].reset(
                            seed=pair[1],
                            policy_mode="external",
                            sync_mode="live_decide",
                            decision_dt=decision_dt,
                            max_time=max_time,
                            spawn_scatter=True,
                        ),
                        zip(active_workers, chunk),
                    )
                )
                done_flags = [bool(r.get("done", False)) for r in resps]
                steps = 0
                max_steps = int(math.ceil(max_time / decision_dt) + 10)
                while not all(done_flags) and steps < max_steps:
                    steps += 1
                    acts_list, _ = _select_actions_batch(actor, critic, resps, deterministic=True)
                    futs = []
                    for i in range(len(chunk)):
                        if done_flags[i]:
                            futs.append(None)
                        else:
                            futs.append(
                                ex.submit(
                                    pool.workers[i].step,
                                    acts_list[i],
                                    mode="external",
                                    dt=decision_dt,
                                )
                            )
                    for i, fut in enumerate(futs):
                        if fut is not None:
                            resps[i] = fut.result()
                            done_flags[i] = bool(resps[i].get("done", False))
                for i, s in enumerate(chunk):
                    m = dict(resps[i].get("metrics") or {})
                    m["seed"] = s
                    m["duration_s"] = float(resps[i].get("time", 0.0))
                    m["outcome"] = str(resps[i].get("outcome", "unknown"))
                    episodes.append(m)
        else:
            raise ValueError(f"Unsupported eval mode: {mode}")

    # Aggregate statistics cleanly
    summary: dict[str, Any] = {
        "mode": mode,
        "sync_mode": sync_mode if mode == "lua_policy" else "live_decide",
        "num_episodes": len(episodes),
        "seeds": seed_list,
    }
    for key in SCALAR_METRIC_KEYS:
        vals = [float(ep.get(key, 0.0)) for ep in episodes]
        stats = _mean_se(vals)
        if not all(math.isfinite(v) for v in stats.values()):
            raise RuntimeError(f"Non-finite eval metric {mode}.{key}: {stats}")
        summary[key] = stats

    act_dist_mean: dict[str, float] = {}
    for a in range(ACT_DIM):
        ak = str(a)
        vals = [float((ep.get("action_distribution") or {}).get(ak, 0.0)) for ep in episodes]
        act_dist_mean[ak] = float(np.mean(vals)) if vals else 0.0
    summary["action_distribution"] = act_dist_mean
    summary["total_runtime_errors"] = int(sum(int(ep.get("runtime_errors", 0)) for ep in episodes))
    summary["total_invariant_violations"] = int(
        sum(int(ep.get("invariant_violations", 0)) for ep in episodes)
    )
    summary["safe_rooms_seen"] = sorted({str(ep.get("safe_room_id", "unknown")) for ep in episodes})
    summary["per_episode"] = episodes
    return summary


def _compute_paired_deltas(
    cand: Mapping[str, Any],
    base: Mapping[str, Any],
) -> dict[str, dict[str, float]]:
    base_by_seed = {int(ep["seed"]): ep for ep in base["per_episode"]}
    cand_by_seed = {int(ep["seed"]): ep for ep in cand["per_episode"]}
    shared_seeds = sorted(set(base_by_seed) & set(cand_by_seed))
    deltas: dict[str, dict[str, float]] = {}
    for key in (
        "latches_per_ep",
        "old_year_deliveries",
        "avg_escape_delay_s",
        "intercept_alignment",
        "pack_angular_spread",
        "angular_crowding",
        "r_latch_success",
        "r_intercept_cutoff",
        "r_pack_spread",
        "r_rescuer_disrupt",
        "mean_step_reward",
        "rescues",
    ):
        diffs = [float(cand_by_seed[s][key]) - float(base_by_seed[s][key]) for s in shared_seeds]
        deltas[key] = _mean_se(diffs)
    return deltas


def _val_score(val_summary: Mapping[str, Any]) -> float:
    return (
        float(val_summary["mean_step_reward"]["mean"])
        + 0.03 * float(val_summary["old_year_deliveries"]["mean"])
        + 0.08 * float(val_summary["pack_angular_spread"]["mean"])
    )


def _sample_train_seed(rng: random.Random, used_counter: int) -> int:
    span = TRAIN_SEED_MAX - TRAIN_SEED_MIN + 1
    seed = TRAIN_SEED_MIN + ((rng.randrange(span) + used_counter * 17) % span)
    assert seed not in VAL_SEEDS and seed not in TEST_SEEDS
    return seed


def train(args: argparse.Namespace) -> dict[str, Any]:
    t0 = time.monotonic()
    _seed_everything(args.seed)
    torch.set_num_threads(max(1, min(4, os.cpu_count() or 1)))
    py_rng = random.Random(args.seed)

    actor = GreevilActor(OBS_DIM, ACT_DIM, HIDDEN)
    critic = CentralGreevilCritic(OBS_DIM, GLOBAL_DIM, HIDDEN)
    optimizer = torch.optim.Adam(
        [
            {"params": list(actor.parameters()), "lr": args.lr, "lr_mult": 1.0},
            {"params": list(critic.parameters()), "lr": args.lr * 1.5, "lr_mult": 1.5},
        ],
        eps=1e-5,
    )
    team_reward_mix = float(args.team_reward_mix)

    n_workers = int(args.num_workers)
    steps_per_update = int(args.steps_per_update)
    total_updates = int(args.updates)
    decision_dt = float(args.decision_dt)
    max_time = float(args.max_time)

    best_score = -1e9
    best_update = 0
    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
    history: list[dict[str, Any]] = []
    seed_counter = 0
    total_transitions = 0
    total_episodes = 0

    with ParallelLuaJITPool(
        num_workers=n_workers,
        worker_script=DEFAULT_WORKER_SCRIPT,
        workdir=DEFAULT_REPO_ROOT,
        request_timeout=90.0,
    ) as pool:
        # Initial worker resets
        init_cfgs = []
        for _ in range(n_workers):
            seed_counter += 1
            init_cfgs.append(
                {
                    "seed": _sample_train_seed(py_rng, seed_counter),
                    "policy_mode": "external",
                    "sync_mode": "live_decide",
                    "decision_dt": decision_dt,
                    "max_time": max_time,
                    "spawn_scatter": True,
                }
            )
        responses = pool.reset_all(init_cfgs)

        worker_pending: list[dict[str, PendingDecision]] = [{} for _ in range(n_workers)]
        worker_trajs: list[dict[str, list[StepRecord]]] = [{} for _ in range(n_workers)]

        for upd in range(1, total_updates + 1):
            frac = float(upd - 1) / float(max(1, total_updates - 1))
            ent_coef = args.ent_start + (args.ent_end - args.ent_start) * frac
            lr_now = args.lr * (1.0 - 0.7 * frac)
            for pg in optimizer.param_groups:
                pg["lr"] = lr_now * float(pg.get("lr_mult", 1.0))

            segments: list[tuple[list[StepRecord], float]] = []
            ep_rewards_upd: list[float] = []
            ep_latches_upd: list[float] = []
            ep_deliv_upd: list[float] = []
            ep_align_upd: list[float] = []
            ep_spread_upd: list[float] = []
            ep_invar_upd = 0
            ep_err_upd = 0

            for _ in range(steps_per_update):
                acts_list, new_pendings = _select_actions_batch(
                    actor, critic, responses, deterministic=False
                )
                for wi in range(n_workers):
                    for gid, pd in new_pendings[wi].items():
                        worker_pending[wi][gid] = pd

                next_resps = pool.step_all(acts_list, mode="external")

                reset_indices: list[int] = []
                for wi in range(n_workers):
                    r = next_resps[wi]
                    done = bool(r.get("done", False))
                    outcome = str(r.get("outcome", "running"))
                    raw_agents = r.get("agents") or {}

                    step_rewards: list[tuple[str, float]] = []
                    for gid, ag in raw_agents.items():
                        gid_s = str(gid)
                        if bool(ag.get("has_reward", False)) and gid_s in worker_pending[wi]:
                            rew = float(ag.get("reward", 0.0))
                            if not math.isfinite(rew):
                                raise RuntimeError(f"Non-finite reward for {gid_s}: {rew}")
                            step_rewards.append((gid_s, rew))
                    team_mean_r = (
                        float(sum(rw for _, rw in step_rewards)) / float(len(step_rewards))
                        if step_rewards
                        else 0.0
                    )
                    for gid_s, rew in step_rewards:
                        prev = worker_pending[wi].pop(gid_s)
                        r_train = (1.0 - team_reward_mix) * rew + team_reward_mix * team_mean_r
                        worker_trajs[wi].setdefault(gid_s, []).append(
                            StepRecord(
                                obs=prev.obs,
                                global_obs=prev.global_obs,
                                action=prev.action,
                                log_prob=prev.log_prob,
                                reward=r_train,
                                value=prev.value,
                            )
                        )

                    if done:
                        total_episodes += 1
                        m = r.get("metrics") or {}
                        ep_rewards_upd.append(float(m.get("mean_step_reward", 0.0)))
                        ep_latches_upd.append(float(m.get("latches_per_ep", 0.0)))
                        ep_deliv_upd.append(float(m.get("old_year_deliveries", 0.0)))
                        ep_align_upd.append(float(m.get("intercept_alignment", 0.0)))
                        ep_spread_upd.append(float(m.get("pack_angular_spread", 0.0)))
                        ep_invar_upd += int(m.get("invariant_violations", 0))
                        ep_err_upd += int(m.get("runtime_errors", 0))

                        # Flush all agent segments cleanly on episode end
                        g_obs_end = _validate_vec(
                            r["global_obs"], GLOBAL_DIM, "global_obs_end", low=-2.0, high=2.0
                        )
                        timeout_boot = outcome == "timeout"
                        for gid_s, seg in worker_trajs[wi].items():
                            if not seg:
                                continue
                            boot = 0.0
                            if timeout_boot:
                                ag_end = raw_agents.get(gid_s)
                                if ag_end and "obs" in ag_end:
                                    o_end = _validate_vec(
                                        ag_end["obs"], OBS_DIM, f"obs_end[{gid_s}]", low=-2.0, high=2.0
                                    )
                                    with torch.no_grad():
                                        boot = float(
                                            critic(
                                                torch.from_numpy(o_end[None, :]),
                                                torch.from_numpy(g_obs_end[None, :]),
                                            ).item()
                                        )
                            segments.append((seg, boot))
                        worker_trajs[wi].clear()
                        worker_pending[wi].clear()
                        reset_indices.append(wi)

                responses = next_resps
                if reset_indices:
                    from concurrent.futures import ThreadPoolExecutor

                    def _reset_worker(wi: int, s: int) -> tuple[int, dict[str, Any]]:
                        return wi, pool.workers[wi].reset(
                            seed=s,
                            policy_mode="external",
                            sync_mode="live_decide",
                            decision_dt=decision_dt,
                            max_time=max_time,
                            spawn_scatter=True,
                        )

                    tasks = []
                    for wi in reset_indices:
                        seed_counter += 1
                        tasks.append((wi, _sample_train_seed(py_rng, seed_counter)))
                    with ThreadPoolExecutor(max_workers=len(tasks)) as ex:
                        for wi, r_new in ex.map(lambda p: _reset_worker(p[0], p[1]), tasks):
                            responses[wi] = r_new

            # Bootstrap any open trajectories at rollout boundary (keep worker_pending intact!)
            for wi in range(n_workers):
                g_obs_cur = _validate_vec(
                    responses[wi]["global_obs"], GLOBAL_DIM, "global_obs_boot", low=-2.0, high=2.0
                )
                raw_agents = responses[wi].get("agents") or {}
                for gid_s, seg in list(worker_trajs[wi].items()):
                    if not seg:
                        continue
                    boot = seg[-1].value
                    pd = worker_pending[wi].get(gid_s)
                    if pd is not None:
                        boot = pd.value
                    else:
                        ag = raw_agents.get(gid_s)
                        if ag and "obs" in ag:
                            o_cur = _validate_vec(
                                ag["obs"], OBS_DIM, f"obs_boot[{gid_s}]", low=-2.0, high=2.0
                            )
                            with torch.no_grad():
                                boot = float(
                                    critic(
                                        torch.from_numpy(o_cur[None, :]),
                                        torch.from_numpy(g_obs_cur[None, :]),
                                    ).item()
                                )
                    segments.append((seg, boot))
                worker_trajs[wi].clear()

            # Assemble batch tensors
            all_obs: list[np.ndarray] = []
            all_gobs: list[np.ndarray] = []
            all_acts: list[int] = []
            all_logp: list[float] = []
            all_adv: list[float] = []
            all_ret: list[float] = []
            for seg, boot in segments:
                advs, rets = _compute_gae(seg, boot, args.gamma, args.gae_lambda)
                for rec, a_v, r_v in zip(seg, advs, rets):
                    all_obs.append(rec.obs)
                    all_gobs.append(rec.global_obs)
                    all_acts.append(rec.action)
                    all_logp.append(rec.log_prob)
                    all_adv.append(a_v)
                    all_ret.append(r_v)

            n_batch = len(all_acts)
            if n_batch < 16:
                raise RuntimeError(f"Update {upd}: insufficient transitions collected ({n_batch})")
            total_transitions += n_batch

            obs_t = torch.from_numpy(np.stack(all_obs, axis=0))
            gobs_t = torch.from_numpy(np.stack(all_gobs, axis=0))
            acts_t = torch.tensor(all_acts, dtype=torch.long)
            old_logp_t = torch.tensor(all_logp, dtype=torch.float32)
            adv_t = torch.tensor(all_adv, dtype=torch.float32)
            ret_t = torch.tensor(all_ret, dtype=torch.float32)
            adv_t = (adv_t - adv_t.mean()) / (adv_t.std(unbiased=False) + 1e-8)

            # PPO epochs
            pi_losses: list[float] = []
            vf_losses: list[float] = []
            entropies: list[float] = []
            clip_fracs: list[float] = []
            approx_kls: list[float] = []

            indices = np.arange(n_batch)
            mb_size = min(int(args.minibatch_size), n_batch)
            for _ in range(args.ppo_epochs):
                np.random.shuffle(indices)
                for start in range(0, n_batch, mb_size):
                    mb_idx = indices[start : start + mb_size]
                    idx_t = torch.from_numpy(mb_idx)
                    _, new_logp, entropy, _ = actor.get_action_and_log_prob(obs_t[idx_t], acts_t[idx_t])
                    new_val = critic(obs_t[idx_t], gobs_t[idx_t])
                    log_ratio = new_logp - old_logp_t[idx_t]
                    ratio = torch.exp(torch.clamp(log_ratio, -10.0, 10.0))

                    mb_adv = adv_t[idx_t]
                    surr1 = ratio * mb_adv
                    surr2 = torch.clamp(ratio, 1.0 - args.clip_eps, 1.0 + args.clip_eps) * mb_adv
                    pi_loss = -torch.min(surr1, surr2).mean()
                    vf_loss = F.mse_loss(new_val, ret_t[idx_t])
                    ent_mean = entropy.mean()
                    loss = pi_loss + args.vf_coef * vf_loss - ent_coef * ent_mean

                    optimizer.zero_grad()
                    loss.backward()
                    nn.utils.clip_grad_norm_(actor.parameters(), max_norm=0.5)
                    nn.utils.clip_grad_norm_(critic.parameters(), max_norm=0.5)
                    optimizer.step()

                    with torch.no_grad():
                        approx_kl = ((ratio - 1.0) - log_ratio).mean().item()
                        clip_f = (torch.abs(ratio - 1.0) > args.clip_eps).float().mean().item()
                    pi_losses.append(float(pi_loss.item()))
                    vf_losses.append(float(vf_loss.item()))
                    entropies.append(float(ent_mean.item()))
                    approx_kls.append(float(approx_kl))
                    clip_fracs.append(float(clip_f))

            entry: dict[str, Any] = {
                "update": upd,
                "transitions": n_batch,
                "pi_loss": float(np.mean(pi_losses)),
                "vf_loss": float(np.mean(vf_losses)),
                "entropy": float(np.mean(entropies)),
                "approx_kl": float(np.mean(approx_kls)),
                "clip_frac": float(np.mean(clip_fracs)),
                "ent_coef": float(ent_coef),
                "lr": float(lr_now),
                "episodes_finished": len(ep_rewards_upd),
                "train_step_reward": float(np.mean(ep_rewards_upd)) if ep_rewards_upd else 0.0,
                "train_latches": float(np.mean(ep_latches_upd)) if ep_latches_upd else 0.0,
                "train_deliveries": float(np.mean(ep_deliv_upd)) if ep_deliv_upd else 0.0,
                "train_align": float(np.mean(ep_align_upd)) if ep_align_upd else 0.0,
                "train_spread": float(np.mean(ep_spread_upd)) if ep_spread_upd else 0.0,
                "invariant_violations": ep_invar_upd,
                "runtime_errors": ep_err_upd,
            }

            if upd == 1 or upd % args.val_every == 0 or upd == total_updates:
                val_summary = _evaluate_episodes(
                    pool,
                    VAL_SEEDS,
                    mode="external",
                    actor=actor,
                    critic=critic,
                    decision_dt=decision_dt,
                    max_time=max_time,
                )
                val_dist = val_summary["action_distribution"]
                score = _val_score(val_summary)
                entry["val_score"] = score
                entry["val_step_reward"] = val_summary["mean_step_reward"]["mean"]
                entry["val_latches"] = val_summary["latches_per_ep"]["mean"]
                entry["val_deliveries"] = val_summary["old_year_deliveries"]["mean"]
                entry["val_align"] = val_summary["intercept_alignment"]["mean"]
                entry["val_spread"] = val_summary["pack_angular_spread"]["mean"]
                entry["val_escape_delay_s"] = val_summary["avg_escape_delay_s"]["mean"]
                if score > best_score:
                    best_score = score
                    best_update = upd
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                # Re-sync training workers after val eval reset them
                re_cfgs = []
                for _ in range(n_workers):
                    seed_counter += 1
                    re_cfgs.append(
                        {
                            "seed": _sample_train_seed(py_rng, seed_counter),
                            "policy_mode": "external",
                            "sync_mode": "live_decide",
                            "decision_dt": decision_dt,
                            "max_time": max_time,
                            "spawn_scatter": True,
                        }
                    )
                responses = pool.reset_all(re_cfgs)
                worker_pending = [{} for _ in range(n_workers)]
                worker_trajs = [{} for _ in range(n_workers)]

                print(
                    f"[u={upd:03d}/{total_updates}] n={n_batch} ent={entry['entropy']:.3f} "
                    f"kl={entry['approx_kl']:.4f} vf={entry['vf_loss']:.3f} "
                    f"val_r={entry['val_step_reward']:.3f} val_score={score:.4f} "
                    f"lat={entry['val_latches']:.1f} del={entry['val_deliveries']:.2f} "
                    f"aln={entry['val_align']:.3f} spr={entry['val_spread']:.3f} "
                    f"dly={entry['val_escape_delay_s']:.1f}s "
                    f"p={val_dist['0']:.2f}/{val_dist['1']:.2f}/{val_dist['2']:.2f}/{val_dist['3']:.2f}/{val_dist['4']:.2f} "
                    f"best={best_update}",
                    flush=True,
                )
            elif upd % 5 == 0:
                print(
                    f"[u={upd:03d}/{total_updates}] n={n_batch} ent={entry['entropy']:.3f} "
                    f"kl={entry['approx_kl']:.4f} pi={entry['pi_loss']:.4f} vf={entry['vf_loss']:.4f} "
                    f"r={entry['train_step_reward']:.3f} invar={ep_invar_upd} err={ep_err_upd}",
                    flush=True,
                )

            history.append(entry)

        # Load best checkpoint for export and strictly unseen test evaluation
        actor.load_state_dict(best_actor_sd)
        critic.load_state_dict(best_critic_sd)
        actor.eval()
        critic.eval()

        # Save PyTorch checkpoint
        ckpt_path = Path(args.checkpoint).resolve()
        ckpt_path.parent.mkdir(parents=True, exist_ok=True)
        torch.save(
            {
                "algorithm": "CTDE_MAPPO",
                "track": "6A-3_GreevilAI",
                "obs_dim": OBS_DIM,
                "global_dim": GLOBAL_DIM,
                "act_dim": ACT_DIM,
                "hidden": list(HIDDEN),
                "action_names": list(ACTION_NAMES),
                "seed": int(args.seed),
                "updates": total_updates,
                "best_update": best_update,
                "best_val_score": float(best_score),
                "total_transitions": total_transitions,
                "total_episodes": total_episodes,
                "actor_state_dict": best_actor_sd,
                "critic_state_dict": best_critic_sd,
            },
            ckpt_path,
        )

        # Export zero-dependency pure Lua policy & verify exact numerical parity
        export_path = Path(args.export_lua).resolve()
        export_meta = {
            "algorithm": "CTDE_MAPPO",
            "track": "6A-3_GreevilAI",
            "obs_dim": OBS_DIM,
            "global_dim": GLOBAL_DIM,
            "act_dim": ACT_DIM,
            "obs_frame": "canonical_escape_frame",
            "obs_extra_features": ["unit_parity", "unit_slot_norm"],
            "seed": int(args.seed),
            "updates": total_updates,
            "best_update": best_update,
            "best_val_score": float(best_score),
            "total_transitions": total_transitions,
            "train_seed_range": [TRAIN_SEED_MIN, TRAIN_SEED_MAX],
            "val_seeds": list(VAL_SEEDS),
            "test_seeds": list(TEST_SEEDS),
        }
        export_greevil_actor_to_lua(actor, export_path, export_meta)
        parity = verify_python_lua_parity_greevil(actor, export_path, num_samples=200, atol=1e-5)
        print(
            f"[PARITY] max_abs_diff={parity['max_abs_diff']:.3e} "
            f"argmax={parity['argmax_matches']}/{parity['num_samples']} passed={parity['passed']}",
            flush=True,
        )

        # Strictly disjoint unseen test evaluation (seeds 6400..6415)
        print("[EVAL] Running baseline on unseen seeds 6400..6415...", flush=True)
        eval_baseline = _evaluate_episodes(
            pool,
            TEST_SEEDS,
            mode="baseline",
            sync_mode="live_decide",
            decision_dt=decision_dt,
            max_time=max_time,
        )
        print("[EVAL] Running trained_greevil_lua_live (live_decide) on unseen seeds 6400..6415...", flush=True)
        eval_lua_live = _evaluate_episodes(
            pool,
            TEST_SEEDS,
            mode="lua_policy",
            sync_mode="live_decide",
            policy_path=export_path,
            decision_dt=decision_dt,
            max_time=max_time,
        )
        print("[EVAL] Running trained_greevil_py on unseen seeds 6400..6415...", flush=True)
        eval_py = _evaluate_episodes(
            pool,
            TEST_SEEDS,
            mode="external",
            actor=actor,
            critic=critic,
            decision_dt=decision_dt,
            max_time=max_time,
        )
        print("[EVAL] Running trained_greevil_lua_step_sync (step_sync) on unseen seeds 6400..6415...", flush=True)
        eval_lua_step_sync = _evaluate_episodes(
            pool,
            TEST_SEEDS,
            mode="lua_policy",
            sync_mode="step_sync",
            policy_path=export_path,
            decision_dt=decision_dt,
            max_time=max_time,
        )

    deltas_py_vs_base = _compute_paired_deltas(eval_py, eval_baseline)
    deltas_lua_live_vs_base = _compute_paired_deltas(eval_lua_live, eval_baseline)
    deltas_lua_sync_vs_base = _compute_paired_deltas(eval_lua_step_sync, eval_baseline)
    deltas_lua_sync_vs_py = _compute_paired_deltas(eval_lua_step_sync, eval_py)
    deltas_lua_live_vs_py = _compute_paired_deltas(eval_lua_live, eval_py)

    wall_s = time.monotonic() - t0
    report = {
        "track": "6A-3_GreevilAI_Evacuation_Pack_Coordination",
        "algorithm": "CTDE_MAPPO",
        "architecture": {
            "actor": f"{OBS_DIM}->{HIDDEN[0]}->{HIDDEN[1]}->{ACT_DIM} (Tanh)",
            "critic": f"{OBS_DIM + GLOBAL_DIM}->{HIDDEN[0]}->{HIDDEN[1]}->1 (Tanh)",
            "obs_dim": OBS_DIM,
            "global_dim": GLOBAL_DIM,
            "act_dim": ACT_DIM,
            "obs_extra_features": ["unit_parity", "unit_slot_norm"],
            "action_names": list(ACTION_NAMES),
        },
        "hard_rules": {
            "maxLatchedPerHero": 4,
            "jumpTriggerDist": 600,
            "jumpFixedDist": 800,
            "perHeroJumpStagger": 0.65,
            "isNavFree": True,
            "jumpMidAndDestNavAudited": True,
            "zero_future_input_cheating": True,
        },
        "config": {
            "seed": int(args.seed),
            "updates": total_updates,
            "num_workers": n_workers,
            "steps_per_update": steps_per_update,
            "decision_dt": decision_dt,
            "max_time": max_time,
            "lr": float(args.lr),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "vf_coef": float(args.vf_coef),
            "ent_start": float(args.ent_start),
            "ent_end": float(args.ent_end),
            "ppo_epochs": int(args.ppo_epochs),
            "minibatch_size": int(args.minibatch_size),
            "team_reward_mix": float(team_reward_mix),
            "separate_grad_clip_norm": 0.5,
            "critic_lr_mult": 1.5,
        },
        "seed_splits": {
            "train_range": [TRAIN_SEED_MIN, TRAIN_SEED_MAX],
            "val_seeds": list(VAL_SEEDS),
            "test_seeds": list(TEST_SEEDS),
            "disjoint_verified": bool(
                not (set(VAL_SEEDS) & set(TEST_SEEDS))
                and max(VAL_SEEDS) > TRAIN_SEED_MAX
                and min(TEST_SEEDS) > TRAIN_SEED_MAX
            ),
        },
        "training_summary": {
            "wall_seconds": float(wall_s),
            "total_transitions": int(total_transitions),
            "total_episodes": int(total_episodes),
            "best_update": int(best_update),
            "best_val_score": float(best_score),
            "checkpoint_path": str(ckpt_path),
            "exported_lua_path": str(export_path),
        },
        "export_parity": parity,
        "test_evaluation": {
            "baseline": eval_baseline,
            "trained_greevil_lua_live": eval_lua_live,
            "trained_greevil_lua_step_sync": eval_lua_step_sync,
            "trained_greevil_py": eval_py,
        },
        "paired_deltas": {
            "trained_lua_live_minus_baseline": deltas_lua_live_vs_base,
            "trained_lua_step_sync_minus_baseline": deltas_lua_sync_vs_base,
            "trained_py_minus_baseline": deltas_py_vs_base,
            "trained_lua_step_sync_minus_py": deltas_lua_sync_vs_py,
            "trained_lua_live_minus_py": deltas_lua_live_vs_py,
        },
        "history": history,
    }

    metrics_path = Path(args.metrics_out).resolve()
    metrics_path.parent.mkdir(parents=True, exist_ok=True)
    # Fail fast on NaN/Inf
    encoded = json.dumps(report, indent=2, allow_nan=False)
    metrics_path.write_text(encoded + "\n", encoding="utf-8", newline="\n")

    print(f"[DONE] Saved metrics -> {metrics_path} (wall={wall_s:.1f}s)", flush=True)
    for label, summ in (
        ("baseline", eval_baseline),
        ("trained_lua_live", eval_lua_live),
        ("trained_lua_sync", eval_lua_step_sync),
        ("trained_greevil_py", eval_py),
    ):
        ad = summ["action_distribution"]
        print(
            f"  {label:20s}: "
            f"latches={summ['latches_per_ep']['mean']:.2f}±{summ['latches_per_ep']['se']:.2f}  "
            f"deliv={summ['old_year_deliveries']['mean']:.2f}±{summ['old_year_deliveries']['se']:.2f}  "
            f"delay={summ['avg_escape_delay_s']['mean']:.2f}±{summ['avg_escape_delay_s']['se']:.2f}s  "
            f"align={summ['intercept_alignment']['mean']:.3f}±{summ['intercept_alignment']['se']:.3f}  "
            f"spread={summ['pack_angular_spread']['mean']:.3f}±{summ['pack_angular_spread']['se']:.3f}  "
            f"r={summ['mean_step_reward']['mean']:.3f}±{summ['mean_step_reward']['se']:.3f}  "
            f"fb={summ['unassigned_fallbacks']['mean']:.2f} "
            f"p={ad['0']:.2f}/{ad['1']:.2f}/{ad['2']:.2f}/{ad['3']:.2f}/{ad['4']:.2f} "
            f"invar={summ['total_invariant_violations']} err={summ['total_runtime_errors']}",
            flush=True,
        )
    return report


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Train GreevilAI Evacuation Pack Coordination CTDE MAPPO.")
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--updates", type=int, default=80)
    p.add_argument("--num-workers", type=int, default=6)
    p.add_argument("--steps-per-update", type=int, default=64)
    p.add_argument("--decision-dt", type=float, default=0.2)
    p.add_argument("--max-time", type=float, default=35.0)
    p.add_argument("--lr", type=float, default=1e-3)
    p.add_argument("--gamma", type=float, default=0.96)
    p.add_argument("--gae-lambda", type=float, default=0.95)
    p.add_argument("--clip-eps", type=float, default=0.2)
    p.add_argument("--vf-coef", type=float, default=0.5)
    p.add_argument("--ent-start", type=float, default=0.02)
    p.add_argument("--ent-end", type=float, default=0.002)
    p.add_argument("--ppo-epochs", type=int, default=4)
    p.add_argument("--minibatch-size", type=int, default=512)
    p.add_argument("--team-reward-mix", type=float, default=0.50)
    p.add_argument("--val-every", type=int, default=5)
    p.add_argument("--checkpoint", type=Path, default=DEFAULT_CHECKPOINT)
    p.add_argument("--export-lua", type=Path, default=DEFAULT_EXPORT_LUA)
    p.add_argument("--metrics-out", type=Path, default=DEFAULT_METRICS_JSON)
    return p.parse_args(argv)


if __name__ == "__main__":
    train(parse_args())
