#!/usr/bin/env python3
"""Compare a paired WcDotaBridge live run folder against a Simulation Lab trace.

Ingests:
  1. WcDotaBridge run folder (`manifest.json`, `probes.jsonl`, `console.log`),
     matching `tools/dota_bridge/src/DotaControl.cs` and `winter/autotest_bridge.lua`.
  2. Simulation Lab JSON trace produced by `simulation/lua/sim_runner.lua --demo`
     (`meta`, `frames[]`, `summary`, plus optional `cmp_probes[]`).

Computes quantitative deltas across:
  - Runtime integrity (`lua_error_count`, `fileopen_error_count`, console errors, `CASE_DONE`)
  - Position error (hero & optional tracked units / spirits / ogres, 2D Euclidean)
  - Duration error (modifier remaining time / active windows)
  - Damage error (hero damage taken, total damage dealt, optional event-level damage)
  - Unit count / liveCap error (aligned `foeCount`, peak vs `liveCap`, primary/summoned split)
  - CC / tame / structural pass-fail agreement (`cc_checks`, `drow_g2`, `et`, `ogre`)
  - Server tick budget & Lua policy inference latency (vs 30 Hz `33.33 ms` & optional ref)

Zero external dependencies (Python 3.10+ stdlib only). Never launches Dota 2 or Steam.
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
import tempfile
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Tuple


DEFAULT_THRESHOLDS: Dict[str, float] = {
    "pos_mean_pass_u": 60.0,
    "pos_mean_warn_u": 120.0,
    "pos_max_pass_u": 120.0,
    "duration_abs_pass_s": 0.15,
    "duration_abs_warn_s": 0.35,
    "duration_rel_pass_pct": 8.0,
    "damage_rel_pass_pct": 5.0,
    "damage_rel_warn_pct": 12.0,
    "damage_abs_floor": 5.0,
    "unit_count_mean_pass": 3.0,
    "unit_count_mean_warn": 6.0,
    "tick_p95_pass_ms": 25.0,
    "tick_max_pass_ms": 33.3333,
    "gc_bytes_pass": 16.0,
    "console_cap_warn_bytes": 900_000.0,
}

AUTOTEST_RE = re.compile(r"\[WC\]\[AUTOTEST\]\s+([A-Z_]+)\s*(.*)")
KV_TOKEN_RE = re.compile(r"([A-Za-z0-9_.-]+)=(\"[^\"]*\"|\S+)")
SCRIPT_ERR_RE = re.compile(r"Script Runtime Error|VScript error|stack traceback:", re.IGNORECASE)
FILEOPEN_ERR_RE = re.compile(r"ERROR_FILEOPEN", re.IGNORECASE)


@dataclass
class MetricResult:
    name: str
    status: str  # PASS | WARN | FAIL | NOT_OBSERVED
    samples: int = 0
    sim_value: Any = None
    bridge_value: Any = None
    delta: Any = None
    tolerance: str = ""
    notes: List[str] = field(default_factory=list)


def _is_num(val: Any) -> bool:
    return isinstance(val, (int, float)) and not isinstance(val, bool) and math.isfinite(float(val))


def _dist2d(a: Tuple[float, float], b: Tuple[float, float]) -> float:
    return math.hypot(a[0] - b[0], a[1] - b[1])


def _percentile(values: List[float], pct: float) -> float:
    if not values:
        return 0.0
    ordered = sorted(values)
    if len(ordered) == 1:
        return ordered[0]
    rank = (pct / 100.0) * (len(ordered) - 1)
    lo = int(math.floor(rank))
    hi = int(math.ceil(rank))
    if lo == hi:
        return ordered[lo]
    frac = rank - lo
    return ordered[lo] * (1.0 - frac) + ordered[hi] * frac


def _parse_kv_pairs(text: str) -> Dict[str, Any]:
    out: Dict[str, Any] = {}
    for k, raw in KV_TOKEN_RE.findall(text or ""):
        v = raw.strip('"')
        if v == "true":
            out[k] = True
        elif v == "false":
            out[k] = False
        else:
            try:
                num = float(v)
                out[k] = int(num) if "." not in v and math.isfinite(num) else num
            except ValueError:
                out[k] = v
    return out


def _xy_from_pos(pos: Any) -> Optional[Tuple[float, float]]:
    if isinstance(pos, (list, tuple)) and len(pos) >= 2 and _is_num(pos[0]) and _is_num(pos[1]):
        return (float(pos[0]), float(pos[1]))
    if isinstance(pos, dict) and _is_num(pos.get("x")) and _is_num(pos.get("y")):
        return (float(pos["x"]), float(pos["y"]))
    return None


def _short_unit_name(name: str) -> str:
    if not name:
        return ""
    for prefix in ("npc_dota_hero_", "npc_winter_"):
        if name.startswith(prefix):
            return name[len(prefix):]
    return name


def load_bridge_run(bridge_dir: Path) -> Dict[str, Any]:
    if not bridge_dir.is_dir():
        raise FileNotFoundError(f"Bridge run directory not found: {bridge_dir}")

    manifest_path = bridge_dir / "manifest.json"
    probes_path = bridge_dir / "probes.jsonl"
    console_path = bridge_dir / "console.log"

    if not manifest_path.is_file():
        raise FileNotFoundError(f"Missing manifest.json in bridge run directory: {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8", errors="replace"))

    probes: List[Dict[str, Any]] = []
    malformed_probe_lines = 0
    if probes_path.is_file():
        for line in probes_path.read_text(encoding="utf-8", errors="replace").splitlines():
            stripped = line.strip()
            if not stripped:
                continue
            try:
                obj = json.loads(stripped)
            except json.JSONDecodeError:
                malformed_probe_lines += 1
                continue
            # Real DotaControl.cs format: {"raw": "[WC][PROBE] {...}", "data": {...}}
            if isinstance(obj, dict) and isinstance(obj.get("data"), dict):
                probes.append(obj["data"])
            elif isinstance(obj, dict) and "t" in obj:
                probes.append(obj)
            elif isinstance(obj, dict) and isinstance(obj.get("raw"), str):
                idx = obj["raw"].find("{")
                if idx >= 0:
                    try:
                        parsed = json.loads(obj["raw"][idx:])
                        if isinstance(parsed, dict):
                            probes.append(parsed)
                    except json.JSONDecodeError:
                        malformed_probe_lines += 1

    console_text = ""
    console_bytes = 0
    if console_path.is_file():
        raw_bytes = console_path.read_bytes()
        console_bytes = len(raw_bytes)
        console_text = raw_bytes.decode("utf-8", errors="replace")

    autotest_events: Dict[str, List[Dict[str, Any]]] = {}
    script_errors = 0
    fileopen_errors = 0
    fallback_probes = 0
    use_console_fallback = len(probes) == 0
    for line in console_text.splitlines():
        if SCRIPT_ERR_RE.search(line):
            script_errors += 1
        if FILEOPEN_ERR_RE.search(line):
            fileopen_errors += 1
        m = AUTOTEST_RE.search(line)
        if m:
            tag = m.group(1)
            kv = _parse_kv_pairs(m.group(2))
            kv["_raw"] = line.strip()
            autotest_events.setdefault(tag, []).append(kv)
        elif use_console_fallback and "[WC][PROBE]" in line:
            idx = line.find("{")
            if idx >= 0:
                try:
                    parsed = json.loads(line[idx:])
                    if isinstance(parsed, dict):
                        probes.append(parsed)
                        fallback_probes += 1
                except json.JSONDecodeError:
                    malformed_probe_lines += 1

    probes.sort(key=lambda p: float(p.get("t", 0.0)) if _is_num(p.get("t")) else 0.0)

    return {
        "dir": str(bridge_dir),
        "manifest": manifest,
        "probes": probes,
        "fallback_probes_from_console": fallback_probes,
        "malformed_probe_lines": malformed_probe_lines,
        "console_bytes": console_bytes,
        "console_script_errors": script_errors,
        "console_fileopen_errors": fileopen_errors,
        "autotest_events": autotest_events,
    }


def load_sim_trace(sim_path: Path) -> Dict[str, Any]:
    if not sim_path.is_file():
        raise FileNotFoundError(f"Sim trace file not found: {sim_path}")
    data = json.loads(sim_path.read_text(encoding="utf-8", errors="replace"))
    if not isinstance(data, dict) or not isinstance(data.get("frames"), list):
        raise ValueError(f"Invalid sim trace JSON (expected object with 'frames' list): {sim_path}")
    frames = sorted(data["frames"], key=lambda f: float(f.get("t", 0.0)) if _is_num(f.get("t")) else 0.0)
    data = dict(data)
    data["frames"] = frames
    return data


def _hero_from_sim_frame(frame: Dict[str, Any], target_name: str) -> Optional[Dict[str, Any]]:
    units = frame.get("units") or []
    short = _short_unit_name(target_name)
    candidates = [u for u in units if isinstance(u, dict) and u.get("team") == "hero"]
    if short:
        for u in candidates:
            if _short_unit_name(str(u.get("name", ""))) == short:
                return u
    for u in candidates:
        if u.get("id") == "h_0":
            return u
    return candidates[0] if candidates else None


def _count_sim_foes(frame: Dict[str, Any]) -> int:
    count = 0
    for u in frame.get("units") or []:
        if not isinstance(u, dict):
            continue
        if u.get("team") != "hero" and u.get("alive", True) is not False:
            count += 1
    return count


def _resolve_time_alignment(
    bridge_probes: List[Dict[str, Any]],
    sim_frames: List[Dict[str, Any]],
    time_offset: Optional[float],
) -> Tuple[float, float, str]:
    """Return (bridge_t0, sim_t0, method_note)."""
    if not bridge_probes or not sim_frames:
        return (0.0, 0.0, "empty_stream")
    b0 = float(bridge_probes[0].get("t", 0.0))
    s0 = float(sim_frames[0].get("t", 0.0))
    if time_offset is not None:
        # Caller defines sim_t = bridge_t + time_offset
        return (b0, b0 + time_offset, f"explicit_offset={time_offset:.3f}s")
    return (b0, s0, f"auto_start_align(bridge_t0={b0:.3f}s, sim_t0={s0:.3f}s)")


def _align_probes_to_frames(
    bridge_probes: List[Dict[str, Any]],
    sim_frames: List[Dict[str, Any]],
    bridge_t0: float,
    sim_t0: float,
    max_align_dt: float,
) -> Tuple[List[Tuple[Dict[str, Any], Dict[str, Any], float]], int]:
    """Nearest-neighbor timestamp match in relative elapsed time `t - t0`."""
    if not bridge_probes or not sim_frames:
        return ([], len(bridge_probes))
    sim_rel = [float(f.get("t", 0.0)) - sim_t0 for f in sim_frames]
    pairs: List[Tuple[Dict[str, Any], Dict[str, Any], float]] = []
    unmatched = 0
    j = 0
    n = len(sim_frames)
    for pr in bridge_probes:
        if not _is_num(pr.get("t")):
            unmatched += 1
            continue
        br = float(pr["t"]) - bridge_t0
        while j + 1 < n and abs(sim_rel[j + 1] - br) <= abs(sim_rel[j] - br):
            j += 1
        dt = abs(sim_rel[j] - br)
        if dt <= max_align_dt:
            pairs.append((pr, sim_frames[j], dt))
        else:
            unmatched += 1
    return (pairs, unmatched)


def _eval_runtime_integrity(
    bridge: Dict[str, Any],
    sim: Dict[str, Any],
    thresholds: Dict[str, float],
) -> MetricResult:
    manifest = bridge["manifest"]
    lua_err = max(int(manifest.get("lua_error_count") or 0), int(bridge["console_script_errors"]))
    fileopen_err = max(int(manifest.get("fileopen_error_count") or 0), int(bridge["console_fileopen_errors"]))
    sim_err = int((sim.get("summary") or {}).get("runtime_errors") or 0)
    case_done_list = bridge["autotest_events"].get("CASE_DONE") or []
    case_done_ok: Optional[bool] = None
    if case_done_list:
        case_done_ok = bool(case_done_list[-1].get("ok", True))
    manifest_outcome = str(manifest.get("outcome", "unknown"))
    notes: List[str] = []
    if bridge["malformed_probe_lines"] > 0:
        notes.append(f"malformed_probe_lines={bridge['malformed_probe_lines']}")
    if bridge["console_bytes"] >= thresholds["console_cap_warn_bytes"]:
        notes.append(f"console_log_near_1mb_cap={bridge['console_bytes']}B (DotaControl.cs limit=1048576B)")
    if case_done_ok is False:
        notes.append(f"CASE_DONE ok=false: {case_done_list[-1].get('_raw', '')[:160]}")
    if manifest_outcome.lower() in ("fail", "timeout", "error"):
        notes.append(f"manifest_outcome={manifest_outcome}")
    failed = lua_err > 0 or fileopen_err > 0 or sim_err > 0 or case_done_ok is False or manifest_outcome.lower() in ("fail", "error")
    warned = not failed and (
        bridge["malformed_probe_lines"] > 0
        or manifest_outcome.lower() == "timeout"
        or bridge["console_bytes"] >= thresholds["console_cap_warn_bytes"]
    )
    status = "FAIL" if failed else ("WARN" if warned else "PASS")
    return MetricResult(
        name="runtime_integrity",
        status=status,
        samples=len(bridge["probes"]),
        sim_value={"runtime_errors": sim_err, "outcome": (sim.get("summary") or {}).get("outcome")},
        bridge_value={
            "lua_errors": lua_err,
            "fileopen_errors": fileopen_err,
            "outcome": manifest_outcome,
            "case_done_ok": case_done_ok,
            "console_bytes": bridge["console_bytes"],
        },
        delta={"lua_err_delta": lua_err - sim_err, "fileopen_errors": fileopen_err},
        tolerance="lua_errors=0, fileopen_errors=0, sim_errors=0, CASE_DONE ok=true",
        notes=notes,
    )


def _eval_position_error(
    pairs: List[Tuple[Dict[str, Any], Dict[str, Any], float]],
    thresholds: Dict[str, float],
) -> MetricResult:
    hero_errors: List[float] = []
    tracked_errors: List[float] = []
    tracked_names: Dict[str, int] = {}

    for pr, fr, _dt in pairs:
        b_hero = pr.get("hero")
        if isinstance(b_hero, dict):
            b_pos = _xy_from_pos(b_hero.get("pos"))
            s_hero = _hero_from_sim_frame(fr, str(b_hero.get("name", "")))
            s_pos = _xy_from_pos(s_hero) if s_hero else None
            if b_pos and s_pos:
                hero_errors.append(_dist2d(b_pos, s_pos))

        cmp_obj = pr.get("cmp") if isinstance(pr.get("cmp"), dict) else {}
        sim_by_id = {str(u.get("id")): u for u in (fr.get("units") or []) if isinstance(u, dict) and u.get("id") is not None}
        for bu in cmp_obj.get("units") or []:
            if not isinstance(bu, dict):
                continue
            uid = str(bu.get("id", ""))
            su = sim_by_id.get(uid)
            b_pos = _xy_from_pos(bu.get("pos"))
            s_pos = _xy_from_pos(su) if su else None
            if b_pos and s_pos:
                tracked_errors.append(_dist2d(b_pos, s_pos))
                tracked_names[uid] = tracked_names.get(uid, 0) + 1

    all_errors = hero_errors + tracked_errors
    if not all_errors:
        return MetricResult(
            name="position_error",
            status="NOT_OBSERVED",
            tolerance=f"mean<={thresholds['pos_mean_pass_u']}u, max<={thresholds['pos_max_pass_u']}u",
            notes=["No aligned hero or cmp.units positions found."],
        )

    mean_e = sum(all_errors) / len(all_errors)
    p95_e = _percentile(all_errors, 95.0)
    max_e = max(all_errors)
    if mean_e <= thresholds["pos_mean_pass_u"] and max_e <= thresholds["pos_max_pass_u"]:
        status = "PASS"
    elif mean_e <= thresholds["pos_mean_warn_u"]:
        status = "WARN"
    else:
        status = "FAIL"

    notes = [
        f"hero_samples={len(hero_errors)}, tracked_unit_samples={len(tracked_errors)}",
    ]
    if tracked_names:
        notes.append("tracked_ids=" + ",".join(sorted(tracked_names.keys())))

    return MetricResult(
        name="position_error",
        status=status,
        samples=len(all_errors),
        sim_value={"reference": "paired_frame_xy"},
        bridge_value={"mean_u": round(mean_e, 2), "p95_u": round(p95_e, 2), "max_u": round(max_e, 2)},
        delta={"mean_err_u": round(mean_e, 2), "p95_err_u": round(p95_e, 2), "max_err_u": round(max_e, 2)},
        tolerance=f"mean<={thresholds['pos_mean_pass_u']}u, max<={thresholds['pos_max_pass_u']}u",
        notes=notes,
    )


def _extract_durations_from_cmp_probes(items: Iterable[Dict[str, Any]]) -> Dict[str, float]:
    out: Dict[str, float] = {}
    for obj in items:
        cmp_obj = obj.get("cmp") if isinstance(obj.get("cmp"), dict) else obj
        if not isinstance(cmp_obj, dict):
            continue
        for ev in cmp_obj.get("events") or []:
            if isinstance(ev, dict) and ev.get("kind") == "duration" and _is_num(ev.get("dur_s")):
                key = f"{ev.get('unit', '*')}:{ev.get('mod', 'unknown')}"
                out[key] = float(ev["dur_s"])
    return out


def _eval_duration_error(
    bridge: Dict[str, Any],
    sim: Dict[str, Any],
    thresholds: Dict[str, float],
) -> MetricResult:
    b_durs = _extract_durations_from_cmp_probes(bridge["probes"])
    s_durs = _extract_durations_from_cmp_probes(sim.get("cmp_probes") or [])

    # Also inspect explicit ET echoStompWindup if present on both sides
    et_windups = [
        float(pr["arena"]["bossState"]["et"]["echoStompWindup"])
        for pr in bridge["probes"]
        if isinstance(((pr.get("arena") or {}).get("bossState") or {}).get("et"), dict)
        and _is_num(pr["arena"]["bossState"]["et"].get("echoStompWindup"))
    ]
    sim_et = ((sim.get("meta") or {}).get("et_echo_stomp_windup"))
    if et_windups and _is_num(sim_et):
        b_durs["et:echoStompWindup"] = et_windups[-1]
        s_durs["et:echoStompWindup"] = float(sim_et)

    common = sorted(set(b_durs.keys()) & set(s_durs.keys()))
    if not common:
        notes = []
        if b_durs:
            notes.append("Bridge durations present without matching sim cmp_probes keys: " + ",".join(sorted(b_durs.keys())))
        else:
            notes.append("No cmp duration events observed (optional cmp.events kind='duration').")
        return MetricResult(
            name="duration_error",
            status="NOT_OBSERVED",
            tolerance=f"abs<={thresholds['duration_abs_pass_s']}s or rel<={thresholds['duration_rel_pass_pct']}%",
            notes=notes,
        )

    deltas: Dict[str, float] = {}
    abs_errs: List[float] = []
    rel_errs: List[float] = []
    for k in common:
        d = b_durs[k] - s_durs[k]
        deltas[k] = round(d, 3)
        abs_errs.append(abs(d))
        if abs(s_durs[k]) > 1e-6:
            rel_errs.append(abs(d) / abs(s_durs[k]) * 100.0)

    max_abs = max(abs_errs)
    max_rel = max(rel_errs) if rel_errs else 0.0
    if max_abs <= thresholds["duration_abs_pass_s"] or max_rel <= thresholds["duration_rel_pass_pct"]:
        status = "PASS"
    elif max_abs <= thresholds["duration_abs_warn_s"]:
        status = "WARN"
    else:
        status = "FAIL"

    return MetricResult(
        name="duration_error",
        status=status,
        samples=len(common),
        sim_value={k: round(s_durs[k], 3) for k in common},
        bridge_value={k: round(b_durs[k], 3) for k in common},
        delta={"per_key_s": deltas, "max_abs_s": round(max_abs, 3), "max_rel_pct": round(max_rel, 2)},
        tolerance=f"abs<={thresholds['duration_abs_pass_s']}s or rel<={thresholds['duration_rel_pass_pct']}%",
    )


def _extract_damage_events(items: Iterable[Dict[str, Any]]) -> List[Dict[str, Any]]:
    out: List[Dict[str, Any]] = []
    for obj in items:
        cmp_obj = obj.get("cmp") if isinstance(obj.get("cmp"), dict) else obj
        if not isinstance(cmp_obj, dict):
            continue
        for ev in cmp_obj.get("events") or []:
            if isinstance(ev, dict) and ev.get("kind") == "damage" and _is_num(ev.get("post")):
                out.append(ev)
    return out


def _eval_damage_error(
    bridge: Dict[str, Any],
    sim: Dict[str, Any],
    pairs: List[Tuple[Dict[str, Any], Dict[str, Any], float]],
    thresholds: Dict[str, float],
) -> MetricResult:
    b_evs = _extract_damage_events(bridge["probes"])
    s_evs = _extract_damage_events(sim.get("cmp_probes") or [])

    if b_evs and s_evs:
        n = min(len(b_evs), len(s_evs))
        abs_errs = [abs(float(b_evs[i]["post"]) - float(s_evs[i]["post"])) for i in range(n)]
        rel_errs = [
            abs_errs[i] / max(abs(float(s_evs[i]["post"])), thresholds["damage_abs_floor"]) * 100.0
            for i in range(n)
        ]
        max_rel = max(rel_errs)
        mean_rel = sum(rel_errs) / len(rel_errs)
        status = (
            "PASS" if max_rel <= thresholds["damage_rel_pass_pct"]
            else ("WARN" if max_rel <= thresholds["damage_rel_warn_pct"] else "FAIL")
        )
        return MetricResult(
            name="damage_error",
            status=status,
            samples=n,
            sim_value={"sum_post": round(sum(float(e["post"]) for e in s_evs[:n]), 2)},
            bridge_value={"sum_post": round(sum(float(e["post"]) for e in b_evs[:n]), 2)},
            delta={"mean_rel_pct": round(mean_rel, 2), "max_rel_pct": round(max_rel, 2), "max_abs": round(max(abs_errs), 2)},
            tolerance=f"max_rel<={thresholds['damage_rel_pass_pct']}% (floor={thresholds['damage_abs_floor']})",
            notes=[f"Matched {n} event-level damage records."],
        )

    # Fallback: aligned hero HP loss from start to end of paired window
    if len(pairs) >= 2:
        b_hp_start = ((pairs[0][0].get("hero") or {}).get("hp"))
        b_hp_end = ((pairs[-1][0].get("hero") or {}).get("hp"))
        s_h0 = _hero_from_sim_frame(pairs[0][1], str((pairs[0][0].get("hero") or {}).get("name", "")))
        s_h1 = _hero_from_sim_frame(pairs[-1][1], str((pairs[-1][0].get("hero") or {}).get("name", "")))
        if _is_num(b_hp_start) and _is_num(b_hp_end) and s_h0 and s_h1 and _is_num(s_h0.get("hp")) and _is_num(s_h1.get("hp")):
            b_loss = float(b_hp_start) - float(b_hp_end)
            s_loss = float(s_h0["hp"]) - float(s_h1["hp"])
            if abs(b_loss) > 0 or abs(s_loss) > 0:
                abs_err = abs(b_loss - s_loss)
                rel_err = abs_err / max(abs(s_loss), thresholds["damage_abs_floor"]) * 100.0
                status = (
                    "PASS" if (abs_err <= thresholds["damage_abs_floor"] or rel_err <= thresholds["damage_rel_pass_pct"])
                    else ("WARN" if rel_err <= thresholds["damage_rel_warn_pct"] else "FAIL")
                )
                return MetricResult(
                    name="damage_error",
                    status=status,
                    samples=1,
                    sim_value={"hero_net_hp_loss": round(s_loss, 2)},
                    bridge_value={"hero_net_hp_loss": round(b_loss, 2)},
                    delta={"abs_hp": round(b_loss - s_loss, 2), "rel_pct": round(rel_err, 2)},
                    tolerance=f"rel<={thresholds['damage_rel_pass_pct']}% or abs<={thresholds['damage_abs_floor']} HP",
                    notes=["Fallback hero net HP loss delta (no cmp.events damage records present)."],
                )

    return MetricResult(
        name="damage_error",
        status="NOT_OBSERVED",
        tolerance=f"rel<={thresholds['damage_rel_pass_pct']}%",
        notes=["No event-level damage records or non-zero hero HP delta observed."],
    )


def _eval_unit_count_cap(
    bridge: Dict[str, Any],
    pairs: List[Tuple[Dict[str, Any], Dict[str, Any], float]],
    thresholds: Dict[str, float],
) -> MetricResult:
    diffs: List[int] = []
    bridge_counts: List[int] = []
    sim_counts: List[int] = []
    cap_violations = 0
    observed_cap: Optional[int] = None

    for pr, fr, _dt in pairs:
        b_foes = (pr.get("arena") or {}).get("foeCount")
        if _is_num(b_foes):
            bf = int(b_foes)
            sf = _count_sim_foes(fr)
            bridge_counts.append(bf)
            sim_counts.append(sf)
            diffs.append(bf - sf)
            dens = (pr.get("cmp") or {}).get("density") if isinstance(pr.get("cmp"), dict) else None
            if isinstance(dens, dict) and _is_num(dens.get("live_cap")):
                cap = int(dens["live_cap"])
                observed_cap = cap if observed_cap is None else max(observed_cap, cap)
                if bf > cap:
                    cap_violations += 1

    # Also check unaligned bridge probes for cap overflow
    if not bridge_counts:
        for pr in bridge["probes"]:
            b_foes = (pr.get("arena") or {}).get("foeCount")
            dens = (pr.get("cmp") or {}).get("density") if isinstance(pr.get("cmp"), dict) else None
            if _is_num(b_foes) and isinstance(dens, dict) and _is_num(dens.get("live_cap")):
                bf = int(b_foes)
                cap = int(dens["live_cap"])
                observed_cap = cap if observed_cap is None else max(observed_cap, cap)
                if bf > cap:
                    cap_violations += 1
                bridge_counts.append(bf)

    if not diffs and cap_violations == 0 and observed_cap is None:
        return MetricResult(
            name="unit_count_cap_error",
            status="NOT_OBSERVED",
            tolerance=f"mean_abs<={thresholds['unit_count_mean_pass']}, cap_violations=0",
            notes=["No aligned arena.foeCount samples found."],
        )

    mean_abs = sum(abs(d) for d in diffs) / len(diffs) if diffs else 0.0
    max_abs = max(abs(d) for d in diffs) if diffs else 0
    if cap_violations > 0:
        status = "FAIL"
    elif diffs and mean_abs > thresholds["unit_count_mean_warn"]:
        status = "FAIL"
    elif diffs and mean_abs > thresholds["unit_count_mean_pass"]:
        status = "WARN"
    else:
        status = "PASS"

    notes: List[str] = []
    if observed_cap is not None:
        notes.append(f"live_cap={observed_cap}, cap_violations={cap_violations}")
    return MetricResult(
        name="unit_count_cap_error",
        status=status,
        samples=len(diffs) if diffs else len(bridge_counts),
        sim_value={"peak_foes": max(sim_counts) if sim_counts else None, "mean_foes": round(sum(sim_counts) / len(sim_counts), 2) if sim_counts else None},
        bridge_value={"peak_foes": max(bridge_counts) if bridge_counts else None, "mean_foes": round(sum(bridge_counts) / len(bridge_counts), 2) if bridge_counts else None, "live_cap": observed_cap},
        delta={"mean_abs": round(mean_abs, 2), "max_abs": max_abs, "cap_violations": cap_violations},
        tolerance=f"mean_abs<={thresholds['unit_count_mean_pass']}, cap_violations=0",
        notes=notes,
    )


def _eval_cc_tame_agreement(bridge: Dict[str, Any], sim: Dict[str, Any]) -> MetricResult:
    b_checks: Dict[str, bool] = {}
    s_checks: Dict[str, bool] = {}

    for pr in bridge["probes"]:
        cmp_obj = pr.get("cmp") if isinstance(pr.get("cmp"), dict) else {}
        for ck in cmp_obj.get("cc_checks") or []:
            if isinstance(ck, dict) and ck.get("id") and isinstance(ck.get("actual_blocked"), bool):
                b_checks[str(ck["id"])] = ck["actual_blocked"]

    for sp in sim.get("cmp_probes") or []:
        cmp_obj = sp.get("cmp") if isinstance(sp.get("cmp"), dict) else sp
        if not isinstance(cmp_obj, dict):
            continue
        for ck in cmp_obj.get("cc_checks") or []:
            if isinstance(ck, dict) and ck.get("id") and isinstance(ck.get("actual_blocked"), bool):
                s_checks[str(ck["id"])] = ck["actual_blocked"]

    # Also capture drow_g2 CASE_DONE structural booleans if present on both sides
    for ev in bridge["autotest_events"].get("CASE_DONE") or []:
        if ev.get("case") == "drow_g2":
            for key in ("baselineMoveOk", "wallBlockedOk", "cleanEnd", "postCleanupMoveOk"):
                if isinstance(ev.get(key), bool):
                    b_checks[f"drow_g2:{key}"] = ev[key]
    sim_checks = (sim.get("meta") or {}).get("expected_checks")
    if isinstance(sim_checks, dict):
        for k, v in sim_checks.items():
            if isinstance(v, bool):
                s_checks[str(k)] = v

    # Any bridge check with expected_blocked can also self-verify if sim lacks it
    mismatches: List[str] = []
    agreed = 0
    common = sorted(set(b_checks.keys()) & set(s_checks.keys()))
    for k in common:
        if b_checks[k] == s_checks[k]:
            agreed += 1
        else:
            mismatches.append(f"{k}: sim={s_checks[k]} bridge={b_checks[k]}")

    # Check internal bridge invariant expected_blocked != actual_blocked
    invariant_fails: List[str] = []
    for pr in bridge["probes"]:
        cmp_obj = pr.get("cmp") if isinstance(pr.get("cmp"), dict) else {}
        for ck in cmp_obj.get("cc_checks") or []:
            if (
                isinstance(ck, dict)
                and isinstance(ck.get("expected_blocked"), bool)
                and isinstance(ck.get("actual_blocked"), bool)
                and ck["expected_blocked"] != ck["actual_blocked"]
            ):
                invariant_fails.append(f"{ck.get('id', '?')}: expected={ck['expected_blocked']} actual={ck['actual_blocked']}")

    if not common and not invariant_fails:
        return MetricResult(
            name="cc_tame_agreement",
            status="NOT_OBSERVED",
            tolerance="100% exact boolean agreement (0 mismatches)",
            notes=["No paired cmp.cc_checks or drow_g2 structural booleans observed."],
        )

    total = len(common)
    status = "PASS" if (not mismatches and not invariant_fails) else "FAIL"
    notes = mismatches + [f"invariant_fail:{x}" for x in invariant_fails]
    return MetricResult(
        name="cc_tame_agreement",
        status=status,
        samples=total if total > 0 else len(invariant_fails),
        sim_value={k: s_checks[k] for k in common},
        bridge_value={k: b_checks[k] for k in common},
        delta={"agreed": agreed, "total": total, "mismatches": len(mismatches), "invariant_fails": len(invariant_fails)},
        tolerance="100% exact boolean agreement (0 mismatches)",
        notes=notes,
    )


def _eval_tick_budget(
    bridge: Dict[str, Any],
    perf_ref_path: Optional[Path],
    thresholds: Dict[str, float],
) -> MetricResult:
    perf_samples = [
        pr["cmp"]["perf"]
        for pr in bridge["probes"]
        if isinstance(pr.get("cmp"), dict) and isinstance(pr["cmp"].get("perf"), dict)
    ]
    if not perf_samples:
        return MetricResult(
            name="tick_budget",
            status="NOT_OBSERVED",
            tolerance=f"p95<={thresholds['tick_p95_pass_ms']}ms, max<={thresholds['tick_max_pass_ms']}ms, gc<={thresholds['gc_bytes_pass']}B/call",
            notes=["No cmp.perf samples observed in probes.jsonl."],
        )

    p50_vals = [float(p["tick_ms_p50"]) for p in perf_samples if _is_num(p.get("tick_ms_p50"))]
    p95_vals = [float(p["tick_ms_p95"]) for p in perf_samples if _is_num(p.get("tick_ms_p95"))]
    max_vals = [float(p["tick_ms_max"]) for p in perf_samples if _is_num(p.get("tick_ms_max"))]
    gc_vals = [float(p["gc_bytes_per_call"]) for p in perf_samples if _is_num(p.get("gc_bytes_per_call"))]
    pol_us_vals = [float(p["policy_us_per_call"]) for p in perf_samples if _is_num(p.get("policy_us_per_call"))]

    worst_p95 = max(p95_vals) if p95_vals else 0.0
    worst_max = max(max_vals) if max_vals else 0.0
    worst_gc = max(gc_vals) if gc_vals else 0.0
    mean_pol_us = (sum(pol_us_vals) / len(pol_us_vals)) if pol_us_vals else None

    ref_info: Dict[str, Any] = {}
    if perf_ref_path and perf_ref_path.is_file():
        try:
            ref_data = json.loads(perf_ref_path.read_text(encoding="utf-8"))
            ref_info = {
                "jit_enabled": (ref_data.get("runtime") or {}).get("jit_enabled"),
                "policies": {
                    p.get("id"): (p.get("act") or {}).get("us_per_call")
                    for p in (ref_data.get("policies") or [])
                    if isinstance(p, dict) and p.get("id")
                },
            }
        except (OSError, json.JSONDecodeError) as exc:
            ref_info = {"load_error": str(exc)}

    policy_id = str(perf_samples[-1].get("policy_id") or "none")
    ref_us = (ref_info.get("policies") or {}).get(policy_id) if isinstance(ref_info.get("policies"), dict) else None
    ratio_vs_ref = (mean_pol_us / ref_us) if (mean_pol_us is not None and _is_num(ref_us) and float(ref_us) > 0) else None

    if worst_max > thresholds["tick_max_pass_ms"] or worst_gc > thresholds["gc_bytes_pass"]:
        status = "FAIL"
    elif worst_p95 > thresholds["tick_p95_pass_ms"]:
        status = "WARN"
    else:
        status = "PASS"

    notes: List[str] = []
    if ratio_vs_ref is not None:
        notes.append(f"policy={policy_id} live/ref_nojit ratio={ratio_vs_ref:.2f}x ({mean_pol_us:.1f}us vs {ref_us:.1f}us)")

    return MetricResult(
        name="tick_budget",
        status=status,
        samples=len(perf_samples),
        sim_value={"nojit_ref_policy_us": ref_us, "server_tick_ms": 33.3333},
        bridge_value={
            "tick_ms_p50_mean": round(sum(p50_vals) / len(p50_vals), 2) if p50_vals else None,
            "tick_ms_p95_worst": round(worst_p95, 2) if p95_vals else None,
            "tick_ms_max_worst": round(worst_max, 2) if max_vals else None,
            "policy_id": policy_id,
            "policy_us_per_call_mean": round(mean_pol_us, 2) if mean_pol_us is not None else None,
            "gc_bytes_per_call_worst": round(worst_gc, 2) if gc_vals else None,
        },
        delta={"pct_of_33ms_tick_max": round(worst_max / 33.3333 * 100.0, 2), "live_over_ref_ratio": round(ratio_vs_ref, 3) if ratio_vs_ref is not None else None},
        tolerance=f"p95<={thresholds['tick_p95_pass_ms']}ms, max<={thresholds['tick_max_pass_ms']}ms, gc<={thresholds['gc_bytes_pass']}B/call",
        notes=notes,
    )


def compare_runs(
    bridge_dir: Path,
    sim_trace_path: Path,
    *,
    time_offset: Optional[float] = None,
    max_align_dt: float = 1.0,
    thresholds: Optional[Dict[str, float]] = None,
    perf_ref_path: Optional[Path] = None,
) -> Dict[str, Any]:
    merged_th = dict(DEFAULT_THRESHOLDS)
    if thresholds:
        merged_th.update(thresholds)

    bridge = load_bridge_run(bridge_dir)
    sim = load_sim_trace(sim_trace_path)

    b_t0, s_t0, align_note = _resolve_time_alignment(bridge["probes"], sim["frames"], time_offset)
    pairs, unmatched = _align_probes_to_frames(bridge["probes"], sim["frames"], b_t0, s_t0, max_align_dt)

    metrics = [
        _eval_runtime_integrity(bridge, sim, merged_th),
        _eval_position_error(pairs, merged_th),
        _eval_duration_error(bridge, sim, merged_th),
        _eval_damage_error(bridge, sim, pairs, merged_th),
        _eval_unit_count_cap(bridge, pairs, merged_th),
        _eval_cc_tame_agreement(bridge, sim),
        _eval_tick_budget(bridge, perf_ref_path, merged_th),
    ]

    statuses = [m.status for m in metrics]
    if "FAIL" in statuses:
        overall = "FAIL"
    elif "WARN" in statuses:
        overall = "WARN"
    elif all(s == "NOT_OBSERVED" for s in statuses[1:]):
        overall = "INCOMPLETE"
    else:
        overall = "PASS"

    bridge_sha = None
    for pr in bridge["probes"]:
        cmp_obj = pr.get("cmp") if isinstance(pr.get("cmp"), dict) else {}
        if cmp_obj.get("addon_sha"):
            bridge_sha = str(cmp_obj["addon_sha"])
            break
    sim_sha = str((sim.get("meta") or {}).get("base_sha") or "unknown")
    sha_mismatch = bool(bridge_sha and sim_sha not in ("unknown", "worktree") and not sim_sha.startswith(bridge_sha) and not bridge_sha.startswith(sim_sha))

    return {
        "schema_ver": 1,
        "comparison_tier": "L2_vs_L3_COMPARISON",
        "epistemic_note": "Quantitative comparison only; PASS does NOT imply L4_AUTHOR_PLAYTEST acceptance.",
        "overall_status": overall,
        "provenance": {
            "bridge_dir": str(bridge_dir),
            "bridge_run_id": bridge["manifest"].get("run_id"),
            "bridge_test_case": bridge["manifest"].get("test_case"),
            "bridge_addon_sha": bridge_sha,
            "sim_trace": str(sim_trace_path),
            "sim_base_sha": sim_sha,
            "sim_seed": (sim.get("meta") or {}).get("seed"),
            "sha_mismatch": sha_mismatch,
            "alignment": align_note,
            "max_align_dt_s": max_align_dt,
            "matched_pairs": len(pairs),
            "unmatched_probes": unmatched,
            "bridge_probes_total": len(bridge["probes"]),
            "sim_frames_total": len(sim["frames"]),
        },
        "thresholds": merged_th,
        "metrics": [asdict(m) for m in metrics],
    }


def render_markdown(report: Dict[str, Any]) -> str:
    prov = report["provenance"]
    lines = [
        "# Sim-vs-WcDotaBridge Comparative Report",
        "",
        f"- **Overall Status:** `{report['overall_status']}`",
        f"- **Tier:** `{report['comparison_tier']}` *(does NOT imply `L4_AUTHOR_PLAYTEST`)*",
        f"- **Bridge Run:** `{prov.get('bridge_run_id')}` (`{prov.get('bridge_test_case')}`, SHA: `{prov.get('bridge_addon_sha') or 'unpinned'}`)",
        f"- **Sim Trace:** `{prov.get('sim_trace')}` (seed: `{prov.get('sim_seed')}`, base SHA: `{prov.get('sim_base_sha')}`)",
        f"- **SHA Mismatch:** `{prov.get('sha_mismatch')}`",
        f"- **Alignment:** `{prov.get('alignment')}` — matched `{prov.get('matched_pairs')}` / `{prov.get('bridge_probes_total')}` probes (unmatched: `{prov.get('unmatched_probes')}`, max skew: `{prov.get('max_align_dt_s')}s`)",
        "",
        "## Metrics Summary",
        "",
        "| Metric | Status | Samples | Delta | Tolerance | Notes |",
        "| :--- | :---: | ---: | :--- | :--- | :--- |",
    ]
    for m in report["metrics"]:
        delta_str = json.dumps(m["delta"], ensure_ascii=False, sort_keys=True) if m["delta"] is not None else "—"
        notes_str = "; ".join(m["notes"]) if m["notes"] else "—"
        lines.append(
            f"| `{m['name']}` | **{m['status']}** | {m['samples']} | `{delta_str}` | `{m['tolerance']}` | {notes_str} |"
        )
    lines.extend([
        "",
        "---",
        f"> {report['epistemic_note']}",
    ])
    return "\n".join(lines) + "\n"


def _write_json(path: Path, obj: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=False, sort_keys=True) + "\n", encoding="utf-8")


def _write_text(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def run_self_test() -> int:
    """Verify end-to-end comparator logic on synthetic paired fixtures (no Dota 2 needed)."""
    with tempfile.TemporaryDirectory(prefix="wc_cmp_selftest_") as tmp:
        root = Path(tmp)

        # --- Fixture A: Clean matching pair (expect PASS across all 7 metrics) ---
        b_pass = root / "bridge_pass"
        b_pass.mkdir()
        _write_json(b_pass / "manifest.json", {
            "run_id": "selftest_pass_01",
            "status": "finished",
            "test_case": "drow_g2",
            "outcome": "pass",
            "lua_error_count": 0,
            "fileopen_error_count": 0,
            "probe_count": 3,
            "files": ["manifest.json", "console.log", "probes.jsonl"],
        })
        _write_text(b_pass / "console.log", "\n".join([
            "[WC][AUTOTEST] CASE_START case=drow_g2",
            "[WC][AUTOTEST] BASELINE_MOVE case=drow_g2 moved=true disp=260.0 baselineMoveOk=true",
            "[WC][AUTOTEST] BLOCK_CHECK case=drow_g2 wallBlockedOk=true",
            "[WC][AUTOTEST] CASE_DONE case=drow_g2 ok=true baselineMoveOk=true wallBlockedOk=true cleanEnd=true postCleanupMoveOk=true",
        ]) + "\n")

        probes_pass = [
            {
                "raw": "[WC][PROBE] {...}",
                "data": {
                    "t": 20.0, "scope": "cmp_all", "timescale": 1.0,
                    "hero": {"name": "npc_dota_hero_drow_ranger", "pos": [0.0, 0.0, -128.0], "hp": 1800},
                    "arena": {"foeCount": 4, "bossState": {"et": {"echoStompWindup": 2.4}}},
                    "cmp": {
                        "addon_sha": "d58e54f",
                        "units": [{"id": "wolf_1", "pos": [620.0, 0.0, -128.0]}],
                        "events": [
                            {"kind": "duration", "unit": "h_0", "mod": "cold_embrace", "dur_s": 3.0},
                            {"kind": "damage", "src": "h_0", "dst": "wolf_1", "post": 100.0},
                        ],
                        "cc_checks": [
                            {"id": "boss_et_stun", "expected_blocked": True, "actual_blocked": True},
                        ],
                        "density": {"act": 1, "live_cap": 80},
                        "perf": {"tick_ms_p50": 4.0, "tick_ms_p95": 10.5, "tick_ms_max": 15.2, "policy_id": "horde_gen3", "policy_us_per_call": 280.0, "gc_bytes_per_call": 0.0},
                    },
                },
            },
            {
                "raw": "[WC][PROBE] {...}",
                "data": {
                    "t": 20.5, "scope": "cmp_all", "timescale": 1.0,
                    "hero": {"name": "npc_dota_hero_drow_ranger", "pos": [180.0, 12.0, -128.0], "hp": 1700},
                    "arena": {"foeCount": 5},
                    "cmp": {"addon_sha": "d58e54f", "units": [{"id": "wolf_1", "pos": [715.0, 5.0, -128.0]}]},
                },
            },
        ]
        _write_text(b_pass / "probes.jsonl", "\n".join(json.dumps(p) for p in probes_pass) + "\n")

        sim_pass = root / "sim_pass.json"
        _write_json(sim_pass, {
            "meta": {
                "base_sha": "d58e54fd55167", "seed": 42, "et_echo_stomp_windup": 2.4,
                "expected_checks": {
                    "drow_g2:baselineMoveOk": True,
                    "drow_g2:wallBlockedOk": True,
                    "drow_g2:cleanEnd": True,
                    "drow_g2:postCleanupMoveOk": True,
                },
            },
            "frames": [
                {"t": 10.0, "units": [{"id": "h_0", "team": "hero", "name": "drow_ranger", "alive": True, "hp": 1800, "x": 5.0, "y": 2.0}, {"id": "wolf_1", "team": "enemy", "alive": True, "x": 625.0, "y": 0.0}, {"id": "e_2", "team": "enemy", "alive": True}, {"id": "e_3", "team": "enemy", "alive": True}, {"id": "e_4", "team": "enemy", "alive": True}]},
                {"t": 10.5, "units": [{"id": "h_0", "team": "hero", "name": "drow_ranger", "alive": True, "hp": 1702, "x": 175.0, "y": 10.0}, {"id": "wolf_1", "team": "enemy", "alive": True, "x": 708.0, "y": 0.0}, {"id": "e_2", "team": "enemy", "alive": True}, {"id": "e_3", "team": "enemy", "alive": True}, {"id": "e_4", "team": "enemy", "alive": True}, {"id": "e_5", "team": "enemy", "alive": True}]},
            ],
            "cmp_probes": [{
                "cmp": {
                    "events": [
                        {"kind": "duration", "unit": "h_0", "mod": "cold_embrace", "dur_s": 2.95},
                        {"kind": "damage", "src": "h_0", "dst": "wolf_1", "post": 98.0},
                    ],
                    "cc_checks": [{"id": "boss_et_stun", "expected_blocked": True, "actual_blocked": True}],
                },
            }],
            "summary": {"outcome": "VICTORY", "runtime_errors": 0},
        })

        perf_ref = root / "perf_ref.json"
        _write_json(perf_ref, {"runtime": {"jit_enabled": False}, "policies": [{"id": "horde_gen3", "act": {"us_per_call": 253.8}}]})

        rep_pass = compare_runs(b_pass, sim_pass, perf_ref_path=perf_ref)
        md_pass = render_markdown(rep_pass)
        assert rep_pass["overall_status"] == "PASS", f"Expected PASS, got {rep_pass['overall_status']}: {rep_pass['metrics']}"
        assert rep_pass["provenance"]["sha_mismatch"] is False
        assert rep_pass["provenance"]["matched_pairs"] == 2
        assert all(m["status"] == "PASS" for m in rep_pass["metrics"]), rep_pass["metrics"]
        assert "Sim-vs-WcDotaBridge Comparative Report" in md_pass

        # --- Fixture B: Deliberate divergences (expect FAIL on ALL checked dimensions) ---
        b_fail = root / "bridge_fail"
        b_fail.mkdir()
        _write_json(b_fail / "manifest.json", {
            "run_id": "selftest_fail_02",
            "status": "finished",
            "test_case": "cmp_all",
            "outcome": "fail",
            "lua_error_count": 1,
            "fileopen_error_count": 0,
        })
        _write_text(b_fail / "console.log", "Script Runtime Error: nil index\n[WC][AUTOTEST] CASE_DONE case=cmp_all ok=false\n")
        _write_text(b_fail / "probes.jsonl", json.dumps({
            "raw": "[WC][PROBE] {...}",
            "data": {
                "t": 5.0, "scope": "cmp_all",
                "hero": {"name": "npc_dota_hero_drow_ranger", "pos": [400.0, 400.0, -128.0], "hp": 1200},
                "arena": {"foeCount": 85},
                "cmp": {
                    "addon_sha": "aaaa111",
                    "events": [
                        {"kind": "duration", "unit": "h_0", "mod": "cold_embrace", "dur_s": 5.0},
                        {"kind": "damage", "src": "h_0", "dst": "wolf_1", "post": 200.0},
                    ],
                    "cc_checks": [
                        {"id": "mirror_chen_tame", "expected_blocked": True, "actual_blocked": False},
                    ],
                    "density": {"act": 1, "live_cap": 80},
                    "perf": {"tick_ms_p50": 18.0, "tick_ms_p95": 31.0, "tick_ms_max": 41.5, "gc_bytes_per_call": 128.0},
                },
            },
        }) + "\n")

        sim_fail = root / "sim_fail.json"
        _write_json(sim_fail, {
            "meta": {"base_sha": "bbbb222", "seed": 7},
            "frames": [{"t": 10.0, "units": [{"id": "h_0", "team": "hero", "name": "drow_ranger", "alive": True, "hp": 1800, "x": 0.0, "y": 0.0}]}],
            "cmp_probes": [{
                "cmp": {
                    "events": [
                        {"kind": "duration", "unit": "h_0", "mod": "cold_embrace", "dur_s": 3.0},
                        {"kind": "damage", "src": "h_0", "dst": "wolf_1", "post": 100.0},
                    ],
                    "cc_checks": [{"id": "mirror_chen_tame", "expected_blocked": True, "actual_blocked": True}],
                },
            }],
            "summary": {"outcome": "VICTORY", "runtime_errors": 0},
        })

        rep_fail = compare_runs(b_fail, sim_fail)
        by_name = {m["name"]: m["status"] for m in rep_fail["metrics"]}
        assert rep_fail["overall_status"] == "FAIL"
        assert rep_fail["provenance"]["sha_mismatch"] is True
        for key in ("runtime_integrity", "position_error", "duration_error", "damage_error", "unit_count_cap_error", "cc_tame_agreement", "tick_budget"):
            assert by_name[key] == "FAIL", f"Expected {key}=FAIL, got {by_name[key]}"

        # --- Fixture C: Console fallback probe parsing (2 probes, no probes.jsonl) ---
        b_fb = root / "bridge_fallback"
        b_fb.mkdir()
        _write_json(b_fb / "manifest.json", {"run_id": "fb", "outcome": "pass", "lua_error_count": 0, "fileopen_error_count": 0})
        _write_text(b_fb / "console.log", "\n".join([
            '[WC][PROBE] {"t": 1.0, "scope": "all", "hero": {"name": "npc_dota_hero_drow_ranger", "pos": [0, 0, 0]}, "arena": {"foeCount": 0}}',
            '[WC][PROBE] {"t": 1.5, "scope": "all", "hero": {"name": "npc_dota_hero_drow_ranger", "pos": [10, 0, 0]}, "arena": {"foeCount": 0}}',
        ]) + "\n")
        rep_fb = compare_runs(b_fb, sim_fail)
        assert rep_fb["provenance"]["bridge_probes_total"] == 2
        assert rep_fb["provenance"]["matched_pairs"] == 2

    print("SELF-TEST PASS: 3 synthetic fixture suites (all-PASS, all-FAIL, console-fallback) verified cleanly.")
    return 0


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="Compare a WcDotaBridge live run folder against a sim_runner.lua JSON trace.")
    p.add_argument("--bridge-dir", type=Path, help="Path to WcDotaBridge run folder (manifest.json, probes.jsonl, console.log).")
    p.add_argument("--sim-trace", type=Path, help="Path to sim_runner.lua JSON trace.")
    p.add_argument("--out-json", type=Path, help="Write structured discrepancy JSON report here.")
    p.add_argument("--out-md", type=Path, help="Write markdown summary report here.")
    p.add_argument("--perf-ref", type=Path, help="Optional policy_inference_benchmark_nojit.json path for live/sim latency ratio.")
    p.add_argument("--thresholds", type=Path, help="Optional JSON file overriding default comparison thresholds.")
    p.add_argument("--time-offset", type=float, default=None, help="Explicit sim_t = bridge_t + offset alignment (default: auto start-align).")
    p.add_argument("--max-align-dt", type=float, default=1.0, help="Max allowed timestamp skew in seconds (default: 1.0).")
    p.add_argument("--strict", action="store_true", help="Exit 1 if overall_status == FAIL.")
    p.add_argument("--self-test", action="store_true", help="Run built-in synthetic fixture self-test and exit.")
    return p


def main(argv: Optional[List[str]] = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if not args.bridge_dir or not args.sim_trace:
        parser.error("--bridge-dir and --sim-trace are required unless --self-test is given.")

    thresholds = None
    if args.thresholds:
        try:
            thresholds = json.loads(args.thresholds.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            print(f"ERROR: failed to load thresholds JSON: {exc}", file=sys.stderr)
            return 2

    try:
        report = compare_runs(
            args.bridge_dir,
            args.sim_trace,
            time_offset=args.time_offset,
            max_align_dt=args.max_align_dt,
            thresholds=thresholds,
            perf_ref_path=args.perf_ref,
        )
    except (FileNotFoundError, ValueError, OSError, json.JSONDecodeError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2

    if args.out_json:
        _write_json(args.out_json, report)
    md = render_markdown(report)
    if args.out_md:
        _write_text(args.out_md, md)
    else:
        print(md, end="")

    if args.strict and report["overall_status"] == "FAIL":
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
