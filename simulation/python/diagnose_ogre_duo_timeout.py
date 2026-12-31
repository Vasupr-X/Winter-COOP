"""Diagnose exact root cause of Ogre Duo 180s TIMEOUT for ML Hero policies vs Scripted HeroBots.

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU) on Ogre Duo
and logs Brute/Frostmage HP trajectories, shield/invulnerability uptime,
hero action distributions (A0..A9), and damage breakdown.
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys

PY_DIR = Path(__file__).resolve().parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
ARTIFACTS_DIR = SIM_DIR / "artifacts"

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe

LUA_DIAG = r"""
package.path = 'simulation/lua/?.lua;files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;' .. package.path
local json = require('json')
local Runtime = require('wc_runtime')
local HeroBots = require('hero_bots')
local HeroBridge = require('hero_policy_bridge')
local GiftDraft = require('gift_draft')

local modes = {
  { name = 'scripted', mode = 'scripted', path = nil },
  { name = 'gen2_lua', mode = 'lua_policy', path = 'simulation/lua/exported_hero_policy_gen2.lua' },
  { name = 'pkg9v1_lua', mode = 'lua_policy', path = 'simulation/lua/exported_hero_policy_pkg9_v1.lua' },
  { name = 'r8_boss_v1', mode = 'lua_policy', path = 'simulation/lua/exported_hero_policy_r8_boss_v1.lua' },
}

local out = {}
for _, cfg in ipairs(modes) do
  local rt = Runtime.create({ repoRoot = '.', seed = 911, teamPreset = 'v1_classic', giftMode = 'draft', act = 1 })
  GiftDraft.runDraftStage(rt, 1)
  rt:startEncounter('ogre_duo', { act = 1 })

  local bots = HeroBots.new({ strategy = 'balanced' })
  local bridge = nil
  if cfg.mode == 'lua_policy' then
    bridge = HeroBridge.new({ mode = 'lua_policy', policyPath = cfg.path })
    bridge:attach(rt)
  end

  local snaps = {}
  local actCounts = {}
  local elapsed = 0.0
  local outcome = 'TIMEOUT'
  local stepDt = 0.1
  for step = 1, 1800 do
    elapsed = elapsed + stepDt
    rt:tick(stepDt)
    if bridge then
      bridge:step(rt, stepDt)
      for pid = 0, 3 do
        local h = rt.team[pid]
        if h and not h:IsNull() and h:IsAlive() then
          local a = tostring(h.wcBotAction or 'NONE')
          actCounts[a] = (actCounts[a] or 0) + 1
        end
      end
    else
      bots:step(rt, stepDt)
    end
    if step % 300 == 0 or rt.manager:isComplete() then
      local foes = rt.modules.Arena.foes or {}
      local bruteHp, mageHp, bruteShield, mageEmbrace = 0, 0, false, false
      for i = 1, #foes do
        local u = foes[i]
        if u and not u:IsNull() and u:IsAlive() then
          local nm = u:GetUnitName()
          if nm == 'npc_winter_ogre_brute' then
            bruteHp = math.floor(u:GetHealth())
            bruteShield = u:HasModifier('modifier_wc_ogre_shield') or u:HasModifier('modifier_wc_ogre_brute_shield')
          elseif nm == 'npc_winter_ogre_frostmage' then
            mageHp = math.floor(u:GetHealth())
            mageEmbrace = u:HasModifier('modifier_wc_cold_embrace') or u:HasModifier('modifier_winter_wyvern_cold_embrace')
          end
        end
      end
      local aliveH = 0
      for pid = 0, 3 do
        local h = rt.team[pid]
        if h and not h:IsNull() and h:IsAlive() then aliveH = aliveH + 1 end
      end
      snaps[#snaps + 1] = {
        t = math.floor(elapsed + 0.5),
        bruteHp = bruteHp,
        mageHp = mageHp,
        bruteShield = bruteShield,
        mageEmbrace = mageEmbrace,
        aliveHeroes = aliveH,
        dmg = math.floor((rt.adapter.getStats().damageDealt or 0)),
      }
      if rt.manager:isComplete() then
        outcome = 'VICTORY'
        break
      end
      if aliveH == 0 then
        outcome = 'WIPE'
        break
      end
    end
  end
  if bridge then bridge:detach() end
  out[#out + 1] = {
    name = cfg.name,
    outcome = outcome,
    elapsed = math.floor(elapsed + 0.5),
    heroDeaths = rt.heroDeaths or 0,
    damageDealt = math.floor((rt.adapter.getStats().damageDealt or 0)),
    snaps = snaps,
    actionCounts = actCounts,
  }
end
print('DIAG_JSON=' .. json.encode(out))
"""


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    proc = subprocess.run(
        [luajit_exe, "-e", LUA_DIAG],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=180.0,
    )
    if proc.returncode != 0:
        print("STDOUT:\n", proc.stdout[-1000:])
        print("STDERR:\n", proc.stderr[-1000:])
        return proc.returncode
    for line in proc.stdout.splitlines():
        if line.startswith("DIAG_JSON="):
            data = json.loads(line[len("DIAG_JSON="):])
            out_path = ARTIFACTS_DIR / "r8_ogre_duo_timeout_diagnosis.json"
            out_path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
            for row in data:
                last = row["snaps"][-1] if row["snaps"] else {}
                print(
                    f"[OGRE-DIAG] {row['name']}: {row['outcome']} t={row['elapsed']}s "
                    f"dmg={row['damageDealt']} deaths={row['heroDeaths']} "
                    f"endBrute={last.get('bruteHp')} endMage={last.get('mageHp')} "
                    f"topActs={sorted(row['actionCounts'].items(), key=lambda x: -x[1])[:4]}"
                )
            return 0
    print("Missing DIAG_JSON in output")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
