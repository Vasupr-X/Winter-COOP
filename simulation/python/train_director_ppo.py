"""AI Director Dramaturgy & Pacing PPO Trainer (Track 6A-1).

Implements simulation/docs/STAGE6_CONTRACT.md:
  - Standard Gymnasium env `WinterCoopDirectorEnv` over real LuaJIT Winter Coop simulation
  - Parallel persistent LuaJIT worker pool (ThreadPoolExecutor, zero Windows spawn overhead)
  - Real PyTorch PPO (`DirectorActor` 24->64->64->6 masked + `DirectorCritic` 24->64->64->1)
    with GAE, clipped surrogate, value loss, LR & entropy annealing
  - Validation on seeds 6000..6003 with best-checkpoint selection
  - Zero-dependency pure-Lua 5.1 / LuaJIT exporter (`exported_director_policy.lua`)
  - Numerical export parity test (`max_abs_diff < 1e-5`, 200/200 argmax match)
  - Strictly disjoint unseen-seed evaluation on seeds 6100..6115 comparing
    `baseline` vs `trained_ppo_py` vs `trained_director_lua` (mean +- SE + paired deltas)
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import math
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import time
from typing import Any, Mapping

import gymnasium as gym
from gymnasium import spaces
import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical

SCRIPT_DIR = Path(__file__).resolve().parent
SIM_DIR = SCRIPT_DIR.parent
REPO_ROOT = SIM_DIR.parent

if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from luajit_bridge import LuaJITWorker, discover_luajit_exe  # noqa: E402

OBS_DIM = 24
ACT_DIM = 6
HIDDEN_DIM = 64
MAX_STEPS_DEFAULT = 22
DECISION_DT_DEFAULT = 2.0
MIN_STATE_DWELL_S = 6.0
GRAD_CLIP_MAX_NORM = 0.5

ENCOUNTERS = ("trolls", "forest", "bears", "mechanical", "wolf", "stone")
HERO_STRATEGIES = ("balanced", "deathball", "kiting_split", "aggressive_focus")

ACTION_NAMES = (
    "BUILD_PRESSURE",
    "ESCALATE_CREST",
    "COOP_SYNERGY",
    "BREATHER_RESPITE",
    "TRIUMPH_SURGE",
    "DEFER_BASELINE",
)

VAL_SEEDS = (6000, 6001, 6002, 6003)
TEST_SEEDS = tuple(range(6100, 6116))  # 16 strictly disjoint unseen test seeds

WORKER_LUA = SIM_DIR / "lua" / "director_rl_worker.lua"
DEFAULT_CKPT = SIM_DIR / "artifacts" / "director_policy_checkpoint.pt"
DEFAULT_EXPORT_LUA = SIM_DIR / "lua" / "exported_director_policy.lua"
DEFAULT_METRICS_JSON = SIM_DIR / "artifacts" / "director_training_metrics.json"


def set_global_seed(seed: int) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)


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
        return


def _mean_se(values: list[float]) -> dict[str, float]:
    n = len(values)
    if n == 0:
        return {"mean": 0.0, "se": 0.0, "std": 0.0, "min": 0.0, "max": 0.0, "n": 0}
    arr = np.asarray(values, dtype=np.float64)
    mean = float(np.mean(arr))
    std = float(np.std(arr, ddof=1)) if n > 1 else 0.0
    se = float(std / math.sqrt(n)) if n > 1 else 0.0
    return {
        "mean": round(mean, 6),
        "se": round(se, 6),
        "std": round(std, 6),
        "min": round(float(np.min(arr)), 6),
        "max": round(float(np.max(arr)), 6),
        "n": int(n),
    }


def _paired_delta_se(a_vals: list[float], b_vals: list[float]) -> dict[str, float]:
    assert len(a_vals) == len(b_vals) and len(a_vals) > 0
    diffs = (np.asarray(a_vals, dtype=np.float64) - np.asarray(b_vals, dtype=np.float64))
    mean = float(np.mean(diffs))
    std = float(np.std(diffs, ddof=1)) if len(diffs) > 1 else 0.0
    se = float(std / math.sqrt(len(diffs))) if len(diffs) > 1 else 0.0
    return {"mean": round(mean, 6), "se": round(se, 6), "n": int(len(diffs))}


def build_eval_schedule(seeds: tuple[int, ...]) -> list[dict[str, Any]]:
    """Deterministic balanced assignment across all 6 encounters and 4 hero strategies."""
    schedule: list[dict[str, Any]] = []
    for idx, seed in enumerate(seeds):
        schedule.append(
            {
                "seed": int(seed),
                "scenario": ENCOUNTERS[idx % len(ENCOUNTERS)],
                "hero_strategy": HERO_STRATEGIES[idx % len(HERO_STRATEGIES)],
            }
        )
    return schedule


# =============================================================================
# Gymnasium Environment & Parallel LuaJIT Worker Pool
# =============================================================================


class WinterCoopDirectorEnv(gym.Env):
    """Gymnasium environment wrapping real Winter Coop AIDirector pacing via LuaJIT."""

    metadata = {"render_modes": []}

    def __init__(
        self,
        worker_script: Path = WORKER_LUA,
        mode: str = "external",
        policy_path: str | None = None,
        max_steps: int = MAX_STEPS_DEFAULT,
        decision_dt: float = DECISION_DT_DEFAULT,
        scenario: str = "trolls",
        hero_strategy: str = "balanced",
        hero_mode: str = "scripted",
        request_timeout: float = 60.0,
    ) -> None:
        super().__init__()
        self.observation_space = spaces.Box(
            low=-2.0, high=2.0, shape=(OBS_DIM,), dtype=np.float32
        )
        self.action_space = spaces.Discrete(ACT_DIM)
        self.worker_script = Path(worker_script)
        self.mode = mode
        self.policy_path = policy_path
        self.max_steps = int(max_steps)
        self.decision_dt = float(decision_dt)
        self.scenario = scenario
        self.hero_strategy = hero_strategy
        self.hero_mode = hero_mode
        self._worker = LuaJITWorker(
            self.worker_script,
            workdir=self.worker_script.parent,
            request_timeout=request_timeout,
        )
        self._last_mask = np.ones(ACT_DIM, dtype=np.float32)

    def _parse_obs_mask(self, resp: Mapping[str, Any]) -> tuple[np.ndarray, np.ndarray]:
        obs = np.asarray(resp["obs"], dtype=np.float32)
        mask = np.asarray(resp["mask"], dtype=np.float32)
        if obs.shape != (OBS_DIM,) or not np.all(np.isfinite(obs)):
            raise ValueError(f"Invalid director obs: shape={obs.shape}, obs={obs}")
        if mask.shape != (ACT_DIM,) or not np.all(np.isfinite(mask)):
            raise ValueError(f"Invalid director mask: shape={mask.shape}, mask={mask}")
        if mask.sum() <= 0:
            mask[5] = 1.0
        obs = np.clip(obs, -2.0, 2.0)
        return obs, mask

    def reset(
        self,
        *,
        seed: int | None = None,
        options: dict[str, Any] | None = None,
    ) -> tuple[np.ndarray, dict[str, Any]]:
        super().reset(seed=seed)
        opts = options or {}
        req: dict[str, Any] = {
            "cmd": "reset",
            "seed": int(seed if seed is not None else 100),
            "scenario": str(opts.get("scenario", self.scenario)),
            "hero_strategy": str(opts.get("hero_strategy", self.hero_strategy)),
            "hero_mode": str(opts.get("hero_mode", self.hero_mode)),
            "mode": str(opts.get("mode", self.mode)),
            "max_steps": int(opts.get("max_steps", self.max_steps)),
            "decision_dt": float(opts.get("decision_dt", self.decision_dt)),
            "domain_rand": bool(opts.get("domain_rand", False)),
            "gift_mode": str(opts.get("gift_mode", "all4")),
        }
        p_path = opts.get("policy_path", self.policy_path)
        if p_path:
            req["policy_path"] = str(p_path).replace("\\", "/")
        resp = self._worker.send(req)
        obs, mask = self._parse_obs_mask(resp)
        self._last_mask = mask
        info = {
            "action_mask": mask,
            "outcome": resp.get("outcome", "running"),
            "step": int(resp.get("step", 0)),
            "time": float(resp.get("time", 0.0)),
            "raw_info": resp.get("info", {}),
            "metrics": resp.get("metrics", {}),
        }
        return obs, info

    def step(
        self, action: int
    ) -> tuple[np.ndarray, float, bool, bool, dict[str, Any]]:
        resp = self._worker.send(
            {
                "cmd": "step",
                "action": int(action),
            }
        )
        obs, mask = self._parse_obs_mask(resp)
        self._last_mask = mask
        reward = float(resp.get("reward", 0.0))
        if not math.isfinite(reward):
            raise ValueError(f"Non-finite reward from worker: {reward!r}")
        done = bool(resp.get("done", False))
        outcome = str(resp.get("outcome", "running"))
        terminated = done and outcome in ("wipe", "victory")
        truncated = done and not terminated
        info = {
            "action_mask": mask,
            "action_taken": int(resp.get("action_taken", action)),
            "outcome": outcome,
            "step": int(resp.get("step", 0)),
            "time": float(resp.get("time", 0.0)),
            "reward_parts": resp.get("reward_parts", {}),
            "raw_info": resp.get("info", {}),
            "metrics": resp.get("metrics", {}),
        }
        return obs, reward, terminated, truncated, info

    def eval_episode(self, req: Mapping[str, Any]) -> dict[str, Any]:
        payload = dict(req)
        payload["cmd"] = "eval_policy"
        return self._worker.send(payload)

    def close(self) -> None:
        if self._worker is not None:
            self._worker.close()


class ParallelDirectorPool:
    """Runs N persistent WinterCoopDirectorEnv workers concurrently."""

    def __init__(self, num_workers: int, **env_kwargs: Any) -> None:
        self.num_workers = int(num_workers)
        self.envs = [WinterCoopDirectorEnv(**env_kwargs) for _ in range(self.num_workers)]
        self.executor = ThreadPoolExecutor(max_workers=self.num_workers)

    def reset_all(
        self, seeds: list[int], options_list: list[dict[str, Any]]
    ) -> tuple[np.ndarray, np.ndarray, list[dict[str, Any]]]:
        futs = [
            self.executor.submit(self.envs[i].reset, seed=seeds[i], options=options_list[i])
            for i in range(self.num_workers)
        ]
        obs_list, mask_list, info_list = [], [], []
        for f in futs:
            o, info = f.result()
            obs_list.append(o)
            mask_list.append(info["action_mask"])
            info_list.append(info)
        return np.stack(obs_list), np.stack(mask_list), info_list

    def step_all(
        self, actions: list[int]
    ) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray, list[dict[str, Any]]]:
        futs = [
            self.executor.submit(self.envs[i].step, int(actions[i]))
            for i in range(self.num_workers)
        ]
        obs_l, mask_l, rew_l, term_l, trunc_l, info_l = [], [], [], [], [], []
        for f in futs:
            o, r, term, trunc, info = f.result()
            obs_l.append(o)
            mask_l.append(info["action_mask"])
            rew_l.append(r)
            term_l.append(term)
            trunc_l.append(trunc)
            info_l.append(info)
        return (
            np.stack(obs_l),
            np.stack(mask_l),
            np.asarray(rew_l, dtype=np.float32),
            np.asarray(term_l, dtype=np.bool_),
            np.asarray(trunc_l, dtype=np.bool_),
            info_l,
        )

    def reset_one(self, idx: int, seed: int, options: dict[str, Any]) -> tuple[np.ndarray, dict[str, Any]]:
        return self.envs[idx].reset(seed=seed, options=options)

    def close(self) -> None:
        self.executor.shutdown(wait=True)
        for env in self.envs:
            env.close()


# =============================================================================
# PyTorch Masked PPO Actor-Critic
# =============================================================================


def _ortho_init(layer: nn.Linear, gain: float) -> nn.Linear:
    nn.init.orthogonal_(layer.weight, gain=gain)
    nn.init.constant_(layer.bias, 0.0)
    return layer


class DirectorActor(nn.Module):
    """24 -> 64 (tanh) -> 64 (tanh) -> 6 masked policy network."""

    def __init__(self, obs_dim: int = OBS_DIM, hidden: int = HIDDEN_DIM, act_dim: int = ACT_DIM) -> None:
        super().__init__()
        self.net = nn.Sequential(
            _ortho_init(nn.Linear(obs_dim, hidden), math.sqrt(2.0)),
            nn.Tanh(),
            _ortho_init(nn.Linear(hidden, hidden), math.sqrt(2.0)),
            nn.Tanh(),
            _ortho_init(nn.Linear(hidden, act_dim), 0.01),
        )

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        return self.net(obs)

    def masked_dist(self, obs: torch.Tensor, mask: torch.Tensor) -> Categorical:
        logits = self.forward(obs)
        mask_bool = mask > 0.5
        # Guard against an all-false mask defensively
        none_valid = ~mask_bool.any(dim=-1, keepdim=True)
        if none_valid.any():
            safe_mask = mask_bool.clone()
            safe_mask[none_valid.squeeze(-1), 5] = True
            mask_bool = safe_mask
        masked_logits = logits.masked_fill(~mask_bool, -1e9)
        return Categorical(logits=masked_logits)

    def act_greedy(self, obs_np: np.ndarray, mask_np: np.ndarray) -> int:
        with torch.no_grad():
            o = torch.from_numpy(obs_np.astype(np.float32)).unsqueeze(0)
            logits = self.forward(o).squeeze(0).numpy()
            best_idx = 5
            best_val = -float("inf")
            for i in range(ACT_DIM):
                if mask_np[i] > 0.5 and logits[i] > best_val:
                    best_val = float(logits[i])
                    best_idx = i
            return int(best_idx)


class DirectorCritic(nn.Module):
    """24 -> 64 (tanh) -> 64 (tanh) -> 1 state value network."""

    def __init__(self, obs_dim: int = OBS_DIM, hidden: int = HIDDEN_DIM) -> None:
        super().__init__()
        self.net = nn.Sequential(
            _ortho_init(nn.Linear(obs_dim, hidden), math.sqrt(2.0)),
            nn.Tanh(),
            _ortho_init(nn.Linear(hidden, hidden), math.sqrt(2.0)),
            nn.Tanh(),
            _ortho_init(nn.Linear(hidden, 1), 1.0),
        )

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        return self.net(obs).squeeze(-1)


# =============================================================================
# Zero-Dependency Pure-Lua 5.1 / LuaJIT Exporter & Parity Verifier
# =============================================================================


def _fmt_float(x: float) -> str:
    val = float(x)
    if val == 0.0:
        return "0.0"
    return f"{val:.9g}"


def _lua_array_1d(arr: np.ndarray, per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    lines = ["{"]
    for i in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[i : i + per_line])
        suffix = "," if i + per_line < len(flat) else ""
        lines.append(f"    {chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _lua_val(val: Any, indent: int = 1) -> str:
    sp = "    " * indent
    isp = "    " * (indent + 1)
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, int):
        return str(val)
    if isinstance(val, float):
        if not math.isfinite(val):
            raise ValueError(f"Non-finite metadata float: {val!r}")
        return _fmt_float(val)
    if isinstance(val, str):
        esc = val.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        return f'"{esc}"'
    if isinstance(val, Mapping):
        if not val:
            return "{}"
        lines = ["{"]
        items = list(val.items())
        for idx, (k, v) in enumerate(items):
            comma = "," if idx < len(items) - 1 else ""
            lines.append(f"{isp}{k} = {_lua_val(v, indent + 1)}{comma}")
        lines.append(f"{sp}}}")
        return "\n".join(lines)
    if isinstance(val, (list, tuple)):
        return "{ " + ", ".join(_lua_val(v, indent + 1) for v in val) + " }"
    return _lua_val(str(val), indent)


def export_director_actor_lua(
    actor_state_dict: Mapping[str, Any],
    output_path: Path,
    metadata: Mapping[str, Any],
) -> Path:
    """Export DirectorActor (24->64->64->6, tanh, masked argmax) to zero-dependency pure Lua."""
    w1 = actor_state_dict["net.0.weight"].detach().cpu().to(torch.float32).numpy()
    b1 = actor_state_dict["net.0.bias"].detach().cpu().to(torch.float32).numpy()
    w2 = actor_state_dict["net.2.weight"].detach().cpu().to(torch.float32).numpy()
    b2 = actor_state_dict["net.2.bias"].detach().cpu().to(torch.float32).numpy()
    w3 = actor_state_dict["net.4.weight"].detach().cpu().to(torch.float32).numpy()
    b3 = actor_state_dict["net.4.bias"].detach().cpu().to(torch.float32).numpy()

    h1, d_in = w1.shape
    h2, h1_check = w2.shape
    d_out, h2_check = w3.shape
    assert d_in == OBS_DIM and h1_check == h1 and h2_check == h2 and d_out == ACT_DIM
    for name, arr in (("w1", w1), ("b1", b1), ("w2", w2), ("b2", b2), ("w3", w3), ("b3", b3)):
        if not np.all(np.isfinite(arr)):
            raise ValueError(f"Non-finite weights in {name}")

    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_out = ", ".join(["0.0"] * d_out)

    lua_src = f"""-- Auto-generated by simulation/python/train_director_ppo.py
-- Frozen contract: simulation/docs/STAGE6_CONTRACT.md (Track 6A-1)
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero I/O, zero require, zero GC per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..{d_out}]); copy if retaining.

local M = {{}}

M.OBS_DIM = {d_in}
M.ACT_DIM = {d_out}
M.HIDDEN = {{ {h1}, {h2} }}
M.ACTION_NAMES = {{
    [0] = "BUILD_PRESSURE",
    [1] = "ESCALATE_CREST",
    [2] = "COOP_SYNERGY",
    [3] = "BREATHER_RESPITE",
    [4] = "TRIUMPH_SURGE",
    [5] = "DEFER_BASELINE"
}}
M.METADATA = {_lua_val(metadata, indent=0)}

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

local OBS_DIM = {d_in}
local H1 = {h1}
local H2 = {h2}
local ACT_DIM = {d_out}

-- Row-major weights: W1[H1 x OBS_DIM], W2[H2 x H1], W3[ACT_DIM x H2]
local W1 = {_lua_array_1d(w1)}

local B1 = {_lua_array_1d(b1)}

local W2 = {_lua_array_1d(w2)}

local B2 = {_lua_array_1d(b2)}

local W3 = {_lua_array_1d(w3)}

local B3 = {_lua_array_1d(b3)}

-- Preallocated scratch buffers (zero GC per inference call)
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}

--- Compute raw action logits[1..{d_out}] from 1-based observation table obs[1..{d_in}].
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

--- Masked deterministic greedy action selection.
--- obs: 1-based array[1..{d_in}], mask: optional 1-based array[1..{d_out}] of 0/1 or bool.
--- Returns 0-based action_id (0..{d_out - 1}) and reused logits[1..{d_out}] table.
function M.act(obs, mask)
    local logits = M.forward(obs)
    local bestIdx = nil
    local bestVal = -math.huge
    for i = 1, ACT_DIM do
        local legal = true
        if mask ~= nil then
            local mv = mask[i]
            if mv == 0 or mv == false then
                legal = false
            end
        end
        if legal then
            local v = logits[i]
            if bestIdx == nil or v > bestVal then
                bestVal = v
                bestIdx = i
            end
        end
    end
    if bestIdx == nil then
        return 5, logits
    end
    return bestIdx - 1, logits
end

return M
"""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(lua_src, encoding="utf-8")
    return output_path


def verify_lua_export_parity(
    actor: DirectorActor,
    lua_path: Path,
    num_samples: int = 200,
    seed: int = 9991,
    tol: float = 1e-5,
) -> dict[str, Any]:
    """Verify numerical parity and 200/200 masked argmax match between PyTorch & LuaJIT."""
    rng = np.random.default_rng(seed)
    obs_batch = rng.uniform(-2.0, 2.0, size=(num_samples, OBS_DIM)).astype(np.float32)
    mask_batch = np.ones((num_samples, ACT_DIM), dtype=np.int32)
    for i in range(num_samples):
        if i % 3 == 0:
            mask_batch[i, 1] = 0  # ESCALATE_CREST disabled
        elif i % 3 == 1:
            # Random legal subset with at least 1 valid action
            m = (rng.random(ACT_DIM) > 0.35).astype(np.int32)
            if m.sum() == 0:
                m[int(rng.integers(0, ACT_DIM))] = 1
            mask_batch[i] = m
        # else all legal

    actor.eval()
    with torch.no_grad():
        py_logits = actor(torch.from_numpy(obs_batch)).cpu().numpy()

    py_actions: list[int] = []
    for i in range(num_samples):
        best_a, best_v = 5, -float("inf")
        for a in range(ACT_DIM):
            if mask_batch[i, a] == 1 and float(py_logits[i, a]) > best_v:
                best_v = float(py_logits[i, a])
                best_a = a
        py_actions.append(best_a)

    luajit_exe = discover_luajit_exe()
    payload = {
        "lua_path": str(lua_path.resolve()).replace("\\", "/"),
        "obs": obs_batch.tolist(),
        "masks": mask_batch.tolist(),
    }
    lua_driver = r"""
local json_path = arg[1]
local f = assert(io.open(json_path, "r"))
local raw = f:read("*a")
f:close()
package.path = arg[2] .. "/?.lua;" .. package.path
local json = require("json")
local req = json.decode(raw)
local chunk, err = loadfile(req.lua_path)
assert(chunk, err)
local pol = chunk()
local out = {}
for i = 1, #req.obs do
    local act, logits = pol.act(req.obs[i], req.masks[i])
    local lcopy = {}
    for j = 1, #logits do lcopy[j] = logits[j] end
    out[i] = { action = act, logits = lcopy }
end
io.stdout:write(json.encode(out) .. "\n")
"""
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        in_json = tmp / "parity_in.json"
        driver_lua = tmp / "parity_driver.lua"
        in_json.write_text(json.dumps(payload), encoding="utf-8")
        driver_lua.write_text(lua_driver, encoding="utf-8")
        proc = subprocess.run(
            [luajit_exe, str(driver_lua), str(in_json), str(SIM_DIR / "lua")],
            capture_output=True,
            text=True,
            check=False,
            timeout=30,
        )
        if proc.returncode != 0:
            raise RuntimeError(
                f"LuaJIT parity driver failed (rc={proc.returncode}): {proc.stderr}"
            )
        lua_res = json.loads(proc.stdout.strip())

    max_abs_diff = 0.0
    argmax_matches = 0
    for i in range(num_samples):
        la = int(lua_res[i]["action"])
        ll = np.asarray(lua_res[i]["logits"], dtype=np.float32)
        diff = float(np.max(np.abs(ll - py_logits[i])))
        if diff > max_abs_diff:
            max_abs_diff = diff
        if la == py_actions[i]:
            argmax_matches += 1

    # Also verify pure-Lua policy contains zero forbidden APIs
    src = lua_path.read_text(encoding="utf-8")
    forbidden = [tok for tok in ("ffi", "io.open", "os.execute", "require(") if tok in src]

    passed = (max_abs_diff < tol) and (argmax_matches == num_samples) and (len(forbidden) == 0)
    return {
        "passed": bool(passed),
        "num_samples": int(num_samples),
        "max_abs_diff": float(max_abs_diff),
        "tolerance": float(tol),
        "argmax_matches": int(argmax_matches),
        "argmax_match_rate": float(argmax_matches / num_samples),
        "forbidden_tokens": forbidden,
    }


# =============================================================================
# Evaluation Helpers
# =============================================================================


def _aggregate_eval_records(records: list[dict[str, Any]]) -> dict[str, Any]:
    metric_keys = (
        "drama_score",
        "episode_return",
        "r_tension_arc",
        "r_respite_fairness",
        "r_motif_variety",
        "r_unfair_wipe",
        "r_close_call",
        "contrib_tension_arc",
        "contrib_respite_fairness",
        "contrib_motif_variety",
        "contrib_unfair_wipe",
        "contrib_close_call",
        "tension_arc_score",
        "raw_tension_arc",
        "respite_fairness",
        "raw_respite_fairness",
        "motif_variety_score",
        "motif_entropy",
        "close_call_rate",
        "unfair_wipe_rate",
        "hero_deaths",
        "enemy_kills",
        "intensity_mean",
        "intensity_min",
        "intensity_max",
        "state_transitions",
        "state_switches",
        "motif_switches",
        "avg_dwell_s",
        "avg_state_dwell_s",
        "avg_motif_dwell_s",
        "avg_completed_state_dwell_s",
        "avg_completed_motif_dwell_s",
        "min_state_switch_dwell_s",
        "min_motif_switch_dwell_s",
        "fast_state_switches",
        "fast_motif_switches",
        "emergency_switches",
        "hold_steps",
        "respite_paused_requests",
        "queue_pause_blocked",
        "director_space_blocked_ticks",
        "director_space_rejected_candidates",
        "space_blocked_waves",
    )
    summary: dict[str, Any] = {
        "num_episodes": len(records),
        "cap_violations": int(sum(int(r["metrics"].get("cap_violations", 0)) for r in records)),
        "runtime_errors": int(sum(int(r["metrics"].get("runtime_errors", 0)) for r in records)),
        "illegal_action_fallbacks": int(
            sum(int(r["metrics"].get("illegal_action_fallbacks", 0)) for r in records)
        ),
        "policy_load_count_max": int(
            max((int(r["metrics"].get("policy_load_count", 0)) for r in records), default=0)
        ),
    }
    for k in metric_keys:
        summary[k] = _mean_se([float(r["metrics"].get(k, 0.0)) for r in records])

    # Action, state, and motif distributions across all evaluated episodes
    act_counts = {str(a): 0 for a in range(ACT_DIM)}
    state_counts = {"OPEN": 0, "RISE": 0, "CREST": 0, "DRAIN": 0, "SPACE": 0, "OTHER": 0}
    motif_counts = {"pressure": 0, "crisis": 0, "cooperation": 0, "triumph": 0, "respite": 0}
    total_steps = 0
    danger_steps = 0
    danger_space_steps = 0
    danger_respite_motif_steps = 0
    healthy_steps = 0
    healthy_space_steps = 0
    healthy_respite_motif_steps = 0
    for r in records:
        m = r["metrics"]
        total_steps += int(m.get("steps", 0))
        for k, v in (m.get("action_distribution") or {}).items():
            act_counts[str(k)] = act_counts.get(str(k), 0) + int(v)
        for k, v in (m.get("state_distribution") or {}).items():
            state_counts[str(k)] = state_counts.get(str(k), 0) + int(v)
        for k, v in (m.get("motif_distribution") or {}).items():
            motif_counts[str(k)] = motif_counts.get(str(k), 0) + int(v)
        danger_steps += int(r.get("danger_steps", 0))
        danger_space_steps += int(r.get("danger_space_steps", 0))
        danger_respite_motif_steps += int(r.get("danger_respite_motif_steps", 0))
        healthy_steps += int(r.get("healthy_steps", 0))
        healthy_space_steps += int(r.get("healthy_space_steps", 0))
        healthy_respite_motif_steps += int(r.get("healthy_respite_motif_steps", 0))

    denom = max(1, total_steps)
    summary["total_steps"] = total_steps
    summary["action_distribution"] = {
        ACTION_NAMES[a]: {"count": act_counts[str(a)], "frac": round(act_counts[str(a)] / denom, 6)}
        for a in range(ACT_DIM)
    }
    summary["state_distribution"] = {
        k: {"count": v, "frac": round(v / denom, 6)} for k, v in state_counts.items()
    }
    summary["motif_distribution"] = {
        k: {"count": v, "frac": round(v / denom, 6)} for k, v in motif_counts.items()
    }
    summary["conditional_respite"] = {
        "thresholds": {
            "danger": "avg_hero_hp < 0.55 or max_hero_intensity > 0.65 or overloaded_count >= 2",
            "healthy": "avg_hero_hp > 0.78 and max_hero_intensity <= 0.65 and overloaded_count == 0",
        },
        "pacing_space_rate_danger": round(danger_space_steps / max(1, danger_steps), 6) if danger_steps > 0 else 0.0,
        "pacing_space_rate_healthy": round(healthy_space_steps / max(1, healthy_steps), 6) if healthy_steps > 0 else 0.0,
        "motif_respite_rate_danger": round(danger_respite_motif_steps / max(1, danger_steps), 6) if danger_steps > 0 else 0.0,
        "motif_respite_rate_healthy": round(healthy_respite_motif_steps / max(1, healthy_steps), 6) if healthy_steps > 0 else 0.0,
        "counts": {
            "danger_steps": danger_steps,
            "healthy_steps": healthy_steps,
            "pacing_space_danger_steps": danger_space_steps,
            "pacing_space_healthy_steps": healthy_space_steps,
            "motif_respite_danger_steps": danger_respite_motif_steps,
            "motif_respite_healthy_steps": healthy_respite_motif_steps,
        },
    }
    summary["reinforcement_blocking_semantics"] = (
        "director.lua:559-560 already rejects reinforce candidates during SPACE "
        "(counted in director_space_blocked_ticks / director_space_rejected_candidates); "
        "respite_paused_requests (alias queue_pause_blocked) counts direct manager:queueGroup "
        "calls blocked by the bridge respite guard; space_blocked_waves = "
        "director_space_blocked_ticks + respite_paused_requests."
    )
    summary["per_episode"] = [
        {
            "seed": r["seed"],
            "scenario": r["scenario"],
            "hero_strategy": r["hero_strategy"],
            "outcome": r["outcome"],
            "steps": int(r["metrics"].get("steps", 0)),
            "drama_score": round(float(r["metrics"].get("drama_score", 0.0)), 6),
            "episode_return": round(float(r["metrics"].get("episode_return", 0.0)), 6),
            "r_tension_arc": round(float(r["metrics"].get("r_tension_arc", 0.0)), 6),
            "r_respite_fairness": round(float(r["metrics"].get("r_respite_fairness", 0.0)), 6),
            "r_motif_variety": round(float(r["metrics"].get("r_motif_variety", 0.0)), 6),
            "r_unfair_wipe": round(float(r["metrics"].get("r_unfair_wipe", 0.0)), 6),
            "r_close_call": round(float(r["metrics"].get("r_close_call", 0.0)), 6),
            "tension_arc_score": round(float(r["metrics"].get("tension_arc_score", 0.0)), 6),
            "respite_fairness": round(float(r["metrics"].get("respite_fairness", 0.0)), 6),
            "motif_variety_score": round(float(r["metrics"].get("motif_variety_score", 0.0)), 6),
            "motif_entropy": round(float(r["metrics"].get("motif_entropy", 0.0)), 6),
            "close_call_rate": round(float(r["metrics"].get("close_call_rate", 0.0)), 6),
            "unfair_wipe_rate": round(float(r["metrics"].get("unfair_wipe_rate", 0.0)), 6),
            "hero_deaths": int(r["metrics"].get("hero_deaths", 0)),
            "enemy_kills": int(r["metrics"].get("enemy_kills", 0)),
            "motif_switches": int(r["metrics"].get("motif_switches", 0)),
            "state_switches": int(r["metrics"].get("state_switches", r["metrics"].get("state_transitions", 0))),
            "avg_dwell_s": round(float(r["metrics"].get("avg_dwell_s", 0.0)), 6),
            "avg_state_dwell_s": round(float(r["metrics"].get("avg_state_dwell_s", 0.0)), 6),
            "avg_motif_dwell_s": round(float(r["metrics"].get("avg_motif_dwell_s", 0.0)), 6),
            "fast_state_switches": int(r["metrics"].get("fast_state_switches", 0)),
            "fast_motif_switches": int(r["metrics"].get("fast_motif_switches", 0)),
            "emergency_switches": int(r["metrics"].get("emergency_switches", 0)),
            "respite_paused_requests": int(r["metrics"].get("respite_paused_requests", 0)),
            "director_space_blocked_ticks": int(r["metrics"].get("director_space_blocked_ticks", 0)),
            "space_blocked_waves": int(r["metrics"].get("space_blocked_waves", 0)),
            "runtime_errors": int(r["metrics"].get("runtime_errors", 0)),
            "cap_violations": int(r["metrics"].get("cap_violations", 0)),
        }
        for r in records
    ]
    return summary


PAIRED_METRICS = (
    "drama_score",
    "episode_return",
    "r_tension_arc",
    "r_respite_fairness",
    "r_motif_variety",
    "r_unfair_wipe",
    "r_close_call",
    "tension_arc_score",
    "respite_fairness",
    "motif_variety_score",
    "motif_entropy",
    "close_call_rate",
    "unfair_wipe_rate",
    "hero_deaths",
    "enemy_kills",
    "motif_switches",
    "state_switches",
    "avg_dwell_s",
    "avg_state_dwell_s",
    "avg_motif_dwell_s",
    "fast_state_switches",
    "fast_motif_switches",
    "space_blocked_waves",
)


def _compute_paired_comparison(
    cand: Mapping[str, Any], base: Mapping[str, Any]
) -> tuple[dict[str, Any], dict[str, Any]]:
    deltas = {
        k: _paired_delta_se(
            [float(e[k]) for e in cand["per_episode"]],
            [float(e[k]) for e in base["per_episode"]],
        )
        for k in PAIRED_METRICS
    }
    c_arc = 0.35 * deltas["r_tension_arc"]["mean"]
    c_resp = 0.25 * deltas["r_respite_fairness"]["mean"]
    c_motif = 0.25 * deltas["r_motif_variety"]["mean"]
    c_wipe = -0.30 * deltas["r_unfair_wipe"]["mean"]
    c_close = 0.15 * deltas["r_close_call"]["mean"]
    total_d = deltas["drama_score"]["mean"]
    motif_share = (c_motif / total_d) if abs(total_d) > 1e-9 else 0.0
    contributions = {
        "delta_contrib_tension_arc": round(c_arc, 6),
        "delta_contrib_respite_fairness": round(c_resp, 6),
        "delta_contrib_motif_variety": round(c_motif, 6),
        "delta_contrib_unfair_wipe": round(c_wipe, 6),
        "delta_contrib_close_call": round(c_close, 6),
        "sum_delta_contrib": round(c_arc + c_resp + c_motif + c_wipe + c_close, 6),
        "delta_drama_score": round(total_d, 6),
        "motif_variety_share_of_delta": round(motif_share, 6),
    }
    return deltas, contributions


def evaluate_policy_on_schedule(
    env: WinterCoopDirectorEnv,
    schedule: list[dict[str, Any]],
    mode: str,
    actor: DirectorActor | None = None,
    policy_path: Path | None = None,
    max_steps: int = MAX_STEPS_DEFAULT,
    decision_dt: float = DECISION_DT_DEFAULT,
    hero_mode: str = "scripted",
) -> dict[str, Any]:
    """Evaluate baseline / trained_ppo_py / trained_director_lua on a fixed episode schedule."""
    records: list[dict[str, Any]] = []
    if actor is not None:
        actor.eval()
    for item in schedule:
        obs, info = env.reset(
            seed=item["seed"],
            options={
                "scenario": item["scenario"],
                "hero_strategy": item["hero_strategy"],
                "hero_mode": hero_mode,
                "mode": mode,
                "policy_path": str(policy_path.resolve()).replace("\\", "/") if policy_path else None,
                "max_steps": max_steps,
                "decision_dt": decision_dt,
            },
        )
        mask = info["action_mask"]
        done = False
        danger_steps = 0
        danger_space_steps = 0
        danger_respite_motif_steps = 0
        healthy_steps = 0
        healthy_space_steps = 0
        healthy_respite_motif_steps = 0
        outcome = info.get("outcome", "running")
        metrics = info.get("metrics", {})
        while not done:
            if mode == "external":
                assert actor is not None
                act = actor.act_greedy(obs, mask)
            else:
                act = 5
            obs, _rew, term, trunc, info = env.step(act)
            mask = info["action_mask"]
            parts = info.get("reward_parts", {})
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
            done = term or trunc
            outcome = info["outcome"]
            metrics = info["metrics"]

        records.append(
            {
                "seed": item["seed"],
                "scenario": item["scenario"],
                "hero_strategy": item["hero_strategy"],
                "outcome": outcome,
                "metrics": metrics,
                "danger_steps": danger_steps,
                "danger_space_steps": danger_space_steps,
                "danger_respite_motif_steps": danger_respite_motif_steps,
                "healthy_steps": healthy_steps,
                "healthy_space_steps": healthy_space_steps,
                "healthy_respite_motif_steps": healthy_respite_motif_steps,
            }
        )
    return _aggregate_eval_records(records)


def _sample_train_task(py_rng: random.Random) -> tuple[int, dict[str, Any]]:
    seed = py_rng.randint(100, 2999)
    scenario = py_rng.choice(ENCOUNTERS)
    hero_strategy = py_rng.choice(HERO_STRATEGIES)
    return seed, {
        "scenario": scenario,
        "hero_strategy": hero_strategy,
        "mode": "external",
    }


# =============================================================================
# Main PPO Training Pipeline
# =============================================================================


def train_ppo(args: argparse.Namespace) -> dict[str, Any]:
    set_global_seed(args.seed)
    py_rng = random.Random(args.seed)
    device = torch.device("cpu")

    actor = DirectorActor().to(device)
    critic = DirectorCritic().to(device)
    optimizer = torch.optim.Adam(
        list(actor.parameters()) + list(critic.parameters()),
        lr=args.lr,
        eps=1e-5,
    )

    pool = ParallelDirectorPool(
        num_workers=args.num_workers,
        mode="external",
        max_steps=args.max_steps,
        decision_dt=args.decision_dt,
        hero_mode=args.hero_mode,
    )
    eval_env = WinterCoopDirectorEnv(
        mode="external",
        max_steps=args.max_steps,
        decision_dt=args.decision_dt,
        hero_mode=args.hero_mode,
    )

    val_schedule = build_eval_schedule(VAL_SEEDS)
    test_schedule = build_eval_schedule(TEST_SEEDS)

    n_w = args.num_workers
    t_steps = args.steps_per_update
    total_env_steps = 0
    best_val_score = -float("inf")
    best_update = 0
    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}

    history: list[dict[str, Any]] = []
    lr_schedule: list[dict[str, Any]] = []
    eval_history: list[dict[str, Any]] = []
    t_start = time.time()

    try:
        # Initial baseline reference on validation seeds
        val_base = evaluate_policy_on_schedule(
            eval_env, val_schedule, mode="baseline",
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        eval_history.append(
            {
                "update": 0,
                "label": "baseline_val",
                "elapsed_s": round(time.time() - t_start, 2),
                "drama_score": val_base["drama_score"]["mean"],
                "r_tension_arc": val_base["r_tension_arc"]["mean"],
                "r_respite_fairness": val_base["r_respite_fairness"]["mean"],
                "r_motif_variety": val_base["r_motif_variety"]["mean"],
                "r_close_call": val_base["r_close_call"]["mean"],
                "unfair_wipe_rate": val_base["unfair_wipe_rate"]["mean"],
                "motif_switches": val_base["motif_switches"]["mean"],
                "state_switches": val_base["state_switches"]["mean"],
                "avg_dwell_s": val_base["avg_dwell_s"]["mean"],
                "space_blocked_waves": val_base["space_blocked_waves"]["mean"],
            }
        )
        print(
            f"[VAL BASELINE seeds={VAL_SEEDS[0]}..{VAL_SEEDS[-1]}] "
            f"drama={val_base['drama_score']['mean']:+.4f} "
            f"rArc={val_base['r_tension_arc']['mean']:+.4f} "
            f"rResp={val_base['r_respite_fairness']['mean']:+.4f} "
            f"rMot={val_base['r_motif_variety']['mean']:+.4f} "
            f"mSw={val_base['motif_switches']['mean']:.2f} "
            f"dwell={val_base['avg_dwell_s']['mean']:.2f}s "
            f"spBlk={val_base['space_blocked_waves']['mean']:.1f} "
            f"wipe={val_base['unfair_wipe_rate']['mean']:.3f}",
            flush=True,
        )

        init_seeds, init_opts = [], []
        for _ in range(n_w):
            sd, op = _sample_train_task(py_rng)
            init_seeds.append(sd)
            init_opts.append(op)
        obs, mask, _ = pool.reset_all(init_seeds, init_opts)

        # Rollout buffers [T, N, ...]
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
            lr_schedule.append(
                {
                    "update": int(upd),
                    "lr": round(float(cur_lr), 8),
                    "ent_coef": round(float(cur_ent), 8),
                }
            )

            ep_dramas: list[float] = []
            ep_wipes: list[float] = []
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

                next_obs, next_mask, rews, terms, truncs, infos = pool.step_all(actions)
                buf_rew[t] = rews
                total_env_steps += n_w

                for i in range(n_w):
                    is_done = bool(terms[i] or truncs[i])
                    buf_done[t, i] = 1.0 if is_done else 0.0
                    if is_done:
                        m = infos[i].get("metrics", {})
                        ep_dramas.append(float(m.get("drama_score", 0.0)))
                        ep_wipes.append(float(m.get("unfair_wipe_rate", 0.0)))
                        ep_errors += int(m.get("runtime_errors", 0))
                        if truncs[i]:
                            with torch.no_grad():
                                bo = torch.from_numpy(next_obs[i]).unsqueeze(0).to(device)
                                buf_boot[t, i] = float(critic(bo).item())
                        else:
                            buf_boot[t, i] = 0.0
                        ns, nopt = _sample_train_task(py_rng)
                        ro, rinfo = pool.reset_one(i, ns, nopt)
                        next_obs[i] = ro
                        next_mask[i] = rinfo["action_mask"]
                    else:
                        buf_boot[t, i] = 0.0

                obs = next_obs
                mask = next_mask

            # Compute GAE advantages & returns with exact truncation bootstrap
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

            # Flatten batch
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
            active_fracs, actor_gns, critic_gns = [], [], []
            for _ep in range(args.ppo_epochs):
                np.random.shuffle(indices)
                for start in range(0, batch_size, args.minibatch_size):
                    mb = indices[start : start + args.minibatch_size]
                    mb_t = torch.from_numpy(mb).long()
                    dist = actor.masked_dist(b_obs[mb_t], b_mask[mb_t])
                    new_logp = dist.log_prob(b_act[mb_t])
                    log_ratio = new_logp - b_old_logp[mb_t]
                    ratio = torch.exp(torch.clamp(log_ratio, -10.0, 10.0))

                    surr1 = ratio * b_adv[mb_t]
                    surr2 = torch.clamp(ratio, 1.0 - args.clip_eps, 1.0 + args.clip_eps) * b_adv[mb_t]
                    # Compute actor loss, entropy, and KL strictly over unlocked decision steps
                    # (>1 legal action) so dwell-locked DEFER holds do not dilute gradients/entropy.
                    multi_valid = b_mask[mb_t].sum(dim=-1) > 1.5
                    active_fracs.append(float(multi_valid.float().mean().item()))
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
                    # Independent gradient clipping for actor and critic (m2)
                    actor_gn = float(
                        nn.utils.clip_grad_norm_(actor.parameters(), max_norm=GRAD_CLIP_MAX_NORM).item()
                    )
                    critic_gn = float(
                        nn.utils.clip_grad_norm_(critic.parameters(), max_norm=GRAD_CLIP_MAX_NORM).item()
                    )
                    optimizer.step()

                    pg_losses.append(float(pg_loss.item()))
                    vf_losses.append(float(vf_loss.item()))
                    ent_vals.append(float(entropy.item()))
                    kl_vals.append(float(approx_kl.item()))
                    actor_gns.append(actor_gn)
                    critic_gns.append(critic_gn)

            rec: dict[str, Any] = {
                "update": upd,
                "env_steps": total_env_steps,
                "elapsed_s": round(time.time() - t_start, 2),
                "lr": round(cur_lr, 8),
                "ent_coef": round(cur_ent, 8),
                "train_step_reward": round(float(np.mean(buf_rew)), 5),
                "train_ep_drama": round(float(np.mean(ep_dramas)), 5) if ep_dramas else 0.0,
                "train_ep_wipe": round(float(np.mean(ep_wipes)), 4) if ep_wipes else 0.0,
                "pg_loss": round(float(np.mean(pg_losses)), 5),
                "vf_loss": round(float(np.mean(vf_losses)), 5),
                "entropy": round(float(np.mean(ent_vals)), 5),
                "approx_kl": round(float(np.mean(kl_vals)), 5),
                "active_decision_frac": round(float(np.mean(active_fracs)), 5),
                "actor_grad_norm": round(float(np.mean(actor_gns)), 5),
                "critic_grad_norm": round(float(np.mean(critic_gns)), 5),
                "train_runtime_errors": ep_errors,
            }

            if upd == 1 or upd % args.eval_every == 0 or upd == args.updates:
                val_res = evaluate_policy_on_schedule(
                    eval_env,
                    val_schedule,
                    mode="external",
                    actor=actor,
                    max_steps=args.max_steps,
                    decision_dt=args.decision_dt,
                    hero_mode=args.hero_mode,
                )
                val_drama = float(val_res["drama_score"]["mean"])
                val_wipe = float(val_res["unfair_wipe_rate"]["mean"])
                val_score = val_drama - 0.10 * val_wipe
                is_new_best = val_score > best_val_score
                if is_new_best:
                    best_val_score = val_score
                    best_update = upd
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                rec["val_drama_score"] = val_drama
                rec["val_r_tension_arc"] = val_res["r_tension_arc"]["mean"]
                rec["val_r_respite_fairness"] = val_res["r_respite_fairness"]["mean"]
                rec["val_r_motif_variety"] = val_res["r_motif_variety"]["mean"]
                rec["val_r_close_call"] = val_res["r_close_call"]["mean"]
                rec["val_tension_arc_score"] = val_res["tension_arc_score"]["mean"]
                rec["val_respite_fairness"] = val_res["respite_fairness"]["mean"]
                rec["val_motif_entropy"] = val_res["motif_entropy"]["mean"]
                rec["val_close_call_rate"] = val_res["close_call_rate"]["mean"]
                rec["val_unfair_wipe_rate"] = val_wipe
                rec["val_motif_switches"] = val_res["motif_switches"]["mean"]
                rec["val_state_switches"] = val_res["state_switches"]["mean"]
                rec["val_avg_dwell_s"] = val_res["avg_dwell_s"]["mean"]
                eval_history.append(
                    {
                        "update": int(upd),
                        "label": "ppo_val",
                        "elapsed_s": rec["elapsed_s"],
                        "drama_score": val_drama,
                        "val_score": round(val_score, 6),
                        "is_best": bool(is_new_best),
                        "r_tension_arc": val_res["r_tension_arc"]["mean"],
                        "r_respite_fairness": val_res["r_respite_fairness"]["mean"],
                        "r_motif_variety": val_res["r_motif_variety"]["mean"],
                        "r_close_call": val_res["r_close_call"]["mean"],
                        "unfair_wipe_rate": val_wipe,
                        "motif_switches": val_res["motif_switches"]["mean"],
                        "state_switches": val_res["state_switches"]["mean"],
                        "avg_dwell_s": val_res["avg_dwell_s"]["mean"],
                        "fast_motif_switches": val_res["fast_motif_switches"]["mean"],
                        "space_blocked_waves": val_res["space_blocked_waves"]["mean"],
                        "action_distribution": val_res["action_distribution"],
                    }
                )
                print(
                    f"[UPD {upd:02d}/{args.updates}] {rec['elapsed_s']:5.1f}s "
                    f"r={rec['train_step_reward']:+.3f} ent={rec['entropy']:.3f} kl={rec['approx_kl']:.4f} "
                    f"gn=({rec['actor_grad_norm']:.2f},{rec['critic_grad_norm']:.2f}) "
                    f"| VAL drama={val_drama:+.4f} rArc={val_res['r_tension_arc']['mean']:+.3f} "
                    f"rResp={val_res['r_respite_fairness']['mean']:+.3f} rMot={val_res['r_motif_variety']['mean']:+.3f} "
                    f"mSw={val_res['motif_switches']['mean']:.2f} dwell={val_res['avg_dwell_s']['mean']:.2f}s "
                    f"wipe={val_wipe:.2f} (best@{best_update}={best_val_score:+.4f})",
                    flush=True,
                )
            elif upd % 5 == 0:
                print(
                    f"[UPD {upd:02d}/{args.updates}] {rec['elapsed_s']:5.1f}s "
                    f"r={rec['train_step_reward']:+.3f} ep_drama={rec['train_ep_drama']:+.3f} "
                    f"pg={rec['pg_loss']:+.4f} vf={rec['vf_loss']:.4f} ent={rec['entropy']:.3f} "
                    f"kl={rec['approx_kl']:.4f} af={rec['active_decision_frac']:.2f} "
                    f"gn=({rec['actor_grad_norm']:.2f},{rec['critic_grad_norm']:.2f})",
                    flush=True,
                )

            history.append(rec)

        # Save best checkpoint
        ckpt_path = Path(args.checkpoint_out)
        ckpt_path.parent.mkdir(parents=True, exist_ok=True)
        actor.load_state_dict(best_actor_sd)
        critic.load_state_dict(best_critic_sd)
        torch.save(
            {
                "algorithm": "PPO_MASKED_DIRECTOR_V2",
                "version": "v2_dwell_gated",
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
                "actor_state_dict": best_actor_sd,
                "critic_state_dict": best_critic_sd,
            },
            ckpt_path,
        )

        # Export best actor to zero-dependency pure Lua
        export_meta = {
            "algorithm": "PPO_MASKED_DIRECTOR_V2",
            "version": "v2_dwell_gated",
            "seed": int(args.seed),
            "updates": int(args.updates),
            "best_update": int(best_update),
            "best_val_score": round(float(best_val_score), 6),
            "total_env_steps": int(total_env_steps),
            "decision_dt": float(args.decision_dt),
            "min_state_dwell_s": float(MIN_STATE_DWELL_S),
            "separate_grad_clip": True,
            "grad_clip_max_norm": float(GRAD_CLIP_MAX_NORM),
            "max_steps": int(args.max_steps),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN_DIM, HIDDEN_DIM],
            "encounters": list(ENCOUNTERS),
            "hero_strategies": list(HERO_STRATEGIES),
        }
        export_path = export_director_actor_lua(
            best_actor_sd,
            Path(args.export_lua_out),
            export_meta,
        )

        # Verify numerical parity between PyTorch actor and exported pure LuaJIT module
        parity = verify_lua_export_parity(actor, export_path, num_samples=200, seed=9991, tol=1e-5)
        print(
            f"[EXPORT PARITY] passed={parity['passed']} max_abs_diff={parity['max_abs_diff']:.3e} "
            f"argmax={parity['argmax_matches']}/{parity['num_samples']} forbidden={parity['forbidden_tokens']}",
            flush=True,
        )
        if not parity["passed"]:
            raise RuntimeError(f"Lua export parity failed: {parity}")

        # Strictly disjoint unseen-seed evaluation (6100..6115, 16 paired episodes)
        print(f"[EVAL] Running strictly disjoint unseen test seeds {TEST_SEEDS[0]}..{TEST_SEEDS[-1]}...", flush=True)
        test_baseline = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="baseline",
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        test_py = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="external", actor=actor,
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        test_lua = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="lua_policy", policy_path=export_path,
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )

        deltas_lua_vs_base, contribs_lua_vs_base = _compute_paired_comparison(test_lua, test_baseline)
        deltas_py_vs_base, contribs_py_vs_base = _compute_paired_comparison(test_py, test_baseline)
        py_lua_drama_diff = max(
            abs(a["drama_score"] - b["drama_score"])
            for a, b in zip(test_py["per_episode"], test_lua["per_episode"])
        )

        report: dict[str, Any] = {
            "track": "6A-1_ai_director_ppo_v2",
            "contract": "simulation/docs/STAGE6_CONTRACT.md",
            "algorithm": "PPO_MASKED_DIRECTOR_V2",
            "version": "v2_dwell_gated",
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
                "separate_grad_clip": True,
                "grad_clip_max_norm": float(GRAD_CLIP_MAX_NORM),
                "masked_active_step_actor_loss": True,
                "lr_start": float(args.lr),
                "lr_end": float(args.lr_end),
                "ent_coef_start": float(args.ent_coef),
                "ent_coef_end": float(args.ent_coef_end),
                "vf_coef": float(args.vf_coef),
                "ppo_epochs": int(args.ppo_epochs),
                "minibatch_size": int(args.minibatch_size),
                "hero_mode": str(args.hero_mode),
            },
            "training_wall_s": round(time.time() - t_start, 2),
            "best_update": int(best_update),
            "best_val_score": round(float(best_val_score), 6),
            "seed_splits": {
                "train": [100, 2999],
                "val": list(VAL_SEEDS),
                "test_unseen": list(TEST_SEEDS),
                "encounters": list(ENCOUNTERS),
                "hero_strategies": list(HERO_STRATEGIES),
            },
            "artifacts": {
                "checkpoint_pt": str(ckpt_path.resolve().relative_to(REPO_ROOT)).replace("\\", "/"),
                "exported_lua": str(export_path.resolve().relative_to(REPO_ROOT)).replace("\\", "/"),
            },
            "export_parity": parity,
            "py_vs_lua_max_episode_drama_diff": round(float(py_lua_drama_diff), 6),
            "val_baseline": val_base,
            "unseen_test_eval": {
                "baseline": test_baseline,
                "trained_ppo_py": test_py,
                "trained_director_lua": test_lua,
                "paired_delta_lua_vs_baseline": deltas_lua_vs_base,
                "paired_delta_py_vs_baseline": deltas_py_vs_base,
                "delta_contributions_lua_vs_baseline": contribs_lua_vs_base,
                "delta_contributions_py_vs_baseline": contribs_py_vs_base,
            },
            "lr_schedule": lr_schedule,
            "eval_history": eval_history,
            "training_history": history,
        }

        _assert_finite(report)
        metrics_path = Path(args.metrics_out)
        metrics_path.parent.mkdir(parents=True, exist_ok=True)
        metrics_path.write_text(json.dumps(report, indent=2), encoding="utf-8")

        print(
            f"[DONE] Saved metrics -> {metrics_path} (wall={report['training_wall_s']:.1f}s)\n"
            f"  UNSEEN BASELINE : drama={test_baseline['drama_score']['mean']:+.4f} +- {test_baseline['drama_score']['se']:.4f} | "
            f"rArc={test_baseline['r_tension_arc']['mean']:+.4f} | rResp={test_baseline['r_respite_fairness']['mean']:+.4f} | "
            f"rMot={test_baseline['r_motif_variety']['mean']:+.4f} | mSw={test_baseline['motif_switches']['mean']:.2f} | "
            f"sSw={test_baseline['state_switches']['mean']:.2f} | dwell={test_baseline['avg_dwell_s']['mean']:.2f}s | "
            f"spBlk={test_baseline['space_blocked_waves']['mean']:.1f} | wipe={test_baseline['unfair_wipe_rate']['mean']:.3f} | "
            f"err={test_baseline['runtime_errors']} | cap={test_baseline['cap_violations']}\n"
            f"  UNSEEN PPO (PY) : drama={test_py['drama_score']['mean']:+.4f} +- {test_py['drama_score']['se']:.4f} | "
            f"rArc={test_py['r_tension_arc']['mean']:+.4f} | rResp={test_py['r_respite_fairness']['mean']:+.4f} | "
            f"rMot={test_py['r_motif_variety']['mean']:+.4f} | mSw={test_py['motif_switches']['mean']:.2f} | "
            f"sSw={test_py['state_switches']['mean']:.2f} | dwell={test_py['avg_dwell_s']['mean']:.2f}s | "
            f"spBlk={test_py['space_blocked_waves']['mean']:.1f} | wipe={test_py['unfair_wipe_rate']['mean']:.3f} | "
            f"err={test_py['runtime_errors']} | cap={test_py['cap_violations']}\n"
            f"  UNSEEN PPO (LUA): drama={test_lua['drama_score']['mean']:+.4f} +- {test_lua['drama_score']['se']:.4f} | "
            f"rArc={test_lua['r_tension_arc']['mean']:+.4f} | rResp={test_lua['r_respite_fairness']['mean']:+.4f} | "
            f"rMot={test_lua['r_motif_variety']['mean']:+.4f} | mSw={test_lua['motif_switches']['mean']:.2f} | "
            f"sSw={test_lua['state_switches']['mean']:.2f} | dwell={test_lua['avg_dwell_s']['mean']:.2f}s | "
            f"spBlk={test_lua['space_blocked_waves']['mean']:.1f} | wipe={test_lua['unfair_wipe_rate']['mean']:.3f} | "
            f"err={test_lua['runtime_errors']} | cap={test_lua['cap_violations']} | loads={test_lua['policy_load_count_max']}\n"
            f"  PAIRED DELTA (LUA-BASE): drama={deltas_lua_vs_base['drama_score']['mean']:+.4f} +- {deltas_lua_vs_base['drama_score']['se']:.4f}, "
            f"rArc={deltas_lua_vs_base['r_tension_arc']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_tension_arc']:+.4f}), "
            f"rResp={deltas_lua_vs_base['r_respite_fairness']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_respite_fairness']:+.4f}), "
            f"rMot={deltas_lua_vs_base['r_motif_variety']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_motif_variety']:+.4f}, "
            f"share={contribs_lua_vs_base['motif_variety_share_of_delta']*100:.1f}%), "
            f"rClose={deltas_lua_vs_base['r_close_call']['mean']:+.4f}, "
            f"mSw={deltas_lua_vs_base['motif_switches']['mean']:+.2f}, "
            f"sSw={deltas_lua_vs_base['state_switches']['mean']:+.2f}, "
            f"wipe={deltas_lua_vs_base['unfair_wipe_rate']['mean']:+.4f} | "
            f"py_vs_lua_max_drama_diff={py_lua_drama_diff:.6f}",
            flush=True,
        )
        return report
    finally:
        pool.close()
        eval_env.close()


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Train AI Director Dramaturgy & Pacing PPO (Track 6A-1)")
    p.add_argument("--seed", type=int, default=601)
    p.add_argument("--updates", type=int, default=50)
    p.add_argument("--num-workers", type=int, default=6)
    p.add_argument("--steps-per-update", type=int, default=66)
    p.add_argument("--max-steps", type=int, default=MAX_STEPS_DEFAULT)
    p.add_argument("--decision-dt", type=float, default=DECISION_DT_DEFAULT)
    p.add_argument("--hero-mode", type=str, default="scripted", choices=("scripted", "lua_policy"))
    p.add_argument("--gamma", type=float, default=0.96)
    p.add_argument("--gae-lambda", type=float, default=0.95)
    p.add_argument("--clip-eps", type=float, default=0.2)
    p.add_argument("--lr", type=float, default=1.5e-3)
    p.add_argument("--lr-end", type=float, default=3e-4)
    p.add_argument("--ent-coef", type=float, default=0.04)
    p.add_argument("--ent-coef-end", type=float, default=0.005)
    p.add_argument("--vf-coef", type=float, default=0.5)
    p.add_argument("--ppo-epochs", type=int, default=4)
    p.add_argument("--minibatch-size", type=int, default=64)
    p.add_argument("--eval-every", type=int, default=5)
    p.add_argument("--eval-only", action="store_true")
    p.add_argument("--checkpoint-out", type=str, default=str(DEFAULT_CKPT))
    p.add_argument("--export-lua-out", type=str, default=str(DEFAULT_EXPORT_LUA))
    p.add_argument("--metrics-out", type=str, default=str(DEFAULT_METRICS_JSON))
    return p.parse_args()


def eval_only(args: argparse.Namespace) -> dict[str, Any]:
    ckpt_path = Path(args.checkpoint_out)
    export_path = Path(args.export_lua_out)
    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=False)
    actor = DirectorActor()
    actor.load_state_dict(ckpt["actor_state_dict"])
    actor.eval()

    parity = verify_lua_export_parity(actor, export_path, num_samples=200, seed=9991, tol=1e-5)
    print(
        f"[EXPORT PARITY] passed={parity['passed']} max_abs_diff={parity['max_abs_diff']:.3e} "
        f"argmax={parity['argmax_matches']}/{parity['num_samples']} forbidden={parity['forbidden_tokens']}",
        flush=True,
    )
    if not parity["passed"]:
        raise RuntimeError(f"Lua export parity failed: {parity}")

    eval_env = WinterCoopDirectorEnv(
        mode="external",
        max_steps=args.max_steps,
        decision_dt=args.decision_dt,
        hero_mode=args.hero_mode,
    )
    try:
        val_schedule = build_eval_schedule(VAL_SEEDS)
        test_schedule = build_eval_schedule(TEST_SEEDS)
        val_base = evaluate_policy_on_schedule(
            eval_env, val_schedule, mode="baseline",
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        print(f"[EVAL] Running strictly disjoint unseen test seeds {TEST_SEEDS[0]}..{TEST_SEEDS[-1]}...", flush=True)
        test_baseline = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="baseline",
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        test_py = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="external", actor=actor,
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
        test_lua = evaluate_policy_on_schedule(
            eval_env, test_schedule, mode="lua_policy", policy_path=export_path,
            max_steps=args.max_steps, decision_dt=args.decision_dt, hero_mode=args.hero_mode,
        )
    finally:
        eval_env.close()

    deltas_lua_vs_base, contribs_lua_vs_base = _compute_paired_comparison(test_lua, test_baseline)
    deltas_py_vs_base, contribs_py_vs_base = _compute_paired_comparison(test_py, test_baseline)
    py_lua_drama_diff = max(
        abs(a["drama_score"] - b["drama_score"])
        for a, b in zip(test_py["per_episode"], test_lua["per_episode"])
    )
    report: dict[str, Any] = {
        "track": "6A-1_ai_director_ppo_v2",
        "contract": "simulation/docs/STAGE6_CONTRACT.md",
        "algorithm": str(ckpt.get("algorithm", "PPO_MASKED_DIRECTOR_V2")),
        "version": "v2_dwell_gated",
        "architecture": {"obs_dim": OBS_DIM, "hidden": [HIDDEN_DIM, HIDDEN_DIM], "act_dim": ACT_DIM, "activation": "tanh"},
        "seed": int(ckpt.get("seed", args.seed)),
        "hyperparams": {
            "updates": int(ckpt.get("updates", args.updates)),
            "num_workers": int(args.num_workers),
            "steps_per_update": int(args.steps_per_update),
            "total_env_steps": int(ckpt.get("total_env_steps", 0)),
            "decision_dt": float(args.decision_dt),
            "min_state_dwell_s": float(MIN_STATE_DWELL_S),
            "max_steps": int(args.max_steps),
            "gamma": float(ckpt.get("gamma", args.gamma)),
            "gae_lambda": float(ckpt.get("gae_lambda", args.gae_lambda)),
            "clip_eps": float(ckpt.get("clip_eps", args.clip_eps)),
            "separate_grad_clip": True,
            "grad_clip_max_norm": float(GRAD_CLIP_MAX_NORM),
            "hero_mode": str(args.hero_mode),
        },
        "best_update": int(ckpt.get("best_update", 0)),
        "best_val_score": round(float(ckpt.get("best_val_score", 0.0)), 6),
        "seed_splits": {
            "train": [100, 2999],
            "val": list(VAL_SEEDS),
            "test_unseen": list(TEST_SEEDS),
            "encounters": list(ENCOUNTERS),
            "hero_strategies": list(HERO_STRATEGIES),
        },
        "artifacts": {
            "checkpoint_pt": str(ckpt_path.resolve().relative_to(REPO_ROOT)).replace("\\", "/"),
            "exported_lua": str(export_path.resolve().relative_to(REPO_ROOT)).replace("\\", "/"),
        },
        "export_parity": parity,
        "py_vs_lua_max_episode_drama_diff": round(float(py_lua_drama_diff), 6),
        "val_baseline": val_base,
        "unseen_test_eval": {
            "baseline": test_baseline,
            "trained_ppo_py": test_py,
            "trained_director_lua": test_lua,
            "paired_delta_lua_vs_baseline": deltas_lua_vs_base,
            "paired_delta_py_vs_baseline": deltas_py_vs_base,
            "delta_contributions_lua_vs_baseline": contribs_lua_vs_base,
            "delta_contributions_py_vs_baseline": contribs_py_vs_base,
        },
    }
    _assert_finite(report)
    metrics_path = Path(args.metrics_out)
    metrics_path.parent.mkdir(parents=True, exist_ok=True)
    metrics_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(
        f"[DONE] Saved metrics -> {metrics_path}\n"
        f"  UNSEEN BASELINE : drama={test_baseline['drama_score']['mean']:+.4f} +- {test_baseline['drama_score']['se']:.4f} | "
        f"rArc={test_baseline['r_tension_arc']['mean']:+.4f} | rResp={test_baseline['r_respite_fairness']['mean']:+.4f} | "
        f"rMot={test_baseline['r_motif_variety']['mean']:+.4f} | mSw={test_baseline['motif_switches']['mean']:.2f} | "
        f"sSw={test_baseline['state_switches']['mean']:.2f} | dwell={test_baseline['avg_dwell_s']['mean']:.2f}s | "
        f"spBlk={test_baseline['space_blocked_waves']['mean']:.1f} | wipe={test_baseline['unfair_wipe_rate']['mean']:.3f} | "
        f"err={test_baseline['runtime_errors']} | cap={test_baseline['cap_violations']}\n"
        f"  UNSEEN PPO (PY) : drama={test_py['drama_score']['mean']:+.4f} +- {test_py['drama_score']['se']:.4f} | "
        f"rArc={test_py['r_tension_arc']['mean']:+.4f} | rResp={test_py['r_respite_fairness']['mean']:+.4f} | "
        f"rMot={test_py['r_motif_variety']['mean']:+.4f} | mSw={test_py['motif_switches']['mean']:.2f} | "
        f"sSw={test_py['state_switches']['mean']:.2f} | dwell={test_py['avg_dwell_s']['mean']:.2f}s | "
        f"spBlk={test_py['space_blocked_waves']['mean']:.1f} | wipe={test_py['unfair_wipe_rate']['mean']:.3f} | "
        f"err={test_py['runtime_errors']} | cap={test_py['cap_violations']}\n"
        f"  UNSEEN PPO (LUA): drama={test_lua['drama_score']['mean']:+.4f} +- {test_lua['drama_score']['se']:.4f} | "
        f"rArc={test_lua['r_tension_arc']['mean']:+.4f} | rResp={test_lua['r_respite_fairness']['mean']:+.4f} | "
        f"rMot={test_lua['r_motif_variety']['mean']:+.4f} | mSw={test_lua['motif_switches']['mean']:.2f} | "
        f"sSw={test_lua['state_switches']['mean']:.2f} | dwell={test_lua['avg_dwell_s']['mean']:.2f}s | "
        f"spBlk={test_lua['space_blocked_waves']['mean']:.1f} | wipe={test_lua['unfair_wipe_rate']['mean']:.3f} | "
        f"err={test_lua['runtime_errors']} | cap={test_lua['cap_violations']} | loads={test_lua['policy_load_count_max']}\n"
        f"  PAIRED DELTA (LUA-BASE): drama={deltas_lua_vs_base['drama_score']['mean']:+.4f} +- {deltas_lua_vs_base['drama_score']['se']:.4f}, "
        f"rArc={deltas_lua_vs_base['r_tension_arc']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_tension_arc']:+.4f}), "
        f"rResp={deltas_lua_vs_base['r_respite_fairness']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_respite_fairness']:+.4f}), "
        f"rMot={deltas_lua_vs_base['r_motif_variety']['mean']:+.4f} ({contribs_lua_vs_base['delta_contrib_motif_variety']:+.4f}, "
        f"share={contribs_lua_vs_base['motif_variety_share_of_delta']*100:.1f}%), "
        f"mSw={deltas_lua_vs_base['motif_switches']['mean']:+.2f}, "
        f"sSw={deltas_lua_vs_base['state_switches']['mean']:+.2f}, "
        f"wipe={deltas_lua_vs_base['unfair_wipe_rate']['mean']:+.4f} | "
        f"py_vs_lua_max_drama_diff={py_lua_drama_diff:.6f}",
        flush=True,
    )
    return report


if __name__ == "__main__":
    _args = parse_args()
    if _args.eval_only:
        eval_only(_args)
    else:
        train_ppo(_args)
