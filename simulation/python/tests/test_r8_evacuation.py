from __future__ import annotations

from pathlib import Path
import subprocess
import sys

TESTS_DIR = Path(__file__).resolve().parent
PY_DIR = TESTS_DIR.parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe


def test_r8_evacuation_live_enemies_and_legacy_compat() -> None:
    """Black-box behavioral check for R8-T1 live-enemy evacuation, reset isolation, and legacy compatibility."""
    luajit_exe = str(discover_luajit_exe())
    lua_code = (
        "package.path='simulation/lua/?.lua;'..package.path;"
        "local Runtime=require('wc_runtime');"
        # 1. Legacy mode compatibility
        "local rt=Runtime.create({repoRoot='.',seed=801,teamPreset='v2_core',giftMode='draft'});"
        "assert(rt.evacLiveEnemies==false and rt:getEvacuationStats()==nil, 'initial evac state not clean');"
        "assert(rt:startEvacuation(), 'legacy startEvacuation failed');"
        "local legDone=false;"
        "for step=1,600 do if rt:tickEvacuation(0.1) then legDone=true; break end end;"
        "assert(legDone, 'legacy evacuation did not clear');"
        "local legStats=rt:getEvacuationStats();"
        "assert(legStats and legStats.mode=='legacy', 'expected legacy mode');"
        "assert(legStats.combatSteps==0, 'legacy mode must not step enemy combat');"
        "assert(legStats.allSafeDetached==true, 'legacy allSafeDetached must be true');"
        "assert(rt.evacLiveEnemies==false, 'evacLiveEnemies must be false after legacy clear');"
        "local stL=rt.adapter.getStats();"
        "assert((stL.runtimeErrors or 0)==0, 'legacy runtimeErrors='..tostring(stL.runtimeErrors));"
        # 2. R8 live-enemy evacuation after real encounter start
        "rt:reset({seed=802,teamPreset='v2_core',giftMode='draft'});"
        "assert(rt.evacLiveEnemies==false and rt:getEvacuationStats()==nil, 'reset must clear evac state');"
        "assert(rt:startEncounter('wolf'), 'startEncounter wolf failed');"
        "for step=1,30 do rt:tick(0.1) end;"
        "assert(rt:startEvacuation({liveEnemies=true}), 'r8 startEvacuation failed');"
        "assert(rt.evacLiveEnemies==true, 'evacLiveEnemies must be true during r8_live');"
        "local r8Done=false;"
        "for step=1,800 do if rt:tickEvacuation(0.1) then r8Done=true; break end end;"
        "assert(r8Done, 'r8 live evacuation did not clear');"
        "local r8Stats=rt:getEvacuationStats();"
        "assert(r8Stats and r8Stats.mode=='r8_live', 'expected r8_live mode');"
        "assert((r8Stats.combatSteps or 0)>10, 'expected real combat steps during r8_live');"
        "assert((r8Stats.liveEnemyTicks or 0)>10, 'expected live enemies active during r8_live');"
        "assert((r8Stats.peakLiveEnemies or 0)>0, 'expected peakLiveEnemies > 0 in r8_live');"
        "assert(r8Stats.allSafeDetached==true, 'r8 allSafeDetached must be true');"
        "assert(rt.evacLiveEnemies==false, 'evacLiveEnemies must clear after r8_live completion');"
        "local stR=rt.adapter.getStats();"
        "assert((stR.runtimeErrors or 0)==0, 'r8 runtimeErrors='..tostring(stR.runtimeErrors));"
        # 3. Legacy run after r8_live stays isolated
        "rt:reset({seed=803,teamPreset='v2_core',giftMode='draft'});"
        "assert(rt:startEvacuation(), 'post-r8 legacy startEvacuation failed');"
        "local leg2Done=false;"
        "for step=1,600 do if rt:tickEvacuation(0.1) then leg2Done=true; break end end;"
        "assert(leg2Done, 'post-r8 legacy evacuation did not clear');"
        "local leg2Stats=rt:getEvacuationStats();"
        "assert(leg2Stats and leg2Stats.mode=='legacy' and leg2Stats.combatSteps==0, 'post-r8 legacy leaked live mode');"
        "print(string.format('R8_EVAC_OK steps=%d liveTicks=%d peak=%d spawns=%d dmg=%.1f latchTicks=%d', "
        "r8Stats.combatSteps or 0, r8Stats.liveEnemyTicks or 0, r8Stats.peakLiveEnemies or 0, "
        "r8Stats.spawnsDuringEvac or 0, r8Stats.damageDealtDuringEvac or 0, r8Stats.latchTicks or 0))"
    )
    proc = subprocess.run(
        [luajit_exe, "-e", lua_code],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=90.0,
    )
    assert proc.returncode == 0, f"R8 evacuation check failed:\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
    assert "R8_EVAC_OK" in proc.stdout, f"Missing R8_EVAC_OK in stdout:\n{proc.stdout}"
