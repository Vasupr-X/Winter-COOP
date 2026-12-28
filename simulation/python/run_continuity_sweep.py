"""25-Seed All-5-Preset Full Act I-III Continuity & Balance Stress Sweep.

Runs 25 full release-rules campaigns (5 team presets x 5 disjoint seeds:
7100..7104) in parallel via LuaJIT ``sim_runner.lua --full-campaign`` using all
6 trained pure-Lua ML policies simultaneously, classifies each run strictly,
retains diagnostic traces for anomalies (SOFTLOCK_HANG / TIMEOUT / ERROR),
deletes normal traces (VICTORY / LEGITIMATE_WIPE) after extracting metrics,
and writes a strictly finite JSON aggregate report.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import json
import math
from pathlib import Path
import subprocess
import time
from typing import Any

SIM_DIR = Path(__file__).resolve().parent.parent
WORKTREE_ROOT = SIM_DIR.parent
DEFAULT_LUAJIT = Path(r"C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe")
DEFAULT_OUT_JSON = SIM_DIR / "artifacts" / "continuity_sweep_25ep.json"
RUNS_DIR = SIM_DIR / "runs"

PRESETS: list[str] = [
    "v1_classic",
    "v2_core",
    "v3_magic_summon",
    "v4_control_burst",
    "v5_skirmish",
]
SEEDS: list[int] = [7100, 7101, 7102, 7103, 7104]

HORDE_POLICY_REL = "simulation/lua/exported_horde_policy_gen3.lua"
HERO_POLICY_REL = "simulation/lua/exported_hero_policy_gen2.lua"
DIRECTOR_POLICY_REL = "simulation/lua/exported_director_policy.lua"
MIRROR_POLICY_REL = "simulation/lua/exported_mirror_policy.lua"
GREEVIL_POLICY_REL = "simulation/lua/exported_greevil_policy.lua"
ECONOMY_POLICY_REL = "simulation/lua/exported_economy_policy.lua"

ECONOMY_KEYS: list[str] = [
    "goldSpent",
    "itemsBought",
    "heartsBought",
    "sceptersBought",
    "shardsBought",
    "snowflakesBought",
    "defectsRemoved",
    "rerollsUsed",
    "npcActions",
    "mephistoAccepted",
    "yaykinTaken",
    "yaykinSettled",
    "oracleCards",
]

AI_POLICY_KEYS: list[str] = [
    "horde",
    "hero",
    "director",
    "mirror",
    "greevil",
    "economy",
]

NON_COMBAT_PREFIXES = ("evac_", "rest_")
NON_COMBAT_EXACT = {"duels", "rest", "rest_normal", "rest_boss"}
VALID_OUTCOMES = {"VICTORY", "LEGITIMATE_WIPE", "SOFTLOCK_HANG", "TIMEOUT", "ERROR"}


def is_combat_stage(stage_id: str) -> bool:
    if not stage_id:
        return False
    if stage_id in NON_COMBAT_EXACT:
        return False
    return not stage_id.startswith(NON_COMBAT_PREFIXES)


def sanitize_finite(val: Any) -> Any:
    if isinstance(val, bool) or val is None:
        return val
    if isinstance(val, int):
        return val
    if isinstance(val, float):
        if not math.isfinite(val):
            raise ValueError(f"Non-finite float encountered: {val!r}")
        return val
    if isinstance(val, list):
        return [sanitize_finite(x) for x in val]
    if isinstance(val, dict):
        return {str(k): sanitize_finite(v) for k, v in val.items()}
    return val


def mean(vals: list[float]) -> float:
    return round(sum(vals) / len(vals), 4) if vals else 0.0


def build_command(luajit_path: Path, preset: str, seed: int, out_path: Path) -> list[str]:
    return [
        str(luajit_path),
        "simulation/lua/sim_runner.lua",
        "--full-campaign",
        "--team-preset",
        preset,
        "--seed",
        str(seed),
        "--policy",
        "lua_policy",
        "--policy-path",
        HORDE_POLICY_REL,
        "--hero-policy",
        "lua_policy",
        "--hero-policy-path",
        HERO_POLICY_REL,
        "--director-policy",
        "lua_policy",
        "--mirror-policy",
        "lua_policy",
        "--greevil-policy",
        "lua_policy",
        "--economy-policy",
        "lua_policy",
        "--gift-mode",
        "draft",
        "--trolls-duration",
        "12",
        "--max-stage-time",
        "180",
        "--out",
        str(out_path.relative_to(WORKTREE_ROOT)).replace("\\", "/"),
    ]


def classify_outcome(raw_outcome: str | None, returncode: int | None) -> str:
    if raw_outcome in ("VICTORY", "LEGITIMATE_WIPE", "SOFTLOCK_HANG", "TIMEOUT"):
        return raw_outcome
    if returncode == 2:
        return "SOFTLOCK_HANG"
    return "ERROR"


def extract_stage_metrics(
    frames: list[dict[str, Any]],
    planned_stages: list[str],
    outcome: str,
) -> dict[str, Any]:
    transitions: list[dict[str, Any]] = []
    prev_stage: str | None = None
    ghost_unit_obs = 0
    ghost_frames = 0
    first_wipe_rescues = 0
    all_events: list[dict[str, Any]] = []

    for frame in frames:
        st = str(frame.get("stage", ""))
        if st != prev_stage:
            transitions.append({"t": frame.get("t", 0.0), "stage": st})
            prev_stage = st
        has_ghost = False
        for u in frame.get("units", []) or []:
            if u.get("id") == "h_-1":
                ghost_unit_obs += 1
                has_ghost = True
        if has_ghost:
            ghost_frames += 1
        for ev in frame.get("events", []) or []:
            all_events.append(ev)
            detail = str(ev.get("detail", ""))
            if "1st full wipe emergency rescue" in detail:
                first_wipe_rescues += 1

    last_frame = frames[-1] if frames else {}
    last_units = last_frame.get("units", []) or []
    last_alive_heroes = sum(1 for u in last_units if u.get("team") == "hero" and u.get("alive"))
    last_alive_enemies = sum(1 for u in last_units if u.get("team") == "enemy" and u.get("alive"))
    last_stage = transitions[-1]["stage"] if transitions else (planned_stages[0] if planned_stages else "")

    combat_stages_planned = sum(1 for s in planned_stages if is_combat_stage(s))
    timeline_stages_planned = len(planned_stages)
    completed_transitions = transitions if outcome == "VICTORY" else transitions[:-1]
    combat_stages_cleared = sum(1 for tr in completed_transitions if is_combat_stage(tr["stage"]))
    # On a 1st-wipe emergency rescue, the failed combat stage transitioned directly to rest/next
    # rather than being cleared by winning combat. Subtract rescues that occurred on non-final stages.
    rescue_events = [
        ev for ev in all_events if "1st full wipe emergency rescue" in str(ev.get("detail", ""))
    ]
    rescues_advancing_stage = min(first_wipe_rescues, combat_stages_cleared)
    if outcome == "VICTORY" and last_stage == "mirror_copies" and rescue_events:
        # Final-boss retry stays in mirror_copies; do not double-subtract if it retried and then cleared.
        final_boss_t = transitions[-1]["t"] if transitions else 0.0
        non_final_rescues = sum(1 for ev in rescue_events if float(ev.get("t", 0.0)) < float(final_boss_t))
        rescues_advancing_stage = min(non_final_rescues, combat_stages_cleared)
    combat_stages_won = max(0, combat_stages_cleared - rescues_advancing_stage)

    timeline_stages_cleared = timeline_stages_planned if outcome == "VICTORY" else max(0, len(transitions) - 1)
    visited_stage_ids = {tr["stage"] for tr in transitions}
    reached_evac = any(s.startswith("evac_") for s in visited_stage_ids)
    reached_mirror = "mirror_copies" in visited_stage_ids
    reached_duels = "duels" in visited_stage_ids

    return {
        "timeline_stages_planned": timeline_stages_planned,
        "timeline_stages_reached": len(transitions),
        "timeline_stages_cleared": timeline_stages_cleared,
        "combat_stages_planned": combat_stages_planned,
        "combat_stages_advanced": combat_stages_cleared,
        "combat_stages_won": combat_stages_won,
        "last_stage": last_stage,
        "last_frame_t": last_frame.get("t", 0.0),
        "last_alive_heroes": last_alive_heroes,
        "last_alive_enemies": last_alive_enemies,
        "last_hazards_count": len(last_frame.get("hazards", []) or []),
        "reached_evac": reached_evac,
        "reached_duels": reached_duels,
        "reached_mirror": reached_mirror,
        "ghost_h_minus_1_obs": ghost_unit_obs,
        "ghost_h_minus_1_frames": ghost_frames,
        "first_wipe_rescues": first_wipe_rescues,
        "frames_count": len(frames),
        "tail_events": all_events[-10:],
        "stage_transitions": transitions,
    }


def link_known_finding(outcome: str, outcome_reason: str, last_stage: str) -> str:
    if outcome != "SOFTLOCK_HANG":
        return "none"
    if outcome_reason.startswith("lua_runtime_error:"):
        return "new_lua_runtime_error"
    if outcome_reason.startswith("enemy_unreachable_oob:"):
        return "new_enemy_oob"
    if outcome_reason in ("encounter_empty_not_completing", "boss_dead_encounter_not_completing"):
        return "candidate_finding_1_or_completion_hook"
    if outcome_reason.startswith("no_progress_"):
        return f"requires_pending_check_in_{last_stage} (Finding #1 winter/arena.lua deferral vs bot stall)"
    return "unclassified_softlock"


def run_single(
    luajit_path: Path,
    preset: str,
    seed: int,
    run_timeout_s: int,
) -> dict[str, Any]:
    out_path = RUNS_DIR / f"sweep_{preset}_{seed}.json"
    out_rel = str(out_path.relative_to(WORKTREE_ROOT)).replace("\\", "/")
    cmd = build_command(luajit_path, preset, seed, out_path)
    t0 = time.monotonic()
    stdout_text = ""
    stderr_text = ""
    returncode: int | None = None
    timed_out_wall = False

    if out_path.exists():
        out_path.unlink()

    try:
        proc = subprocess.run(
            cmd,
            cwd=str(WORKTREE_ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=run_timeout_s,
            check=False,
        )
        returncode = proc.returncode
        stdout_text = proc.stdout or ""
        stderr_text = proc.stderr or ""
    except subprocess.TimeoutExpired as exc:
        timed_out_wall = True
        stdout_text = (exc.stdout or "") if isinstance(exc.stdout, str) else ""
        stderr_text = (exc.stderr or "") if isinstance(exc.stderr, str) else ""

    wall_s = round(time.monotonic() - t0, 2)

    if timed_out_wall:
        return {
            "preset": preset,
            "seed": seed,
            "outcome": "TIMEOUT",
            "outcome_reason": f"wall_timeout_{run_timeout_s}s",
            "returncode": returncode,
            "wall_s": wall_s,
            "trace_kept": out_path.exists(),
            "trace_path": out_rel if out_path.exists() else None,
            "stderr_tail": stderr_text[-500:],
            "stdout_tail": stdout_text[-500:],
            "known_finding_link": "wall_timeout_needs_inspection",
        }

    if not out_path.exists():
        return {
            "preset": preset,
            "seed": seed,
            "outcome": "ERROR",
            "outcome_reason": f"missing_trace_exit_{returncode}",
            "returncode": returncode,
            "wall_s": wall_s,
            "trace_kept": False,
            "trace_path": None,
            "stderr_tail": stderr_text[-500:],
            "stdout_tail": stdout_text[-500:],
            "known_finding_link": "process_error",
        }

    try:
        with out_path.open("r", encoding="utf-8") as fh:
            trace = json.load(fh)
    except Exception as exc:  # noqa: BLE001
        return {
            "preset": preset,
            "seed": seed,
            "outcome": "ERROR",
            "outcome_reason": f"corrupt_trace_json:{type(exc).__name__}:{exc}",
            "returncode": returncode,
            "wall_s": wall_s,
            "trace_kept": True,
            "trace_path": out_rel,
            "stderr_tail": stderr_text[-500:],
            "stdout_tail": stdout_text[-500:],
            "known_finding_link": "corrupt_trace",
        }

    meta = trace.get("meta") or {}
    summary = trace.get("summary") or {}
    frames = trace.get("frames") or []
    planned_stages = [str(s) for s in (summary.get("stages") or [])]

    outcome = classify_outcome(summary.get("outcome"), returncode)
    outcome_reason = str(summary.get("outcome_reason", ""))
    if returncode not in (0, 2) and outcome != "ERROR":
        outcome = "ERROR"
        outcome_reason = f"unexpected_exit_{returncode}:{outcome_reason}"

    stage_info = extract_stage_metrics(frames, planned_stages, outcome)
    econ_raw = summary.get("economy") or {}
    economy = {k: int(round(float(econ_raw.get(k, 0) or 0))) for k in ECONOMY_KEYS}
    ai_raw = summary.get("ai_stack") or {}
    ai_stack = {
        "horde_policy": str(ai_raw.get("horde_policy", "")),
        "horde_policy_loaded": bool(ai_raw.get("horde_policy_loaded", False)),
        "horde_decisions": int(ai_raw.get("horde_decisions", 0) or 0),
        "hero_policy": str(ai_raw.get("hero_policy", "")),
        "hero_policy_loaded": bool(ai_raw.get("hero_policy_loaded", False)),
        "hero_decisions": int(ai_raw.get("hero_decisions", 0) or 0),
        "hero_orders": int(ai_raw.get("hero_orders", 0) or 0),
        "hero_casts": int(ai_raw.get("hero_casts", 0) or 0),
        "director_policy": str(ai_raw.get("director_policy", "")),
        "director_policy_loaded": bool(ai_raw.get("director_policy_loaded", False)),
        "director_decisions": int(ai_raw.get("director_decisions", 0) or 0),
        "mirror_policy": str(ai_raw.get("mirror_policy", "")),
        "mirror_policy_loaded": bool(ai_raw.get("mirror_policy_loaded", False)),
        "mirror_decisions": int(ai_raw.get("mirror_decisions", 0) or 0),
        "greevil_policy": str(ai_raw.get("greevil_policy", "")),
        "greevil_policy_loaded": bool(ai_raw.get("greevil_policy_loaded", False)),
        "greevil_decisions": int(ai_raw.get("greevil_decisions", 0) or 0),
        "greevil_latches": int(ai_raw.get("greevil_latches", 0) or 0),
        "economy_policy": str(ai_raw.get("economy_policy", "")),
        "economy_policy_loaded": bool(ai_raw.get("economy_policy_loaded", False)),
        "economy_decisions": int(ai_raw.get("economy_decisions", 0) or 0),
    }

    keep_trace = outcome in ("SOFTLOCK_HANG", "TIMEOUT", "ERROR")
    if not keep_trace:
        out_path.unlink(missing_ok=True)

    result: dict[str, Any] = {
        "preset": preset,
        "seed": seed,
        "heroes": list(meta.get("heroes") or []),
        "outcome": outcome,
        "outcome_reason": outcome_reason,
        "returncode": returncode,
        "duration_s": float(summary.get("duration_s", 0.0) or 0.0),
        "wall_s": wall_s,
        "replay_hash": str(summary.get("replay_hash", "")),
        "runtime_errors": int(summary.get("runtime_errors", 0) or 0),
        "orphans_after_rest": int(summary.get("orphans_after_rest", 0) or 0),
        "enemy_kills": int(summary.get("enemy_kills", 0) or 0),
        "hero_deaths": int(summary.get("hero_deaths", 0) or 0),
        "wipes": int(summary.get("wipes", 0) or 0),
        "revives": int(summary.get("revives", 0) or 0),
        "gift_drafts": len(summary.get("gift_drafts") or []),
        "gold_awarded": int(round(float(summary.get("gold_awarded", 0) or 0))),
        "total_damage_dealt": float(summary.get("total_damage_dealt", 0.0) or 0.0),
        "hero_damage_taken": float(summary.get("hero_damage_taken", 0.0) or 0.0),
        "abilities_cast": int(summary.get("abilities_cast", 0) or 0),
        "mean_angular_spread": float(summary.get("mean_angular_spread", 0.0) or 0.0),
        "clumping_rate": float(summary.get("clumping_rate", 0.0) or 0.0),
        "hazard_exposure_rate": float(summary.get("hazard_exposure_rate", 0.0) or 0.0),
        "stall_rate": float(summary.get("stall_rate", 0.0) or 0.0),
        "economy": economy,
        "ai_stack": ai_stack,
        "stage_info": stage_info,
        "trace_kept": keep_trace,
        "trace_path": out_rel if keep_trace else None,
        "known_finding_link": link_known_finding(outcome, outcome_reason, stage_info["last_stage"]),
    }
    if keep_trace:
        result["stderr_tail"] = stderr_text[-500:]
        result["stdout_tail"] = stdout_text[-500:]
    return result


def aggregate_group(runs: list[dict[str, Any]]) -> dict[str, Any]:
    outcomes = {k: 0 for k in ("VICTORY", "LEGITIMATE_WIPE", "SOFTLOCK_HANG", "TIMEOUT", "ERROR")}
    for r in runs:
        oc = r.get("outcome", "ERROR")
        outcomes[oc] = outcomes.get(oc, 0) + 1

    valid_runs = [r for r in runs if "ai_stack" in r]
    n_valid = len(valid_runs)
    n_all = len(runs)

    econ_totals = {k: sum(r["economy"][k] for r in valid_runs) for k in ECONOMY_KEYS}
    econ_means = {k: mean([float(r["economy"][k]) for r in valid_runs]) for k in ECONOMY_KEYS}

    ai_loaded_counts = {
        k: sum(1 for r in valid_runs if r["ai_stack"].get(f"{k}_policy_loaded"))
        for k in AI_POLICY_KEYS
    }
    ai_decision_totals = {
        f"{k}_decisions": sum(int(r["ai_stack"].get(f"{k}_decisions", 0)) for r in valid_runs)
        for k in AI_POLICY_KEYS
    }
    ai_decision_totals["hero_orders"] = sum(int(r["ai_stack"].get("hero_orders", 0)) for r in valid_runs)
    ai_decision_totals["hero_casts"] = sum(int(r["ai_stack"].get("hero_casts", 0)) for r in valid_runs)
    ai_decision_totals["greevil_latches"] = sum(int(r["ai_stack"].get("greevil_latches", 0)) for r in valid_runs)

    ai_decision_means = {k: mean([float(v) for v in [
        r["ai_stack"].get(k, 0) for r in valid_runs
    ]]) for k in ai_decision_totals}

    evac_reached = sum(1 for r in valid_runs if r["stage_info"]["reached_evac"])
    duels_reached = sum(1 for r in valid_runs if r["stage_info"]["reached_duels"])
    mirror_reached = sum(1 for r in valid_runs if r["stage_info"]["reached_mirror"])

    return {
        "runs": n_all,
        "valid_trace_runs": n_valid,
        "outcomes": outcomes,
        "victory_rate": round(outcomes["VICTORY"] / n_all, 4) if n_all else 0.0,
        "legitimate_wipe_rate": round(outcomes["LEGITIMATE_WIPE"] / n_all, 4) if n_all else 0.0,
        "softlock_hang_rate": round(outcomes["SOFTLOCK_HANG"] / n_all, 4) if n_all else 0.0,
        "runtime_errors_total": sum(int(r.get("runtime_errors", 0)) for r in valid_runs),
        "orphans_after_rest_total": sum(int(r.get("orphans_after_rest", 0)) for r in valid_runs),
        "ghost_h_minus_1_obs_total": sum(int(r["stage_info"]["ghost_h_minus_1_obs"]) for r in valid_runs),
        "ghost_h_minus_1_frames_total": sum(int(r["stage_info"]["ghost_h_minus_1_frames"]) for r in valid_runs),
        "averages": {
            "timeline_stages_cleared": mean([float(r["stage_info"]["timeline_stages_cleared"]) for r in valid_runs]),
            "combat_stages_advanced": mean([float(r["stage_info"]["combat_stages_advanced"]) for r in valid_runs]),
            "combat_stages_won": mean([float(r["stage_info"]["combat_stages_won"]) for r in valid_runs]),
            "duration_s": mean([float(r["duration_s"]) for r in valid_runs]),
            "wall_s": mean([float(r["wall_s"]) for r in runs]),
            "enemy_kills": mean([float(r["enemy_kills"]) for r in valid_runs]),
            "hero_deaths": mean([float(r["hero_deaths"]) for r in valid_runs]),
            "wipes": mean([float(r["wipes"]) for r in valid_runs]),
            "first_wipe_rescues": mean([float(r["stage_info"]["first_wipe_rescues"]) for r in valid_runs]),
            "revives": mean([float(r["revives"]) for r in valid_runs]),
            "gift_drafts": mean([float(r["gift_drafts"]) for r in valid_runs]),
            "gold_awarded": mean([float(r["gold_awarded"]) for r in valid_runs]),
            "total_damage_dealt": mean([float(r["total_damage_dealt"]) for r in valid_runs]),
            "hero_damage_taken": mean([float(r["hero_damage_taken"]) for r in valid_runs]),
            "abilities_cast": mean([float(r["abilities_cast"]) for r in valid_runs]),
        },
        "economy_totals": econ_totals,
        "economy_means": econ_means,
        "ai_activity": {
            "loaded_runs": ai_loaded_counts,
            "decision_totals": ai_decision_totals,
            "decision_means": ai_decision_means,
            "stage_reach_counts": {
                "evac": evac_reached,
                "duels": duels_reached,
                "mirror_copies": mirror_reached,
            },
            "mirror_active_on_reached": sum(
                1 for r in valid_runs
                if r["stage_info"]["reached_mirror"] and r["ai_stack"]["mirror_decisions"] > 0
            ),
            "greevil_active_on_reached": sum(
                1 for r in valid_runs
                if r["stage_info"]["reached_evac"] and r["ai_stack"]["greevil_decisions"] > 0
            ),
        },
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="25-seed all-5-preset full campaign continuity sweep")
    parser.add_argument("--luajit", type=Path, default=DEFAULT_LUAJIT)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT_JSON)
    parser.add_argument("--max-workers", type=int, default=5)
    parser.add_argument("--timeout", type=int, default=900, help="Per-run wall timeout in seconds")
    parser.add_argument("--presets", type=str, default=",".join(PRESETS))
    parser.add_argument("--seeds", type=str, default=",".join(str(s) for s in SEEDS))
    args = parser.parse_args()

    presets = [p.strip() for p in args.presets.split(",") if p.strip()]
    seeds = [int(s.strip()) for s in args.seeds.split(",") if s.strip()]
    if not args.luajit.exists():
        raise FileNotFoundError(f"LuaJIT binary not found: {args.luajit}")

    RUNS_DIR.mkdir(parents=True, exist_ok=True)
    args.out.parent.mkdir(parents=True, exist_ok=True)

    jobs = [(p, s) for p in presets for s in seeds]
    print(f"[SWEEP] Starting {len(jobs)} full Act I-III release-rules campaigns (max_workers={args.max_workers})")
    sweep_t0 = time.monotonic()
    results_by_key: dict[tuple[str, int], dict[str, Any]] = {}

    with ThreadPoolExecutor(max_workers=args.max_workers) as pool:
        futs = {
            pool.submit(run_single, args.luajit, p, s, args.timeout): (p, s)
            for p, s in jobs
        }
        for idx, fut in enumerate(as_completed(futs), start=1):
            p, s = futs[fut]
            res = fut.result()
            results_by_key[(p, s)] = res
            si = res.get("stage_info") or {}
            print(
                f"[SWEEP] ({idx:02d}/{len(jobs):02d}) {p} seed={s} "
                f"outcome={res['outcome']} ({res['outcome_reason']}) "
                f"last={si.get('last_stage', '?')} "
                f"cleared={si.get('timeline_stages_cleared', 0)}/{si.get('timeline_stages_planned', 0)} "
                f"dur={res.get('duration_s', 0):.1f}s wall={res['wall_s']:.1f}s "
                f"errs={res.get('runtime_errors', -1)} ghost={si.get('ghost_h_minus_1_obs', -1)} "
                f"kept={res.get('trace_kept', False)}",
                flush=True,
            )

    sweep_wall_s = round(time.monotonic() - sweep_t0, 2)
    ordered_runs = [results_by_key[(p, s)] for p in presets for s in seeds]

    # Collect unique heroes covered across presets
    unique_heroes = sorted({h for r in ordered_runs for h in (r.get("heroes") or [])})

    # Per-preset aggregation
    by_preset = {
        p: aggregate_group([r for r in ordered_runs if r["preset"] == p])
        for p in presets
    }
    overall = aggregate_group(ordered_runs)

    # Anomaly & softlock catalog
    anomalies: list[dict[str, Any]] = []
    for r in ordered_runs:
        if r["outcome"] in ("SOFTLOCK_HANG", "TIMEOUT", "ERROR") or r.get("runtime_errors", 0) > 0:
            si = r.get("stage_info") or {}
            anomalies.append({
                "preset": r["preset"],
                "seed": r["seed"],
                "outcome": r["outcome"],
                "outcome_reason": r["outcome_reason"],
                "stage": si.get("last_stage", ""),
                "timeline_stages_cleared": si.get("timeline_stages_cleared", 0),
                "combat_stages_won": si.get("combat_stages_won", 0),
                "duration_s": r.get("duration_s", 0.0),
                "replay_hash": r.get("replay_hash", ""),
                "runtime_errors": r.get("runtime_errors", -1),
                "ghost_h_minus_1_obs": si.get("ghost_h_minus_1_obs", -1),
                "last_alive_heroes": si.get("last_alive_heroes", -1),
                "last_alive_enemies": si.get("last_alive_enemies", -1),
                "last_hazards_count": si.get("last_hazards_count", -1),
                "tail_events": si.get("tail_events", []),
                "trace_path": r.get("trace_path"),
                "known_finding_link": r.get("known_finding_link", "unclassified"),
            })

    # Check if any legitimate wipes occurred on specific stages
    wipe_stages: dict[str, int] = {}
    for r in ordered_runs:
        if r["outcome"] == "LEGITIMATE_WIPE":
            st = (r.get("stage_info") or {}).get("last_stage", "unknown")
            wipe_stages[st] = wipe_stages.get(st, 0) + 1

    # Strip full stage_transitions from main compact JSON unless anomaly? Keep concise per-run records.
    compact_runs: list[dict[str, Any]] = []
    for r in ordered_runs:
        rec = dict(r)
        if "stage_info" in rec:
            si = dict(rec["stage_info"])
            if r["outcome"] not in ("SOFTLOCK_HANG", "TIMEOUT", "ERROR"):
                si.pop("stage_transitions", None)
                si.pop("tail_events", None)
            rec["stage_info"] = si
        compact_runs.append(rec)

    report = sanitize_finite({
        "schema_version": 1,
        "generated_at_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "sweep_config": {
            "mode": "full_campaign_release_rules",
            "presets": presets,
            "seeds": seeds,
            "total_campaigns": len(jobs),
            "max_workers": args.max_workers,
            "gift_mode": "draft",
            "trolls_duration": 12,
            "max_stage_time": 180,
            "policies": {
                "horde": HORDE_POLICY_REL,
                "hero": HERO_POLICY_REL,
                "director": DIRECTOR_POLICY_REL,
                "mirror": MIRROR_POLICY_REL,
                "greevil": GREEVIL_POLICY_REL,
                "economy": ECONOMY_POLICY_REL,
            },
        },
        "sweep_wall_s": sweep_wall_s,
        "unique_heroes_count": len(unique_heroes),
        "unique_heroes": unique_heroes,
        "overall": overall,
        "by_preset": by_preset,
        "legitimate_wipe_stages": wipe_stages,
        "anomalies": anomalies,
        "runs": compact_runs,
    })

    with args.out.open("w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2, allow_nan=False)
        fh.write("\n")

    print(
        f"[SWEEP] DONE in {sweep_wall_s:.1f}s | out={args.out} | "
        f"outcomes={overall['outcomes']} | "
        f"runtime_errors={overall['runtime_errors_total']} | "
        f"ghost_h_-1={overall['ghost_h_minus_1_obs_total']} | "
        f"anomalies={len(anomalies)}",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
