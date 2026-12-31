"""Lightweight zero-external-dependency HTTP server for Winter Coop Simulation Lab.

Uses Python standard library ``http.server`` only:
  - Serves static files from ``simulation/`` (e.g. ``http://127.0.0.1:8765/viewer/index.html``)
  - ``GET /api/health`` -> server readiness JSON
  - ``GET /api/catalog`` -> presets, heroes, encounters, bosses, policies, saved traces
  - ``POST /api/run_experiment`` -> strictly whitelisted params -> executes
    ``luajit-cli.exe simulation/lua/sim_runner.lua`` with explicit argv list (NO shell=True),
    persists ``simulation/runs/lab_last_trace.json``, and returns the trace JSON directly.
"""

from __future__ import annotations

import argparse
from functools import partial
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import mimetypes
import os
from pathlib import Path
import subprocess
import sys
import threading
from typing import Any, Mapping
from urllib.parse import unquote, urlsplit

try:
    from .luajit_bridge import discover_luajit_exe
except ImportError:
    from luajit_bridge import discover_luajit_exe

SIM_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = SIM_DIR.parent
DEFAULT_HOST = "127.0.0.1"
DEFAULT_PORT = 8765
MAX_REQUEST_BYTES = 65_536
MAX_STATIC_FILE_BYTES = 16 * 1024 * 1024
MAX_RUN_TIMEOUT_S = 300.0

TEAM_PRESETS: dict[str, list[str]] = {
    "v2_core": [
        "npc_dota_hero_sven",
        "npc_dota_hero_drow_ranger",
        "npc_dota_hero_wisp",
        "npc_dota_hero_pudge",
    ],
    "v1_classic": [
        "npc_dota_hero_juggernaut",
        "npc_dota_hero_puck",
        "npc_dota_hero_bounty_hunter",
        "npc_dota_hero_sven",
    ],
    "v3_magic_summon": [
        "npc_dota_hero_lich",
        "npc_dota_hero_lycan",
        "npc_dota_hero_techies",
        "npc_dota_hero_brewmaster",
    ],
    "v4_control_burst": [
        "npc_dota_hero_chen",
        "npc_dota_hero_earth_spirit",
        "npc_dota_hero_templar_assassin",
        "npc_dota_hero_faceless_void",
    ],
    "v5_skirmish": [
        "npc_dota_hero_primal_beast",
        "npc_dota_hero_batrider",
        "npc_dota_hero_silencer",
        "npc_dota_hero_sven",
    ],
}

SUPPORTED_HEROES: tuple[str, ...] = (
    "npc_dota_hero_sven",
    "npc_dota_hero_drow_ranger",
    "npc_dota_hero_wisp",
    "npc_dota_hero_pudge",
    "npc_dota_hero_juggernaut",
    "npc_dota_hero_puck",
    "npc_dota_hero_bounty_hunter",
    "npc_dota_hero_lich",
    "npc_dota_hero_lycan",
    "npc_dota_hero_techies",
    "npc_dota_hero_brewmaster",
    "npc_dota_hero_chen",
    "npc_dota_hero_earth_spirit",
    "npc_dota_hero_templar_assassin",
    "npc_dota_hero_faceless_void",
    "npc_dota_hero_primal_beast",
    "npc_dota_hero_batrider",
    "npc_dota_hero_silencer",
)

HERO_SHORT_TO_FULL: dict[str, str] = {
    name.removeprefix("npc_dota_hero_"): name for name in SUPPORTED_HEROES
}
for _full in SUPPORTED_HEROES:
    HERO_SHORT_TO_FULL[_full] = _full

ENCOUNTERS: tuple[str, ...] = (
    "trolls",
    "forest",
    "bears",
    "mechanical",
    "wolf",
    "ghost",
    "stone",
    "winged",
    "walrus",
    "meepo",
)
BOSSES: tuple[str, ...] = (
    "ogre_duo",
    "treant",
    "enigma",
    "razor",
    "jakiro",
    "aa",
    "et",
    "mirror_copies",
)
ALL_SCENARIOS: tuple[str, ...] = ENCOUNTERS + BOSSES
GIFT_MODES: tuple[str, ...] = ("draft", "all", "none")
HERO_STRATEGIES: tuple[str, ...] = (
    "balanced",
    "deathball",
    "kiting_split",
    "aggressive_focus",
)

_RUN_LOCK = threading.Lock()


class LabValidationError(ValueError):
    """Raised when an API request contains disallowed or malformed parameters."""


def _is_within_dir(candidate: Path, base: Path) -> bool:
    try:
        candidate.resolve().relative_to(base.resolve())
        return True
    except ValueError:
        return False


def _rel_posix(path: Path, sim_dir: Path) -> str:
    return path.resolve().relative_to(sim_dir.resolve()).as_posix()


def _human_policy_label(stem: str) -> str:
    labels = {
        "exported_horde_policy": "HordeAI Gen-1 (exported_horde_policy)",
        "exported_horde_policy_gen2": "HordeAI Gen-2 (exported_horde_policy_gen2)",
        "exported_horde_policy_gen3": "HordeAI Gen-3 (exported_horde_policy_gen3)",
        "exported_horde_policy_pkg9_v1": "HordeAI Pkg9 v1 32-D (exported_horde_policy_pkg9_v1)",
        "exported_hero_policy": "Allied Heroes Gen-1 (exported_hero_policy)",
        "exported_hero_policy_gen2": "Allied Heroes Gen-2 44-D (exported_hero_policy_gen2)",
        "exported_hero_policy_gen3": "Allied Heroes Gen-3 55-D (exported_hero_policy_gen3)",
        "exported_hero_policy_pkg9_v1": "Allied Heroes Pkg9 v1 55-D (exported_hero_policy_pkg9_v1)",
        "exported_hero_policy_r8_boss_v1": "Allied Heroes R8 Boss v1 44-D (exported_hero_policy_r8_boss_v1)",
        "exported_hero_policy_r8_multi_v2": "Allied Heroes R8 Multi-18 v2 44-D (exported_hero_policy_r8_multi_v2)",
        "exported_director_policy": "AI Director v2 (exported_director_policy)",
        "exported_director_policy_pkg9_v1": "AI Director Pkg9 v1 (exported_director_policy_pkg9_v1)",
        "exported_boss_tactics_policy": "BossAI v1 16-D (exported_boss_tactics_policy)",
        "exported_boss_tactics_pkg9_v1": "BossAI Pkg9 v1 28-D (exported_boss_tactics_pkg9_v1)",
        "exported_mirror_policy": "MirrorCopies v2 (exported_mirror_policy)",
        "exported_greevil_policy": "GreevilAI v2 (exported_greevil_policy)",
        "exported_economy_policy": "Economy RL v1 (exported_economy_policy)",
        "exported_pudge_junior_weights": "PudgeJuniorAI CMA-ES (exported_pudge_junior_weights)",
    }
    return labels.get(stem, stem)


def _discover_policy_files(sim_dir: Path, prefix: str) -> list[dict[str, str]]:
    """Discover safe .lua policy files matching ``prefix`` inside lua/ and artifacts/."""
    found: list[dict[str, str]] = []
    seen: set[str] = set()
    for subdir in ("lua", "artifacts"):
        base = sim_dir / subdir
        if not base.is_dir():
            continue
        for p in sorted(base.rglob("*.lua")):
            if not p.is_file():
                continue
            if not p.name.startswith(prefix):
                continue
            if not _is_within_dir(p, base):
                continue
            rel = _rel_posix(p, sim_dir)
            if rel in seen:
                continue
            seen.add(rel)
            found.append(
                {
                    "id": rel,
                    "label": _human_policy_label(p.stem),
                    "path": rel,
                }
            )
    return found


def _discover_saved_traces(sim_dir: Path) -> list[dict[str, Any]]:
    traces: list[dict[str, Any]] = []
    for subdir in ("artifacts", "runs"):
        base = sim_dir / subdir
        if not base.is_dir():
            continue
        seen_names: set[str] = set()
        candidates = sorted(
            set(base.glob("*trace*.json"))
            | set(base.glob("demo_stage*.json"))
            | set(base.glob("demo_act1_*.json"))
            | set(base.glob("demo_r8_*.json"))
        )
        for p in candidates:
            if not p.is_file() or not _is_within_dir(p, base) or p.name in seen_names:
                continue
            seen_names.add(p.name)
            stat = p.stat()
            rel = _rel_posix(p, sim_dir)
            traces.append(
                {
                    "id": rel,
                    "label": p.name,
                    "url": "/" + rel,
                    "size_bytes": int(stat.st_size),
                }
            )
    return traces


def build_catalog(sim_dir: Path = SIM_DIR) -> dict[str, Any]:
    """Build JSON-serializable Lab catalog from whitelisted constants and local artifacts."""
    horde_policies: list[dict[str, str]] = [
        {"id": "baseline", "label": "Baseline HordeAI (Gen-0)", "path": ""}
    ]
    horde_policies.extend(_discover_policy_files(sim_dir, "exported_horde"))

    hero_policies: list[dict[str, str]] = [
        {"id": "scripted", "label": "Scripted HeroBots", "path": ""}
    ]
    hero_policies.extend(_discover_policy_files(sim_dir, "exported_hero"))

    director_policies: list[dict[str, str]] = [
        {"id": "baseline", "label": "Baseline AI Director", "path": ""}
    ]
    director_policies.extend(_discover_policy_files(sim_dir, "exported_director"))

    boss_policies: list[dict[str, str]] = [
        {"id": "baseline", "label": "Baseline BossAI", "path": ""}
    ]
    boss_policies.extend(_discover_policy_files(sim_dir, "exported_boss"))

    mirror_policies: list[dict[str, str]] = [
        {"id": "baseline", "label": "Baseline MirrorCopies", "path": ""}
    ]
    mirror_policies.extend(_discover_policy_files(sim_dir, "exported_mirror"))

    greevil_policies: list[dict[str, str]] = [
        {"id": "baseline", "label": "Baseline GreevilAI", "path": ""}
    ]
    greevil_policies.extend(_discover_policy_files(sim_dir, "exported_greevil"))

    economy_policies: list[dict[str, str]] = [
        {"id": "heuristic", "label": "Heuristic RestEconomy Driver", "path": ""},
        {"id": "no_spend", "label": "No-Spend Baseline", "path": ""},
    ]
    economy_policies.extend(_discover_policy_files(sim_dir, "exported_economy"))

    return {
        "team_presets": {
            preset: {
                "heroes": list(heroes),
                "short_names": [h.removeprefix("npc_dota_hero_") for h in heroes],
            }
            for preset, heroes in TEAM_PRESETS.items()
        },
        "heroes": [
            {"id": h, "short": h.removeprefix("npc_dota_hero_")}
            for h in SUPPORTED_HEROES
        ],
        "encounters": list(ENCOUNTERS),
        "bosses": list(BOSSES),
        "scenarios": list(ALL_SCENARIOS),
        "gift_modes": list(GIFT_MODES),
        "hero_strategies": list(HERO_STRATEGIES),
        "horde_policies": horde_policies,
        "hero_policies": hero_policies,
        "director_policies": director_policies,
        "boss_policies": boss_policies,
        "mirror_policies": mirror_policies,
        "greevil_policies": greevil_policies,
        "economy_policies": economy_policies,
        "saved_traces": _discover_saved_traces(sim_dir),
    }


def _parse_bool(raw_value: Any, field_name: str) -> bool:
    if isinstance(raw_value, bool):
        return raw_value
    if isinstance(raw_value, int):
        if raw_value in (0, 1):
            return bool(raw_value)
        raise LabValidationError(f"{field_name} must be a boolean (0/1 or true/false).")
    if isinstance(raw_value, str):
        norm = raw_value.strip().lower()
        if norm in ("true", "1", "yes"):
            return True
        if norm in ("false", "0", "no"):
            return False
        raise LabValidationError(
            f"{field_name} must be a boolean string ('true'/'false'/'1'/'0'/'yes'/'no'), got {raw_value!r}."
        )
    raise LabValidationError(f"{field_name} must be a boolean.")


def _resolve_whitelisted_policy(
    raw_value: Any,
    *,
    kind: str,
    default_id: str,
    allowed_entries: list[dict[str, str]],
    sim_dir: Path,
    preferred_filename: str | None = None,
    extra_builtin_ids: tuple[str, ...] = (),
) -> tuple[str, str | None]:
    if raw_value is None or raw_value == "":
        return default_id, None
    if not isinstance(raw_value, str):
        raise LabValidationError(f"{kind} must be a string.")
    val = raw_value.strip().replace("\\", "/")
    if val == default_id:
        return default_id, None
    if val in extra_builtin_ids:
        return val, None
    if val == "lua_policy":
        # Pick the explicit canonical exported policy file if present (never rely on sort order).
        if preferred_filename:
            for entry in allowed_entries:
                if entry["id"] != default_id and entry["path"] and Path(entry["path"]).name == preferred_filename:
                    return "lua_policy", str((sim_dir / entry["path"]).resolve())
        for entry in allowed_entries:
            if entry["id"] != default_id and entry["path"]:
                return "lua_policy", str((sim_dir / entry["path"]).resolve())
        raise LabValidationError(f"No exported {kind} Lua file is available yet.")

    allowed_by_id = {e["id"]: e["path"] for e in allowed_entries if e["path"]}
    allowed_by_name = {Path(e["path"]).name: e["path"] for e in allowed_entries if e["path"]}
    chosen_rel = allowed_by_id.get(val) or allowed_by_name.get(val)
    if chosen_rel:
        resolved = (sim_dir / chosen_rel).resolve()
        if _is_within_dir(resolved, sim_dir) and resolved.is_file():
            return "lua_policy", str(resolved)

    raise LabValidationError(
        f"Unsupported {kind} {raw_value!r}; allowed: {[default_id, *extra_builtin_ids, 'lua_policy', *sorted(allowed_by_id.keys())]}"
    )


def validate_experiment_request(
    payload: Any,
    sim_dir: Path = SIM_DIR,
) -> dict[str, Any]:
    """Validate and normalize ``POST /api/run_experiment`` JSON body against strict whitelists."""
    if not isinstance(payload, Mapping):
        raise LabValidationError("Request body must be a JSON object.")

    catalog = build_catalog(sim_dir)

    # 1. Team selection: team_preset OR exact 4 whitelisted distinct heroes
    team_preset: str | None = None
    heroes: list[str]
    raw_heroes = payload.get("heroes")
    raw_preset = payload.get("team_preset")
    if raw_heroes is not None:
        if not isinstance(raw_heroes, list) or len(raw_heroes) != 4:
            raise LabValidationError("heroes must be a list of exactly 4 hero names.")
        resolved_heroes: list[str] = []
        for h in raw_heroes:
            if not isinstance(h, str):
                raise LabValidationError("Each hero name must be a string.")
            canon = HERO_SHORT_TO_FULL.get(h.strip())
            if canon is None:
                raise LabValidationError(
                    f"Unsupported hero {h!r}; allowed: {sorted(HERO_SHORT_TO_FULL.keys())}"
                )
            resolved_heroes.append(canon)
        if len(set(resolved_heroes)) != 4:
            raise LabValidationError("heroes must contain 4 distinct heroes.")
        heroes = resolved_heroes
        for pname, plist in TEAM_PRESETS.items():
            if plist == heroes:
                team_preset = pname
                break
    else:
        preset_name = "v2_core" if raw_preset is None else str(raw_preset).strip()
        if preset_name not in TEAM_PRESETS:
            raise LabValidationError(
                f"Unsupported team_preset {preset_name!r}; allowed: {sorted(TEAM_PRESETS.keys())}"
            )
        team_preset = preset_name
        heroes = list(TEAM_PRESETS[preset_name])

    # 2. Scenario, short release campaign, or full Act I-III campaign
    full_campaign = _parse_bool(payload.get("full_campaign", False), "full_campaign")
    campaign = _parse_bool(payload.get("campaign", False), "campaign")

    scenario: str | None = None
    raw_scenario = payload.get("scenario")
    if not campaign and not full_campaign:
        scen = "trolls" if raw_scenario is None or raw_scenario == "" else str(raw_scenario).strip()
        if scen not in ALL_SCENARIOS:
            raise LabValidationError(
                f"Unsupported scenario {scen!r}; allowed: {list(ALL_SCENARIOS)}"
            )
        scenario = scen
    elif raw_scenario not in (None, ""):
        scen = str(raw_scenario).strip()
        if scen not in ALL_SCENARIOS:
            raise LabValidationError(
                f"Unsupported scenario {scen!r}; allowed: {list(ALL_SCENARIOS)}"
            )
        scenario = scen

    # 3. Policies
    horde_mode, horde_policy_path = _resolve_whitelisted_policy(
        payload.get("horde_policy"),
        kind="horde_policy",
        default_id="baseline",
        allowed_entries=catalog["horde_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_horde_policy.lua",
    )
    hero_mode, hero_policy_path = _resolve_whitelisted_policy(
        payload.get("hero_policy"),
        kind="hero_policy",
        default_id="scripted",
        allowed_entries=catalog["hero_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_hero_policy.lua",
    )
    director_mode, director_policy_path = _resolve_whitelisted_policy(
        payload.get("director_policy"),
        kind="director_policy",
        default_id="baseline",
        allowed_entries=catalog["director_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_director_policy.lua",
    )
    mirror_mode, mirror_policy_path = _resolve_whitelisted_policy(
        payload.get("mirror_policy"),
        kind="mirror_policy",
        default_id="baseline",
        allowed_entries=catalog["mirror_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_mirror_policy.lua",
    )
    greevil_mode, greevil_policy_path = _resolve_whitelisted_policy(
        payload.get("greevil_policy"),
        kind="greevil_policy",
        default_id="baseline",
        allowed_entries=catalog["greevil_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_greevil_policy.lua",
    )
    economy_mode, economy_policy_path = _resolve_whitelisted_policy(
        payload.get("economy_policy"),
        kind="economy_policy",
        default_id="heuristic",
        allowed_entries=catalog["economy_policies"],
        sim_dir=sim_dir,
        preferred_filename="exported_economy_policy.lua",
        extra_builtin_ids=("no_spend",),
    )

    # 4. Gift mode
    raw_gift_mode = payload.get("gift_mode", "draft")
    if not isinstance(raw_gift_mode, str) or raw_gift_mode.strip() not in GIFT_MODES:
        raise LabValidationError(
            f"Unsupported gift_mode {raw_gift_mode!r}; allowed: {list(GIFT_MODES)}"
        )
    gift_mode = raw_gift_mode.strip()

    # 5. Seed
    raw_seed = payload.get("seed", 42)
    if isinstance(raw_seed, bool) or not isinstance(raw_seed, int):
        raise LabValidationError("seed must be an integer.")
    if not (0 <= raw_seed <= 2_147_483_646):
        raise LabValidationError("seed must be between 0 and 2147483646.")

    # 6. Hero strategy
    raw_strat = payload.get("hero_strategy", "balanced")
    if not isinstance(raw_strat, str) or raw_strat.strip() not in HERO_STRATEGIES:
        raise LabValidationError(
            f"Unsupported hero_strategy {raw_strat!r}; allowed: {list(HERO_STRATEGIES)}"
        )
    hero_strategy = raw_strat.strip()

    # 7. Order cadence
    raw_cadence = payload.get("order_cadence", 0.2)
    if isinstance(raw_cadence, bool) or not isinstance(raw_cadence, (int, float)):
        raise LabValidationError("order_cadence must be a number.")
    order_cadence = float(raw_cadence)
    if not (0.05 <= order_cadence <= 2.0):
        raise LabValidationError("order_cadence must be between 0.05 and 2.0.")

    # 8. Optional bounded durations
    raw_max_stage = payload.get("max_stage_time", 90.0)
    if isinstance(raw_max_stage, bool) or not isinstance(raw_max_stage, (int, float)):
        raise LabValidationError("max_stage_time must be a number.")
    max_stage_time = float(raw_max_stage)
    if not (5.0 <= max_stage_time <= 240.0):
        raise LabValidationError("max_stage_time must be between 5.0 and 240.0.")

    raw_trolls_dur = payload.get("trolls_duration", 30.0)
    if isinstance(raw_trolls_dur, bool) or not isinstance(raw_trolls_dur, (int, float)):
        raise LabValidationError("trolls_duration must be a number.")
    trolls_duration = float(raw_trolls_dur)
    if not (5.0 <= trolls_duration <= 120.0):
        raise LabValidationError("trolls_duration must be between 5.0 and 120.0.")

    return {
        "team_preset": team_preset,
        "heroes": heroes,
        "campaign": campaign,
        "full_campaign": full_campaign,
        "scenario": scenario,
        "horde_policy_mode": horde_mode,
        "horde_policy_path": horde_policy_path,
        "hero_policy_mode": hero_mode,
        "hero_policy_path": hero_policy_path,
        "director_policy_mode": director_mode,
        "director_policy_path": director_policy_path,
        "mirror_policy_mode": mirror_mode,
        "mirror_policy_path": mirror_policy_path,
        "greevil_policy_mode": greevil_mode,
        "greevil_policy_path": greevil_policy_path,
        "economy_policy_mode": economy_mode,
        "economy_policy_path": economy_policy_path,
        "gift_mode": gift_mode,
        "seed": int(raw_seed),
        "hero_strategy": hero_strategy,
        "order_cadence": round(order_cadence, 3),
        "max_stage_time": round(max_stage_time, 1),
        "trolls_duration": round(trolls_duration, 1),
    }


def build_sim_runner_cmd(
    params: Mapping[str, Any],
    *,
    sim_dir: Path = SIM_DIR,
    luajit_exe: str | None = None,
    out_trace_path: Path | None = None,
) -> list[str]:
    """Build explicit argv list (NO shell) for ``sim_runner.lua``."""
    exe = luajit_exe or discover_luajit_exe()
    sim_runner = (sim_dir / "lua" / "sim_runner.lua").resolve()
    if not sim_runner.is_file():
        raise FileNotFoundError(f"sim_runner.lua not found: {sim_runner}")
    out_path = (out_trace_path or (sim_dir / "runs" / "lab_last_trace.json")).resolve()

    cmd: list[str] = [exe, str(sim_runner)]
    if params.get("full_campaign"):
        cmd.append("--full-campaign")
    elif params.get("campaign"):
        cmd.append("--release-campaign")
    elif params.get("scenario"):
        cmd.extend(["--scenario", str(params["scenario"])])
    else:
        cmd.append("--demo")
    cmd.extend([
        "--seed",
        str(int(params["seed"])),
        "--policy",
        str(params["horde_policy_mode"]),
        "--strategy",
        str(params["hero_strategy"]),
        "--order-cadence",
        str(float(params["order_cadence"])),
        "--trolls-duration",
        str(float(params["trolls_duration"])),
        "--max-stage-time",
        str(float(params["max_stage_time"])),
        "--out",
        str(out_path),
    ])
    if params.get("team_preset"):
        cmd.extend(["--team-preset", str(params["team_preset"])])
    elif params.get("heroes"):
        cmd.extend(["--heroes", ",".join(params["heroes"])])
    if params.get("gift_mode"):
        cmd.extend(["--gift-mode", str(params["gift_mode"])])
    if params.get("horde_policy_path"):
        cmd.extend(["--policy-path", str(params["horde_policy_path"])])
    if params.get("hero_policy_mode") and params["hero_policy_mode"] != "scripted":
        cmd.extend(["--hero-policy", str(params["hero_policy_mode"])])
    if params.get("hero_policy_path"):
        cmd.extend(["--hero-policy-path", str(params["hero_policy_path"])])
    if params.get("director_policy_mode") and params["director_policy_mode"] != "baseline":
        cmd.extend(["--director-policy", str(params["director_policy_mode"])])
    if params.get("director_policy_path"):
        cmd.extend(["--director-policy-path", str(params["director_policy_path"])])
    if params.get("mirror_policy_mode") and params["mirror_policy_mode"] != "baseline":
        cmd.extend(["--mirror-policy", str(params["mirror_policy_mode"])])
    if params.get("mirror_policy_path"):
        cmd.extend(["--mirror-policy-path", str(params["mirror_policy_path"])])
    if params.get("greevil_policy_mode") and params["greevil_policy_mode"] != "baseline":
        cmd.extend(["--greevil-policy", str(params["greevil_policy_mode"])])
    if params.get("greevil_policy_path"):
        cmd.extend(["--greevil-policy-path", str(params["greevil_policy_path"])])
    if params.get("economy_policy_mode") and params["economy_policy_mode"] != "heuristic":
        cmd.extend(["--economy-policy", str(params["economy_policy_mode"])])
    if params.get("economy_policy_path"):
        cmd.extend(["--economy-policy-path", str(params["economy_policy_path"])])
    return cmd


class LabRequestHandler(SimpleHTTPRequestHandler):
    """Serves static files from ``simulation/`` and whitelisted JSON API endpoints."""

    def __init__(self, *args: Any, sim_dir: Path = SIM_DIR, repo_root: Path = REPO_ROOT, **kwargs: Any) -> None:
        self.sim_dir = sim_dir.resolve()
        self.repo_root = repo_root.resolve()
        super().__init__(*args, directory=str(self.sim_dir), **kwargs)

    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
        sys.stderr.write(f"[LAB] {self.address_string()} - {format % args}\n")

    _ALLOWED_STATIC_ROOTS = ("viewer", "artifacts", "runs", "dist")

    def _send_json(self, status: int, data: Any) -> None:
        body = json.dumps(data, ensure_ascii=False, allow_nan=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def _is_loopback_origin_valid(self) -> bool:
        """Prevent cross-origin CSRF POSTs from unrelated websites."""
        origin = (self.headers.get("Origin") or "").strip()
        if not origin:
            return True
        parsed = urlsplit(origin)
        host = (parsed.hostname or "").lower()
        return parsed.scheme in ("http", "https") and host in ("127.0.0.1", "localhost", "::1")

    def _safe_static_path(self, raw_path: str) -> Path | None:
        clean = unquote(raw_path).lstrip("/")
        if not clean:
            clean = "viewer/index.html"
        parts = Path(clean).parts
        if not parts or parts[0] not in self._ALLOWED_STATIC_ROOTS:
            return None
        allowed_base = (self.sim_dir / parts[0]).resolve()
        target = (self.sim_dir / clean).resolve()
        if not _is_within_dir(target, allowed_base):
            return None
        if target.is_dir():
            idx = (target / "index.html").resolve()
            if _is_within_dir(idx, allowed_base) and idx.is_file():
                return idx
            return None
        # Never serve Python source, Lua source, JSONL dumps, or PyTorch binary checkpoints over HTTP static routes
        if target.suffix.lower() in (".py", ".pyc", ".pt", ".pth", ".lua", ".ps1", ".exe", ".dll", ".jsonl"):
            return None
        return target if target.is_file() else None

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlsplit(self.path)
        route = parsed.path

        if route == "/api/health":
            self._send_json(HTTPStatus.OK, {"ok": True, "sim_dir": str(self.sim_dir)})
            return

        if route == "/api/catalog":
            self._send_json(HTTPStatus.OK, build_catalog(self.sim_dir))
            return

        if route.startswith("/api/"):
            self._send_json(HTTPStatus.NOT_FOUND, {"ok": False, "error": f"Unknown API route: {route}"})
            return

        target = self._safe_static_path(route)
        if target is None:
            self._send_json(HTTPStatus.NOT_FOUND, {"ok": False, "error": "Not found"})
            return

        ctype, _ = mimetypes.guess_type(str(target))
        if target.suffix == ".json":
            ctype = "application/json; charset=utf-8"
        elif target.suffix == ".html":
            ctype = "text/html; charset=utf-8"
        elif not ctype:
            ctype = "application/octet-stream"

        try:
            file_size = target.stat().st_size
        except OSError:
            self._send_json(HTTPStatus.NOT_FOUND, {"ok": False, "error": "Not found"})
            return
        if file_size > MAX_STATIC_FILE_BYTES:
            self._send_json(
                HTTPStatus.REQUEST_ENTITY_TOO_LARGE,
                {"ok": False, "error": f"Static file exceeds maximum allowed size ({MAX_STATIC_FILE_BYTES} bytes)."},
            )
            return

        data = target.read_bytes()
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(data)

    def _drain_small_body(self) -> None:
        raw_len = self.headers.get("Content-Length")
        try:
            length = int(raw_len) if raw_len is not None else 0
        except ValueError:
            return
        if 0 < length <= MAX_REQUEST_BYTES:
            try:
                self.rfile.read(length)
            except OSError:
                pass

    def do_POST(self) -> None:  # noqa: N802
        parsed = urlsplit(self.path)
        if parsed.path != "/api/run_experiment":
            self._drain_small_body()
            self._send_json(
                HTTPStatus.NOT_FOUND,
                {"ok": False, "error": f"Unknown API route: {parsed.path}"},
            )
            return

        if not self._is_loopback_origin_valid():
            self._drain_small_body()
            self._send_json(
                HTTPStatus.FORBIDDEN,
                {"ok": False, "error": "Cross-origin POST rejected (loopback Origin required)."},
            )
            return

        ctype_hdr = (self.headers.get("Content-Type") or "").split(";", 1)[0].strip().lower()
        if ctype_hdr != "application/json":
            self._drain_small_body()
            self._send_json(
                HTTPStatus.UNSUPPORTED_MEDIA_TYPE,
                {"ok": False, "error": "Content-Type must be application/json."},
            )
            return

        raw_len = self.headers.get("Content-Length")
        try:
            length = int(raw_len) if raw_len is not None else 0
        except ValueError:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "Invalid Content-Length."})
            return
        if length < 0 or length > MAX_REQUEST_BYTES:
            self._send_json(
                HTTPStatus.REQUEST_ENTITY_TOO_LARGE,
                {"ok": False, "error": f"Payload must be <= {MAX_REQUEST_BYTES} bytes."},
            )
            return

        raw_body = self.rfile.read(length) if length > 0 else b"{}"
        try:
            def _reject_nonfinite(tok: str) -> Any:
                raise ValueError(f"Non-finite JSON constant: {tok}")
            payload = json.loads(raw_body.decode("utf-8"), parse_constant=_reject_nonfinite)
        except (UnicodeDecodeError, json.JSONDecodeError, ValueError) as exc:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": f"Invalid JSON: {exc}"})
            return

        try:
            params = validate_experiment_request(payload, self.sim_dir)
        except LabValidationError as exc:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": str(exc)})
            return

        out_trace = (self.sim_dir / "runs" / "lab_last_trace.json").resolve()
        out_trace.parent.mkdir(parents=True, exist_ok=True)
        try:
            cmd = build_sim_runner_cmd(
                params,
                sim_dir=self.sim_dir,
                out_trace_path=out_trace,
            )
        except FileNotFoundError as exc:
            self._send_json(HTTPStatus.INTERNAL_SERVER_ERROR, {"ok": False, "error": str(exc)})
            return

        popen_kwargs: dict[str, Any] = {
            "cwd": str(self.repo_root),
            "capture_output": True,
            "text": True,
            "encoding": "utf-8",
            "errors": "replace",
            "timeout": MAX_RUN_TIMEOUT_S,
            "shell": False,
        }
        create_no_window = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and create_no_window:
            popen_kwargs["creationflags"] = create_no_window

        if not _RUN_LOCK.acquire(blocking=False):
            self._send_json(
                HTTPStatus.TOO_MANY_REQUESTS,
                {"ok": False, "error": "Another simulation experiment is already running; retry shortly."},
            )
            return
        try:
            try:
                proc = subprocess.run(cmd, **popen_kwargs)
            except subprocess.TimeoutExpired:
                self._send_json(
                    HTTPStatus.GATEWAY_TIMEOUT,
                    {"ok": False, "error": f"Simulation timed out after {MAX_RUN_TIMEOUT_S:.0f}s."},
                )
                return
            except OSError as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": f"Failed to launch LuaJIT runner: {exc}"},
                )
                return

            if proc.returncode not in (0, 2) or not out_trace.is_file():
                sys.stderr.write(
                    f"[LAB] sim_runner.lua failed rc={proc.returncode}\n"
                    f"stderr={proc.stderr[-500:]}\n"
                )
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {
                        "ok": False,
                        "error": f"sim_runner.lua failed (returncode={proc.returncode}); check server stderr.",
                        "returncode": proc.returncode,
                    },
                )
                return

            raw_trace = out_trace.read_bytes()
        finally:
            _RUN_LOCK.release()

        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw_trace)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(raw_trace)


def create_server(
    host: str = DEFAULT_HOST,
    port: int = DEFAULT_PORT,
    sim_dir: Path = SIM_DIR,
    repo_root: Path = REPO_ROOT,
) -> ThreadingHTTPServer:
    handler = partial(LabRequestHandler, sim_dir=sim_dir, repo_root=repo_root)
    return ThreadingHTTPServer((host, int(port)), handler)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Winter Coop Interactive Simulation Lab Server.")
    parser.add_argument("--host", default=DEFAULT_HOST)
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    args = parser.parse_args(argv)

    server = create_server(host=args.host, port=args.port)
    print(f"[LAB] Serving {SIM_DIR} at http://{args.host}:{args.port}/viewer/index.html")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[LAB] Shutting down.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
