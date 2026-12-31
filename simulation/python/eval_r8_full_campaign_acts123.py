"""R8-T10 Full Act I -> Act II -> Act III Campaign Study under Live Evacuation (--full-campaign --r8-evac).

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU), preserves all
existing models and artifacts, and evaluates multi-act progression, build diversity,
active item usage (including newly fixed item_blade_mail), and evacuation survival.

Outputs:
  - simulation/artifacts/r8_full_campaign_acts123_eval.json
  - simulation/artifacts/demo_r8_full_campaign_acts123_live_evac.json
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile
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

CONFIGS: list[tuple[str, list[str]]] = [
    ("baseline_scripted", []),
    (
        "fullstack_r8_boss_v1",
        [
            "--policy", "lua_policy", "--policy-path", str(SIM_LUA_DIR / "exported_horde_policy_pkg9_v1.lua"),
            "--hero-policy", "lua_policy", "--hero-policy-path", str(SIM_LUA_DIR / "exported_hero_policy_r8_boss_v1.lua"),
            "--director-policy", "lua_policy", "--director-policy-path", str(SIM_LUA_DIR / "exported_director_policy_pkg9_v1.lua"),
            "--greevil-policy", "lua_policy", "--greevil-policy-path", str(SIM_LUA_DIR / "exported_greevil_policy.lua"),
            "--economy-policy", "lua_policy", "--economy-policy-path", str(SIM_LUA_DIR / "exported_economy_policy.lua"),
        ],
    ),
]


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)
    saved_replay = ARTIFACTS_DIR / "demo_r8_full_campaign_acts123_live_evac.json"
    rows: list[dict[str, Any]] = []

    with tempfile.TemporaryDirectory(prefix="wc_r8_full3_") as tmpdir:
        tmp = Path(tmpdir)
        for name, extra in CONFIGS:
            out_p = saved_replay if name == "baseline_scripted" else (tmp / f"{name}.json")
            t0 = time.perf_counter()
            proc = subprocess.run(
                [
                    luajit_exe,
                    str(SIM_RUNNER_LUA),
                    "--demo",
                    "--full-campaign",
                    "--r8-evac",
                    "--team-preset", "v2_core",
                    "--gift-mode", "draft",
                    "--seed", "941",
                    "--normal-duration", "10",
                    "--trolls-duration", "10",
                    "--max-stage-time", "150",
                    "--out", str(out_p),
                    *extra,
                ],
                cwd=str(WORKTREE_ROOT),
                capture_output=True,
                text=True,
                timeout=300.0,
            )
            wall = round(time.perf_counter() - t0, 2)
            assert proc.returncode == 0, f"Full campaign failed ({name}):\n{proc.stderr[-800:]}"
            doc = json.loads(out_p.read_text(encoding="utf-8"))
            s = doc.get("summary") or {}
            ev = s.get("evacuation_stats") or []
            fb = s.get("final_build") or []
            unique_items = sorted({it for h in fb for it in (h.get("items") or [])})
            row = {
                "config": name,
                "seed": 941,
                "outcome": s.get("outcome"),
                "outcome_reason": s.get("outcome_reason"),
                "stages_count": len(s.get("stages") or []),
                "stages": s.get("stages") or [],
                "duration_s": s.get("duration_s"),
                "hero_deaths": int(s.get("hero_deaths", 0)),
                "wipes": int(s.get("wipes", 0)),
                "enemy_kills": int(s.get("enemy_kills", 0)),
                "total_damage_dealt": float(s.get("total_damage_dealt", 0.0)),
                "economy": s.get("economy") or {},
                "unique_final_items": unique_items,
                "evac_count": len(ev),
                "evac_ability_casts": sum(int(e.get("evac_ability_casts", 0)) for e in ev),
                "evac_item_casts": sum(int(e.get("evac_item_casts", 0)) for e in ev),
                "evac_ally_rescues": sum(int(e.get("ally_rescue_orders", 0)) for e in ev),
                "evac_peak_live_max": max((int(e.get("peak_live_enemies", 0)) for e in ev), default=0),
                "evac_all_cleared_detached": all(
                    bool(e.get("cleared")) and bool(e.get("all_safe_detached")) for e in ev
                ) if ev else False,
                "runtime_errors": int(s.get("runtime_errors", -1)),
                "wall_s": wall,
            }
            rows.append(row)
            print(
                f"[R8-ACTS123] {name:20s}: {row['outcome']} stages={row['stages_count']} "
                f"deaths={row['hero_deaths']} evac={row['evac_count']} "
                f"evacCasts={row['evac_ability_casts']}+{row['evac_item_casts']} "
                f"items={len(unique_items)} err={row['runtime_errors']} ({wall}s)"
            )

    report = {
        "schema": "r8_full_campaign_acts123_eval_v1",
        "vcpu_budget": 1,
        "saved_replay": saved_replay.name,
        "rows": rows,
    }
    (ARTIFACTS_DIR / "r8_full_campaign_acts123_eval.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
