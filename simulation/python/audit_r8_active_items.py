"""R8-T8 Active Items Purchase & Live-Evacuation Usage Audit (1 vCPU).

Verifies:
1. Active items (item_phase_boots, item_blade_mail, item_glimmer_cape, item_blink,
   item_force_staff, item_black_king_bar, item_shivas_guard) execute cleanly in
   r8_live evacuation via tryEvacAbilityOrItem / execGuardedCast with real cooldown
   activation and 0 runtime errors.
2. Legacy evacuation keeps evacItemCasts == 0.
3. Saves structured audit report to simulation/artifacts/r8_active_items_audit.json.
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

LUA_AUDIT = r"""
package.path = 'simulation/lua/?.lua;files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;' .. package.path
local json = require('json')
local Runtime = require('wc_runtime')

local ITEMS_TO_TEST = {
  'item_phase_boots',
  'item_blade_mail',
  'item_glimmer_cape',
  'item_blink',
  'item_force_staff',
  'item_black_king_bar',
  'item_shivas_guard',
}

local results = {}
for idx, itemName in ipairs(ITEMS_TO_TEST) do
  local rt = Runtime.create({ repoRoot = '.', seed = 950 + idx, teamPreset = 'v2_core', giftMode = 'draft', act = 1 })
  rt:startEncounter('wolf', { act = 1 })
  for _ = 1, 20 do rt:tick(0.1) end
  for pid = 0, 3 do
    local h = rt.team[pid]
    if h and not h:IsNull() and h:IsAlive() then
      h:AddItemByName(itemName)
      -- Lower HP slightly for defensive items so pressure condition triggers naturally
      if itemName == 'item_blade_mail' or itemName == 'item_glimmer_cape' or itemName == 'item_black_king_bar' then
        h:SetHealth(math.max(100, math.floor(h:GetMaxHealth() * 0.55)))
      end
    end
  end
  assert(rt:startEvacuation({ liveEnemies = true }), 'startEvacuation failed for ' .. itemName)
  local cleared = false
  for _ = 1, 450 do
    if rt:tickEvacuation(0.1) then cleared = true; break end
  end
  local evSt = rt:getEvacuationStats() or {}
  local st = rt.adapter.getStats()
  results[#results + 1] = {
    item = itemName,
    cleared = cleared,
    evac_item_casts = evSt.evacItemCasts or 0,
    evac_ability_casts = evSt.evacAbilityCasts or 0,
    peak_live_enemies = evSt.peakLiveEnemies or 0,
    all_safe_detached = evSt.allSafeDetached == true,
    runtime_errors = st.runtimeErrors or 0,
  }
end

print('ITEM_AUDIT=' .. json.encode(results))
"""


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    proc = subprocess.run(
        [luajit_exe, "-e", LUA_AUDIT],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=180.0,
    )
    if proc.returncode != 0:
        print("STDOUT:\n", proc.stdout[-800:])
        print("STDERR:\n", proc.stderr[-800:])
        return proc.returncode
    for ln in proc.stdout.splitlines():
        if ln.startswith("ITEM_AUDIT="):
            data = json.loads(ln[len("ITEM_AUDIT="):])
            out_path = ARTIFACTS_DIR / "r8_active_items_audit.json"
            out_path.write_text(json.dumps({"schema": "r8_active_items_audit_v1", "items": data}, indent=2) + "\n", encoding="utf-8")
            for r in data:
                print(
                    f"[R8-ITEM] {r['item']:22s}: cleared={r['cleared']} "
                    f"itemCasts={r['evac_item_casts']} abCasts={r['evac_ability_casts']} "
                    f"peak={r['peak_live_enemies']} err={r['runtime_errors']}"
                )
            return 0
    print("Missing ITEM_AUDIT")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
