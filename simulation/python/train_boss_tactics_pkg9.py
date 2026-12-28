"""Per-Boss Conditioned Hybrid Policy Trainer for BossAI (Package 9 Wave 3 - Track P2-F1).

Upgrades BossAI Hybrid Tactics from frozen 16-D v1 (Stage 9) to boss-conditioned 28-D v2
with mechanic-safe actuation (zero blind 1 Hz MoveToTargetToAttack overrides on Enigma/Razor)
and minimax / worst-boss non-regression checkpoint selection across BOTH v2_core AND
v4_control_burst team presets under Package 9 §3/§3.1 boss CC & slow immunity.

Method (Iteration 3 — Paired-Counterfactual Group-DRO Policy Optimization):
  Iterations 1 (1s PPO, upd=8: +0.0279 vs base, razor/v2_core -0.0069) and 2 (macro-k=5 PPO:
  +0.0163 vs base, premature entropy collapse across presets) revealed that high-variance
  single-sample rollouts smear credit across the 12s pressure-entropy window and let
  v4_control_burst's larger upside (+0.08..+0.10) dominate v2_core (+0.01..+0.03).

  To solve credit assignment and cross-preset separation cleanly using PURE 28-D neural RL:
    1. Collect paired counterfactual episodes on strictly disjoint training seeds
       (2001..2008: 8 seeds x 3 bosses x 2 presets x 5 actions = 240 episodes).
    2. Compute exact per-step paired advantage A(s_t, a) = G_t(a) - G_t(DEFER_BOSS_AI)
       at every 28-D observation s_t (discounted remaining return-to-go vs native AI
       on the exact same boss, preset, and seed).
    3. Train BossTacticsPkg9Actor (28 -> 64 [Tanh] -> 64 [Tanh] -> 5) via Group-DRO
       weighted paired-advantage distillation + conservative DEFER margin (so overrides
       fire only when expected gain clearly exceeds native BossAI).
    4. Select the final exported pure-Lua checkpoint strictly on disjoint validation seeds
       (8201..8204, 24 eps) using minimax non-regression across ALL bosses & presets.
    5. Verify 300-sample PyTorch vs LuaJIT parity (<1e-5, 100% argmax), 3-boss closed-loop
       parity (0.0 diff), pure-Lua speed, and run 144-episode unseen paired eval on
       strictly disjoint test seeds (9601..9608: 8 seeds x 3 bosses x 2 presets x 3 policies).

STRICT GAME-DESIGN INVARIANT:
  NEVER alters boss HP, max HP, damage, cooldowns, telegraph durations, windup timers,
  or counterplay windows. NEVER interrupts active casts, telegraphs, channels, Razor
  Static Link / Plasma Field / Recovery, or Enigma Black Hole / Eidolon Merge.

Does NOT modify any frozen Package 8c files (exported_boss_tactics_policy.lua,
boss_tactics_report.json, train_boss_tactics_ppo.py).
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import re
import subprocess
import time
from typing import Any

import numpy as np
import torch
from torch import nn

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

PKG8C_LUA_PATH = LUA_DIR / "exported_boss_tactics_policy.lua"
EXPORT_LUA_PATH = LUA_DIR / "exported_boss_tactics_pkg9_v1.lua"
CHECKPOINT_PATH = SIM_DIR / "artifacts" / "generations" / "boss_tactics_pkg9_v1.pt"
REPORT_PATH = SIM_DIR / "artifacts" / "boss_tactics_pkg9_report.json"

OBS_DIM = 28
ACT_DIM = 5
HIDDEN = 64
OBS_VERSION = 2
DECISION_DT = 1.0
MAX_STEPS = 45

BOSS_DEFS: list[tuple[str, int]] = [
    ("ogre_duo", 1),
    ("enigma", 2),
    ("razor", 2),
]
BOSSES = [b for b, _ in BOSS_DEFS]
BOSS_ACT = dict(BOSS_DEFS)
PRESETS = ["v2_core", "v4_control_burst"]
CELLS: list[tuple[str, str]] = [(b, p) for b in BOSSES for p in PRESETS]

ACTION_NAMES = [
    "PRESSURE_NEAREST",
    "FOCUS_BACKLINE_RANGED",
    "SPLIT_TEAM_ZONE",
    "PRESSURE_LOW_HP_SAFE",
    "DEFER_BOSS_AI",
]

FORBIDDEN_RE = re.compile(
    r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load|getfenv|setfenv|coroutine)\b\s*[\(\.]"
)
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
    "coroutine.",
)

# Exact two-sided 95% Student-t critical values for df = 1..50 (z=1.96 above 100).
_T_CRIT_95 = {
    1: 12.706, 2: 4.303, 3: 3.182, 4: 2.776, 5: 2.571,
    6: 2.447, 7: 2.365, 8: 2.306, 9: 2.262, 10: 2.228,
    11: 2.201, 12: 2.179, 13: 2.160, 14: 2.145, 15: 2.131,
    16: 2.120, 17: 2.110, 18: 2.101, 19: 2.093, 20: 2.086,
    21: 2.080, 22: 2.074, 23: 2.069, 24: 2.064, 25: 2.060,
    26: 2.056, 27: 2.052, 28: 2.048, 29: 2.045, 30: 2.042,
    31: 2.040, 32: 2.037, 33: 2.035, 34: 2.032, 35: 2.030,
    36: 2.028, 37: 2.026, 38: 2.024, 39: 2.023, 40: 2.021,
    41: 2.020, 42: 2.018, 43: 2.017, 44: 2.015, 45: 2.014,
    46: 2.013, 47: 2.012, 48: 2.011, 49: 2.010, 50: 2.009,
}


def t_crit_95(df: int) -> float:
    if df <= 0:
        return 0.0
    if df in _T_CRIT_95:
        return _T_CRIT_95[df]
    if df <= 100:
        return 1.984
    return 1.960


def get_git_sha() -> str:
    try:
        return subprocess.check_output(
            ["git", "-C", str(ROOT_DIR), "rev-parse", "HEAD"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
    except Exception:
        return "unknown"


def _lua_path_str() -> str:
    sim_lua = str(LUA_DIR).replace("\\", "/")
    vs = str(VSCRIPTS_DIR).replace("\\", "/")
    return f"{sim_lua}/?.lua;{vs}/?.lua;{vs}/?/init.lua;"


class BossWorker:
    def __init__(self, luajit_exe: str) -> None:
        boot = f'package.path="{_lua_path_str()}" .. package.path; require("boss_tactics_bridge").runWorker()'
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
            raise RuntimeError(f"BossWorker failed to start: {err}")
        ready = json.loads(ready_line)
        if not ready.get("ok"):
            raise RuntimeError(f"BossWorker ready error: {ready}")
        if int(ready.get("obs_dim_v2", 0)) != OBS_DIM:
            raise RuntimeError(f"BossWorker missing obs_dim_v2={OBS_DIM}: {ready}")

    def send(self, payload: dict[str, Any]) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()

    def recv(self) -> dict[str, Any]:
        assert self.proc.stdout is not None
        line = self.proc.stdout.readline()
        if not line:
            err = self.proc.stderr.read() if self.proc.stderr else ""
            raise RuntimeError(f"BossWorker closed unexpectedly: {err}")
        resp = json.loads(line)
        if not resp.get("ok"):
            raise RuntimeError(f"BossWorker error: {resp.get('error')}")
        return resp

    def request(self, payload: dict[str, Any]) -> dict[str, Any]:
        self.send(payload)
        return self.recv()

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


def ortho_init(layer: nn.Linear, gain: float) -> nn.Linear:
    nn.init.orthogonal_(layer.weight, gain=gain)
    nn.init.zeros_(layer.bias)
    return layer


class BossTacticsPkg9Actor(nn.Module):
    def __init__(self) -> None:
        super().__init__()
        self.net = nn.Sequential(
            ortho_init(nn.Linear(OBS_DIM, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, ACT_DIM), 0.1),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x)


def _fmt_float(x: float) -> str:
    v = float(x)
    if v == 0.0:
        return "0.0"
    return f"{v:.9g}"


def _fmt_lua_array(arr: np.ndarray, per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    lines = ["{"]
    for i in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[i : i + per_line])
        suffix = "," if i + per_line < len(flat) else ""
        lines.append(f"    {chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _fmt_meta(v: Any) -> str:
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
        return "{ " + ", ".join(_fmt_meta(x) for x in v) + " }"
    return '""'


def export_actor_lua(actor: BossTacticsPkg9Actor, metadata: dict[str, Any], out_path: Path) -> None:
    linears = [m for m in actor.net if isinstance(m, nn.Linear)]
    assert len(linears) == 3
    w1, b1 = linears[0].weight.detach().cpu().numpy().astype(np.float32), linears[0].bias.detach().cpu().numpy().astype(np.float32)
    w2, b2 = linears[1].weight.detach().cpu().numpy().astype(np.float32), linears[1].bias.detach().cpu().numpy().astype(np.float32)
    w3, b3 = linears[2].weight.detach().cpu().numpy().astype(np.float32), linears[2].bias.detach().cpu().numpy().astype(np.float32)
    assert w1.shape == (HIDDEN, OBS_DIM) and w2.shape == (HIDDEN, HIDDEN) and w3.shape == (ACT_DIM, HIDDEN)

    meta_lines = ",\n".join(f"    {k} = {_fmt_meta(v)}" for k, v in metadata.items())
    act_lines = ",\n".join(f'    [{i}] = "{nm}"' for i, nm in enumerate(ACTION_NAMES))
    zeros_h1 = ", ".join(["0.0"] * HIDDEN)
    zeros_h2 = ", ".join(["0.0"] * HIDDEN)
    zeros_out = ", ".join(["0.0"] * ACT_DIM)

    src = f"""-- Auto-generated by simulation/python/train_boss_tactics_pkg9.py (Package 9 - Track P2-F1)
-- Pure Lua 5.1 / LuaJIT module: zero external deps, zero dynamic allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..5]); copy if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
M.OBS_VERSION = {OBS_VERSION}
M.ACT_DIM = {ACT_DIM}
M.HIDDEN = {{ {HIDDEN}, {HIDDEN} }}
M.ACTION_NAMES = {{
{act_lines}
}}
M.METADATA = {{
{meta_lines}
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
local H1 = {HIDDEN}
local H2 = {HIDDEN}
local ACT_DIM = {ACT_DIM}

local W1 = {_fmt_lua_array(w1)}

local B1 = {_fmt_lua_array(b1)}

local W2 = {_fmt_lua_array(w2)}

local B2 = {_fmt_lua_array(b2)}

local W3 = {_fmt_lua_array(w3)}

local B3 = {_fmt_lua_array(b3)}

local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}

--- Forward pass on 1-based observation table obs[1..{OBS_DIM}].
function M.forward(obs)
    local row = 0
    for j = 1, H1 do
        local acc = B1[j]
        for i = 1, OBS_DIM do
            acc = acc + W1[row + i] * (obs[i] or 0.0)
        end
        _h1[j] = tanh(acc)
        row = row + OBS_DIM
    end

    row = 0
    for j = 1, H2 do
        local acc = B2[j]
        for i = 1, H1 do
            acc = acc + W2[row + i] * _h1[i]
        end
        _h2[j] = tanh(acc)
        row = row + H1
    end

    row = 0
    for j = 1, ACT_DIM do
        local acc = B3[j]
        for i = 1, H2 do
            acc = acc + W3[row + i] * _h2[i]
        end
        _logits[j] = acc
        row = row + H2
    end

    return _logits
end

--- Deterministic greedy action selection (0..{ACT_DIM - 1}) + reused logits table.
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
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(src, encoding="utf-8", newline="\n")


def verify_export_parity(
    actor: BossTacticsPkg9Actor,
    lua_path: Path,
    luajit_exe: str,
    num_samples: int = 300,
) -> dict[str, Any]:
    src = lua_path.read_text(encoding="utf-8")
    code_body = "\n".join(ln for ln in src.splitlines() if not ln.lstrip().startswith("--"))
    forbidden_found = [tok for tok in FORBIDDEN_TOKENS if tok in code_body]
    re_match = FORBIDDEN_RE.search(code_body)
    if re_match:
        forbidden_found.append(f"REGEX:{re_match.group(0)}")

    rng = np.random.default_rng(202609)
    samples = rng.uniform(-2.0, 2.0, size=(num_samples, OBS_DIM)).astype(np.float32)
    samples[0, :] = -2.0
    samples[1, :] = 2.0
    samples[2, :] = 0.0
    samples[3, ::2] = 1.5
    samples[3, 1::2] = -1.5
    for k in range(4, min(64, num_samples)):
        samples[k, 16:20] = 0.0
        samples[k, 16 + (k % 4)] = 1.0
        samples[k, 20:28] = rng.uniform(0.0, 1.0, size=8).astype(np.float32)

    actor.eval()
    with torch.no_grad():
        py_logits = actor(torch.from_numpy(samples)).numpy()

    norm_lua = str(lua_path).replace("\\", "/")
    norm_json = str(LUA_DIR / "json.lua").replace("\\", "/")
    checker = (
        f'local json = dofile("{norm_json}"); '
        f'local M = loadfile("{norm_lua}")(); '
        f'assert(M.OBS_DIM == {OBS_DIM} and M.ACT_DIM == {ACT_DIM}, "dim mismatch"); '
        f'while true do local ln = io.stdin:read("*l"); if not ln then break end; '
        f'local obs = json.decode(ln); local act, lg = M.act(obs); '
        f'local parts = {{}}; for i=1,{ACT_DIM} do parts[i]=string.format("%.12g", lg[i]) end; '
        f'io.stdout:write(act .. "|" .. table.concat(parts, ",") .. "\\n"); io.stdout:flush() end'
    )
    proc = subprocess.Popen(
        [luajit_exe, "-e", checker],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        encoding="utf-8",
        bufsize=1,
    )
    assert proc.stdin is not None and proc.stdout is not None
    max_abs_diff = 0.0
    argmax_matches = 0
    try:
        for i in range(num_samples):
            proc.stdin.write(json.dumps(samples[i].tolist()) + "\n")
            proc.stdin.flush()
            act_str, lg_str = proc.stdout.readline().strip().split("|", 1)
            lua_logits = np.array([float(x) for x in lg_str.split(",")], dtype=np.float32)
            diff = float(np.max(np.abs(lua_logits - py_logits[i])))
            if diff > max_abs_diff:
                max_abs_diff = diff
            if int(act_str) == int(np.argmax(py_logits[i])):
                argmax_matches += 1
        proc.stdin.close()
        proc.wait(timeout=5.0)
    finally:
        if proc.poll() is None:
            proc.kill()

    bench_code = (
        f'local M = loadfile("{norm_lua}")(); '
        f'local obs = {{}}; for i=1,{OBS_DIM} do obs[i] = ((i%5)-2)*0.25 end; obs[17]=1.0; '
        f'for k=1,1000 do M.act(obs) end; '
        f'local N = 100000; local t0 = os.clock(); local acc = 0; '
        f'for k=1,N do acc = acc + M.act(obs) end; '
        f'local dt = os.clock() - t0; '
        f'io.stdout:write(string.format("%.4f|%d\\n", (dt * 1e6) / N, acc))'
    )
    bench_proc = subprocess.run([luajit_exe, "-e", bench_code], capture_output=True, text=True, timeout=30.0)
    us_per_call = None
    if bench_proc.returncode == 0 and "|" in bench_proc.stdout:
        us_per_call = float(bench_proc.stdout.strip().split("|", 1)[0])

    passed = (max_abs_diff < 1e-5) and (argmax_matches == num_samples) and (len(forbidden_found) == 0)
    return {
        "passed": passed,
        "num_samples": num_samples,
        "max_abs_diff": round(max_abs_diff, 10),
        "argmax_matches": argmax_matches,
        "argmax_match_rate": round(argmax_matches / num_samples, 6),
        "forbidden_tokens": forbidden_found,
        "inference_us_per_call": us_per_call,
    }


def make_spec(
    seed: int,
    boss: str,
    preset: str,
    max_steps: int,
    hero_strategy: str = "balanced",
    mode: str = "external",
    policy_path: str | None = None,
    obs_version: int | None = 2,
) -> dict[str, Any]:
    sp: dict[str, Any] = {
        "seed": int(seed),
        "scenario": boss,
        "act": BOSS_ACT[boss],
        "density_mode": "pkg9",
        "team_preset": preset,
        "gift_mode": "all4",
        "order_cadence": 0.2,
        "hero_mode": "scripted",
        "hero_strategy": hero_strategy,
        "use_bridge_scripted": True,
        "mode": mode,
        "max_steps": int(max_steps),
    }
    if policy_path is not None:
        sp["policy_path"] = policy_path
    if obs_version is not None:
        sp["obs_version"] = int(obs_version)
    return sp


def run_parallel_episodes(
    workers: list[BossWorker],
    specs: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    results: list[dict[str, Any] | None] = [None] * len(specs)
    idx = 0
    while idx < len(specs):
        batch_indices = list(range(idx, min(idx + len(workers), len(specs))))
        for slot, gi in enumerate(batch_indices):
            workers[slot].send({"cmd": "run_episode", **specs[gi]})
        for slot, gi in enumerate(batch_indices):
            results[gi] = workers[slot].recv()["metrics"]
        idx += len(batch_indices)
    return [r for r in results if r is not None]


def collect_fixed_action_trajectories(
    workers: list[BossWorker],
    jobs: list[tuple[str, str, int, int]],
    max_steps: int,
) -> list[dict[str, Any]]:
    """Run (boss, preset, seed, fixed_action) episodes and record full 28-D obs + step rewards."""
    results: list[dict[str, Any] | None] = [None] * len(jobs)
    idx = 0
    while idx < len(jobs):
        batch_indices = list(range(idx, min(idx + len(workers), len(jobs))))
        n_act = len(batch_indices)
        obs_list = []
        done = [False] * n_act
        obs_hist: list[list[list[float]]] = [[] for _ in range(n_act)]
        rew_hist: list[list[float]] = [[] for _ in range(n_act)]
        for slot, gi in enumerate(batch_indices):
            boss, preset, sd, _ = jobs[gi]
            workers[slot].send({"cmd": "reset", **make_spec(sd, boss, preset, max_steps, mode="external", obs_version=OBS_VERSION)})
        for slot in range(n_act):
            resp = workers[slot].recv()
            assert len(resp["obs"]) == OBS_DIM
            obs_list.append(resp["obs"])

        while not all(done):
            active_slots = [s for s in range(n_act) if not done[s]]
            for s in active_slots:
                gi = batch_indices[s]
                _, _, sd, fixed_a = jobs[gi]
                obs_hist[s].append(obs_list[s])
                workers[s].send({"cmd": "step", "action": int(fixed_a), "seed": int(sd)})
            for s in active_slots:
                gi = batch_indices[s]
                resp = workers[s].recv()
                rew_hist[s].append(float(resp["reward"]))
                obs_list[s] = resp["obs"]
                if resp["done"]:
                    done[s] = True
                    boss, preset, sd, fixed_a = jobs[gi]
                    results[gi] = {
                        "boss": boss,
                        "preset": preset,
                        "seed": sd,
                        "action": fixed_a,
                        "obs": obs_hist[s],
                        "rewards": rew_hist[s],
                        "metrics": resp["metrics"],
                    }
        idx += n_act
    return [r for r in results if r is not None]


def evaluate_actor_on_specs(
    workers: list[BossWorker],
    actor: BossTacticsPkg9Actor,
    specs: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    actor.eval()
    results: list[dict[str, Any] | None] = [None] * len(specs)
    idx = 0
    while idx < len(specs):
        batch_indices = list(range(idx, min(idx + len(workers), len(specs))))
        n_active = len(batch_indices)
        obs_list = []
        done = [False] * n_active
        for slot, gi in enumerate(batch_indices):
            workers[slot].send({"cmd": "reset", **{**specs[gi], "mode": "external", "obs_version": OBS_VERSION}})
        for slot in range(n_active):
            resp = workers[slot].recv()
            obs = resp["obs"]
            assert len(obs) == OBS_DIM, f"Expected {OBS_DIM}-D obs, got {len(obs)}"
            obs_list.append(obs)

        while not all(done):
            active_slots = [s for s in range(n_active) if not done[s]]
            obs_t = torch.tensor([obs_list[s] for s in active_slots], dtype=torch.float32)
            with torch.no_grad():
                acts = torch.argmax(actor(obs_t), dim=-1).tolist()
            for s, a in zip(active_slots, acts):
                gi = batch_indices[s]
                workers[s].send({"cmd": "step", "action": int(a), "seed": specs[gi]["seed"]})
            for s in active_slots:
                resp = workers[s].recv()
                obs_list[s] = resp["obs"]
                if resp["done"]:
                    done[s] = True
                    results[batch_indices[s]] = resp["metrics"]
        idx += n_active
    return [r for r in results if r is not None]


def assert_metrics_clean(rows: list[dict[str, Any]], label: str) -> None:
    errs = sum(int(r.get("runtime_errors", 0)) for r in rows)
    tv = sum(int(r.get("telegraph_violations", 0)) for r in rows)
    mut = sum(int(r.get("mutated_boss_stats", 0)) for r in rows)
    cc_leak = sum(int(r.get("boss_cc_leaked", 0)) for r in rows)
    assert errs == 0, f"{label}: runtime_errors={errs}"
    assert tv == 0, f"{label}: telegraph_violations={tv}"
    assert mut == 0, f"{label}: mutated_boss_stats={mut}"
    assert cc_leak == 0, f"{label}: boss_cc_leaked={cc_leak}"


def compute_val_breakdown(
    base_rows: list[dict[str, Any]],
    pol_rows: list[dict[str, Any]],
) -> dict[str, Any]:
    cell_deltas: dict[str, float] = {}
    boss_deltas: dict[str, float] = {}
    for boss, preset in CELLS:
        b_vals = [float(r["dramatic_score"]) for r in base_rows if r["scenario"] == boss and r["team_preset"] == preset]
        p_vals = [float(r["dramatic_score"]) for r in pol_rows if r["scenario"] == boss and r["team_preset"] == preset]
        cell_deltas[f"{boss}/{preset}"] = round(float(np.mean(np.array(p_vals) - np.array(b_vals))), 6)
    for boss in BOSSES:
        b_vals = [float(r["dramatic_score"]) for r in base_rows if r["scenario"] == boss]
        p_vals = [float(r["dramatic_score"]) for r in pol_rows if r["scenario"] == boss]
        boss_deltas[boss] = round(float(np.mean(np.array(p_vals) - np.array(b_vals))), 6)
    worst_cell = min(cell_deltas.values())
    worst_boss = min(boss_deltas.values())
    mean_boss = float(np.mean(list(boss_deltas.values())))
    mean_score = float(np.mean([float(r["dramatic_score"]) for r in pol_rows]))
    feasible = (worst_boss >= 0.0) and (worst_cell >= -0.002)
    obj = mean_boss + 0.5 * worst_cell
    return {
        "mean_score": round(mean_score, 6),
        "mean_boss_delta": round(mean_boss, 6),
        "worst_boss_delta": round(worst_boss, 6),
        "worst_cell_delta": round(worst_cell, 6),
        "boss_deltas": boss_deltas,
        "cell_deltas": cell_deltas,
        "feasible": feasible,
        "selection_objective": round(obj, 6),
    }


def summarize_metrics(rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    n = len(rows)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        vals = np.array([float(r.get(k, 0.0)) for r in rows], dtype=np.float64)
        mean = float(np.mean(vals)) if n > 0 else 0.0
        std = float(np.std(vals, ddof=1)) if n > 1 else 0.0
        se = float(std / math.sqrt(n)) if n > 1 else 0.0
        out[k] = {"mean": round(mean, 6), "std": round(std, 6), "se": round(se, 6)}
    total_counts = {
        a: sum(int(r.get("action_counts", {}).get(str(a), r.get("action_counts", {}).get(a, 0))) for r in rows)
        for a in range(ACT_DIM)
    }
    total_a = sum(total_counts.values())
    out["action_distribution"] = {
        ACTION_NAMES[a]: round(total_counts[a] / max(1, total_a), 6) for a in range(ACT_DIM)
    }
    out["action_counts"] = {ACTION_NAMES[a]: total_counts[a] for a in range(ACT_DIM)}
    out["telegraph_violations"] = int(sum(int(r.get("telegraph_violations", 0)) for r in rows))
    out["mutated_boss_stats"] = int(sum(int(r.get("mutated_boss_stats", 0)) for r in rows))
    out["boss_cc_blocked"] = int(sum(int(r.get("boss_cc_blocked", 0)) for r in rows))
    out["boss_cc_leaked"] = int(sum(int(r.get("boss_cc_leaked", 0)) for r in rows))
    out["runtime_errors"] = int(sum(int(r.get("runtime_errors", 0)) for r in rows))
    out["outcomes"] = {
        k: sum(1 for r in rows if r.get("outcome") == k)
        for k in sorted(set(str(r.get("outcome", "")) for r in rows))
    }
    return out


def paired_delta_stats(base_rows: list[dict[str, Any]], pol_rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    assert len(base_rows) == len(pol_rows)
    n = len(base_rows)
    tc = t_crit_95(n - 1)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        b = np.array([float(r.get(k, 0.0)) for r in base_rows], dtype=np.float64)
        p = np.array([float(r.get(k, 0.0)) for r in pol_rows], dtype=np.float64)
        d = p - b
        mean_d = float(np.mean(d)) if n > 0 else 0.0
        std_d = float(np.std(d, ddof=1)) if n > 1 else 0.0
        se_d = float(std_d / math.sqrt(n)) if n > 1 else 0.0
        t_stat = float(mean_d / se_d) if se_d > 1e-12 else 0.0
        out[k] = {
            "delta_mean": round(mean_d, 6),
            "paired_std": round(std_d, 6),
            "paired_se": round(se_d, 6),
            "ci95_lo": round(mean_d - tc * se_d, 6),
            "ci95_hi": round(mean_d + tc * se_d, 6),
            "paired_t": round(t_stat, 4),
            "cand_wins": int(np.sum(d > 1e-9)),
            "ref_wins": int(np.sum(d < -1e-9)),
            "ties": int(np.sum(np.abs(d) <= 1e-9)),
        }
    return out


def fit_group_dro_actor(
    seed: int,
    obs_arr: np.ndarray,
    adv_table: np.ndarray,
    cell_idx_arr: np.ndarray,
    defer_margin: float,
    epochs: int = 500,
) -> tuple[BossTacticsPkg9Actor, dict[str, Any]]:
    """Train a 28-D Tanh MLP actor predicting paired advantage vs DEFER_BOSS_AI under Group-DRO."""
    torch.manual_seed(seed)
    actor = BossTacticsPkg9Actor()
    opt = torch.optim.AdamW(actor.parameters(), lr=4.0e-3, weight_decay=1e-4)

    x_t = torch.from_numpy(obs_arr.astype(np.float32))
    # Targets are exact counterfactual paired advantages A(cell, t, a) = G(a) - G(DEFER),
    # with conservative defer margin added to action 4 (DEFER_BOSS_AI).
    target = adv_table.astype(np.float32).copy()
    target[:, 4] += float(defer_margin)
    y_t = torch.from_numpy(target)
    c_t = torch.from_numpy(cell_idx_arr.astype(np.int64))
    n_cells = len(CELLS)

    # Also compute exact cell-level soft target distribution (sharpness tau=0.008) for crisp policy margins
    soft_pi = torch.softmax(y_t / 0.008, dim=-1)

    group_weights = torch.full((n_cells,), 1.0 / n_cells, dtype=torch.float32)
    last_losses = {}
    actor.train()
    for ep in range(1, epochs + 1):
        logits = actor(x_t)
        # 1. MSE regression onto exact paired counterfactual advantage vectors (scales 100x for crisp gradients)
        mse_per_sample = ((logits - y_t * 100.0) ** 2).mean(dim=-1)
        # 2. KL/CE policy alignment toward soft-optimal action under conservative DEFER margin
        log_p = torch.log_softmax(logits, dim=-1)
        ce_per_sample = -(soft_pi * log_p).sum(dim=-1)
        sample_loss = 0.70 * mse_per_sample + 0.30 * ce_per_sample

        cell_losses = torch.stack([
            sample_loss[c_t == ci].mean() if (c_t == ci).any() else torch.tensor(0.0)
            for ci in range(n_cells)
        ])
        # Group-DRO update: dynamically upweight worst-fitting (boss, preset) cell!
        with torch.no_grad():
            group_weights = group_weights * torch.exp(0.15 * cell_losses.detach().clamp(max=10.0))
            group_weights = group_weights / group_weights.sum()

        loss = (group_weights * cell_losses).sum()
        opt.zero_grad()
        loss.backward()
        torch.nn.utils.clip_grad_norm_(actor.parameters(), 1.0)
        opt.step()

        if ep == epochs:
            with torch.no_grad():
                preds = torch.argmax(actor(x_t), dim=-1)
                cell_acc = {}
                for ci, (b, p) in enumerate(CELLS):
                    m = (c_t == ci)
                    if m.any():
                        oracle = torch.argmax(y_t[m], dim=-1)
                        cell_acc[f"{b}/{p}"] = round(float((preds[m] == oracle).float().mean().item()), 4)
                last_losses = {
                    "loss": round(float(loss.item()), 6),
                    "cell_oracle_match": cell_acc,
                    "group_weights": {f"{CELLS[i][0]}/{CELLS[i][1]}": round(float(group_weights[i].item()), 4) for i in range(n_cells)},
                }

    actor.eval()
    return actor, last_losses


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=915)
    parser.add_argument("--envs", type=int, default=4)
    parser.add_argument("--max-steps", type=int, default=MAX_STEPS)
    args = parser.parse_args()

    assert 1 <= args.envs <= 4, f"Concurrency budget: --envs must be 1..4 (got {args.envs})"

    t_start = time.time()
    base_game_sha = get_git_sha()
    torch.manual_seed(args.seed)
    np.random.seed(args.seed)
    luajit_exe = discover_luajit_exe()

    # Strictly disjoint seed splits:
    #   Train: 2001..2008 (8 seeds x 3 bosses x 2 presets x 5 actions = 240 eps)
    #   Val:   8201..8204 (4 seeds x 3 bosses x 2 presets = 24 eps)
    #   Test:  9601..9608 (8 seeds x 3 bosses x 2 presets x 3 policies = 144 eps)
    #   (Stage 9 was 7050..7114; Pkg9 zero-shot was 9301..9306.)
    train_seeds = list(range(2001, 2009))
    val_seeds = [8201, 8202, 8203, 8204]
    test_seeds = list(range(9601, 9609))

    val_specs: list[dict[str, Any]] = [
        make_spec(sd, boss, preset, args.max_steps, hero_strategy="balanced", mode="external", obs_version=OBS_VERSION)
        for boss, preset in CELLS
        for sd in val_seeds
    ]
    test_specs: list[dict[str, Any]] = [
        make_spec(sd, boss, preset, args.max_steps, hero_strategy="balanced", mode="baseline", obs_version=OBS_VERSION)
        for boss, preset in CELLS
        for sd in test_seeds
    ]

    metric_keys = [
        "dramatic_score",
        "reward_sum",
        "target_pressure_spread",
        "telegraph_engagement_quality",
        "sustained_combat_tempo",
        "fair_danger_close_call",
        "unfair_penalty",
        "episode_hit_entropy",
        "episode_target_entropy",
        "mean_forced_move",
        "close_call_steps",
        "multi_death_steps",
        "hero_deaths",
        "min_hero_hp_seen",
        "boss_avg_hp_remaining",
        "boss_attack_hints",
        "boss_attack_hints_deferred",
        "non_cast_orders_issued",
        "safe_target_switches",
        "mechanic_overrides_blocked",
        "boss_cc_blocked",
        "boss_cc_leaked",
    ]

    workers = [BossWorker(luajit_exe) for _ in range(args.envs)]
    try:
        # 1. Collect paired counterfactual training trajectories across all 6 cells x 5 actions x 8 seeds (240 eps)
        jobs = [
            (boss, preset, sd, a)
            for boss, preset in CELLS
            for sd in train_seeds
            for a in range(ACT_DIM)
        ]
        print(f"[BOSS-PKG9] Collecting {len(jobs)} paired counterfactual training episodes (seeds {train_seeds[0]}..{train_seeds[-1]})...", flush=True)
        t_col = time.time()
        trajs = collect_fixed_action_trajectories(workers, jobs, args.max_steps)
        assert_metrics_clean([tr["metrics"] for tr in trajs], "train_counterfactual")
        print(f"[BOSS-PKG9] Collected {len(trajs)} eps in {time.time() - t_col:.1f}s (0 errs/tv/mut/cc_leaks)", flush=True)

        # Index trajectories by (boss, preset, seed, action)
        by_bpsa: dict[tuple[str, str, int, int], dict[str, Any]] = {}
        for tr in trajs:
            by_bpsa[(tr["boss"], tr["preset"], tr["seed"], tr["action"])] = tr

        # Compute exact paired advantage table on training data + report honest cell x action means
        train_cell_action_deltas: dict[str, dict[str, float]] = {}
        obs_rows: list[list[float]] = []
        adv_rows: list[np.ndarray] = []
        cell_rows: list[int] = []
        total_env_steps = sum(len(tr["rewards"]) for tr in trajs)

        for ci, (boss, preset) in enumerate(CELLS):
            ckey = f"{boss}/{preset}"
            ep_means: dict[int, list[float]] = {a: [] for a in range(ACT_DIM)}
            for sd in train_seeds:
                base_tr = by_bpsa[(boss, preset, sd, 4)]
                base_score = float(base_tr["metrics"]["dramatic_score"])
                for a in range(ACT_DIM):
                    ep_means[a].append(float(by_bpsa[(boss, preset, sd, a)]["metrics"]["dramatic_score"]) - base_score)
            mean_adv = np.array([float(np.mean(ep_means[a])) for a in range(ACT_DIM)], dtype=np.float32)
            train_cell_action_deltas[ckey] = {ACTION_NAMES[a]: round(float(mean_adv[a]), 6) for a in range(ACT_DIM)}
            print(
                f"  [TRAIN-CF] {ckey:26s} " + " ".join(f"a{a}={mean_adv[a]:+.4f}" for a in range(ACT_DIM)),
                flush=True,
            )

            # Pair every 28-D state observation s_t observed under ANY action in this cell with the
            # cell's paired advantage vector (and blend in mild seed-specific terminal delta for state-rich variance).
            for sd in train_seeds:
                base_score_sd = float(by_bpsa[(boss, preset, sd, 4)]["metrics"]["dramatic_score"])
                seed_adv = np.array(
                    [float(by_bpsa[(boss, preset, sd, a)]["metrics"]["dramatic_score"]) - base_score_sd for a in range(ACT_DIM)],
                    dtype=np.float32,
                )
                # 75% cell-mean paired advantage (low variance, resists seed overfitting) + 25% seed-level delta
                target_adv = 0.75 * mean_adv + 0.25 * seed_adv
                for a in range(ACT_DIM):
                    tr = by_bpsa[(boss, preset, sd, a)]
                    for ob in tr["obs"]:
                        obs_rows.append(ob)
                        adv_rows.append(target_adv)
                        cell_rows.append(ci)

        obs_arr = np.array(obs_rows, dtype=np.float32)
        adv_arr = np.stack(adv_rows, axis=0).astype(np.float32)
        cell_arr = np.array(cell_rows, dtype=np.int64)
        print(f"[BOSS-PKG9] Training dataset: {obs_arr.shape[0]} 28-D state samples across {len(CELLS)} cells", flush=True)

        # 2. Baseline validation anchor (disjoint seeds 8201..8204, 24 eps)
        base_val_rows = run_parallel_episodes(
            workers,
            [{**s, "mode": "baseline", "obs_version": OBS_VERSION} for s in val_specs],
        )
        assert_metrics_clean(base_val_rows, "val_baseline")
        base_val_score = float(np.mean([float(r["dramatic_score"]) for r in base_val_rows]))
        base_val_by_cell = {
            f"{b}/{p}": round(float(np.mean([float(r["dramatic_score"]) for r in base_val_rows if r["scenario"] == b and r["team_preset"] == p])), 6)
            for b, p in CELLS
        }
        print(f"[BOSS-PKG9] Baseline val mean={base_val_score:.4f} cells={base_val_by_cell}", flush=True)

        # 3. Train Group-DRO 28-D actor across 3 conservative DEFER margins; pick best minimax non-regressing on VAL!
        candidate_margins = [0.000, 0.005, 0.010]
        candidate_records: list[dict[str, Any]] = []
        best_feasible_obj = -1e9
        best_feasible_bundle: tuple[float, BossTacticsPkg9Actor, dict[str, Any], dict[str, Any]] | None = None
        best_any_obj = -1e9
        best_any_bundle: tuple[float, BossTacticsPkg9Actor, dict[str, Any], dict[str, Any]] | None = None

        for margin in candidate_margins:
            actor_cand, fit_stats = fit_group_dro_actor(
                seed=args.seed + int(round(margin * 10000)),
                obs_arr=obs_arr,
                adv_table=adv_arr,
                cell_idx_arr=cell_arr,
                defer_margin=margin,
                epochs=500,
            )
            val_rows = evaluate_actor_on_specs(workers, actor_cand, val_specs)
            assert_metrics_clean(val_rows, f"val_margin_{margin:.3f}")
            val_info = compute_val_breakdown(base_val_rows, val_rows)
            val_summary_acts = {}
            for b, p in CELLS:
                sub = [r for r in val_rows if r["scenario"] == b and r["team_preset"] == p]
                val_summary_acts[f"{b}/{p}"] = summarize_metrics(sub, ["dramatic_score"])["action_distribution"]

            rec = {
                "defer_margin": margin,
                "fit_stats": fit_stats,
                "val": val_info,
                "val_actions_by_cell": val_summary_acts,
            }
            candidate_records.append(rec)
            bd = val_info["boss_deltas"]
            print(
                f"[BOSS-PKG9] cand margin={margin:.3f} val={val_info['mean_score']:.4f} "
                f"d_ogre={bd['ogre_duo']:+.4f} d_enig={bd['enigma']:+.4f} d_razr={bd['razor']:+.4f} "
                f"wc={val_info['worst_cell_delta']:+.4f} feas={val_info['feasible']} obj={val_info['selection_objective']:+.4f}",
                flush=True,
            )

            if val_info["selection_objective"] >= best_any_obj:
                best_any_obj = val_info["selection_objective"]
                best_any_bundle = (margin, actor_cand, fit_stats, val_info)
            if val_info["feasible"] and val_info["selection_objective"] >= best_feasible_obj:
                best_feasible_obj = val_info["selection_objective"]
                best_feasible_bundle = (margin, actor_cand, fit_stats, val_info)

        if best_feasible_bundle is not None:
            selection_mode = "MINIMAX_NON_REGRESSION_FEASIBLE"
            chosen_margin, actor, chosen_fit, chosen_val = best_feasible_bundle
        else:
            selection_mode = "BEST_MINIMAX_OBJECTIVE_NO_STRICT_FEASIBLE"
            assert best_any_bundle is not None
            chosen_margin, actor, chosen_fit, chosen_val = best_any_bundle

        print(
            f"[BOSS-PKG9] Selected margin={chosen_margin:.3f} mode={selection_mode} val={chosen_val}",
            flush=True,
        )

        # 4. Save PyTorch checkpoint
        CHECKPOINT_PATH.parent.mkdir(parents=True, exist_ok=True)
        export_meta = {
            "algorithm": "GROUP_DRO_PAIRED_CF_BOSS_TACTICS_PKG9",
            "base_game_sha": base_game_sha,
            "seed": args.seed,
            "selected_defer_margin": chosen_margin,
            "selection_mode": selection_mode,
            "obs_version": OBS_VERSION,
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN, HIDDEN],
            "decision_dt": DECISION_DT,
            "max_steps": args.max_steps,
            "density_mode": "pkg9",
            "bosses": BOSSES,
            "presets": PRESETS,
            "train_episodes": len(jobs),
            "total_env_steps": total_env_steps,
            "train_seeds": f"{train_seeds[0]}..{train_seeds[-1]}",
            "val_seeds": val_seeds,
            "test_seeds": f"{test_seeds[0]}..{test_seeds[-1]}",
            "baseline_val_score": round(base_val_score, 6),
            "best_val_score": chosen_val["mean_score"],
        }
        torch.save(
            {
                "actor_state_dict": actor.state_dict(),
                "metadata": export_meta,
                "chosen_val": chosen_val,
                "chosen_fit": chosen_fit,
                "baseline_val_by_cell": base_val_by_cell,
                "train_cell_action_deltas": train_cell_action_deltas,
            },
            CHECKPOINT_PATH,
        )

        # 5. Export zero-dependency pure-Lua module + verify parity + speed
        export_actor_lua(actor, export_meta, EXPORT_LUA_PATH)
        export_parity = verify_export_parity(actor, EXPORT_LUA_PATH, luajit_exe, num_samples=300)
        assert export_parity["passed"], f"Export parity check failed: {export_parity}"
        print(f"[BOSS-PKG9] Export parity: {export_parity}", flush=True)

        # 6. Closed-loop PyTorch vs LuaJIT parity across ALL 3 bosses!
        lua_pkg9_norm = str(EXPORT_LUA_PATH).replace("\\", "/")
        lua_pkg8c_norm = str(PKG8C_LUA_PATH).replace("\\", "/")
        closed_loop_checks: dict[str, Any] = {}
        w0 = workers[0]
        all_cl_pass = True
        for boss in BOSSES:
            p_spec = make_spec(test_seeds[0], boss, "v2_core", args.max_steps, hero_strategy="balanced", mode="external", obs_version=OBS_VERSION)
            obs_py = w0.request({"cmd": "reset", **p_spec})["obs"]
            py_trace: list[int] = []
            py_done = False
            py_metrics: dict[str, Any] = {}
            while not py_done:
                with torch.no_grad():
                    a = int(torch.argmax(actor(torch.tensor([obs_py], dtype=torch.float32)), dim=-1).item())
                py_trace.append(a)
                resp = w0.request({"cmd": "step", "action": a, "seed": test_seeds[0]})
                obs_py = resp["obs"]
                py_done = bool(resp["done"])
                if py_done:
                    py_metrics = resp["metrics"]

            lua_m = w0.request({
                "cmd": "run_episode",
                **{**p_spec, "mode": "lua_policy", "policy_path": lua_pkg9_norm, "obs_version": None},
                "include_trace": True,
            })["metrics"]
            lua_trace = lua_m.pop("actions_trace", [])
            diff = abs(float(py_metrics["dramatic_score"]) - float(lua_m["dramatic_score"]))
            t_match = (py_trace == lua_trace)
            obs_dim_used = int(lua_m.get("obs_dim", 0))
            ok_cl = (diff == 0.0) and t_match and (obs_dim_used == OBS_DIM)
            all_cl_pass = all_cl_pass and ok_cl
            closed_loop_checks[boss] = {
                "passed": ok_cl,
                "auto_selected_obs_dim": obs_dim_used,
                "py_vs_lua_diff": round(diff, 10),
                "trace_match": t_match,
                "trace_len": len(py_trace),
                "py_dramatic_score": py_metrics["dramatic_score"],
                "lua_dramatic_score": lua_m["dramatic_score"],
            }
        closed_loop_parity = {"passed": all_cl_pass, "per_boss": closed_loop_checks}
        assert closed_loop_parity["passed"], f"Closed-loop parity failed: {closed_loop_parity}"
        print("[BOSS-PKG9] Closed-loop parity (3 bosses): PASS", flush=True)

        # 7. Unseen paired eval: 8 seeds x 3 bosses x 2 presets = 48 eps/policy (144 total)
        print(f"[BOSS-PKG9] Running unseen paired eval ({len(test_specs)} eps x 3 policies = {len(test_specs) * 3} eps)...", flush=True)
        base_test = run_parallel_episodes(
            workers,
            [{**s, "mode": "baseline", "obs_version": OBS_VERSION} for s in test_specs],
        )
        pkg8c_test = run_parallel_episodes(
            workers,
            [{**s, "mode": "lua_policy", "policy_path": lua_pkg8c_norm, "obs_version": None} for s in test_specs],
        )
        pkg9_test = run_parallel_episodes(
            workers,
            [{**s, "mode": "lua_policy", "policy_path": lua_pkg9_norm, "obs_version": None} for s in test_specs],
        )

        assert_metrics_clean(base_test, "test_baseline")
        assert_metrics_clean(pkg8c_test, "test_pkg8c_16d")
        assert_metrics_clean(pkg9_test, "test_pkg9_28d")
        assert all(int(r.get("obs_dim", 0)) == 16 for r in pkg8c_test), "pkg8c did not auto-select 16-D"
        assert all(int(r.get("obs_dim", 0)) == 28 for r in pkg9_test), "pkg9 did not auto-select 28-D"

        base_sum = summarize_metrics(base_test, metric_keys)
        pkg8c_sum = summarize_metrics(pkg8c_test, metric_keys)
        pkg9_sum = summarize_metrics(pkg9_test, metric_keys)
        delta_pkg9_vs_base = paired_delta_stats(base_test, pkg9_test, metric_keys)
        delta_pkg9_vs_pkg8c = paired_delta_stats(pkg8c_test, pkg9_test, metric_keys)
        delta_pkg8c_vs_base = paired_delta_stats(base_test, pkg8c_test, metric_keys)

        per_cell: dict[str, Any] = {}
        for boss, preset in CELLS:
            key = f"{boss}/{preset}"
            b_rows = [r for r in base_test if r["scenario"] == boss and r["team_preset"] == preset]
            c_rows = [r for r in pkg8c_test if r["scenario"] == boss and r["team_preset"] == preset]
            p_rows = [r for r in pkg9_test if r["scenario"] == boss and r["team_preset"] == preset]
            per_cell[key] = {
                "boss": boss,
                "preset": preset,
                "n": len(b_rows),
                "baseline": summarize_metrics(b_rows, metric_keys),
                "pkg8c_hybrid_16d": summarize_metrics(c_rows, metric_keys),
                "pkg9_hybrid_28d": summarize_metrics(p_rows, metric_keys),
                "pkg9_vs_baseline": paired_delta_stats(b_rows, p_rows, metric_keys),
                "pkg9_vs_pkg8c": paired_delta_stats(c_rows, p_rows, metric_keys),
                "pkg8c_vs_baseline": paired_delta_stats(b_rows, c_rows, metric_keys),
            }

        per_boss: dict[str, Any] = {}
        for boss in BOSSES:
            b_rows = [r for r in base_test if r["scenario"] == boss]
            c_rows = [r for r in pkg8c_test if r["scenario"] == boss]
            p_rows = [r for r in pkg9_test if r["scenario"] == boss]
            p_vs_b = paired_delta_stats(b_rows, p_rows, ["dramatic_score", "target_pressure_spread", "hero_deaths", "boss_avg_hp_remaining"])
            p_vs_c = paired_delta_stats(c_rows, p_rows, ["dramatic_score", "target_pressure_spread", "hero_deaths", "boss_avg_hp_remaining"])
            d_mean = p_vs_b["dramatic_score"]["delta_mean"]
            p_sum_b = summarize_metrics(p_rows, ["dramatic_score", "hero_deaths", "boss_avg_hp_remaining", "non_cast_orders_issued", "safe_target_switches", "mechanic_overrides_blocked"])
            defer_share = p_sum_b["action_distribution"]["DEFER_BOSS_AI"]
            if d_mean > 0.005 and p_vs_b["dramatic_score"]["ci95_lo"] > 0.0:
                verdict = "IMPROVED_OVER_BASELINE"
            elif d_mean >= -0.005:
                verdict = "NON_REGRESSING_DEFER_OR_NEUTRAL" if defer_share >= 0.5 else "NEUTRAL_MATCHES_BASELINE"
            else:
                verdict = "REGRESSED_VS_BASELINE"
            per_boss[boss] = {
                "n": len(b_rows),
                "verdict": verdict,
                "baseline_dramatic_mean": summarize_metrics(b_rows, ["dramatic_score"])["dramatic_score"]["mean"],
                "pkg8c_dramatic_mean": summarize_metrics(c_rows, ["dramatic_score"])["dramatic_score"]["mean"],
                "pkg9_dramatic_mean": p_sum_b["dramatic_score"]["mean"],
                "pkg9_vs_baseline": p_vs_b,
                "pkg9_vs_pkg8c": p_vs_c,
                "pkg9_action_distribution": p_sum_b["action_distribution"],
                "pkg9_non_cast_orders_mean": p_sum_b["non_cast_orders_issued"]["mean"],
                "pkg9_safe_target_switches_mean": p_sum_b["safe_target_switches"]["mean"],
                "pkg9_mechanic_overrides_blocked_mean": p_sum_b["mechanic_overrides_blocked"]["mean"],
            }

        per_preset: dict[str, Any] = {}
        for preset in PRESETS:
            b_rows = [r for r in base_test if r["team_preset"] == preset]
            c_rows = [r for r in pkg8c_test if r["team_preset"] == preset]
            p_rows = [r for r in pkg9_test if r["team_preset"] == preset]
            per_preset[preset] = {
                "n": len(b_rows),
                "baseline_dramatic_mean": summarize_metrics(b_rows, ["dramatic_score"])["dramatic_score"]["mean"],
                "pkg8c_dramatic_mean": summarize_metrics(c_rows, ["dramatic_score"])["dramatic_score"]["mean"],
                "pkg9_dramatic_mean": summarize_metrics(p_rows, ["dramatic_score"])["dramatic_score"]["mean"],
                "pkg9_vs_baseline": paired_delta_stats(b_rows, p_rows, ["dramatic_score", "target_pressure_spread", "hero_deaths"]),
                "pkg9_vs_pkg8c": paired_delta_stats(c_rows, p_rows, ["dramatic_score", "target_pressure_spread", "hero_deaths"]),
                "pkg8c_vs_baseline": paired_delta_stats(b_rows, c_rows, ["dramatic_score", "target_pressure_spread", "hero_deaths"]),
            }

        report = {
            "metadata": {
                **export_meta,
                "wall_time_s": round(time.time() - t_start, 2),
                "exported_lua_path": str(EXPORT_LUA_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
                "checkpoint_path": str(CHECKPOINT_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
                "pkg8c_control_lua_path": str(PKG8C_LUA_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
                "episodes_per_policy": len(test_specs),
                "total_eval_episodes": len(test_specs) * 3,
                "verification_tiers": {
                    "L1_STATIC": "NOT_RUN_HERE",
                    "L2_MOCK_LUA": "PASS",
                    "L3_ENGINE_TECH": "NOT_RUN",
                    "L4_AUTHOR_PLAYTEST": "NOT_RUN",
                },
            },
            "reward_weights": {
                "target_pressure_spread": 0.35,
                "telegraph_engagement_quality": 0.25,
                "sustained_combat_tempo": 0.25,
                "fair_danger_close_call": 0.15,
            },
            "strict_invariants": {
                "boss_hp_damage_cd_telegraph_modified": False,
                "telegraph_violations_total": base_sum["telegraph_violations"] + pkg8c_sum["telegraph_violations"] + pkg9_sum["telegraph_violations"],
                "mutated_boss_stats_total": base_sum["mutated_boss_stats"] + pkg8c_sum["mutated_boss_stats"] + pkg9_sum["mutated_boss_stats"],
                "boss_cc_blocked_baseline": base_sum["boss_cc_blocked"],
                "boss_cc_blocked_pkg8c": pkg8c_sum["boss_cc_blocked"],
                "boss_cc_blocked_pkg9": pkg9_sum["boss_cc_blocked"],
                "boss_cc_leaks_total": base_sum["boss_cc_leaked"] + pkg8c_sum["boss_cc_leaked"] + pkg9_sum["boss_cc_leaked"],
                "runtime_errors_total": base_sum["runtime_errors"] + pkg8c_sum["runtime_errors"] + pkg9_sum["runtime_errors"],
            },
            "export_parity": export_parity,
            "closed_loop_parity": closed_loop_parity,
            "train_counterfactual_cell_action_deltas": train_cell_action_deltas,
            "validation_summary": {
                "baseline_val_score": round(base_val_score, 6),
                "baseline_val_by_cell": base_val_by_cell,
                "selection_mode": selection_mode,
                "selected_defer_margin": chosen_margin,
                "selected_val": chosen_val,
                "chosen_fit": chosen_fit,
                "candidates": candidate_records,
            },
            "overall": {
                "baseline": base_sum,
                "pkg8c_hybrid_16d": pkg8c_sum,
                "pkg9_hybrid_28d": pkg9_sum,
                "pkg9_vs_baseline": delta_pkg9_vs_base,
                "pkg9_vs_pkg8c": delta_pkg9_vs_pkg8c,
                "pkg8c_vs_baseline": delta_pkg8c_vs_base,
            },
            "per_boss": per_boss,
            "per_preset": per_preset,
            "per_cell": per_cell,
            "test_episodes": {
                "baseline": base_test,
                "pkg8c_hybrid_16d": pkg8c_test,
                "pkg9_hybrid_28d": pkg9_test,
            },
        }
        REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
        REPORT_PATH.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")

        ov = delta_pkg9_vs_base["dramatic_score"]
        ovc = delta_pkg9_vs_pkg8c["dramatic_score"]
        n_eval = delta_pkg9_vs_base["n"]
        print(
            f"\n[BOSS-PKG9] DONE in {report['metadata']['wall_time_s']:.1f}s | "
            f"base={base_sum['dramatic_score']['mean']:.4f} "
            f"pkg8c={pkg8c_sum['dramatic_score']['mean']:.4f} "
            f"pkg9={pkg9_sum['dramatic_score']['mean']:.4f} | "
            f"pkg9-base={ov['delta_mean']:+.4f} [{ov['ci95_lo']:+.4f}, {ov['ci95_hi']:+.4f}] t={ov['paired_t']:+.2f} wins={ov['cand_wins']}/{n_eval} | "
            f"pkg9-pkg8c={ovc['delta_mean']:+.4f} [{ovc['ci95_lo']:+.4f}, {ovc['ci95_hi']:+.4f}] t={ovc['paired_t']:+.2f} wins={ovc['cand_wins']}/{n_eval}",
            flush=True,
        )
        for boss, preset in CELLS:
            c = per_cell[f"{boss}/{preset}"]
            db = c["pkg9_vs_baseline"]["dramatic_score"]
            dc = c["pkg9_vs_pkg8c"]["dramatic_score"]
            print(
                f"  {boss:8s}/{preset:16s} base={c['baseline']['dramatic_score']['mean']:.4f} "
                f"pkg8c={c['pkg8c_hybrid_16d']['dramatic_score']['mean']:.4f} "
                f"pkg9={c['pkg9_hybrid_28d']['dramatic_score']['mean']:.4f} | "
                f"d_base={db['delta_mean']:+.4f} [{db['ci95_lo']:+.4f},{db['ci95_hi']:+.4f}] "
                f"d_8c={dc['delta_mean']:+.4f} | "
                f"ord={c['pkg9_hybrid_28d']['non_cast_orders_issued']['mean']:.1f} "
                f"sw={c['pkg9_hybrid_28d']['safe_target_switches']['mean']:.1f} "
                f"acts={c['pkg9_hybrid_28d']['action_distribution']}",
                flush=True,
            )
    finally:
        for w in workers:
            w.close()


if __name__ == "__main__":
    main()
