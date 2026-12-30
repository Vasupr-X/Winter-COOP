"""R8 Act I Comparative AI Stack Study (Baseline vs Pkg9 Gen2-Hero AI Stack vs Pkg9 v1-Hero AI Stack).

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU) under credible
R8 live evacuation (--act1-campaign --r8-evac), preserves all existing models and
artifacts, and produces:
  - simulation/artifacts/r8_act1_ai_stack_comparison.json
  - simulation/artifacts/demo_r8_act1_fullstack_ai_live_evac.json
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

SEEDS = [
    ("v1_classic", 911),
    ("v2_core", 912),
    ("v4_control_burst", 913),
]

STACKS: dict[str, list[str]] = {
    "baseline_scripted": [],
    "fullstack_gen2_heroes": [
        "--policy", "lua_policy", "--policy-path", str(SIM_LUA_DIR / "exported_horde_policy_pkg9_v1.lua"),
        "--hero-policy", "lua_policy", "--hero-policy-path", str(SIM_LUA_DIR / "exported_hero_policy_gen2.lua"),
        "--director-policy", "lua_policy", "--director-policy-path", str(SIM_LUA_DIR / "exported_director_policy_pkg9_v1.lua"),
        "--greevil-policy", "lua_policy", "--greevil-policy-path", str(SIM_LUA_DIR / "exported_greevil_policy.lua"),
        "--economy-policy", "lua_policy", "--economy-policy-path", str(SIM_LUA_DIR / "exported_economy_policy.lua"),
    ],
    "fullstack_pkg9v1_heroes": [
        "--policy", "lua_policy", "--policy-path", str(SIM_LUA_DIR / "exported_horde_policy_pkg9_v1.lua"),
        "--hero-policy", "lua_policy", "--hero-policy-path", str(SIM_LUA_DIR / "exported_hero_policy_pkg9_v1.lua"),
        "--director-policy", "lua_policy", "--director-policy-path", str(SIM_LUA_DIR / "exported_director_policy_pkg9_v1.lua"),
        "--greevil-policy", "lua_policy", "--greevil-policy-path", str(SIM_LUA_DIR / "exported_greevil_policy.lua"),
        "--economy-policy", "lua_policy", "--economy-policy-path", str(SIM_LUA_DIR / "exported_economy_policy.lua"),
    ],
}


def _run_one(
    luajit_exe: str,
    preset: str,
    seed: int,
    stack_name: str,
    extra_args: list[str],
    out_path: Path,
) -> tuple[dict[str, Any], float]:
    cmd = [
        luajit_exe,
        str(SIM_RUNNER_LUA),
        "--demo",
        "--act1-campaign",
        "--r8-evac",
        "--team-preset", preset,
        "--gift-mode", "draft",
        "--seed", str(seed),
        "--normal-duration", "12",
        "--trolls-duration", "12",
        "--max-stage-time", "180",
        "--out", str(out_path),
        *extra_args,
    ]
    t0 = time.perf_counter()
    proc = subprocess.run(
        cmd,
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=180.0,
    )
    wall = round(time.perf_counter() - t0, 2)
    if proc.returncode != 0:
        raise RuntimeError(
            f"sim_runner failed ({stack_name} {preset} seed={seed} rc={proc.returncode}):\n"
            f"STDOUT:\n{proc.stdout[-800:]}\nSTDERR:\n{proc.stderr[-800:]}"
        )
    return json.loads(out_path.read_text(encoding="utf-8")), wall


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)
    saved_replay = ARTIFACTS_DIR / "demo_r8_act1_fullstack_ai_live_evac.json"

    rows: list[dict[str, Any]] = []
    with tempfile.TemporaryDirectory(prefix="wc_r8_aistack_") as tmpdir:
        tmp = Path(tmpdir)
        for preset, seed in SEEDS:
            for stack_name, extra in STACKS.items():
                save_here = (preset == "v1_classic" and stack_name == "fullstack_gen2_heroes")
                out_p = saved_replay if save_here else (tmp / f"{stack_name}_{preset}_{seed}.json")
                doc, wall = _run_one(luajit_exe, preset, seed, stack_name, extra, out_p)
                s = doc.get("summary") or {}
                ev = s.get("evacuation_stats") or []
                ai = s.get("ai_stack") or {}
                row = {
                    "preset": preset,
                    "seed": seed,
                    "stack": stack_name,
                    "outcome": s.get("outcome"),
                    "outcome_reason": s.get("outcome_reason"),
                    "duration_s": s.get("duration_s"),
                    "hero_deaths": int(s.get("hero_deaths", 0)),
                    "wipes": int(s.get("wipes", 0)),
                    "enemy_kills": int(s.get("enemy_kills", 0)),
                    "total_damage_dealt": float(s.get("total_damage_dealt", 0.0)),
                    "hero_damage_taken": float(s.get("hero_damage_taken", 0.0)),
                    "abilities_cast": int(s.get("abilities_cast", 0)),
                    "puck_orb_casts": int(s.get("puck_orb_casts", 0)),
                    "puck_jaunt_displacements": int(s.get("puck_jaunt_displacements", 0)),
                    "chen_tamed_small_medium": int(s.get("chen_tamed_small_medium", 0)),
                    "chen_tamed_illegal": int(s.get("chen_tamed_illegal", 0)),
                    "evac_count": len(ev),
                    "evac_peak_live_max": max((int(e.get("peak_live_enemies", 0)) for e in ev), default=0),
                    "evac_ability_casts": sum(int(e.get("evac_ability_casts", 0)) for e in ev),
                    "evac_item_casts": sum(int(e.get("evac_item_casts", 0)) for e in ev),
                    "evac_ally_rescues": sum(int(e.get("ally_rescue_orders", 0)) for e in ev),
                    "evac_old_year_deliveries": sum(int(e.get("old_year_deliveries", 0)) for e in ev),
                    "evac_all_cleared_detached": all(
                        bool(e.get("cleared")) and bool(e.get("all_safe_detached")) for e in ev
                    ) if ev else False,
                    "ai_decisions": {
                        "horde": int(ai.get("horde_decisions", 0)),
                        "hero": int(ai.get("hero_decisions", 0)),
                        "director": int(ai.get("director_decisions", 0)),
                        "greevil": int(ai.get("greevil_decisions", 0)),
                        "economy": int(ai.get("economy_decisions", 0)),
                    },
                    "runtime_errors": int(s.get("runtime_errors", -1)),
                    "wall_s": wall,
                    "saved_replay": saved_replay.name if save_here else None,
                }
                rows.append(row)
                print(
                    f"[R8-AI] {preset} s={seed} {stack_name}: {row['outcome']} "
                    f"deaths={row['hero_deaths']} wipes={row['wipes']} dmg={row['total_damage_dealt']:.0f} "
                    f"evacPeak={row['evac_peak_live_max']} evacCasts={row['evac_ability_casts']}+{row['evac_item_casts']} "
                    f"err={row['runtime_errors']} ({wall}s)"
                )

    agg: dict[str, dict[str, Any]] = {}
    for stack_name in STACKS:
        srows = [r for r in rows if r["stack"] == stack_name]
        agg[stack_name] = {
            "runs": len(srows),
            "victories": sum(1 for r in srows if r["outcome"] == "VICTORY"),
            "wipes_total": sum(r["wipes"] for r in srows),
            "mean_hero_deaths": round(sum(r["hero_deaths"] for r in srows) / max(1, len(srows)), 2),
            "mean_damage_dealt": round(sum(r["total_damage_dealt"] for r in srows) / max(1, len(srows)), 1),
            "mean_evac_ability_casts": round(sum(r["evac_ability_casts"] for r in srows) / max(1, len(srows)), 2),
            "mean_evac_ally_rescues": round(sum(r["evac_ally_rescues"] for r in srows) / max(1, len(srows)), 1),
            "runtime_errors_total": sum(r["runtime_errors"] for r in srows),
        }

    report = {
        "schema": "r8_act1_ai_stack_comparison_v1",
        "vcpu_budget": 1,
        "summary_by_stack": agg,
        "rows": rows,
        "saved_replay": saved_replay.name,
    }
    (ARTIFACTS_DIR / "r8_act1_ai_stack_comparison.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"[R8-AI] DONE runs={len(rows)} summary={json.dumps(agg)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
