"""Build a self-contained portable author viewer ZIP bundle for Winter Coop Simulation Lab.

Pure Python standard library only (zero external dependencies).

Archive layout (default ``simulation/dist/winter_coop_viewer_portable.zip``):
  - ``index.html``          copied from ``simulation/viewer/index.html``
  - ``portable_data.js``    ``window.WC_PORTABLE_BUNDLE = { ... };`` (works over ``file://`` with zero CORS)
  - ``traces/*.json``       raw JSON copies of bundled demo traces
  - ``VIEWER_README.txt``   concise Russian + English user guide
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import subprocess
import sys
from typing import Any
import zipfile

DEFAULT_SIM_DIR = Path(__file__).resolve().parent.parent
DEFAULT_OUT_ZIP = DEFAULT_SIM_DIR / "dist" / "winter_coop_viewer_portable.zip"
DEFAULT_MAX_MB = 11.4  # Strictly < 12.0 MB decimal (11.95 MB) and < 12.0 MiB binary.

# Canonical demo traces checked in simulation/artifacts/ (then simulation/runs/).
DEMO_TRACE_SPECS: tuple[tuple[str, str], ...] = (
    ("demo_r8_act1_v1_classic_boss_v1_victory.json", "R8 Act I: Classic Victory (r8_boss_v1 + Live Evac)"),
    ("demo_r8_act1_v2_core_live_evac.json", "R8 Act I: Core (Live Evacuation, Peak 68)"),
    ("demo_r8_act1_fullstack_ai_live_evac.json", "R8 Act I: Full-Stack AI + Live Evacuation"),
    ("demo_r8_full_campaign_acts123_live_evac.json", "R8 Full Act I-III Campaign: Core (33 Stages, 9 Live Evacs)"),
    ("demo_r8_full_campaign_v1_classic_acts123.json", "R8 Full Act I-III Campaign: Classic (33 Stages, 9 Live Evacs)"),
    ("demo_act1_v1_classic_puck.json", "Act I Pkg9: Classic (Puck Orb/Jaunt)"),
    ("demo_act1_v2_core_pkg9.json", "Act I Pkg9: Core (Drow/Io/Pudge/Sven)"),
    ("demo_act1_v4_control_pkg9.json", "Act I Pkg9: Control (Chen/ES/Bat/Lich)"),
    ("demo_baseline_trace.json", "Baseline HordeAI (Pkg8c)"),
    ("demo_run_trace.json", "Trained HordeAI (Lua, Pkg8c)"),
    ("demo_stage4_scripted.json", "Stage 4 Release Campaign (Scripted Heroes)"),
    ("demo_stage4_trained_heroes.json", "Stage 4 Release Campaign (Trained Heroes)"),
    ("demo_stage5_full_campaign.json", "Stage 5 Full Act I-III Campaign (Economy + NPCs + Duels + Mirrors)"),
    ("demo_stage7_18hero_campaign.json", "Stage 7 Full Act I-III Campaign (18-Hero Gen-2 Showcase)"),
    ("demo_stage8_fullstack_all6_ai.json", "Stage 8 Full-Stack All-6-AI Release Campaign"),
)

# Keep Stage 1-4 traces and Act I Pkg9 showcase demos unsubsampled as long as budget permits;
# subsample bulky Stage 5-8 campaign traces first.
PROTECTED_UNSUBSAMPLED_TRACES: frozenset[str] = frozenset(
    {
        "demo_act1_v1_classic_puck.json",
        "demo_act1_v2_core_pkg9.json",
        "demo_act1_v4_control_pkg9.json",
        "demo_baseline_trace.json",
        "demo_run_trace.json",
    }
)

METRIC_ARTIFACTS: tuple[tuple[str, str], ...] = (
    ("training_metrics", "training_metrics.json"),
    ("hero_training_metrics", "hero_training_metrics.json"),
    ("evaluation_report", "evaluation_report.json"),
    ("coevolution_report", "coevolution_report.json"),
)

# Bundled compactly under bundle["metrics"][key] (bulky per_episode/episodes lists stripped in bundle ONLY).
STAGE6_METRIC_ARTIFACTS: tuple[tuple[str, str], ...] = (
    ("director_training_metrics", "director_training_metrics.json"),
    ("mirror_imitation_report", "mirror_imitation_report.json"),
    ("greevil_training_metrics", "greevil_training_metrics.json"),
    ("hero_gen2_unseen_eval", "hero_gen2_unseen_eval.json"),
    ("horde_gen3_report", "horde_gen3_report.json"),
    ("economy_rl_report", "economy_rl_report.json"),
    ("r8_act1_evac_comparison", "r8_act1_evac_comparison.json"),
    ("r8_act1_ai_stack_comparison", "r8_act1_ai_stack_comparison.json"),
    ("r8_multi_boss_comparison", "r8_multi_boss_comparison.json"),
    ("r8_multi_v2_comparison", "r8_multi_v2_comparison.json"),
    ("r8_full_campaign_acts123_eval", "r8_full_campaign_acts123_eval.json"),
    ("r8_active_items_audit", "r8_active_items_audit.json"),
    ("r8_act1_chronicle", "r8_act1_chronicle.json"),
    ("r8_full_campaign_chronicle", "r8_full_campaign_chronicle.json"),
    ("r8_all_17_mechanics_report", "r8_all_17_mechanics_report.json"),
)

_PARITY_EXACT_KEYS: frozenset[str] = frozenset(
    {
        "export_parity",
        "max_abs_diff",
        "mean_abs_diff",
        "probs_max_abs_diff",
        "sampled_probs_max_abs_diff",
        "tolerance",
        "atol",
    }
)

_BULK_LIST_KEYS: frozenset[str] = frozenset({"per_episode", "episodes"})

CRITICAL_EVENT_TYPES: frozenset[str] = frozenset(
    {"gift_draft", "stage", "phase", "death", "softlock", "hang", "warn", "shop", "npc", "evacuation", "duels"}
)


def _git_value(cwd: Path, args: list[str], fallback: str = "unknown") -> str:
    try:
        proc = subprocess.run(
            ["git", *args],
            cwd=str(cwd),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=5,
            check=False,
        )
        if proc.returncode == 0:
            val = proc.stdout.strip()
            if val:
                return val
    except (OSError, subprocess.SubprocessError):
        pass
    return fallback


def _reject_nonfinite(tok: str) -> Any:
    raise ValueError(f"Non-finite JSON constant in portable viewer asset: {tok}")


def _load_json_if_present(path: Path) -> Any | None:
    if not path.is_file():
        return None
    raw_text = path.read_text(encoding="utf-8")
    return json.loads(raw_text, parse_constant=_reject_nonfinite)


def _strip_and_round_metric(obj: Any, *, preserve_exact: bool = False, decimals: int = 5) -> Any:
    """Strip bulky ``per_episode``/``episodes`` lists and round floats compactly.

    Non-list fields named ``episodes`` (e.g. integer counts like ``"episodes": 50``)
    and high-precision parity metrics under ``export_parity`` are preserved verbatim.
    """
    if isinstance(obj, dict):
        out: dict[str, Any] = {}
        for k, v in obj.items():
            if k in _BULK_LIST_KEYS and isinstance(v, list):
                continue
            out[k] = _strip_and_round_metric(
                v,
                preserve_exact=preserve_exact or (k in _PARITY_EXACT_KEYS),
                decimals=decimals,
            )
        return out
    if isinstance(obj, list):
        return [_strip_and_round_metric(x, preserve_exact=preserve_exact, decimals=decimals) for x in obj]
    if isinstance(obj, float) and not preserve_exact:
        return round(obj, decimals)
    return obj


_DIRECTOR_HIST_KEYS: frozenset[str] = frozenset(
    {
        "update",
        "env_steps",
        "train_ep_drama",
        "train_step_reward",
        "entropy",
        "active_decision_frac",
        "train_runtime_errors",
        "val_drama_score",
        "val_tension_arc_score",
        "val_respite_fairness",
        "val_motif_entropy",
        "val_close_call_rate",
        "val_unfair_wipe_rate",
        "val_motif_switches",
        "val_state_switches",
        "val_avg_dwell_s",
    }
)
_MIRROR_EPOCH_KEYS: frozenset[str] = frozenset(
    {
        "epoch",
        "train_loss",
        "train_ce",
        "train_kl",
        "train_acc",
        "train_tvd",
        "val_loss",
        "val_ce",
        "val_kl",
        "val_acc",
        "val_tvd",
    }
)
_GREEVIL_HIST_KEYS: frozenset[str] = frozenset(
    {
        "update",
        "transitions",
        "entropy",
        "train_step_reward",
        "train_latches",
        "train_align",
        "train_spread",
        "val_score",
        "val_step_reward",
        "val_latches",
        "val_deliveries",
        "val_align",
        "val_spread",
        "val_escape_delay_s",
        "invariant_violations",
        "runtime_errors",
    }
)


def _trim_stat_dict_noise(obj: Any) -> Any:
    """Drop redundant min/max/std on nested mean/se stat dicts inside portable summaries."""
    if isinstance(obj, dict):
        if "mean" in obj and "se" in obj and set(obj.keys()).issubset({"mean", "se", "std", "min", "max", "n"}):
            out = {"mean": obj["mean"], "se": obj["se"]}
            if "n" in obj:
                out["n"] = obj["n"]
            return out
        return {k: _trim_stat_dict_noise(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return [_trim_stat_dict_noise(x) for x in obj]
    return obj


def _strip_bulk_lists(obj: Any) -> Any:
    """Strip bulky ``per_episode``/``episodes`` lists without altering numeric precision."""
    if isinstance(obj, dict):
        return {
            k: _strip_bulk_lists(v)
            for k, v in obj.items()
            if not (k in _BULK_LIST_KEYS and isinstance(v, list))
        }
    if isinstance(obj, list):
        return [_strip_bulk_lists(x) for x in obj]
    return obj


_HORDE_GEN3_ENC_METRICS: frozenset[str] = frozenset(
    {
        "n_episodes",
        "tactical_score",
        "encirclement_spread",
        "clump_rate",
        "role_fidelity",
        "hazard_exposure_rate",
        "pressure_balance",
        "stall_rate",
    }
)


def _compact_stage6_metric(key: str, data: Any) -> Any:
    """Build a compact portable-bundle summary of a Stage 6A/6B/7 metrics JSON."""
    if not isinstance(data, dict):
        return data
    pruned = _strip_and_round_metric(data, preserve_exact=False, decimals=5)
    if key == "director_training_metrics":
        # lr_schedule is redundant with training_history; val_baseline is superseded by unseen_test_eval.
        pruned.pop("lr_schedule", None)
        pruned.pop("val_baseline", None)
        if isinstance(pruned.get("training_history"), list):
            pruned["training_history"] = [
                {rk: rv for rk, rv in row.items() if rk in _DIRECTOR_HIST_KEYS}
                for row in pruned["training_history"]
                if isinstance(row, dict)
            ]
        if isinstance(pruned.get("unseen_test_eval"), dict):
            pruned["unseen_test_eval"] = _trim_stat_dict_noise(pruned["unseen_test_eval"])
    elif key == "mirror_imitation_report":
        if isinstance(pruned.get("epoch_history"), list):
            pruned["epoch_history"] = [
                {rk: rv for rk, rv in row.items() if rk in _MIRROR_EPOCH_KEYS}
                for row in pruned["epoch_history"]
                if isinstance(row, dict)
            ]
        if isinstance(pruned.get("dataset_summary"), dict):
            ds = dict(pruned["dataset_summary"])
            ds.pop("train_seeds", None)
            ds.pop("val_seeds", None)
            pruned["dataset_summary"] = ds
    elif key == "greevil_training_metrics":
        if isinstance(pruned.get("history"), list):
            pruned["history"] = [
                {rk: rv for rk, rv in row.items() if rk in _GREEVIL_HIST_KEYS}
                for row in pruned["history"]
                if isinstance(row, dict)
            ]
        if isinstance(pruned.get("test_evaluation"), dict):
            pruned["test_evaluation"] = _trim_stat_dict_noise(pruned["test_evaluation"])
        if isinstance(pruned.get("paired_deltas"), dict):
            pruned["paired_deltas"] = _trim_stat_dict_noise(pruned["paired_deltas"])
    elif key == "horde_gen3_report":
        if isinstance(pruned.get("policies"), dict):
            slim_policies: dict[str, Any] = {}
            for p_name, p_val in pruned["policies"].items():
                if not isinstance(p_val, dict):
                    slim_policies[p_name] = p_val
                    continue
                slim_pol: dict[str, Any] = {}
                for r_name, r_val in p_val.items():
                    if not isinstance(r_val, dict):
                        slim_pol[r_name] = r_val
                        continue
                    slim_reg: dict[str, Any] = {}
                    if isinstance(r_val.get("summary"), dict):
                        slim_reg["summary"] = _trim_stat_dict_noise(r_val["summary"])
                    if isinstance(r_val.get("by_encounter"), dict):
                        slim_be: dict[str, Any] = {}
                        for enc_name, enc_val in r_val["by_encounter"].items():
                            if isinstance(enc_val, dict):
                                filtered = {
                                    ek: ev
                                    for ek, ev in enc_val.items()
                                    if ek in _HORDE_GEN3_ENC_METRICS
                                }
                                slim_be[enc_name] = _trim_stat_dict_noise(filtered)
                            else:
                                slim_be[enc_name] = enc_val
                        slim_reg["by_encounter"] = slim_be
                    slim_pol[r_name] = slim_reg
                slim_policies[p_name] = slim_pol
            pruned["policies"] = slim_policies
        if isinstance(pruned.get("paired_deltas"), dict):
            pruned["paired_deltas"] = _trim_stat_dict_noise(pruned["paired_deltas"])
        if isinstance(pruned.get("training"), dict):
            tr = dict(pruned["training"])
            tr.pop("best_checkpoint_metadata", None)
            tr.pop("final_checkpoint_metadata", None)
            for pk in ("best_checkpoint", "final_checkpoint"):
                if isinstance(tr.get(pk), str):
                    tr[pk] = Path(tr[pk]).name
            pruned["training"] = tr
        if isinstance(pruned.get("lua_export"), dict) and isinstance(pruned["lua_export"].get("lua_policy"), str):
            le = dict(pruned["lua_export"])
            le["lua_policy"] = Path(le["lua_policy"]).name
            pruned["lua_export"] = le
    elif key == "economy_rl_report":
        if isinstance(pruned.get("strategies"), dict):
            slim_strats: dict[str, Any] = {}
            for s_name, s_val in pruned["strategies"].items():
                if isinstance(s_val, dict):
                    s_copy = dict(s_val)
                    s_copy.pop("per_seed", None)
                    slim_strats[s_name] = s_copy
                else:
                    slim_strats[s_name] = s_val
            pruned["strategies"] = slim_strats
    return pruned


def _find_trace_file(sim_dir: Path, filename: str) -> Path | None:
    for subdir in ("artifacts", "runs"):
        candidate = (sim_dir / subdir / filename).resolve()
        if candidate.is_file():
            return candidate
    return None


def _has_critical_event(frame: dict[str, Any]) -> bool:
    events = frame.get("events")
    if not isinstance(events, list) or not events:
        return False
    for ev in events:
        if isinstance(ev, dict):
            ev_type = str(ev.get("type", "")).lower()
            if ev_type in CRITICAL_EVENT_TYPES:
                return True
    return False


def _has_any_event(frame: dict[str, Any]) -> bool:
    events = frame.get("events")
    return isinstance(events, list) and len(events) > 0


def subsample_trace(
    trace: dict[str, Any],
    stride: int,
    *,
    preserve_all_events: bool = True,
) -> tuple[dict[str, Any], int, int]:
    """Subsample ``trace['frames']`` keeping frame 0, last frame, and important event frames.

    Any events on dropped frames are folded forward into the next kept frame so
    zero ``gift_draft`` / ``stage`` / ``death`` events are ever lost.
    """
    frames = trace.get("frames")
    if not isinstance(frames, list) or len(frames) <= 2 or stride <= 1:
        total = len(frames) if isinstance(frames, list) else 0
        return trace, total, total

    n = len(frames)
    kept: list[dict[str, Any]] = []
    carry_events: list[Any] = []

    for idx, frame in enumerate(frames):
        if not isinstance(frame, dict):
            continue
        is_edge = idx == 0 or idx == n - 1
        on_stride = (idx % stride) == 0
        keep_event = (
            _has_any_event(frame) if preserve_all_events else _has_critical_event(frame)
        )
        if is_edge or on_stride or keep_event:
            if carry_events:
                cloned = dict(frame)
                cur_events = list(frame.get("events") or [])
                cloned["events"] = carry_events + cur_events
                carry_events = []
                kept.append(cloned)
            else:
                kept.append(frame)
        else:
            ev_list = frame.get("events")
            if isinstance(ev_list, list) and ev_list:
                carry_events.extend(ev_list)

    if carry_events and kept:
        last_cloned = dict(kept[-1])
        last_cloned["events"] = list(last_cloned.get("events") or []) + carry_events
        kept[-1] = last_cloned

    out = dict(trace)
    out["frames"] = kept
    return out, n, len(kept)


def serialize_portable_js(bundle: dict[str, Any]) -> bytes:
    """Serialize ``window.WC_PORTABLE_BUNDLE`` safely for inline ``<script src>`` loading."""
    payload = json.dumps(bundle, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    # Prevent accidental </script> termination and ES5 line-separator hazards.
    payload = (
        payload.replace("</", "<\\/")
        .replace("\u2028", "\\u2028")
        .replace("\u2029", "\\u2029")
    )
    js_text = f"window.WC_PORTABLE_BUNDLE = {payload};\n"
    return js_text.encode("utf-8")


def _fit_traces_within_budget(
    raw_traces: dict[str, dict[str, Any]],
    trace_meta: dict[str, dict[str, Any]],
    base_bundle: dict[str, Any],
    max_bytes: int,
) -> tuple[bytes, dict[str, dict[str, Any]], bool]:
    """Subsample largest traces progressively if ``portable_data.js`` exceeds ``max_bytes``."""
    working_traces: dict[str, dict[str, Any]] = dict(raw_traces)
    strides: dict[str, int] = {k: 1 for k in working_traces}

    def _build_bytes() -> bytes:
        candidate = dict(base_bundle)
        candidate["traces"] = working_traces
        candidate["trace_meta"] = trace_meta
        return serialize_portable_js(candidate)

    js_bytes = _build_bytes()
    if len(js_bytes) <= max_bytes or not working_traces:
        return js_bytes, working_traces, False

    was_subsampled = False
    # Pass 1: subsample non-protected traces only (keeps Stage 1-4 traces strictly unsubsampled).
    # Pass 2: fallback only if budget is still exceeded after max subsampling of Stage 5+ traces.
    protected_groups = (
        [k for k in working_traces if k not in PROTECTED_UNSUBSAMPLED_TRACES],
        [k for k in working_traces if k in PROTECTED_UNSUBSAMPLED_TRACES],
    )
    for group in protected_groups:
        if not group or len(js_bytes) <= max_bytes:
            continue
        for preserve_all in (True, False):
            for target_stride in (2, 3, 4, 5, 6, 8, 10, 12, 16, 20, 24, 32):
                # Subsample largest traces first until under budget.
                keys_by_frames = sorted(
                    group,
                    key=lambda k: len(raw_traces[k].get("frames") or []),
                    reverse=True,
                )
                for key in keys_by_frames:
                    if len(js_bytes) <= max_bytes:
                        return js_bytes, working_traces, was_subsampled
                    if strides[key] >= target_stride and preserve_all:
                        continue
                    sub_trace, total_n, kept_n = subsample_trace(
                        raw_traces[key],
                        target_stride,
                        preserve_all_events=preserve_all,
                    )
                    working_traces[key] = sub_trace
                    strides[key] = target_stride
                    trace_meta[key]["total_frames"] = total_n
                    trace_meta[key]["kept_frames"] = kept_n
                    trace_meta[key]["stride"] = target_stride
                    trace_meta[key]["subsampled"] = kept_n < total_n
                    was_subsampled = was_subsampled or (kept_n < total_n)
                    js_bytes = _build_bytes()
                if len(js_bytes) <= max_bytes:
                    return js_bytes, working_traces, was_subsampled

    return js_bytes, working_traces, was_subsampled


def build_readme_text(
    *,
    built_at: str,
    branch: str,
    base_sha: str,
    bundled_traces: list[str],
    bundled_metrics: list[str],
) -> str:
    traces_lines = "\n".join(f"  - {name}" for name in bundled_traces) or "  - (none)"
    metrics_lines = "\n".join(f"  - {name}" for name in bundled_metrics) or "  - (none)"
    return (
        "Winter Coop Simulation Lab — Portable 2D Viewer Bundle\n"
        "======================================================\n"
        f"Built:  {built_at}\n"
        f"Branch: {branch}\n"
        f"Commit: {base_sha}\n"
        "\n"
        "--- RU (Инструкция для автора) ---\n"
        "1. Распакуйте ВСЮ папку из архива (важно: index.html и portable_data.js должны лежать рядом!).\n"
        "2. Дважды кликните index.html в любом современном браузере (Chrome, Edge, Firefox, Safari).\n"
        "   Python, LuaJIT, Steam и Dota 2 НЕ требуются — всё работает локально через file:// без ошибок CORS.\n"
        "3. Вкладки:\n"
        "   - Arena View: 2D-реплей 10 встроенных демо, включая 3 непрерывных прогона Act I Package 9\n"
        "     (Classic/Puck Orb+Jaunt, Core Drow/Io/Pudge/Sven, Control Chen/ES/Bat/Lich) с живым\n"
        "     Density HUD, траекториями снарядов (вкл. wc_orb), вспышками волн, категориями врагов,\n"
        "     переходами Wolf->Evac->Rest->Ghost->Evac->Rest->Trolls->Evac->Rest->Ogre Duo,\n"
        "     и вкладками инспектора Unit / Director / Economy (способности с CD, предметы, дары, снежинки).\n"
        "     Также доступны сравнительные демо Package 8c и drag-and-drop любых JSON из traces/.\n"
        "   - Training & Eval: 10 панелей метрик — HordeAI, Allied Heroes (MAPPO + Gift Draft),\n"
        "     Evaluation Report (A0..A8, sim-to-real, throughput), Co-Evolution, AI Director v2 PPO,\n"
        "     MirrorCopies v2 (18/18), GreevilAI v2 CTDE MAPPO, 18-Hero Gen-2 unseen eval,\n"
        "     Gen-3 All-9-Encounter HordeAI и Learned Economy & Shop RL v1.\n"
        "   - Interactive Lab: офлайн-подсказка. Чтобы запускать живые кастомные эксперименты\n"
        "     со всеми 6 селекторами AI-политик (Horde/Heroes/Director/Mirror/Greevil/Economy),\n"
        "     запустите локально из корня репозитория: python simulation/python/lab_server.py\n"
        "\n"
        "--- EN (Author Quick Start) ---\n"
        "1. Extract the ENTIRE archive to a folder (keep index.html and portable_data.js side by side).\n"
        "2. Double-click index.html in any modern browser (Windows / macOS / Linux).\n"
        "   ZERO Python, LuaJIT, Steam, or Dota 2 installation is required (works 100% offline via file://).\n"
        "3. Tabs:\n"
        "   - Arena View: interactive 2D replay across 10 Bundled Demos including 3 continuous Act I\n"
        "     Package 9 playthroughs (Classic/Puck Orb+Jaunt, Core Drow/Io/Pudge/Sven, Control Chen/ES/Bat/Lich)\n"
        "     with live Density HUD, projectile trajectories (incl. wc_orb), wave flashes, enemy category\n"
        "     shapes, clickable stage timeline ribbon, and Unit / Director / Economy inspector tabs\n"
        "     (abilities/CDs, items, gifts, snowflakes, Director motif/state/tension/density, shop log).\n"
        "     Package 8c comparison demos remain accessible; drag-and-drop any JSON from traces/.\n"
        "   - Training & Eval: 10 metrics panels — HordeAI & Allied Heroes learning curves,\n"
        "     baseline vs trained evaluation (A0..A8, sim-to-real, throughput), Co-Evolution,\n"
        "     AI Director v2 PPO, MirrorCopies v2 (18/18), GreevilAI v2 CTDE MAPPO,\n"
        "     18-Hero Gen-2 unseen eval, Gen-3 All-9-Encounter HordeAI, and Economy & Shop RL v1.\n"
        "   - Interactive Lab: explains offline portable mode; for live experiment execution with\n"
        "     all 6 AI policy selectors (Horde/Heroes/Director/Mirror/Greevil/Economy),\n"
        "     run from repo root: python simulation/python/lab_server.py\n"
        "\n"
        f"Bundled traces ({len(bundled_traces)} in portable_data.js and traces/):\n"
        f"{traces_lines}\n"
        "\n"
        f"Bundled metric reports ({len(bundled_metrics)} in portable_data.js):\n"
        f"{metrics_lines}\n"
    )


def build_portable_bundle(
    *,
    sim_dir: Path = DEFAULT_SIM_DIR,
    out_zip: Path = DEFAULT_OUT_ZIP,
    max_mb: float = DEFAULT_MAX_MB,
    extra_traces: list[Path] | None = None,
) -> dict[str, Any]:
    sim_dir = sim_dir.resolve()
    repo_root = sim_dir.parent
    viewer_html = sim_dir / "viewer" / "index.html"
    if not viewer_html.is_file():
        raise FileNotFoundError(f"Viewer HTML not found: {viewer_html}")
    if max_mb <= 0:
        raise ValueError("--max-mb must be positive.")

    built_at = datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")
    base_sha = _git_value(repo_root, ["rev-parse", "HEAD"], fallback="unknown")
    branch = _git_value(repo_root, ["rev-parse", "--abbrev-ref", "HEAD"], fallback="unknown")

    raw_traces: dict[str, dict[str, Any]] = {}
    raw_trace_bytes: dict[str, bytes] = {}
    trace_meta: dict[str, dict[str, Any]] = {}

    for filename, label in DEMO_TRACE_SPECS:
        t_path = _find_trace_file(sim_dir, filename)
        if t_path is None:
            continue
        file_bytes = t_path.read_bytes()
        obj = json.loads(file_bytes.decode("utf-8"), parse_constant=_reject_nonfinite)
        if not isinstance(obj, dict) or not isinstance(obj.get("frames"), list):
            continue
        raw_traces[filename] = obj
        raw_trace_bytes[filename] = file_bytes
        trace_meta[filename] = {
            "label": label,
            "filename": filename,
            "total_frames": len(obj["frames"]),
            "kept_frames": len(obj["frames"]),
            "stride": 1,
            "subsampled": False,
        }

    for extra_path in extra_traces or []:
        ep = extra_path.expanduser().resolve()
        if not ep.is_file():
            raise FileNotFoundError(f"Extra trace not found: {ep}")
        key = ep.name
        if key in raw_traces:
            continue
        file_bytes = ep.read_bytes()
        obj = json.loads(file_bytes.decode("utf-8"), parse_constant=_reject_nonfinite)
        if not isinstance(obj, dict) or not isinstance(obj.get("frames"), list):
            raise ValueError(f"Extra trace is not a valid trace JSON object: {ep}")
        raw_traces[key] = obj
        raw_trace_bytes[key] = file_bytes
        trace_meta[key] = {
            "label": ep.stem.replace("_", " "),
            "filename": key,
            "total_frames": len(obj["frames"]),
            "kept_frames": len(obj["frames"]),
            "stride": 1,
            "subsampled": False,
        }

    base_bundle: dict[str, Any] = {
        "built_at": built_at,
        "base_sha": base_sha,
        "branch": branch,
    }
    bundled_metrics: list[str] = []
    for key, filename in METRIC_ARTIFACTS:
        metric_path = sim_dir / "artifacts" / filename
        data = _load_json_if_present(metric_path)
        if data is not None:
            base_bundle[key] = _strip_bulk_lists(data)
            bundled_metrics.append(filename)
        else:
            base_bundle[key] = None

    stage6_metrics: dict[str, Any] = {}
    stage6_bytes = 0
    for key, filename in STAGE6_METRIC_ARTIFACTS:
        metric_path = sim_dir / "artifacts" / filename
        data = _load_json_if_present(metric_path)
        if data is not None:
            compact = _compact_stage6_metric(key, data)
            stage6_metrics[key] = compact
            stage6_bytes += len(json.dumps(compact, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode("utf-8"))
            bundled_metrics.append(f"{filename} (compact)")
        else:
            stage6_metrics[key] = None
    base_bundle["metrics"] = stage6_metrics

    max_bytes = int(max_mb * 1024 * 1024)
    portable_js_bytes, _, was_subsampled = _fit_traces_within_budget(
        raw_traces, trace_meta, base_bundle, max_bytes
    )

    readme_text = build_readme_text(
        built_at=built_at,
        branch=branch,
        base_sha=base_sha,
        bundled_traces=list(raw_traces.keys()),
        bundled_metrics=bundled_metrics,
    )

    out_zip = out_zip.expanduser().resolve()
    out_zip.parent.mkdir(parents=True, exist_ok=True)
    index_bytes = viewer_html.read_bytes()

    with zipfile.ZipFile(out_zip, mode="w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        zf.writestr("index.html", index_bytes)
        zf.writestr("portable_data.js", portable_js_bytes)
        for filename, f_bytes in raw_trace_bytes.items():
            zf.writestr(f"traces/{filename}", f_bytes)
        zf.writestr("VIEWER_README.txt", readme_text.encode("utf-8"))

    zip_bytes = out_zip.stat().st_size
    return {
        "out_zip": str(out_zip),
        "zip_bytes": zip_bytes,
        "portable_js_bytes": len(portable_js_bytes),
        "stage6_metrics_bytes": stage6_bytes,
        "max_bytes": max_bytes,
        "subsampled": was_subsampled,
        "traces": list(trace_meta.values()),
        "metrics": bundled_metrics,
        "branch": branch,
        "base_sha": base_sha,
        "built_at": built_at,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Build portable zero-setup author ZIP bundle for Winter Coop 2D Viewer."
    )
    parser.add_argument(
        "--sim-dir",
        type=Path,
        default=DEFAULT_SIM_DIR,
        help="Path to simulation/ directory (default: auto-detected).",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=DEFAULT_OUT_ZIP,
        help="Output ZIP path (default: simulation/dist/winter_coop_viewer_portable.zip).",
    )
    parser.add_argument(
        "--max-mb",
        type=float,
        default=DEFAULT_MAX_MB,
        help="Soft size budget in MiB for portable_data.js before frame subsampling (default: 11.4).",
    )
    parser.add_argument(
        "--extra-trace",
        type=Path,
        action="append",
        default=[],
        help="Optional extra trace JSON file to bundle (may be specified multiple times).",
    )
    args = parser.parse_args(argv)

    summary = build_portable_bundle(
        sim_dir=args.sim_dir,
        out_zip=args.out,
        max_mb=args.max_mb,
        extra_traces=args.extra_trace,
    )
    print(json.dumps(summary, indent=2, ensure_ascii=False))
    if summary["portable_js_bytes"] > summary["max_bytes"]:
        print(
            f"[PORTABLE] ERROR: portable_data.js ({summary['portable_js_bytes'] / (1024*1024):.2f} MiB) "
            f"still exceeds budget ({args.max_mb:.2f} MiB) after subsampling.",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
