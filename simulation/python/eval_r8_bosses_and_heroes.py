"""R8-T7 Multi-Boss Comparative Benchmark (gen2_lua vs pkg9v1_lua vs r8_boss_v1_upd85)
+ Winning Act I Live-Evacuation Replay for r8_boss_v1_upd85.

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU) across 4 bosses
(ogre_duo, treant, enigma, razor) on v1_classic & v2_core, preserving all existing models,
and produces:
  - simulation/artifacts/r8_multi_boss_comparison.json
  - simulation/artifacts/demo_r8_act1_v1_classic_boss_v1_victory.json
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import time
from typing import Any

PY_DIR = Path(__file__).resolve().parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
ARTIFACTS_DIR = SIM_DIR / "artifacts"
SIM_LUA_DIR = SIM_DIR / "lua"
SIM_RUNNER_LUA = SIM_LUA_DIR / "sim_runner.lua"

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe

BOSSES = ("ogre_duo", "treant", "enigma", "razor")
PRESETS = (("v1_classic", 931), ("v2_core", 932))
POLICIES = (
    ("gen2_lua", SIM_LUA_DIR / "exported_hero_policy_gen2.lua"),
    ("pkg9v1_lua", SIM_LUA_DIR / "exported_hero_policy_pkg9_v1.lua"),
    ("r8_boss_v1_upd85", SIM_LUA_DIR / "exported_hero_policy_r8_boss_v1.lua"),
)

LUA_BOSS_RUNNER = r"""
package.path = 'simulation/lua/?.lua;files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;' .. package.path
local json = require('json')
local Runtime = require('wc_runtime')
local HeroBridge = require('hero_policy_bridge')
local GiftDraft = require('gift_draft')

local boss = __BOSS__
local preset = __PRESET__
local seed = __SEED__
local polPath = __POLPATH__

local rt = Runtime.create({ repoRoot = '.', seed = seed, teamPreset = preset, giftMode = 'draft', act = 1 })
GiftDraft.runDraftStage(rt, 1)
rt:startEncounter(boss, { act = 1 })

local bridge = HeroBridge.new({ mode = 'lua_policy', policyPath = polPath })
bridge:attach(rt)

local elapsed = 0.0
local outcome = 'TIMEOUT'
local stepDt = 0.1
for step = 1, 1200 do
  elapsed = elapsed + stepDt
  rt:tick(stepDt)
  bridge:step(rt, stepDt)
  if rt.manager:isComplete() then
    outcome = 'VICTORY'
    break
  end
  local aliveH = 0
  for pid = 0, 3 do
    local h = rt.team[pid]
    if h and not h:IsNull() and h:IsAlive() then aliveH = aliveH + 1 end
  end
  if aliveH == 0 then
    outcome = 'WIPE'
    break
  end
end
bridge:detach()
local st = rt.adapter.getStats()
print('BOSS_RES=' .. json.encode({
  boss = boss,
  preset = preset,
  seed = seed,
  outcome = outcome,
  elapsed_s = math.floor(elapsed + 0.5),
  hero_deaths = rt.heroDeaths or 0,
  damage_dealt = math.floor(st.damageDealt or 0),
  runtime_errors = st.runtimeErrors or 0,
}))
"""


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)
    rows: list[dict[str, Any]] = []

    for boss in BOSSES:
        for preset, seed in PRESETS:
            for pname, ppath in POLICIES:
                t0 = time.perf_counter()
                lua_src = (
                    LUA_BOSS_RUNNER
                    .replace("__BOSS__", json.dumps(boss))
                    .replace("__PRESET__", json.dumps(preset))
                    .replace("__SEED__", str(seed))
                    .replace("__POLPATH__", json.dumps(str(ppath)))
                )
                proc = subprocess.run(
                    [luajit_exe, "-e", lua_src],
                    cwd=str(WORKTREE_ROOT),
                    capture_output=True,
                    text=True,
                    timeout=120.0,
                )
                wall = round(time.perf_counter() - t0, 2)
                if proc.returncode != 0:
                    raise RuntimeError(f"Boss eval failed ({boss} {preset} {pname}):\n{proc.stderr[-600:]}")
                parsed = None
                for ln in proc.stdout.splitlines():
                    if ln.startswith("BOSS_RES="):
                        parsed = json.loads(ln[len("BOSS_RES="):])
                        break
                assert parsed is not None, f"Missing BOSS_RES for {boss} {preset} {pname}"
                parsed["policy"] = pname
                parsed["wall_s"] = wall
                rows.append(parsed)
                print(
                    f"[R8-MULTI-BOSS] {boss:8s} {preset:10s} {pname:16s}: "
                    f"{parsed['outcome']:7s} t={parsed['elapsed_s']:3d}s "
                    f"deaths={parsed['hero_deaths']} dmg={parsed['damage_dealt']} err={parsed['runtime_errors']}"
                )

    # Record winning Act I --r8-evac replay for r8_boss_v1_upd85 on v1_classic seed 921
    replay_out = ARTIFACTS_DIR / "demo_r8_act1_v1_classic_boss_v1_victory.json"
    proc_rep = subprocess.run(
        [
            luajit_exe,
            str(SIM_RUNNER_LUA),
            "--demo",
            "--act1-campaign",
            "--r8-evac",
            "--team-preset", "v1_classic",
            "--gift-mode", "draft",
            "--hero-policy", "lua_policy",
            "--hero-policy-path", str(SIM_LUA_DIR / "exported_hero_policy_r8_boss_v1.lua"),
            "--policy", "lua_policy",
            "--policy-path", str(SIM_LUA_DIR / "exported_horde_policy_pkg9_v1.lua"),
            "--seed", "921",
            "--normal-duration", "12",
            "--trolls-duration", "12",
            "--max-stage-time", "180",
            "--out", str(replay_out),
        ],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=180.0,
    )
    assert proc_rep.returncode == 0, f"Act I replay failed:\n{proc_rep.stderr[-600:]}"
    rep_sum = json.loads(replay_out.read_text(encoding="utf-8")).get("summary") or {}
    print(
        f"[R8-REPLAY] {replay_out.name}: outcome={rep_sum.get('outcome')} "
        f"deaths={rep_sum.get('hero_deaths')} err={rep_sum.get('runtime_errors')}"
    )

    agg: dict[str, dict[str, Any]] = {}
    for pname, _ in POLICIES:
        prows = [r for r in rows if r["policy"] == pname]
        agg[pname] = {
            "runs": len(prows),
            "victories": sum(1 for r in prows if r["outcome"] == "VICTORY"),
            "wipes": sum(1 for r in prows if r["outcome"] == "WIPE"),
            "timeouts": sum(1 for r in prows if r["outcome"] == "TIMEOUT"),
            "mean_deaths": round(sum(r["hero_deaths"] for r in prows) / max(1, len(prows)), 2),
            "mean_damage": round(sum(r["damage_dealt"] for r in prows) / max(1, len(prows)), 1),
            "runtime_errors_total": sum(r["runtime_errors"] for r in prows),
        }

    report = {
        "schema": "r8_multi_boss_comparison_v1",
        "vcpu_budget": 1,
        "summary_by_policy": agg,
        "rows": rows,
        "saved_replay": {
            "file": replay_out.name,
            "outcome": rep_sum.get("outcome"),
            "hero_deaths": rep_sum.get("hero_deaths"),
            "runtime_errors": rep_sum.get("runtime_errors"),
        },
    }
    (ARTIFACTS_DIR / "r8_multi_boss_comparison.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(f"[R8-MULTI-BOSS] DONE summary={json.dumps(agg)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
