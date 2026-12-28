"""PPO Trainer for BossAI Hybrid Tactical Policy (Track 9A - Part 2).

STRICT GAME-DESIGN INVARIANT:
  The hybrid policy NEVER alters boss HP, damage, cooldowns, telegraph durations,
  windup timers, or counterplay windows. It selects only 5 discrete high-level
  tactical target/repositioning intents when a boss is NOT mid-cast/mid-windup:
    0 = PRESSURE_NEAREST
    1 = FOCUS_BACKLINE_RANGED
    2 = SPLIT_TEAM_ZONE
    3 = PRESSURE_LOW_HP_SAFE
    4 = DEFER_BOSS_AI

Architecture:
  BossTacticsActor:  16 -> 48 [Tanh] -> 48 [Tanh] -> 5
  BossTacticsCritic: 16 -> 48 [Tanh] -> 48 [Tanh] -> 1
  Independent actor/critic gradient clipping at 0.5.

Trains across ogre_duo, enigma, and razor against diverse hero policies
(scripted strategies + exported_hero_policy_gen2.lua), validates on seeds
7050..7052, exports zero-dependency pure-Lua exported_boss_tactics_policy.lua,
verifies 200/200 parity + closed-loop parity, and saves full paired unseen
comparison (seeds 7100..7114, 15 episodes) to boss_tactics_report.json.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import subprocess
import time
from typing import Any

import numpy as np
import torch
from torch import nn
from torch.distributions import Categorical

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
EXPORT_LUA_PATH = LUA_DIR / "exported_boss_tactics_policy.lua"
REPORT_PATH = SIM_DIR / "artifacts" / "boss_tactics_report.json"
HERO_GEN2_PATH = LUA_DIR / "exported_hero_policy_gen2.lua"

OBS_DIM = 16
ACT_DIM = 5
HIDDEN = 48
DECISION_DT = 1.0
MAX_STEPS = 45

BOSSES = ["ogre_duo", "enigma", "razor"]
ACTION_NAMES = [
    "PRESSURE_NEAREST",
    "FOCUS_BACKLINE_RANGED",
    "SPLIT_TEAM_ZONE",
    "PRESSURE_LOW_HP_SAFE",
    "DEFER_BOSS_AI",
]
HERO_STRATEGIES = ["balanced", "kiting_split", "deathball", "aggressive_focus"]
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
)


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


class BossTacticsActor(nn.Module):
    def __init__(self) -> None:
        super().__init__()
        self.net = nn.Sequential(
            ortho_init(nn.Linear(OBS_DIM, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, ACT_DIM), 0.01),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x)


class BossTacticsCritic(nn.Module):
    def __init__(self) -> None:
        super().__init__()
        self.net = nn.Sequential(
            ortho_init(nn.Linear(OBS_DIM, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, HIDDEN), math.sqrt(2.0)),
            nn.Tanh(),
            ortho_init(nn.Linear(HIDDEN, 1), 1.0),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x).squeeze(-1)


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


def export_boss_actor_lua(actor: BossTacticsActor, metadata: dict[str, Any], out_path: Path) -> None:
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

    src = f"""-- Auto-generated by simulation/python/train_boss_tactics_ppo.py (Track 9A - Part 2)
-- Pure Lua 5.1 / LuaJIT module: zero external deps, zero dynamic allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..5]); copy if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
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

--- Forward pass on 1-based observation table obs[1..16].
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

--- Deterministic greedy action selection (0..4) + reused logits table.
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


def verify_export_parity(actor: BossTacticsActor, lua_path: Path, luajit_exe: str, num_samples: int = 200) -> dict[str, Any]:
    src = lua_path.read_text(encoding="utf-8")
    forbidden_found = [tok for tok in FORBIDDEN_TOKENS if tok in src]

    rng = np.random.default_rng(12345)
    samples = rng.uniform(-2.0, 2.0, size=(num_samples, OBS_DIM)).astype(np.float32)
    # Include boundary corner probes
    samples[0, :] = -2.0
    samples[1, :] = 2.0
    samples[2, :] = 0.0
    samples[3, ::2] = 1.5
    samples[3, 1::2] = -1.5

    actor.eval()
    with torch.no_grad():
        py_logits = actor(torch.from_numpy(samples)).numpy()

    norm_lua = str(lua_path).replace("\\", "/")
    norm_json = str(LUA_DIR / "json.lua").replace("\\", "/")
    checker = (
        f'local json = dofile("{norm_json}"); '
        f'local M = loadfile("{norm_lua}")(); '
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

    passed = (max_abs_diff < 1e-5) and (argmax_matches == num_samples) and (len(forbidden_found) == 0)
    return {
        "passed": passed,
        "num_samples": num_samples,
        "max_abs_diff": round(max_abs_diff, 10),
        "argmax_matches": argmax_matches,
        "argmax_match_rate": round(argmax_matches / num_samples, 6),
        "forbidden_tokens": forbidden_found,
    }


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


def evaluate_policy_on_specs(
    workers: list[BossWorker],
    actor: BossTacticsActor,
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
            workers[slot].send({"cmd": "reset", "mode": "external", **specs[gi]})
        for slot in range(n_active):
            obs_list.append(workers[slot].recv()["obs"])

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


def summarize_metrics(rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    n = len(rows)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        vals = np.array([float(r.get(k, 0.0)) for r in rows], dtype=np.float64)
        mean = float(np.mean(vals)) if n > 0 else 0.0
        std = float(np.std(vals, ddof=1)) if n > 1 else 0.0
        se = float(std / math.sqrt(n)) if n > 1 else 0.0
        out[k] = {"mean": round(mean, 6), "std": round(std, 6), "se": round(se, 6)}
    total_counts = {a: sum(int(r.get("action_counts", {}).get(str(a), r.get("action_counts", {}).get(a, 0))) for r in rows) for a in range(ACT_DIM)}
    total_a = sum(total_counts.values())
    out["action_distribution"] = {
        ACTION_NAMES[a]: round(total_counts[a] / max(1, total_a), 6) for a in range(ACT_DIM)
    }
    out["action_counts"] = {ACTION_NAMES[a]: total_counts[a] for a in range(ACT_DIM)}
    out["telegraph_violations"] = int(sum(int(r.get("telegraph_violations", 0)) for r in rows))
    out["mutated_boss_stats"] = int(sum(int(r.get("mutated_boss_stats", 0)) for r in rows))
    out["runtime_errors"] = int(sum(int(r.get("runtime_errors", 0)) for r in rows))
    out["outcomes"] = {
        k: sum(1 for r in rows if r.get("outcome") == k)
        for k in sorted(set(str(r.get("outcome", "")) for r in rows))
    }
    return out


def paired_delta_stats(base_rows: list[dict[str, Any]], pol_rows: list[dict[str, Any]], keys: list[str]) -> dict[str, Any]:
    assert len(base_rows) == len(pol_rows)
    n = len(base_rows)
    out: dict[str, Any] = {"n": n}
    for k in keys:
        b = np.array([float(r.get(k, 0.0)) for r in base_rows], dtype=np.float64)
        p = np.array([float(r.get(k, 0.0)) for r in pol_rows], dtype=np.float64)
        d = p - b
        mean_d = float(np.mean(d))
        std_d = float(np.std(d, ddof=1)) if n > 1 else 0.0
        se_d = float(std_d / math.sqrt(n)) if n > 1 else 0.0
        t_stat = float(mean_d / se_d) if se_d > 1e-12 else 0.0
        out[k] = {
            "delta_mean": round(mean_d, 6),
            "paired_std": round(std_d, 6),
            "paired_se": round(se_d, 6),
            "paired_t": round(t_stat, 4),
            "hybrid_wins": int(np.sum(d > 1e-9)),
            "base_wins": int(np.sum(d < -1e-9)),
            "ties": int(np.sum(np.abs(d) <= 1e-9)),
        }
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=902)
    parser.add_argument("--updates", type=int, default=40)
    parser.add_argument("--envs", type=int, default=8)
    parser.add_argument("--max-steps", type=int, default=MAX_STEPS)
    args = parser.parse_args()

    t_start = time.time()
    torch.manual_seed(args.seed)
    np.random.seed(args.seed)
    rng = np.random.default_rng(args.seed)
    luajit_exe = discover_luajit_exe()
    hero_gen2_norm = str(HERO_GEN2_PATH).replace("\\", "/")

    actor = BossTacticsActor()
    critic = BossTacticsCritic()
    opt_actor = torch.optim.Adam(actor.parameters(), lr=1.5e-3, eps=1e-5)
    opt_critic = torch.optim.Adam(critic.parameters(), lr=2.0e-3, eps=1e-5)

    gamma = 0.96
    gae_lambda = 0.95
    clip_eps = 0.20
    ppo_epochs = 6
    minibatch_size = 64
    target_kl = 0.035

    val_specs = [
        {"seed": 7050, "scenario": "ogre_duo", "hero_mode": "scripted", "hero_strategy": "balanced", "max_steps": args.max_steps},
        {"seed": 7050, "scenario": "enigma",   "hero_mode": "scripted", "hero_strategy": "kiting_split", "max_steps": args.max_steps},
        {"seed": 7051, "scenario": "razor",    "hero_mode": "scripted", "hero_strategy": "deathball", "max_steps": args.max_steps},
        {"seed": 7051, "scenario": "enigma",   "hero_mode": "lua_policy", "hero_policy_path": hero_gen2_norm, "hero_strategy": "balanced", "max_steps": args.max_steps},
        {"seed": 7052, "scenario": "ogre_duo", "hero_mode": "lua_policy", "hero_policy_path": hero_gen2_norm, "hero_strategy": "balanced", "max_steps": args.max_steps},
        {"seed": 7052, "scenario": "razor",    "hero_mode": "lua_policy", "hero_policy_path": hero_gen2_norm, "hero_strategy": "balanced", "max_steps": args.max_steps},
    ]

    # 15 strictly disjoint paired unseen test episodes (7100..7114, 5 per boss, mixing scripted & gen2!)
    test_specs: list[dict[str, Any]] = []
    for i in range(15):
        boss = BOSSES[i % 3]
        use_gen2 = (i % 5 in (1, 3))
        spec: dict[str, Any] = {
            "seed": 7100 + i,
            "scenario": boss,
            "hero_mode": "lua_policy" if use_gen2 else "scripted",
            "hero_strategy": HERO_STRATEGIES[i % len(HERO_STRATEGIES)],
            "max_steps": args.max_steps,
        }
        if use_gen2:
            spec["hero_policy_path"] = hero_gen2_norm
        test_specs.append(spec)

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
        "non_cast_orders_issued",
    ]

    workers = [BossWorker(luajit_exe) for _ in range(args.envs)]
    training_history: list[dict[str, Any]] = []
    total_env_steps = 0

    try:
        # Baseline validation anchor
        base_val_rows = run_parallel_episodes(workers, [{**s, "mode": "baseline"} for s in val_specs])
        base_val_score = float(np.mean([r["dramatic_score"] for r in base_val_rows]))
        best_val_score = -1e9
        best_update = 0
        best_actor_state = {k: v.detach().clone() for k, v in actor.state_dict().items()}
        print(f"[BOSS-PPO] Baseline val dramatic_score={base_val_score:.4f} (seeds 7050..7052 across 3 bosses)", flush=True)

        for upd in range(1, args.updates + 1):
            u_t0 = time.time()
            ent_coef = 0.012 + (0.002 - 0.012) * ((upd - 1) / max(1, args.updates - 1))

            ep_specs = []
            for e in range(args.envs):
                boss = BOSSES[(upd * args.envs + e) % 3]
                use_gen2 = (e % 3 == 1)
                sp: dict[str, Any] = {
                    "seed": int(rng.integers(100, 6000)),
                    "scenario": boss,
                    "hero_mode": "lua_policy" if use_gen2 else "scripted",
                    "hero_strategy": HERO_STRATEGIES[(upd + e) % len(HERO_STRATEGIES)],
                    "mode": "external",
                    "max_steps": args.max_steps,
                }
                if use_gen2:
                    sp["hero_policy_path"] = hero_gen2_norm
                ep_specs.append(sp)

            for e in range(args.envs):
                workers[e].send({"cmd": "reset", **ep_specs[e]})
            obs_cur = [workers[e].recv()["obs"] for e in range(args.envs)]
            done = [False] * args.envs

            trajs_obs: list[list[list[float]]] = [[] for _ in range(args.envs)]
            trajs_act: list[list[int]] = [[] for _ in range(args.envs)]
            trajs_logp: list[list[float]] = [[] for _ in range(args.envs)]
            trajs_val: list[list[float]] = [[] for _ in range(args.envs)]
            trajs_rew: list[list[float]] = [[] for _ in range(args.envs)]
            trajs_done: list[list[float]] = [[] for _ in range(args.envs)]
            ep_metrics: list[dict[str, Any]] = []

            actor.eval()
            critic.eval()
            while not all(done):
                active = [e for e in range(args.envs) if not done[e]]
                obs_t = torch.tensor([obs_cur[e] for e in active], dtype=torch.float32)
                with torch.no_grad():
                    logits = actor(obs_t)
                    dist = Categorical(logits=logits)
                    acts = dist.sample()
                    logps = dist.log_prob(acts)
                    vals = critic(obs_t)
                for idx_a, e in enumerate(active):
                    a = int(acts[idx_a].item())
                    trajs_obs[e].append(obs_cur[e])
                    trajs_act[e].append(a)
                    trajs_logp[e].append(float(logps[idx_a].item()))
                    trajs_val[e].append(float(vals[idx_a].item()))
                    workers[e].send({"cmd": "step", "action": a, "seed": ep_specs[e]["seed"]})
                for e in active:
                    resp = workers[e].recv()
                    trajs_rew[e].append(float(resp["reward"]))
                    trajs_done[e].append(1.0 if resp["done"] else 0.0)
                    obs_cur[e] = resp["obs"]
                    if resp["done"]:
                        done[e] = True
                        ep_metrics.append(resp["metrics"])

            # Verify invariants across rollout batch
            upd_errs = sum(int(m.get("runtime_errors", 0)) for m in ep_metrics)
            upd_tv = sum(int(m.get("telegraph_violations", 0)) for m in ep_metrics)
            upd_mut = sum(int(m.get("mutated_boss_stats", 0)) for m in ep_metrics)
            assert upd_errs == 0, f"Runtime errors at upd {upd}: {upd_errs}"
            assert upd_tv == 0, f"Telegraph violations at upd {upd}: {upd_tv}"
            assert upd_mut == 0, f"Mutated boss stats at upd {upd}: {upd_mut}"

            # Compute GAE across all 8 trajectories
            all_obs: list[list[float]] = []
            all_act: list[int] = []
            all_logp: list[float] = []
            all_adv: list[float] = []
            all_ret: list[float] = []

            for e in range(args.envs):
                T = len(trajs_rew[e])
                if T == 0:
                    continue
                total_env_steps += T
                advs = np.zeros(T, dtype=np.float32)
                last_gae = 0.0
                for t in range(T - 1, -1, -1):
                    next_nonterm = 1.0 - trajs_done[e][t]
                    next_val = 0.0 if t == T - 1 else trajs_val[e][t + 1]
                    delta = trajs_rew[e][t] + gamma * next_val * next_nonterm - trajs_val[e][t]
                    last_gae = delta + gamma * gae_lambda * next_nonterm * last_gae
                    advs[t] = last_gae
                rets = advs + np.array(trajs_val[e], dtype=np.float32)
                all_obs.extend(trajs_obs[e])
                all_act.extend(trajs_act[e])
                all_logp.extend(trajs_logp[e])
                all_adv.extend(advs.tolist())
                all_ret.extend(rets.tolist())

            obs_tensor = torch.tensor(all_obs, dtype=torch.float32)
            act_tensor = torch.tensor(all_act, dtype=torch.long)
            old_logp_tensor = torch.tensor(all_logp, dtype=torch.float32)
            adv_tensor = torch.tensor(all_adv, dtype=torch.float32)
            ret_tensor = torch.tensor(all_ret, dtype=torch.float32)
            adv_tensor = (adv_tensor - adv_tensor.mean()) / (adv_tensor.std() + 1e-8)

            # PPO epochs with INDEPENDENT actor/critic gradient clipping (0.5)
            actor.train()
            critic.train()
            n_samples = len(all_obs)
            pi_losses, vf_losses, entropies, kls, a_gnorms, c_gnorms = [], [], [], [], [], []
            stop_early = False
            for _ in range(ppo_epochs):
                if stop_early:
                    break
                perm = torch.randperm(n_samples)
                for start in range(0, n_samples, minibatch_size):
                    mb = perm[start : start + minibatch_size]
                    logits = actor(obs_tensor[mb])
                    dist = Categorical(logits=logits)
                    new_logp = dist.log_prob(act_tensor[mb])
                    ent = dist.entropy().mean()
                    ratio = torch.exp(new_logp - old_logp_tensor[mb])
                    surr1 = ratio * adv_tensor[mb]
                    surr2 = torch.clamp(ratio, 1.0 - clip_eps, 1.0 + clip_eps) * adv_tensor[mb]
                    pi_loss = -torch.min(surr1, surr2).mean() - ent_coef * ent

                    pred_v = critic(obs_tensor[mb])
                    vf_loss = 0.5 * ((pred_v - ret_tensor[mb]) ** 2).mean()

                    opt_actor.zero_grad()
                    pi_loss.backward()
                    ag = float(torch.nn.utils.clip_grad_norm_(actor.parameters(), 0.5).item())
                    opt_actor.step()

                    opt_critic.zero_grad()
                    vf_loss.backward()
                    cg = float(torch.nn.utils.clip_grad_norm_(critic.parameters(), 0.5).item())
                    opt_critic.step()

                    kl_val = float((old_logp_tensor[mb] - new_logp).mean().item())
                    pi_losses.append(float(pi_loss.item()))
                    vf_losses.append(float(vf_loss.item()))
                    entropies.append(float(ent.item()))
                    kls.append(kl_val)
                    a_gnorms.append(ag)
                    c_gnorms.append(cg)
                    if abs(kl_val) > target_kl:
                        stop_early = True
                        break

            train_drama = float(np.mean([m["dramatic_score"] for m in ep_metrics]))
            val_score = None
            if upd == 1 or upd % 5 == 0 or upd == args.updates:
                val_rows = evaluate_policy_on_specs(workers, actor, val_specs)
                val_score = float(np.mean([r["dramatic_score"] for r in val_rows]))
                if val_score >= best_val_score:
                    best_val_score = val_score
                    best_update = upd
                    best_actor_state = {k: v.detach().clone() for k, v in actor.state_dict().items()}

            rec: dict[str, Any] = {
                "update": upd,
                "total_env_steps": total_env_steps,
                "train_dramatic_score": round(train_drama, 6),
                "pi_loss": round(float(np.mean(pi_losses)), 6),
                "vf_loss": round(float(np.mean(vf_losses)), 6),
                "entropy": round(float(np.mean(entropies)), 6),
                "approx_kl": round(float(np.mean(kls)), 6),
                "actor_grad_norm": round(float(np.mean(a_gnorms)), 6),
                "critic_grad_norm": round(float(np.mean(c_gnorms)), 6),
                "ent_coef": round(ent_coef, 6),
                "val_dramatic_score": round(val_score, 6) if val_score is not None else None,
                "best_val_so_far": round(best_val_score, 6),
                "best_update_so_far": best_update,
                "elapsed_s": round(time.time() - u_t0, 2),
            }
            training_history.append(rec)
            v_str = f"{val_score:.4f}" if val_score is not None else "  -   "
            print(
                f"[BOSS-PPO] upd={upd:02d}/{args.updates} drama={train_drama:.4f} val={v_str} "
                f"best={best_val_score:.4f}@{best_update} ent={rec['entropy']:.3f} "
                f"kl={rec['approx_kl']:+.4f} ag={rec['actor_grad_norm']:.3f} cg={rec['critic_grad_norm']:.3f} dt={rec['elapsed_s']:.1f}s",
                flush=True,
            )

        # Load best validation checkpoint & export pure Lua
        actor.load_state_dict(best_actor_state)
        actor.eval()

        export_meta = {
            "algorithm": "PPO_HYBRID_BOSS_TACTICS",
            "seed": args.seed,
            "updates": args.updates,
            "best_update": best_update,
            "baseline_val_score": round(base_val_score, 6),
            "best_val_score": round(best_val_score, 6),
            "total_env_steps": total_env_steps,
            "decision_dt": DECISION_DT,
            "max_steps": args.max_steps,
            "obs_dim": OBS_DIM,
            "act_dim": ACT_DIM,
            "hidden": [HIDDEN, HIDDEN],
            "separate_grad_clip": True,
            "grad_clip_max_norm": 0.5,
            "bosses": BOSSES,
            "val_seeds": [7050, 7051, 7052],
            "test_seeds": "7100..7114",
        }
        export_boss_actor_lua(actor, export_meta, EXPORT_LUA_PATH)
        export_parity = verify_export_parity(actor, EXPORT_LUA_PATH, luajit_exe, num_samples=200)
        assert export_parity["passed"], f"Export parity check failed: {export_parity}"
        print(f"[BOSS-PPO] Export parity: {export_parity}", flush=True)

        # Closed-loop PyTorch vs exported LuaJIT episode parity check
        lua_pol_norm = str(EXPORT_LUA_PATH).replace("\\", "/")
        parity_spec = {
            "seed": 7100,
            "scenario": "ogre_duo",
            "hero_mode": "scripted",
            "hero_strategy": "balanced",
            "max_steps": args.max_steps,
        }
        w0 = workers[0]
        obs_py = w0.request({"cmd": "reset", "mode": "external", **parity_spec})["obs"]
        py_trace: list[int] = []
        py_done = False
        py_metrics: dict[str, Any] = {}
        while not py_done:
            with torch.no_grad():
                a = int(torch.argmax(actor(torch.tensor([obs_py], dtype=torch.float32)), dim=-1).item())
            py_trace.append(a)
            resp = w0.request({"cmd": "step", "action": a, "seed": 7100})
            obs_py = resp["obs"]
            py_done = bool(resp["done"])
            if py_done:
                py_metrics = resp["metrics"]

        lua_parity_metrics = w0.request({
            "cmd": "run_episode",
            "mode": "lua_policy",
            "policy_path": lua_pol_norm,
            "include_trace": True,
            **parity_spec,
        })["metrics"]
        lua_trace = lua_parity_metrics.pop("actions_trace", [])
        py_vs_lua_diff = abs(float(py_metrics["dramatic_score"]) - float(lua_parity_metrics["dramatic_score"]))
        trace_match = (py_trace == lua_trace)
        closed_loop_parity = {
            "passed": (py_vs_lua_diff == 0.0) and trace_match,
            "py_vs_lua_diff": round(py_vs_lua_diff, 10),
            "trace_match": trace_match,
            "trace_len": len(py_trace),
            "py_dramatic_score": py_metrics["dramatic_score"],
            "lua_dramatic_score": lua_parity_metrics["dramatic_score"],
        }
        print(f"[BOSS-PPO] Closed-loop parity: {closed_loop_parity}", flush=True)

        # Strictly disjoint unseen paired evaluation: 7100..7114 (15 episodes across 3 bosses)
        base_test_rows = run_parallel_episodes(workers, [{**s, "mode": "baseline"} for s in test_specs])
        hybrid_test_rows = run_parallel_episodes(
            workers,
            [{**s, "mode": "lua_policy", "policy_path": lua_pol_norm} for s in test_specs],
        )

        base_summary = summarize_metrics(base_test_rows, metric_keys)
        hybrid_summary = summarize_metrics(hybrid_test_rows, metric_keys)
        paired = paired_delta_stats(base_test_rows, hybrid_test_rows, metric_keys)

        assert base_summary["telegraph_violations"] == 0 and hybrid_summary["telegraph_violations"] == 0
        assert base_summary["mutated_boss_stats"] == 0 and hybrid_summary["mutated_boss_stats"] == 0
        assert base_summary["runtime_errors"] == 0 and hybrid_summary["runtime_errors"] == 0

        per_boss: dict[str, Any] = {}
        for boss in BOSSES:
            b_rows = [r for r in base_test_rows if r["scenario"] == boss]
            h_rows = [r for r in hybrid_test_rows if r["scenario"] == boss]
            per_boss[boss] = {
                "n": len(b_rows),
                "baseline_dramatic_mean": round(float(np.mean([r["dramatic_score"] for r in b_rows])), 6),
                "hybrid_dramatic_mean": round(float(np.mean([r["dramatic_score"] for r in h_rows])), 6),
                "delta_dramatic": round(float(np.mean([h["dramatic_score"] - b["dramatic_score"] for b, h in zip(b_rows, h_rows)])), 6),
                "baseline_spread_mean": round(float(np.mean([r["target_pressure_spread"] for r in b_rows])), 6),
                "hybrid_spread_mean": round(float(np.mean([r["target_pressure_spread"] for r in h_rows])), 6),
                "baseline_hit_entropy": round(float(np.mean([r["episode_hit_entropy"] for r in b_rows])), 6),
                "hybrid_hit_entropy": round(float(np.mean([r["episode_hit_entropy"] for r in h_rows])), 6),
            }

        per_hero_mode: dict[str, Any] = {}
        for hm in ("scripted", "lua_policy"):
            b_rows = [r for r in base_test_rows if r["hero_mode"] == hm]
            h_rows = [r for r in hybrid_test_rows if r["hero_mode"] == hm]
            if b_rows:
                per_hero_mode[hm] = {
                    "n": len(b_rows),
                    "baseline_dramatic_mean": round(float(np.mean([r["dramatic_score"] for r in b_rows])), 6),
                    "hybrid_dramatic_mean": round(float(np.mean([r["dramatic_score"] for r in h_rows])), 6),
                    "delta_dramatic": round(float(np.mean([h["dramatic_score"] - b["dramatic_score"] for b, h in zip(b_rows, h_rows)])), 6),
                }

        report = {
            "metadata": {
                **export_meta,
                "wall_time_s": round(time.time() - t_start, 2),
                "exported_lua_path": str(EXPORT_LUA_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
                "hero_gen2_policy": str(HERO_GEN2_PATH.relative_to(ROOT_DIR)).replace("\\", "/"),
            },
            "reward_weights": {
                "target_pressure_spread": 0.35,
                "telegraph_engagement_quality": 0.25,
                "sustained_combat_tempo": 0.25,
                "fair_danger_close_call": 0.15,
            },
            "strict_invariants": {
                "boss_hp_damage_cd_telegraph_modified": False,
                "telegraph_violations_baseline": base_summary["telegraph_violations"],
                "telegraph_violations_hybrid": hybrid_summary["telegraph_violations"],
                "mutated_boss_stats_baseline": base_summary["mutated_boss_stats"],
                "mutated_boss_stats_hybrid": hybrid_summary["mutated_boss_stats"],
                "runtime_errors_total": base_summary["runtime_errors"] + hybrid_summary["runtime_errors"],
            },
            "export_parity": export_parity,
            "closed_loop_parity": closed_loop_parity,
            "validation_summary": {
                "baseline_val_score": round(base_val_score, 6),
                "best_val_score": round(best_val_score, 6),
                "best_update": best_update,
                "val_delta": round(best_val_score - base_val_score, 6),
            },
            "baseline_boss_ai": base_summary,
            "hybrid_boss_lua": hybrid_summary,
            "paired_deltas": paired,
            "action_distribution_hybrid": hybrid_summary["action_distribution"],
            "action_counts_hybrid": hybrid_summary["action_counts"],
            "per_boss": per_boss,
            "per_hero_mode": per_hero_mode,
            "training_history": training_history,
            "test_episodes": {
                "baseline_boss_ai": base_test_rows,
                "hybrid_boss_lua": hybrid_test_rows,
            },
        }
        REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
        REPORT_PATH.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
        print(
            f"[BOSS-PPO] DONE in {report['metadata']['wall_time_s']:.1f}s | "
            f"unseen base={base_summary['dramatic_score']['mean']:.4f}±{base_summary['dramatic_score']['se']:.4f} "
            f"vs hybrid_lua={hybrid_summary['dramatic_score']['mean']:.4f}±{hybrid_summary['dramatic_score']['se']:.4f} "
            f"(delta={paired['dramatic_score']['delta_mean']:+.4f}±{paired['dramatic_score']['paired_se']:.4f}, "
            f"t={paired['dramatic_score']['paired_t']:+.2f}, wins={paired['dramatic_score']['hybrid_wins']}/15) | "
            f"actions={hybrid_summary['action_distribution']}",
            flush=True,
        )
    finally:
        for w in workers:
            w.close()


if __name__ == "__main__":
    main()
