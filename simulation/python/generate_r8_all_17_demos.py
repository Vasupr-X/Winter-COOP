"""R8 All-17 Scenarios (9 Enemy Families + 8 Bosses) Mechanics Verification & Demo Replay Generator.

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU), preserves all
existing models and artifacts, and produces:
  - simulation/artifacts/demos_r8_17/demo_r8_<scenario>.json (17 individual replays)
  - simulation/artifacts/r8_all_17_mechanics_report.json (structured verification report)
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
DEMOS_DIR = ARTIFACTS_DIR / "demos_r8_17"
SIM_RUNNER_LUA = SIM_DIR / "lua" / "sim_runner.lua"

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe

ENEMY_FAMILIES: tuple[tuple[str, str, int], ...] = (
    ("wolf", "v2_core", 1001),
    ("ghost", "v2_core", 1002),
    ("trolls", "v1_classic", 1003),
    ("forest", "v2_core", 1004),
    ("bears", "v1_classic", 1005),
    ("mechanical", "v4_control_burst", 1006),
    ("stone", "v2_core", 1007),
    ("winged", "v1_classic", 1008),
    ("meepo", "v2_core", 1009),
)

BOSSES: tuple[tuple[str, str, int], ...] = (
    ("ogre_duo", "v1_classic", 1011),
    ("treant", "v2_core", 1012),
    ("enigma", "v2_core", 1013),
    ("razor", "v1_classic", 1014),
    ("jakiro", "v2_core", 1015),
    ("aa", "v1_classic", 1016),
    ("et", "v2_core", 1017),
    ("mirror_copies", "v4_control_burst", 1018),
)


def _run_scenario(
    luajit_exe: str,
    kind: str,
    scenario: str,
    preset: str,
    seed: int,
    out_path: Path,
) -> dict[str, Any]:
    t0 = time.perf_counter()
    proc = subprocess.run(
        [
            luajit_exe,
            str(SIM_RUNNER_LUA),
            "--demo",
            "--scenario", scenario,
            "--team-preset", preset,
            "--gift-mode", "draft",
            "--seed", str(seed),
            "--normal-duration", "18",
            "--trolls-duration", "18",
            "--max-stage-time", "75",
            "--out", str(out_path),
        ],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=150.0,
    )
    wall = round(time.perf_counter() - t0, 2)
    if proc.returncode != 0:
        raise RuntimeError(
            f"Demo failed ({scenario} {preset} rc={proc.returncode}):\n"
            f"STDOUT:\n{proc.stdout[-600:]}\nSTDERR:\n{proc.stderr[-600:]}"
        )
    doc = json.loads(out_path.read_text(encoding="utf-8"))
    s = doc.get("summary") or {}
    frames = doc.get("frames") or []
    events = doc.get("events") or []
    row = {
        "kind": kind,
        "scenario": scenario,
        "preset": preset,
        "seed": seed,
        "replay_file": f"demos_r8_17/{out_path.name}",
        "outcome": s.get("outcome"),
        "duration_s": s.get("duration_s"),
        "frames_count": len(frames),
        "events_count": len(events),
        "peak_live_enemies": int(s.get("peak_live_enemies", 0)),
        "enemy_kills": int(s.get("enemy_kills", 0)),
        "hero_deaths": int(s.get("hero_deaths", 0)),
        "total_damage_dealt": float(s.get("total_damage_dealt", 0.0)),
        "abilities_cast": int(s.get("abilities_cast", 0)),
        "chen_tamed_illegal": int(s.get("chen_tamed_illegal", 0)),
        "runtime_errors": int(s.get("runtime_errors", -1)),
        "wall_s": wall,
    }
    print(
        f"[R8-17] {kind:6s} {scenario:14s} {preset:16s}: {str(row['outcome']):15s} "
        f"t={row['duration_s']}s frames={row['frames_count']:3d} peak={row['peak_live_enemies']:3d} "
        f"dmg={row['total_damage_dealt']:7.0f} casts={row['abilities_cast']:3d} err={row['runtime_errors']} ({wall}s)"
    )
    return row


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    DEMOS_DIR.mkdir(parents=True, exist_ok=True)
    rows: list[dict[str, Any]] = []

    for sc, preset, seed in ENEMY_FAMILIES:
        out_p = DEMOS_DIR / f"demo_r8_family_{sc}.json"
        rows.append(_run_scenario(luajit_exe, "family", sc, preset, seed, out_p))

    for sc, preset, seed in BOSSES:
        out_p = DEMOS_DIR / f"demo_r8_boss_{sc}.json"
        rows.append(_run_scenario(luajit_exe, "boss", sc, preset, seed, out_p))

    total_errors = sum(int(r["runtime_errors"]) for r in rows)
    total_illegal_chen = sum(int(r["chen_tamed_illegal"]) for r in rows)
    report = {
        "schema": "r8_all_17_mechanics_report_v1",
        "vcpu_budget": 1,
        "families_count": len(ENEMY_FAMILIES),
        "bosses_count": len(BOSSES),
        "total_scenarios": len(rows),
        "total_runtime_errors": total_errors,
        "total_chen_tamed_illegal": total_illegal_chen,
        "note_walrus_sync": "In main-team 6b69b84, winter/encounters/walrus.lua replaces meepo; Lab branch experiment/wc-simulation awaits authorized git merge of 6b69b84 to activate walrus without violating isolation_no_main_game_edits.",
        "rows": rows,
    }
    (ARTIFACTS_DIR / "r8_all_17_mechanics_report.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(f"[R8-17] DONE total={len(rows)} errors={total_errors} illegal_chen={total_illegal_chen}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
