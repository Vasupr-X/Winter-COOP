"""Paired R8 Act I Comparative Benchmark (legacy vs --r8-evac) & Chronicle Extractor.

Runs strictly sequentially (1 LuaJIT worker at a time, <= 1 vCPU) to respect
shared VPS resources, preserves all frozen Pkg8c/Pkg9 artifacts, and outputs:
  - simulation/artifacts/r8_act1_evac_comparison.json
  - simulation/artifacts/r8_act1_chronicle.json
  - simulation/artifacts/demo_r8_act1_v2_core_live_evac.json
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
SIM_RUNNER_LUA = SIM_DIR / "lua" / "sim_runner.lua"

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe


PAIRS = [
    ("v1_classic", 901),
    ("v2_core", 902),
    ("v4_control_burst", 903),
]


def _run_act1(
    luajit_exe: str,
    preset: str,
    seed: int,
    r8_evac: bool,
    out_path: Path,
) -> tuple[dict[str, Any], float]:
    cmd = [
        luajit_exe,
        str(SIM_RUNNER_LUA),
        "--demo",
        "--act1-campaign",
        "--team-preset",
        preset,
        "--gift-mode",
        "draft",
        "--seed",
        str(seed),
        "--normal-duration",
        "12",
        "--trolls-duration",
        "12",
        "--max-stage-time",
        "180",
        "--out",
        str(out_path),
    ]
    if r8_evac:
        cmd.append("--r8-evac")
    t0 = time.perf_counter()
    proc = subprocess.run(
        cmd,
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=180.0,
    )
    elapsed = time.perf_counter() - t0
    if proc.returncode != 0:
        raise RuntimeError(
            f"sim_runner failed (preset={preset} seed={seed} r8_evac={r8_evac} rc={proc.returncode}):\n"
            f"STDOUT:\n{proc.stdout[-800:]}\nSTDERR:\n{proc.stderr[-800:]}"
        )
    doc = json.loads(out_path.read_text(encoding="utf-8"))
    return doc, round(elapsed, 2)


def _extract_chronicle_entries(
    doc: dict[str, Any],
    preset: str,
    seed: int,
    replay_file: str | None,
) -> list[dict[str, Any]]:
    entries: list[dict[str, Any]] = []
    summary = doc.get("summary") or {}
    for ev in summary.get("evacuation_stats") or []:
        peak = int(ev.get("peak_live_enemies", 0))
        ally_rescues = int(ev.get("ally_rescue_orders", 0))
        casts = int(ev.get("evac_ability_casts", 0)) + int(ev.get("evac_item_casts", 0))
        oy = int(ev.get("old_year_deliveries", 0))
        if peak >= 40 or ally_rescues >= 100 or oy > 0:
            entries.append(
                {
                    "kind": "high_density_evacuation" if peak >= 40 else "dramatic_evacuation",
                    "preset": preset,
                    "seed": seed,
                    "stage": ev.get("stage"),
                    "replay": replay_file,
                    "peak_live_enemies": peak,
                    "ally_rescue_orders": ally_rescues,
                    "self_rescue_orders": int(ev.get("self_rescue_orders", 0)),
                    "evac_casts": casts,
                    "old_year_deliveries": oy,
                    "damage_dealt_during_evac": float(ev.get("damage_dealt_during_evac", 0.0)),
                    "cleared": bool(ev.get("cleared")),
                    "all_safe_detached": bool(ev.get("all_safe_detached")),
                }
            )
    if int(summary.get("puck_jaunt_displacements", 0)) > 0:
        entries.append(
            {
                "kind": "puck_jaunt_mobility",
                "preset": preset,
                "seed": seed,
                "replay": replay_file,
                "puck_orb_casts": int(summary.get("puck_orb_casts", 0)),
                "puck_jaunt_displacements": int(summary.get("puck_jaunt_displacements", 0)),
            }
        )
    if int(summary.get("chen_tamed_small_medium", 0)) > 0:
        entries.append(
            {
                "kind": "chen_tame_audit",
                "preset": preset,
                "seed": seed,
                "replay": replay_file,
                "chen_tamed_small_medium": int(summary.get("chen_tamed_small_medium", 0)),
                "chen_tamed_illegal": int(summary.get("chen_tamed_illegal", 0)),
            }
        )
    return entries


def main() -> int:
    luajit_exe = str(discover_luajit_exe())
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)
    saved_replay_path = ARTIFACTS_DIR / "demo_r8_act1_v2_core_live_evac.json"

    results: list[dict[str, Any]] = []
    chronicle: list[dict[str, Any]] = []

    with tempfile.TemporaryDirectory(prefix="wc_r8_act1_") as tmpdir:
        tmp = Path(tmpdir)
        for preset, seed in PAIRS:
            leg_path = tmp / f"leg_{preset}_{seed}.json"
            r8_path = saved_replay_path if preset == "v2_core" else (tmp / f"r8_{preset}_{seed}.json")

            leg_doc, leg_wall = _run_act1(luajit_exe, preset, seed, False, leg_path)
            r8_doc, r8_wall = _run_act1(luajit_exe, preset, seed, True, r8_path)

            leg_s = leg_doc.get("summary") or {}
            r8_s = r8_doc.get("summary") or {}
            r8_ev = r8_s.get("evacuation_stats") or []

            pair_entry = {
                "preset": preset,
                "seed": seed,
                "legacy": {
                    "outcome": leg_s.get("outcome"),
                    "duration_s": leg_s.get("duration_s"),
                    "hero_deaths": leg_s.get("hero_deaths"),
                    "enemy_kills": leg_s.get("enemy_kills"),
                    "runtime_errors": leg_s.get("runtime_errors"),
                    "wall_s": leg_wall,
                },
                "r8_evac": {
                    "outcome": r8_s.get("outcome"),
                    "duration_s": r8_s.get("duration_s"),
                    "hero_deaths": r8_s.get("hero_deaths"),
                    "enemy_kills": r8_s.get("enemy_kills"),
                    "runtime_errors": r8_s.get("runtime_errors"),
                    "orphans_after_rest": r8_s.get("orphans_after_rest"),
                    "evacuation_count": len(r8_ev),
                    "evac_peak_live_max": max((int(e.get("peak_live_enemies", 0)) for e in r8_ev), default=0),
                    "evac_combat_steps_total": sum(int(e.get("combat_steps", 0)) for e in r8_ev),
                    "evac_damage_total": round(sum(float(e.get("damage_dealt_during_evac", 0.0)) for e in r8_ev), 1),
                    "evac_ability_casts_total": sum(int(e.get("evac_ability_casts", 0)) for e in r8_ev),
                    "evac_item_casts_total": sum(int(e.get("evac_item_casts", 0)) for e in r8_ev),
                    "evac_ally_rescues_total": sum(int(e.get("ally_rescue_orders", 0)) for e in r8_ev),
                    "evac_old_year_deliveries_total": sum(int(e.get("old_year_deliveries", 0)) for e in r8_ev),
                    "all_evacs_cleared_detached": all(
                        bool(e.get("cleared")) and bool(e.get("all_safe_detached")) for e in r8_ev
                    ) if r8_ev else False,
                    "wall_s": r8_wall,
                    "saved_replay": saved_replay_path.name if preset == "v2_core" else None,
                },
            }
            results.append(pair_entry)
            chronicle.extend(
                _extract_chronicle_entries(
                    r8_doc,
                    preset,
                    seed,
                    saved_replay_path.name if preset == "v2_core" else None,
                )
            )
            print(
                f"[R8-ACT1] {preset} seed={seed}: legacy={leg_s.get('outcome')}({leg_s.get('hero_deaths')}d) "
                f"vs r8_evac={r8_s.get('outcome')}({r8_s.get('hero_deaths')}d, peak={pair_entry['r8_evac']['evac_peak_live_max']}, "
                f"casts={pair_entry['r8_evac']['evac_ability_casts_total']}+{pair_entry['r8_evac']['evac_item_casts_total']})"
            )

    comp_out = {
        "schema": "r8_act1_evac_comparison_v1",
        "vcpu_budget": 1,
        "pairs": results,
        "total_runtime_errors": sum(
            int(p["legacy"]["runtime_errors"] or 0) + int(p["r8_evac"]["runtime_errors"] or 0)
            for p in results
        ),
    }
    (ARTIFACTS_DIR / "r8_act1_evac_comparison.json").write_text(
        json.dumps(comp_out, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    (ARTIFACTS_DIR / "r8_act1_chronicle.json").write_text(
        json.dumps({"schema": "r8_act1_chronicle_v1", "entries": chronicle}, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"[R8-ACT1] DONE pairs={len(results)} chronicle_entries={len(chronicle)} errors={comp_out['total_runtime_errors']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
