"""Track 7C: Contextual Economy / Shop / Item / Snowflake / NPC PPO Trainer & Lua Exporter.

Trains EconomyActor (18 -> 48 -> 48 -> 7, masked logits) and EconomyCritic (18 -> 48 -> 48 -> 1)
on real multi-stage release-rules Winter Coop campaigns executed by LuaJIT workers
(`simulation/lua/economy_rl_worker.lua`), validates on seeds 6750..6755, exports zero-dependency
pure Lua (`simulation/lua/exported_economy_policy.lua`), and runs strictly disjoint unseen
head-to-head evaluation on seeds 6800..6815 across all 5 team presets.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import math
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
from typing import Any, Mapping, Sequence

import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical

try:
    from .luajit_bridge import discover_luajit_exe
except ImportError:
    from luajit_bridge import discover_luajit_exe

OBS_DIM = 18
ACT_DIM = 7
HIDDEN_DIM = 48
GRAD_CLIP_MAX_NORM = 0.5

ACTION_NAMES = [
    "BUY_ITEM_COMPONENT",
    "BUY_HEART",
    "BUY_SNOWFLAKE",
    "REMOVE_DEFECT",
    "BUY_SCEPTER_OR_SHARD",
    "ACCEPT_NPC_DEAL",
    "FINISH_SAVE_GOLD",
]

TEAM_PRESETS = [
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
]

FORBIDDEN_LUA_TOKENS = (
    "require",
    "io.",
    "os.",
    "ffi",
    "debug.",
    "loadstring",
    "loadfile",
    "dofile",
    "coroutine",
    "package.",
    "getfenv",
    "setfenv",
)


def set_seed(seed: int) -> None:
    np.random.seed(seed)
    torch.manual_seed(seed)


def _strip_lua_comments_and_strings(src: str) -> str:
    src = re.sub(r"--\[\[.*?\]\]", "", src, flags=re.S)
    src = re.sub(r"--[^\n]*", "", src)
    src = re.sub(r'"(?:\\.|[^"\\])*"', '""', src)
    src = re.sub(r"'(?:\\.|[^'\\])*'", "''", src)
    return src


def scan_forbidden_lua_tokens(src: str) -> list[str]:
    clean = _strip_lua_comments_and_strings(src)
    found: list[str] = []
    for tok in FORBIDDEN_LUA_TOKENS:
        if tok.endswith("."):
            pat = r"\b" + re.escape(tok)
        else:
            pat = r"\b" + re.escape(tok) + r"\b"
        if re.search(pat, clean):
            found.append(tok)
    return found


class EconomyActor(nn.Module):
    def __init__(self, obs_dim: int = OBS_DIM, hidden: int = HIDDEN_DIM, act_dim: int = ACT_DIM) -> None:
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(obs_dim, hidden),
            nn.Tanh(),
            nn.Linear(hidden, hidden),
            nn.Tanh(),
            nn.Linear(hidden, act_dim),
        )
        for m in self.net.modules():
            if isinstance(m, nn.Linear):
                nn.init.orthogonal_(m.weight, gain=math.sqrt(2.0))
                nn.init.constant_(m.bias, 0.0)
        nn.init.orthogonal_(self.net[-1].weight, gain=0.01)
        nn.init.constant_(self.net[-1].bias, 0.0)

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        return self.net(obs)

    def masked_dist(self, obs: torch.Tensor, mask: torch.Tensor) -> Categorical:
        logits = self.forward(obs)
        illegal = mask <= 0.5
        # Guarantee at least FINISH_SAVE_GOLD (index 6) is legal if an edge row were all zero.
        all_bad = illegal.all(dim=-1, keepdim=True)
        if all_bad.any():
            safe_mask = mask.clone()
            safe_mask[..., ACT_DIM - 1] = torch.where(
                all_bad.squeeze(-1),
                torch.ones_like(safe_mask[..., ACT_DIM - 1]),
                safe_mask[..., ACT_DIM - 1],
            )
            illegal = safe_mask <= 0.5
        masked_logits = logits.masked_fill(illegal, -1e9)
        return Categorical(logits=masked_logits)

    def greedy_action(self, obs_vec: Sequence[float], mask_vec: Sequence[int]) -> int:
        with torch.no_grad():
            o = torch.tensor(obs_vec, dtype=torch.float32).unsqueeze(0)
            logits = self.forward(o).squeeze(0).cpu().numpy()
        best_a = None
        best_v = -float("inf")
        for a in range(ACT_DIM):
            if int(mask_vec[a]) != 0:
                v = float(logits[a])
                if best_a is None or v > best_v:
                    best_v = v
                    best_a = a
        return (ACT_DIM - 1) if best_a is None else best_a


class EconomyCritic(nn.Module):
    def __init__(self, obs_dim: int = OBS_DIM, hidden: int = HIDDEN_DIM) -> None:
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(obs_dim, hidden),
            nn.Tanh(),
            nn.Linear(hidden, hidden),
            nn.Tanh(),
            nn.Linear(hidden, 1),
        )
        for m in self.net.modules():
            if isinstance(m, nn.Linear):
                nn.init.orthogonal_(m.weight, gain=math.sqrt(2.0))
                nn.init.constant_(m.bias, 0.0)
        nn.init.orthogonal_(self.net[-1].weight, gain=1.0)
        nn.init.constant_(self.net[-1].bias, 0.0)

    def forward(self, obs: torch.Tensor) -> torch.Tensor:
        return self.net(obs).squeeze(-1)


class EconomyWorker:
    """Persistent single LuaJIT subprocess worker for economy_rl_worker.lua."""

    def __init__(self, luajit_exe: str, worker_lua: Path, repo_root: Path) -> None:
        self.luajit_exe = luajit_exe
        self.worker_lua = worker_lua
        self.repo_root = repo_root
        self.proc: subprocess.Popen[str] | None = None
        self._start()

    def _start(self) -> None:
        self.proc = subprocess.Popen(
            [self.luajit_exe, str(self.worker_lua)],
            cwd=str(self.repo_root),
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8",
            bufsize=1,
        )

    def request(self, payload: Mapping[str, Any]) -> dict[str, Any]:
        if self.proc is None or self.proc.poll() is not None:
            self._start()
        assert self.proc is not None and self.proc.stdin is not None and self.proc.stdout is not None
        self.proc.stdin.write(json.dumps(payload, separators=(",", ":")) + "\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            err_txt = ""
            if self.proc.stderr is not None:
                try:
                    err_txt = self.proc.stderr.read()
                except Exception:
                    err_txt = ""
            raise RuntimeError(f"Economy LuaJIT worker closed unexpectedly. stderr={err_txt}")
        resp = json.loads(line)
        if not resp.get("ok"):
            raise RuntimeError(f"Economy LuaJIT worker error: {resp.get('error')}")
        return resp

    def close(self) -> None:
        if self.proc is None:
            return
        try:
            if self.proc.poll() is None and self.proc.stdin is not None:
                self.proc.stdin.write('{"cmd":"quit"}\n')
                self.proc.stdin.flush()
                self.proc.wait(timeout=3.0)
        except Exception:
            try:
                self.proc.kill()
            except Exception:
                pass
        finally:
            self.proc = None


class EconomyWorkerPool:
    """Thread pool launching a fresh isolated LuaJIT worker per episode to avoid any
    cross-episode residual state in wc_runtime:reset() (~0.08s startup overhead per ~12s campaign)."""

    def __init__(self, num_workers: int, luajit_exe: str, worker_lua: Path, repo_root: Path) -> None:
        self.num_workers = int(num_workers)
        self.luajit_exe = luajit_exe
        self.worker_lua = worker_lua
        self.repo_root = repo_root
        self.executor = ThreadPoolExecutor(max_workers=self.num_workers)

    def run_jobs(self, jobs: Sequence[Any], fn: Any) -> list[Any]:
        def _run_isolated(job: Any) -> Any:
            w = EconomyWorker(self.luajit_exe, self.worker_lua, self.repo_root)
            try:
                return fn(w, job)
            finally:
                w.close()

        futs = [self.executor.submit(_run_isolated, job) for job in jobs]
        return [fut.result() for fut in futs]

    def close(self) -> None:
        self.executor.shutdown(wait=True)


def _fmt_float(x: float) -> str:
    return f"{float(x):.9g}"


def _fmt_lua_array(vals: Sequence[float], per_line: int = 8, indent: str = "    ") -> str:
    lines: list[str] = []
    for i in range(0, len(vals), per_line):
        chunk = ", ".join(_fmt_float(v) for v in vals[i : i + per_line])
        lines.append(indent + chunk)
    return ",\n".join(lines)


def _fmt_lua_value(val: Any) -> str:
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, int):
        return str(val)
    if isinstance(val, float):
        return _fmt_float(val)
    if isinstance(val, str):
        return json.dumps(val)
    if isinstance(val, (list, tuple)):
        return "{ " + ", ".join(_fmt_lua_value(v) for v in val) + " }"
    return json.dumps(str(val))


def export_actor_to_lua(actor: EconomyActor, out_path: Path, metadata: Mapping[str, Any]) -> str:
    sd = actor.state_dict()
    w1 = sd["net.0.weight"].detach().cpu().to(torch.float32).numpy().reshape(-1)
    b1 = sd["net.0.bias"].detach().cpu().to(torch.float32).numpy().reshape(-1)
    w2 = sd["net.2.weight"].detach().cpu().to(torch.float32).numpy().reshape(-1)
    b2 = sd["net.2.bias"].detach().cpu().to(torch.float32).numpy().reshape(-1)
    w3 = sd["net.4.weight"].detach().cpu().to(torch.float32).numpy().reshape(-1)
    b3 = sd["net.4.bias"].detach().cpu().to(torch.float32).numpy().reshape(-1)

    h1 = int(b1.shape[0])
    h2 = int(b2.shape[0])
    assert w1.shape[0] == h1 * OBS_DIM
    assert w2.shape[0] == h2 * h1
    assert w3.shape[0] == ACT_DIM * h2
    assert b3.shape[0] == ACT_DIM

    meta_lines = [f"    {k} = {_fmt_lua_value(v)}" for k, v in metadata.items()]
    action_lines = [f'    [{i}] = "{name}"' for i, name in enumerate(ACTION_NAMES)]
    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_act = ", ".join(["0.0"] * ACT_DIM)

    lua_src = f"""-- Auto-generated by simulation/python/train_economy_rl.py
-- Track 7C: Contextual Economy / Shop / Item / Snowflake / NPC Policy
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero I/O, zero GC per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..{ACT_DIM}]); copy if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
M.ACT_DIM = {ACT_DIM}
M.HIDDEN = {{ {h1}, {h2} }}
M.ACTION_NAMES = {{
{",\n".join(action_lines)}
}}
M.METADATA = {{
{",\n".join(meta_lines)}
}}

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
local W1 = {{
{_fmt_lua_array(w1.tolist(), per_line=8)}
}}

local B1 = {{
{_fmt_lua_array(b1.tolist(), per_line=8)}
}}

local W2 = {{
{_fmt_lua_array(w2.tolist(), per_line=8)}
}}

local B2 = {{
{_fmt_lua_array(b2.tolist(), per_line=8)}
}}

local W3 = {{
{_fmt_lua_array(w3.tolist(), per_line=8)}
}}

local B3 = {{
{_fmt_lua_array(b3.tolist(), per_line=8)}
}}

-- Preallocated scratch buffers (zero GC per inference call)
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_act} }}

--- Compute raw action logits[1..{ACT_DIM}] from 1-based observation table obs[1..{OBS_DIM}].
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
--- obs: 1-based array[1..{OBS_DIM}], mask: optional 1-based array[1..{ACT_DIM}] of 0/1 or bool.
--- Returns 0-based action_id (0..{ACT_DIM - 1}) and reused logits[1..{ACT_DIM}] table.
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
        return {ACT_DIM - 1}, logits
    end
    return bestIdx - 1, logits
end

return M
"""
    forbidden = scan_forbidden_lua_tokens(lua_src)
    if forbidden:
        raise RuntimeError(f"Exported Lua policy contains forbidden tokens: {forbidden}")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(lua_src, encoding="utf-8")
    return lua_src


def verify_export_parity(
    actor: EconomyActor,
    lua_path: Path,
    luajit_exe: str,
    num_samples: int = 200,
    seed: int = 99123,
) -> dict[str, Any]:
    src = lua_path.read_text(encoding="utf-8")
    forbidden = scan_forbidden_lua_tokens(src)
    if forbidden:
        raise RuntimeError(f"Forbidden tokens in exported Lua: {forbidden}")

    rng = np.random.default_rng(seed)
    obs_batch = rng.uniform(-2.0, 2.0, size=(num_samples, OBS_DIM)).astype(np.float32)
    mask_batch = np.ones((num_samples, ACT_DIM), dtype=np.int32)
    for i in range(num_samples):
        if i % 3 == 0:
            m = rng.integers(0, 2, size=(ACT_DIM,), dtype=np.int32)
            m[ACT_DIM - 1] = 1
            mask_batch[i] = m
        elif i % 5 == 0:
            m = np.zeros((ACT_DIM,), dtype=np.int32)
            m[ACT_DIM - 1] = 1
            mask_batch[i] = m

    actor.eval()
    with torch.no_grad():
        py_logits = actor(torch.from_numpy(obs_batch)).cpu().numpy()

    py_actions: list[int] = []
    for i in range(num_samples):
        best_a, best_v = None, -float("inf")
        for a in range(ACT_DIM):
            if mask_batch[i, a] == 1 and float(py_logits[i, a]) > best_v:
                best_v = float(py_logits[i, a])
                best_a = a
        py_actions.append((ACT_DIM - 1) if best_a is None else best_a)

    lua_path_str = str(lua_path).replace("\\", "/")
    probe_script = f"""
local pol = assert(loadfile("{lua_path_str}"))()
local maxAbs = 0.0
local matches = 0
local total = 0
local obs = {{}}
local mask = {{}}
while true do
    local line = io.stdin:read("*l")
    if not line then break end
    local parts = {{}}
    for tok in line:gmatch("%S+") do parts[#parts + 1] = tonumber(tok) end
    if #parts >= {OBS_DIM + ACT_DIM + 1} then
        for i = 1, {OBS_DIM} do obs[i] = parts[i] end
        for i = 1, {ACT_DIM} do mask[i] = parts[{OBS_DIM} + i] end
        local pyAct = parts[{OBS_DIM + ACT_DIM} + 1]
        local luaAct, logits = pol.act(obs, mask)
        if luaAct == pyAct then matches = matches + 1 end
        total = total + 1
        local out = {{ tostring(luaAct) }}
        for i = 1, {ACT_DIM} do out[#out + 1] = string.format("%.10g", logits[i]) end
        io.stdout:write(table.concat(out, " ") .. "\\n")
    end
end
"""
    lines_in = []
    for i in range(num_samples):
        toks = [f"{float(v):.9g}" for v in obs_batch[i]]
        toks.extend(str(int(m)) for m in mask_batch[i])
        toks.append(str(py_actions[i]))
        lines_in.append(" ".join(toks))

    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False, encoding="utf-8") as tf:
        tf.write(probe_script)
        tmp_probe = Path(tf.name)
    try:
        proc = subprocess.run(
            [luajit_exe, str(tmp_probe)],
            input="\n".join(lines_in) + "\n",
            capture_output=True,
            text=True,
            encoding="utf-8",
            check=True,
        )
    finally:
        tmp_probe.unlink(missing_ok=True)

    out_lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    assert len(out_lines) == num_samples, f"Expected {num_samples} parity outputs, got {len(out_lines)}"

    max_abs_diff = 0.0
    argmax_matches = 0
    for i, ln in enumerate(out_lines):
        toks = ln.split()
        lua_act = int(toks[0])
        lua_logits = np.array([float(x) for x in toks[1 : 1 + ACT_DIM]], dtype=np.float64)
        diff = float(np.max(np.abs(lua_logits - py_logits[i].astype(np.float64))))
        if diff > max_abs_diff:
            max_abs_diff = diff
        if lua_act == py_actions[i]:
            argmax_matches += 1

    passed = (max_abs_diff < 1e-5) and (argmax_matches == num_samples) and (len(forbidden) == 0)
    if not passed:
        raise RuntimeError(
            f"Export parity failed: max_abs_diff={max_abs_diff}, argmax={argmax_matches}/{num_samples}, forbidden={forbidden}"
        )
    return {
        "samples": num_samples,
        "max_abs_diff": max_abs_diff,
        "argmax_matches": argmax_matches,
        "argmax_match_rate": argmax_matches / float(num_samples),
        "forbidden_tokens_found": forbidden,
        "passed": passed,
    }


def collect_training_episode(
    worker: EconomyWorker,
    job: dict[str, Any],
    actor_state_snapshot: dict[str, torch.Tensor],
    seed_offset: int,
    gamma: float,
    gae_lambda: float,
    deterministic: bool = False,
) -> dict[str, Any]:
    local_actor = EconomyActor()
    local_critic = EconomyCritic()
    local_actor.load_state_dict(actor_state_snapshot["actor"])
    local_critic.load_state_dict(actor_state_snapshot["critic"])
    local_actor.eval()
    local_critic.eval()

    ep_rng = torch.Generator()
    ep_rng.manual_seed(int(job["seed"]) * 1009 + seed_offset)

    resp = worker.request({
        "cmd": "reset",
        "seed": job["seed"],
        "team_preset": job["team_preset"],
        "mode": "external",
        "max_decisions_per_hero": job["max_k"],
        "normal_duration": job["normal_duration"],
        "normal_cleanup_limit": job["normal_cleanup_limit"],
        "max_boss_time": job["max_boss_time"],
    })

    obs_list: list[list[float]] = []
    mask_list: list[list[int]] = []
    act_list: list[int] = []
    logp_list: list[float] = []
    val_list: list[float] = []
    rew_list: list[float] = []
    done_list: list[bool] = []
    stage_list: list[int] = []

    done = bool(resp.get("done"))
    obs = resp["obs"]
    mask = resp["mask"]
    info = resp.get("info", {})

    guard = 0
    while not done and guard < 64:
        guard += 1
        cur_stage_prog = int(info.get("stage_progress", 1))
        o_t = torch.tensor(obs, dtype=torch.float32).unsqueeze(0)
        m_t = torch.tensor(mask, dtype=torch.float32).unsqueeze(0)
        with torch.no_grad():
            dist = local_actor.masked_dist(o_t, m_t)
            if deterministic:
                act = local_actor.greedy_action(obs, mask)
                a_t = torch.tensor([act], dtype=torch.long)
            else:
                probs = dist.probs.squeeze(0)
                act = int(torch.multinomial(probs, num_samples=1, generator=ep_rng).item())
                a_t = torch.tensor([act], dtype=torch.long)
            logp = float(dist.log_prob(a_t).item())
            val = float(local_critic(o_t).item())

        step_resp = worker.request({"cmd": "step", "action": act})
        r = float(step_resp.get("reward", 0.0))
        nxt_done = bool(step_resp.get("done"))
        taken = int(step_resp.get("action_taken", act))

        obs_list.append([float(x) for x in obs])
        mask_list.append([int(x) for x in mask])
        act_list.append(taken)
        if taken != act:
            with torch.no_grad():
                logp = float(dist.log_prob(torch.tensor([taken], dtype=torch.long)).item())
        logp_list.append(logp)
        val_list.append(val)
        rew_list.append(r)
        done_list.append(nxt_done)
        stage_list.append(cur_stage_prog)

        obs = step_resp["obs"]
        mask = step_resp["mask"]
        info = step_resp.get("info", {})
        done = nxt_done

    # Compute discounted future return G_t (exact sum from t to end) and critic GAE target
    n = len(rew_list)
    rtg = np.zeros(n, dtype=np.float32)
    adv = np.zeros(n, dtype=np.float32)
    ret = np.zeros(n, dtype=np.float32)
    running_g = 0.0
    last_gae = 0.0
    for t in reversed(range(n)):
        running_g = rew_list[t] + (0.0 if done_list[t] else gamma * running_g)
        rtg[t] = running_g
        next_val = 0.0 if (t == n - 1 or done_list[t]) else val_list[t + 1]
        nonterm = 0.0 if done_list[t] else 1.0
        delta = rew_list[t] + gamma * next_val * nonterm - val_list[t]
        last_gae = delta + gamma * gae_lambda * nonterm * last_gae
        adv[t] = last_gae
        ret[t] = adv[t] + val_list[t]

    # Exact future return strictly after each rest phase s in {1, 2, 3}
    stage_future: dict[int, float] = {}
    for sp in (1, 2, 3):
        first_idx = None
        for t in range(n):
            if stage_list[t] == sp:
                first_idx = t
                break
        if first_idx is not None:
            stage_future[sp] = float(sum(rew_list[first_idx:]))

    return {
        "seed": job["seed"],
        "team_preset": job["team_preset"],
        "obs": np.array(obs_list, dtype=np.float32) if n > 0 else np.zeros((0, OBS_DIM), dtype=np.float32),
        "mask": np.array(mask_list, dtype=np.float32) if n > 0 else np.zeros((0, ACT_DIM), dtype=np.float32),
        "act": np.array(act_list, dtype=np.int64) if n > 0 else np.zeros((0,), dtype=np.int64),
        "logp": np.array(logp_list, dtype=np.float32) if n > 0 else np.zeros((0,), dtype=np.float32),
        "val": np.array(val_list, dtype=np.float32) if n > 0 else np.zeros((0,), dtype=np.float32),
        "rew": np.array(rew_list, dtype=np.float32) if n > 0 else np.zeros((0,), dtype=np.float32),
        "rtg": rtg,
        "stage": np.array(stage_list, dtype=np.int32) if n > 0 else np.zeros((0,), dtype=np.int32),
        "stage_future": stage_future,
        "post_return": float(sum(rew_list)),
        "adv": adv,
        "ret": ret,
        "metrics": step_resp["metrics"] if n > 0 else resp["metrics"],
        "initial_reward": float(resp.get("initial_reward", 0.0)),
    }


def eval_worker_episode(worker: EconomyWorker, job: dict[str, Any]) -> dict[str, Any]:
    return worker.request({
        "cmd": "eval_episode",
        "seed": job["seed"],
        "team_preset": job["team_preset"],
        "mode": job["mode"],
        "policy_path": job.get("policy_path"),
        "max_decisions_per_hero": job["max_k"],
        "normal_duration": job["normal_duration"],
        "normal_cleanup_limit": job["normal_cleanup_limit"],
        "max_boss_time": job["max_boss_time"],
    })


def py_greedy_episode(worker: EconomyWorker, job: dict[str, Any], actor: EconomyActor) -> dict[str, Any]:
    resp = worker.request({
        "cmd": "reset",
        "seed": job["seed"],
        "team_preset": job["team_preset"],
        "mode": "external",
        "max_decisions_per_hero": job["max_k"],
        "normal_duration": job["normal_duration"],
        "normal_cleanup_limit": job["normal_cleanup_limit"],
        "max_boss_time": job["max_boss_time"],
    })
    done = bool(resp.get("done"))
    obs = resp["obs"]
    mask = resp["mask"]
    actions_seq: list[int] = []
    guard = 0
    while not done and guard < 64:
        guard += 1
        a = actor.greedy_action(obs, mask)
        step_resp = worker.request({"cmd": "step", "action": a})
        actions_seq.append(int(step_resp["action_taken"]))
        obs = step_resp["obs"]
        mask = step_resp["mask"]
        done = bool(step_resp.get("done"))
        resp = step_resp
    return {
        "seed": job["seed"],
        "team_preset": job["team_preset"],
        "metrics": resp["metrics"],
        "actions_seq": actions_seq,
    }


def aggregate_strategy_results(episodes: Sequence[Mapping[str, Any]]) -> dict[str, Any]:
    keys = [
        "campaign_return",
        "stages_cleared",
        "normal_stages_cleared",
        "boss_kills",
        "boss_clear_rate",
        "hero_deaths",
        "wipes",
        "gold_earned",
        "gold_spent",
        "items_bought",
        "hearts_bought",
        "scepters_bought",
        "shards_bought",
        "snowflakes_bought",
        "defects_removed",
        "rerolls_used",
        "npc_actions",
        "mephisto_accepted",
        "yaykin_taken",
        "oracle_predicted",
        "master_services",
        "oracle_cards",
        "yaykin_settled",
        "combined_items",
        "unresolved_defects",
        "low_heart_reserves",
        "duration_s",
        "runtime_errors",
        "total_decisions",
    ]
    summary: dict[str, Any] = {"episodes": len(episodes)}
    for k in keys:
        vals = [float(ep["metrics"].get(k, 0.0)) for ep in episodes]
        summary[f"mean_{k}"] = float(np.mean(vals)) if vals else 0.0
        if k in ("campaign_return", "stages_cleared", "hero_deaths", "gold_spent"):
            summary[f"std_{k}"] = float(np.std(vals)) if vals else 0.0
        if k in ("runtime_errors", "wipes", "boss_kills", "items_bought", "hearts_bought",
                 "snowflakes_bought", "defects_removed", "scepters_bought", "shards_bought", "npc_actions"):
            summary[f"total_{k}"] = int(sum(int(round(v)) for v in vals))

    # Top-level canonical aliases matching task request
    summary["campaign_return"] = summary["mean_campaign_return"]
    summary["stages_cleared"] = summary["mean_stages_cleared"]
    summary["boss_clear_rate"] = summary["mean_boss_clear_rate"]
    summary["hero_deaths"] = summary["mean_hero_deaths"]
    summary["gold_spent"] = summary["mean_gold_spent"]
    summary["items_bought"] = summary["mean_items_bought"]
    summary["hearts_bought"] = summary["mean_hearts_bought"]
    summary["snowflakes_bought"] = summary["mean_snowflakes_bought"]
    summary["defects_removed"] = summary["mean_defects_removed"]
    summary["npc_actions"] = summary["mean_npc_actions"]
    summary["npc_deals"] = summary["mean_npc_actions"]
    summary["runtime_errors"] = summary["total_runtime_errors"]

    act_dist = {name: 0 for name in ACTION_NAMES}
    for ep in episodes:
        ad = ep["metrics"].get("action_distribution", {})
        for name in ACTION_NAMES:
            act_dist[name] += int(ad.get(name, 0))
    summary["action_distribution"] = act_dist
    summary["per_seed"] = [
        {
            "seed": ep["seed"],
            "team_preset": ep["team_preset"],
            "metrics": ep["metrics"],
            "stages": ep.get("stages", []),
        }
        for ep in episodes
    ]
    return summary


_LOWER_IS_BETTER_METRICS = {"hero_deaths", "unresolved_defects", "wipes", "total_wipes"}


def paired_delta_stats(
    a_eps: Sequence[Mapping[str, Any]],
    b_eps: Sequence[Mapping[str, Any]],
    metric: str,
    higher_is_better: bool | None = None,
) -> dict[str, Any]:
    if higher_is_better is None:
        higher_is_better = metric not in _LOWER_IS_BETTER_METRICS
    diffs = []
    wins, ties, losses = 0, 0, 0
    for ea, eb in zip(a_eps, b_eps):
        assert ea["seed"] == eb["seed"] and ea["team_preset"] == eb["team_preset"]
        d = float(ea["metrics"].get(metric, 0.0)) - float(eb["metrics"].get(metric, 0.0))
        diffs.append(d)
        signed = d if higher_is_better else -d
        if signed > 1e-9:
            wins += 1
        elif signed < -1e-9:
            losses += 1
        else:
            ties += 1
    arr = np.array(diffs, dtype=np.float64)
    return {
        "mean": float(np.mean(arr)),
        "std": float(np.std(arr)),
        "min": float(np.min(arr)),
        "max": float(np.max(arr)),
        "higher_is_better": bool(higher_is_better),
        "wins": wins,
        "ties": ties,
        "losses": losses,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Train Track 7C Contextual Economy Paired-Seed PPO/GRPO & Export Pure Lua")
    parser.add_argument("--seed", type=int, default=707)
    parser.add_argument("--updates", type=int, default=18)
    parser.add_argument("--pairs-per-update", type=int, default=4)
    parser.add_argument("--group-size", type=int, default=2)
    parser.add_argument("--num-workers", type=int, default=8)
    parser.add_argument("--ppo-epochs", type=int, default=4)
    parser.add_argument("--minibatch-size", type=int, default=64)
    parser.add_argument("--actor-lr", type=float, default=3.0e-3)
    parser.add_argument("--critic-lr", type=float, default=3.0e-3)
    parser.add_argument("--gamma", type=float, default=0.99)
    parser.add_argument("--gae-lambda", type=float, default=0.95)
    parser.add_argument("--clip-eps", type=float, default=0.2)
    parser.add_argument("--target-kl", type=float, default=0.04)
    parser.add_argument("--entropy-start", type=float, default=0.045)
    parser.add_argument("--entropy-end", type=float, default=0.01)
    parser.add_argument("--eval-every", type=int, default=3)
    parser.add_argument("--max-k", type=int, default=4)
    parser.add_argument("--normal-duration", type=float, default=28.0)
    parser.add_argument("--normal-cleanup-limit", type=float, default=32.0)
    parser.add_argument("--max-boss-time", type=float, default=160.0)
    args = parser.parse_args()

    set_seed(args.seed)
    t_start = time.time()

    sim_dir = Path(__file__).resolve().parent.parent
    repo_root = sim_dir.parent
    worker_lua = sim_dir / "lua" / "economy_rl_worker.lua"
    ckpt_path = sim_dir / "artifacts" / "economy_policy_checkpoint.pt"
    lua_out_path = sim_dir / "lua" / "exported_economy_policy.lua"
    report_path = sim_dir / "artifacts" / "economy_rl_report.json"
    luajit_exe = discover_luajit_exe()

    eps_per_update = args.pairs_per_update * args.group_size
    print(f"[Track 7C] repo={repo_root}")
    print(
        f"[Track 7C] luajit={luajit_exe}, workers={args.num_workers}, updates={args.updates}, "
        f"pairs={args.pairs_per_update} x group={args.group_size} ({eps_per_update} ep/upd, CRN/GRPO)"
    )

    actor = EconomyActor()
    critic = EconomyCritic()
    actor_opt = torch.optim.Adam(actor.parameters(), lr=args.actor_lr, eps=1e-5)
    critic_opt = torch.optim.Adam(critic.parameters(), lr=args.critic_lr, eps=1e-5)

    # Validation seeds strictly 6750..6755 across all 5 presets
    val_jobs = [
        {
            "seed": s,
            "team_preset": TEAM_PRESETS[(s - 6750) % len(TEAM_PRESETS)],
            "max_k": args.max_k,
            "normal_duration": args.normal_duration,
            "normal_cleanup_limit": args.normal_cleanup_limit,
            "max_boss_time": args.max_boss_time,
        }
        for s in range(6750, 6756)
    ]

    # Disjoint unseen test seeds strictly 6800..6815 (16 episodes across all 5 presets)
    test_seeds = list(range(6800, 6816))

    pool = EconomyWorkerPool(args.num_workers, luajit_exe, worker_lua, repo_root)
    training_history: list[dict[str, Any]] = []
    best_val_score = -1e9
    best_update = 0
    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
    total_env_steps = 0
    train_rng = np.random.default_rng(args.seed)

    try:
        # Evaluate heuristic baseline on val set once for reference logging
        val_heur_jobs = [{**j, "mode": "heuristic"} for j in val_jobs]
        val_heur_res = pool.run_jobs(val_heur_jobs, eval_worker_episode)
        val_heur_mean = float(np.mean([e["metrics"]["campaign_return"] for e in val_heur_res]))
        val_nospend_jobs = [{**j, "mode": "no_spend"} for j in val_jobs]
        val_nospend_res = pool.run_jobs(val_nospend_jobs, eval_worker_episode)
        val_nospend_mean = float(np.mean([e["metrics"]["campaign_return"] for e in val_nospend_res]))
        print(f"[Track 7C] Val (6750..6755) baselines: no_spend={val_nospend_mean:.3f}, heuristic={val_heur_mean:.3f}")

        for upd in range(1, args.updates + 1):
            t_u = time.time()
            # Linear LR + entropy annealing
            frac = (upd - 1) / max(1, args.updates - 1)
            cur_ent = args.entropy_start + (args.entropy_end - args.entropy_start) * frac
            for pg in actor_opt.param_groups:
                pg["lr"] = args.actor_lr * (1.0 - 0.65 * frac)
            for pg in critic_opt.param_groups:
                pg["lr"] = args.critic_lr * (1.0 - 0.65 * frac)

            # Paired-seed CRN/GRPO: sample P distinct (seed, preset) pairs strictly inside [100, 2999]
            # and run G sibling stochastic rollouts per identical scenario to cancel encounter/boss noise!
            ep_jobs = []
            for p_idx in range(args.pairs_per_update):
                s = int(train_rng.integers(100, 3000))
                preset = TEAM_PRESETS[(upd * args.pairs_per_update + p_idx) % len(TEAM_PRESETS)]
                for g_idx in range(args.group_size):
                    ep_jobs.append({
                        "seed": s,
                        "team_preset": preset,
                        "group_id": p_idx,
                        "seed_offset": upd * 31 + g_idx * 997 + p_idx * 13,
                        "max_k": args.max_k,
                        "normal_duration": args.normal_duration,
                        "normal_cleanup_limit": args.normal_cleanup_limit,
                        "max_boss_time": args.max_boss_time,
                    })

            snap = {
                "actor": {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()},
                "critic": {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()},
            }
            rollouts = pool.run_jobs(
                ep_jobs,
                lambda w, job, s_snap=snap: collect_training_episode(
                    w,
                    job,
                    s_snap,
                    seed_offset=int(job["seed_offset"]),
                    gamma=args.gamma,
                    gae_lambda=args.gae_lambda,
                    deterministic=False,
                ),
            )

            # Compute exact stage-centered group-relative advantages per (seed, preset) pair
            paired_adv_list: list[np.ndarray] = []
            valid_r: list[dict[str, Any]] = []
            groups: dict[int, list[dict[str, Any]]] = {}
            for job, r in zip(ep_jobs, rollouts):
                groups.setdefault(int(job["group_id"]), []).append(r)

            active_pairs = 0
            for _gid, grp in sorted(groups.items()):
                grp_rets = [float(r["post_return"]) for r in grp]
                if max(grp_rets) - min(grp_rets) > 1e-6:
                    active_pairs += 1
                grp_mean_ep = float(np.mean(grp_rets))
                # Per-rest-phase mean future return across siblings present at that rest phase
                stage_means: dict[int, float] = {}
                for sp in (1, 2, 3):
                    vals_sp = [r["stage_future"][sp] for r in grp if sp in r["stage_future"]]
                    if len(vals_sp) >= 2:
                        stage_means[sp] = float(np.mean(vals_sp))
                for r in grp:
                    n_r = r["obs"].shape[0]
                    if n_r == 0:
                        continue
                    adv_r = np.zeros(n_r, dtype=np.float32)
                    ep_delta = float(r["post_return"]) - grp_mean_ep
                    for t in range(n_r):
                        sp = int(r["stage"][t])
                        if sp in stage_means:
                            adv_r[t] = float(r["stage_future"][sp] - stage_means[sp])
                        else:
                            adv_r[t] = ep_delta
                    valid_r.append(r)
                    paired_adv_list.append(adv_r)

            if not valid_r:
                continue

            b_obs = np.concatenate([r["obs"] for r in valid_r], axis=0)
            b_mask = np.concatenate([r["mask"] for r in valid_r], axis=0)
            b_act = np.concatenate([r["act"] for r in valid_r], axis=0)
            b_logp = np.concatenate([r["logp"] for r in valid_r], axis=0)
            b_adv = np.concatenate(paired_adv_list, axis=0)
            b_ret = np.concatenate([r["ret"] for r in valid_r], axis=0)

            n_steps = int(b_obs.shape[0])
            total_env_steps += n_steps

            adv_scale = max(float(np.std(b_adv)), 0.25)
            b_adv_norm = b_adv / adv_scale

            t_obs = torch.from_numpy(b_obs)
            t_mask = torch.from_numpy(b_mask)
            t_act = torch.from_numpy(b_act)
            t_old_logp = torch.from_numpy(b_logp)
            t_adv = torch.from_numpy(b_adv_norm.astype(np.float32))
            t_ret = torch.from_numpy(b_ret.astype(np.float32))

            actor.train()
            critic.train()
            pg_losses, vf_losses, ent_vals, kl_vals = [], [], [], []
            a_gnorms, c_gnorms = [], []
            mb_size = max(16, min(args.minibatch_size, n_steps))
            indices = np.arange(n_steps)
            stop_actor = False
            for _ in range(args.ppo_epochs):
                train_rng.shuffle(indices)
                for start in range(0, n_steps, mb_size):
                    mb = torch.from_numpy(indices[start : start + mb_size])
                    dist = actor.masked_dist(t_obs[mb], t_mask[mb])
                    new_logp = dist.log_prob(t_act[mb])
                    log_ratio = torch.clamp(new_logp - t_old_logp[mb], -20.0, 20.0)
                    ratio = torch.exp(log_ratio)
                    with torch.no_grad():
                        approx_kl = float(((ratio - 1.0) - log_ratio).mean().item())
                    kl_vals.append(approx_kl)

                    if not stop_actor:
                        surr1 = ratio * t_adv[mb]
                        surr2 = torch.clamp(ratio, 1.0 - args.clip_eps, 1.0 + args.clip_eps) * t_adv[mb]
                        pg_loss = -torch.min(surr1, surr2).mean()
                        ent = dist.entropy().mean()
                        actor_loss = pg_loss - cur_ent * ent
                        actor_opt.zero_grad()
                        actor_loss.backward()
                        ag = float(nn.utils.clip_grad_norm_(actor.parameters(), max_norm=GRAD_CLIP_MAX_NORM).item())
                        actor_opt.step()
                        pg_losses.append(float(pg_loss.item()))
                        ent_vals.append(float(ent.item()))
                        a_gnorms.append(ag)
                        if approx_kl > args.target_kl:
                            stop_actor = True

                    val_pred = critic(t_obs[mb])
                    vf_loss = 0.5 * ((val_pred - t_ret[mb]) ** 2).mean()
                    critic_opt.zero_grad()
                    vf_loss.backward()
                    cg = float(nn.utils.clip_grad_norm_(critic.parameters(), max_norm=GRAD_CLIP_MAX_NORM).item())
                    critic_opt.step()
                    vf_losses.append(float(vf_loss.item()))
                    c_gnorms.append(cg)

            mean_ret = float(np.mean([r["metrics"]["campaign_return"] for r in rollouts]))
            mean_clr = float(np.mean([r["metrics"]["stages_cleared"] for r in rollouts]))
            mean_dth = float(np.mean([r["metrics"]["hero_deaths"] for r in rollouts]))
            mean_gold = float(np.mean([r["metrics"]["gold_spent"] for r in rollouts]))
            ep_err = sum(int(r["metrics"]["runtime_errors"]) for r in rollouts)

            rec: dict[str, Any] = {
                "update": upd,
                "steps": n_steps,
                "active_pairs": active_pairs,
                "total_env_steps": total_env_steps,
                "train_return": mean_ret,
                "train_stages_cleared": mean_clr,
                "train_hero_deaths": mean_dth,
                "train_gold_spent": mean_gold,
                "pg_loss": float(np.mean(pg_losses)) if pg_losses else 0.0,
                "vf_loss": float(np.mean(vf_losses)) if vf_losses else 0.0,
                "entropy": float(np.mean(ent_vals)) if ent_vals else 0.0,
                "approx_kl": float(np.mean(kl_vals)) if kl_vals else 0.0,
                "actor_grad_norm": float(np.mean(a_gnorms)) if a_gnorms else 0.0,
                "critic_grad_norm": float(np.mean(c_gnorms)) if c_gnorms else 0.0,
                "runtime_errors": ep_err,
                "wall_s": round(time.time() - t_u, 2),
            }

            if upd == 1 or (upd % args.eval_every == 0) or upd == args.updates:
                val_snap = {
                    "actor": {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()},
                    "critic": {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()},
                }
                val_roll = pool.run_jobs(
                    val_jobs,
                    lambda w, job, s_snap=val_snap: collect_training_episode(
                        w, job, s_snap, seed_offset=0, gamma=args.gamma, gae_lambda=args.gae_lambda, deterministic=True
                    ),
                )
                val_ret = float(np.mean([r["metrics"]["campaign_return"] for r in val_roll]))
                val_clr = float(np.mean([r["metrics"]["stages_cleared"] for r in val_roll]))
                val_dth = float(np.mean([r["metrics"]["hero_deaths"] for r in val_roll]))
                val_gold = float(np.mean([r["metrics"]["gold_spent"] for r in val_roll]))
                val_items = float(np.mean([r["metrics"]["items_bought"] for r in val_roll]))
                val_hearts = float(np.mean([r["metrics"]["hearts_bought"] for r in val_roll]))
                val_sf = float(np.mean([r["metrics"]["snowflakes_bought"] for r in val_roll]))
                val_def = float(np.mean([r["metrics"]["defects_removed"] for r in val_roll]))
                val_ss = float(np.mean([r["metrics"]["scepters_bought"] + r["metrics"]["shards_bought"] for r in val_roll]))
                val_npc = float(np.mean([r["metrics"]["npc_actions"] for r in val_roll]))
                rec["val_return"] = val_ret
                rec["val_stages_cleared"] = val_clr
                rec["val_hero_deaths"] = val_dth
                rec["val_gold_spent"] = val_gold
                rec["val_items_bought"] = val_items
                rec["val_hearts_bought"] = val_hearts
                rec["val_snowflakes_bought"] = val_sf
                rec["val_defects_removed"] = val_def
                rec["val_scepter_shard"] = val_ss
                rec["val_npc_actions"] = val_npc
                if val_ret >= best_val_score:
                    best_val_score = val_ret
                    best_update = upd
                    best_actor_sd = {k: v.detach().cpu().clone() for k, v in actor.state_dict().items()}
                    best_critic_sd = {k: v.detach().cpu().clone() for k, v in critic.state_dict().items()}
                print(
                    f"[U {upd:02d}/{args.updates}] steps={n_steps:3d} ap={active_pairs}/{args.pairs_per_update} "
                    f"tr_ret={mean_ret:+.3f} val_ret={val_ret:+.3f} (best={best_val_score:+.3f}@{best_update}) "
                    f"clr={val_clr:.2f} dth={val_dth:.2f} g={val_gold:.0f} "
                    f"it={val_items:.1f} ht={val_hearts:.1f} sf={val_sf:.1f} df={val_def:.1f} ss={val_ss:.1f} npc={val_npc:.1f} "
                    f"ent={rec['entropy']:.3f} kl={rec['approx_kl']:.4f} err={ep_err} ({rec['wall_s']:.1f}s)",
                    flush=True,
                )
            else:
                print(
                    f"[U {upd:02d}/{args.updates}] steps={n_steps:3d} ap={active_pairs}/{args.pairs_per_update} "
                    f"tr_ret={mean_ret:+.3f} clr={mean_clr:.2f} dth={mean_dth:.2f} gold={mean_gold:.0f} "
                    f"ent={rec['entropy']:.3f} kl={rec['approx_kl']:.4f} err={ep_err} ({rec['wall_s']:.1f}s)",
                    flush=True,
                )
            training_history.append(rec)

        # Load best validation checkpoint & save
        actor.load_state_dict(best_actor_sd)
        critic.load_state_dict(best_critic_sd)
        actor.eval()
        critic.eval()

        ckpt_path.parent.mkdir(parents=True, exist_ok=True)
        torch.save(
            {
                "actor_state_dict": best_actor_sd,
                "critic_state_dict": best_critic_sd,
                "obs_dim": OBS_DIM,
                "act_dim": ACT_DIM,
                "hidden": [HIDDEN_DIM, HIDDEN_DIM],
                "action_names": ACTION_NAMES,
                "best_update": best_update,
                "best_val_score": best_val_score,
                "total_env_steps": total_env_steps,
                "seed": args.seed,
                "updates": args.updates,
            },
            ckpt_path,
        )

        # Export zero-dependency pure Lua policy & verify exact numerical parity
        export_meta = {
            "algorithm": "PPO_GRPO_CRN_MASKED_ECONOMY",
            "seed": int(args.seed),
            "updates": int(args.updates),
            "pairs_per_update": int(args.pairs_per_update),
            "group_size": int(args.group_size),
            "best_update": int(best_update),
            "best_val_score": float(best_val_score),
            "total_env_steps": int(total_env_steps),
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN_DIM, HIDDEN_DIM],
            "max_k_per_hero": int(args.max_k),
            "separate_grad_clip": True,
            "grad_clip_max_norm": float(GRAD_CLIP_MAX_NORM),
            "gamma": float(args.gamma),
            "gae_lambda": float(args.gae_lambda),
            "clip_eps": float(args.clip_eps),
            "target_kl": float(args.target_kl),
        }
        export_actor_to_lua(actor, lua_out_path, export_meta)
        export_parity = verify_export_parity(actor, lua_out_path, luajit_exe, num_samples=200)
        print(
            f"[Track 7C] Export parity PASSED: max_abs_diff={export_parity['max_abs_diff']:.3e}, "
            f"argmax={export_parity['argmax_matches']}/{export_parity['samples']}, "
            f"forbidden={export_parity['forbidden_tokens_found']}",
            flush=True,
        )

        # Strictly disjoint unseen evaluation: seeds 6800..6815 (16 multi-fight episodes across all 5 presets)
        def make_eval_jobs(mode: str) -> list[dict[str, Any]]:
            return [
                {
                    "seed": s,
                    "team_preset": TEAM_PRESETS[(s - 6800) % len(TEAM_PRESETS)],
                    "mode": mode,
                    "policy_path": str(lua_out_path).replace("\\", "/"),
                    "max_k": args.max_k,
                    "normal_duration": args.normal_duration,
                    "normal_cleanup_limit": args.normal_cleanup_limit,
                    "max_boss_time": args.max_boss_time,
                }
                for s in test_seeds
            ]

        print("[Track 7C] Evaluating 16 unseen seeds (6800..6815) head-to-head...", flush=True)
        nospend_eps = pool.run_jobs(make_eval_jobs("no_spend"), eval_worker_episode)
        heuristic_eps = pool.run_jobs(make_eval_jobs("heuristic"), eval_worker_episode)
        trained_eps = pool.run_jobs(make_eval_jobs("lua_policy"), eval_worker_episode)

        # End-to-end Python-vs-Lua parity check across ALL 16 unseen seeds
        py_eps = pool.run_jobs(
            make_eval_jobs("external"),
            lambda w, job: py_greedy_episode(w, job, actor),
        )
        max_ret_diff = 0.0
        max_gold_diff = 0
        max_clr_diff = 0
        max_dth_diff = 0
        per_seed_parity = []
        for py_e, lua_e in zip(py_eps, trained_eps):
            assert py_e["seed"] == lua_e["seed"]
            rd = abs(float(py_e["metrics"]["campaign_return"]) - float(lua_e["metrics"]["campaign_return"]))
            gd = abs(int(py_e["metrics"]["gold_spent"]) - int(lua_e["metrics"]["gold_spent"]))
            cd = abs(int(py_e["metrics"]["stages_cleared"]) - int(lua_e["metrics"]["stages_cleared"]))
            dd = abs(int(py_e["metrics"]["hero_deaths"]) - int(lua_e["metrics"]["hero_deaths"]))
            max_ret_diff = max(max_ret_diff, rd)
            max_gold_diff = max(max_gold_diff, gd)
            max_clr_diff = max(max_clr_diff, cd)
            max_dth_diff = max(max_dth_diff, dd)
            per_seed_parity.append({
                "seed": py_e["seed"],
                "return_diff": rd,
                "gold_spent_diff": gd,
                "stages_cleared_diff": cd,
                "hero_deaths_diff": dd,
            })

        total_runtime_errors = (
            sum(int(e["metrics"]["runtime_errors"]) for e in nospend_eps)
            + sum(int(e["metrics"]["runtime_errors"]) for e in heuristic_eps)
            + sum(int(e["metrics"]["runtime_errors"]) for e in trained_eps)
        )

        report = {
            "track": "7C_economy_rl",
            "seed": args.seed,
            "train_seed_range": [100, 2999],
            "val_seeds": [j["seed"] for j in val_jobs],
            "eval_seeds": test_seeds,
            "team_presets": TEAM_PRESETS,
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN_DIM, HIDDEN_DIM],
            "action_names": ACTION_NAMES,
            "max_k_per_hero": args.max_k,
            "hyperparameters": {
                "algorithm": "PPO_GRPO_CRN_MASKED_ECONOMY",
                "updates": args.updates,
                "pairs_per_update": args.pairs_per_update,
                "group_size": args.group_size,
                "episodes_per_update": eps_per_update,
                "num_workers": args.num_workers,
                "ppo_epochs": args.ppo_epochs,
                "minibatch_size": args.minibatch_size,
                "actor_lr": args.actor_lr,
                "critic_lr": args.critic_lr,
                "gamma": args.gamma,
                "gae_lambda": args.gae_lambda,
                "clip_eps": args.clip_eps,
                "target_kl": args.target_kl,
                "entropy_start": args.entropy_start,
                "entropy_end": args.entropy_end,
                "grad_clip_max_norm": GRAD_CLIP_MAX_NORM,
            },
            "best_update": best_update,
            "best_val_score": best_val_score,
            "val_baselines": {
                "no_spend_mean_return": val_nospend_mean,
                "heuristic_mean_return": val_heur_mean,
            },
            "total_env_steps": total_env_steps,
            "total_wall_s": round(time.time() - t_start, 2),
            "checkpoint_path": str(ckpt_path.relative_to(repo_root)).replace("\\", "/"),
            "exported_lua_path": str(lua_out_path.relative_to(repo_root)).replace("\\", "/"),
            "export_parity": export_parity,
            "end_to_end_parity": {
                "seeds_checked": test_seeds,
                "py_vs_lua_diff": max_ret_diff,
                "max_return_diff": max_ret_diff,
                "max_gold_spent_diff": max_gold_diff,
                "max_stages_cleared_diff": max_clr_diff,
                "max_hero_deaths_diff": max_dth_diff,
                "per_seed": per_seed_parity,
                "passed": (max_ret_diff == 0.0 and max_gold_diff == 0 and max_clr_diff == 0 and max_dth_diff == 0),
            },
            "runtime_errors": total_runtime_errors,
            "strategies": {
                "no_spend_baseline": aggregate_strategy_results(nospend_eps),
                "heuristic_driver": aggregate_strategy_results(heuristic_eps),
                "trained_economy_lua": aggregate_strategy_results(trained_eps),
            },
            "paired_deltas": {
                "trained_vs_no_spend": {
                    m: paired_delta_stats(trained_eps, nospend_eps, m)
                    for m in ("campaign_return", "stages_cleared", "boss_clear_rate", "hero_deaths", "gold_spent", "combined_items", "unresolved_defects")
                },
                "trained_vs_heuristic": {
                    m: paired_delta_stats(trained_eps, heuristic_eps, m)
                    for m in ("campaign_return", "stages_cleared", "boss_clear_rate", "hero_deaths", "gold_spent", "combined_items", "unresolved_defects")
                },
                "heuristic_vs_no_spend": {
                    m: paired_delta_stats(heuristic_eps, nospend_eps, m)
                    for m in ("campaign_return", "stages_cleared", "boss_clear_rate", "hero_deaths", "gold_spent", "combined_items", "unresolved_defects")
                },
            },
            "training_history": training_history,
        }

        report_path.parent.mkdir(parents=True, exist_ok=True)
        report_path.write_text(json.dumps(report, indent=2), encoding="utf-8")

        for s_name in ("no_spend_baseline", "heuristic_driver", "trained_economy_lua"):
            st = report["strategies"][s_name]
            print(
                f"[EVAL] {s_name:20s} ret={st['mean_campaign_return']:+.3f} "
                f"clr={st['mean_stages_cleared']:.2f} boss={st['mean_boss_clear_rate']*100:.1f}% "
                f"dth={st['mean_hero_deaths']:.2f} gold={st['mean_gold_spent']:.0f} "
                f"items={st['mean_items_bought']:.2f} hearts={st['mean_hearts_bought']:.2f} "
                f"sf={st['mean_snowflakes_bought']:.2f} defRem={st['mean_defects_removed']:.2f} "
                f"npc={st['mean_npc_actions']:.2f} comb={st['mean_combined_items']:.2f} "
                f"unresDef={st['mean_unresolved_defects']:.2f}",
                flush=True,
            )
        print(f"[Track 7C] py_vs_lua_diff={max_ret_diff}, runtime_errors={total_runtime_errors}")
        print(f"[Track 7C] Saved report to {report_path}")
        if total_runtime_errors != 0:
            raise RuntimeError(f"Observed {total_runtime_errors} runtime errors in eval!")
        if max_ret_diff != 0.0:
            print(f"[WARN] Non-zero py_vs_lua_diff observed: {max_ret_diff} (investigate pairs() order in underlying encounter!)")
    finally:
        pool.close()


if __name__ == "__main__":
    main()
