"""R8-T11 Export actual upd-90 weights from heroes_r8_multi_v2.pt, verify <1e-5 / 200/200 parity,
compare gen2_lua vs r8_boss_v1 vs r8_multi_v2 on Act I (--r8-evac), and run a Full 3-Act
Campaign (--full-campaign --r8-evac) on v1_classic with 3-Act Chronicle extraction.

Runs strictly sequentially (1 LuaJIT process at a time, <= 1 vCPU).
Outputs:
  - simulation/lua/exported_hero_policy_r8_multi_v2.lua (actual upd-90 weights)
  - simulation/artifacts/r8_multi_v2_comparison.json
  - simulation/artifacts/demo_r8_full_campaign_v1_classic_acts123.json
  - simulation/artifacts/r8_full_campaign_chronicle.json
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import time
from typing import Any

import torch

PY_DIR = Path(__file__).resolve().parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
ARTIFACTS_DIR = SIM_DIR / "artifacts"
SIM_LUA_DIR = SIM_DIR / "lua"
SIM_RUNNER_LUA = SIM_LUA_DIR / "sim_runner.lua"

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import discover_luajit_exe
from train_heroes_mappo import (
    ACT_DIM,
    DRAFT_FEAT_DIM,
    GiftDraftNet,
    HeroActor,
    OBS_DIM,
    export_hero_policy_to_lua,
    verify_hero_python_lua_parity,
)


def main() -> int:
    torch.set_num_threads(2)
    luajit_exe = str(discover_luajit_exe())
    ckpt_path = ARTIFACTS_DIR / "generations" / "heroes_r8_multi_v2.pt"
    lua_out = SIM_LUA_DIR / "exported_hero_policy_r8_multi_v2.lua"

    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=True)
    actor_sd = ckpt["actor_state_dict"]
    draft_sd = ckpt["draft_state_dict"]
    actor = HeroActor(
        obs_dim=OBS_DIM,
        act_dim=ACT_DIM,
        hidden=(int(actor_sd["net.0.weight"].shape[0]), int(actor_sd["net.2.weight"].shape[0])),
    )
    draft_net = GiftDraftNet(feat_dim=DRAFT_FEAT_DIM, hidden=int(draft_sd["net.0.weight"].shape[0]))
    actor.load_state_dict(actor_sd, strict=True)
    draft_net.load_state_dict(draft_sd, strict=True)
    actor.eval()
    draft_net.eval()

    export_hero_policy_to_lua(actor_sd, draft_sd, lua_out)
    parity = verify_hero_python_lua_parity(
        actor, draft_net, lua_out, num_samples=200, seed=12345, atol=1e-5, luajit_exe=luajit_exe
    )
    assert parity["passed"], f"Parity failed: {parity}"
    print(
        f"[R8-EXPORT-MULTI-V2] parity PASS actor_diff={parity['max_abs_diff']:.3e} "
        f"({parity['argmax_matches']}/{parity['num_samples']}) draft_diff={parity['draft_max_abs_diff']:.3e}"
    )

    # 1. Paired Act I --r8-evac comparison: r8_multi_v2_upd90 on v1_classic (921) & v4_control_burst (922)
    act1_rows: list[dict[str, Any]] = []
    with tempfile.TemporaryDirectory(prefix="wc_r8_multiv2_") as tmpdir:
        tmp = Path(tmpdir)
        for preset, seed in (("v1_classic", 921), ("v4_control_burst", 922)):
            out_p = tmp / f"multi_v2_{preset}_{seed}.json"
            t0 = time.perf_counter()
            proc = subprocess.run(
                [
                    luajit_exe,
                    str(SIM_RUNNER_LUA),
                    "--demo",
                    "--act1-campaign",
                    "--r8-evac",
                    "--team-preset", preset,
                    "--gift-mode", "draft",
                    "--hero-policy", "lua_policy",
                    "--hero-policy-path", str(lua_out),
                    "--policy", "lua_policy",
                    "--policy-path", str(SIM_LUA_DIR / "exported_horde_policy_pkg9_v1.lua"),
                    "--seed", str(seed),
                    "--normal-duration", "12",
                    "--trolls-duration", "12",
                    "--max-stage-time", "180",
                    "--out", str(out_p),
                ],
                cwd=str(WORKTREE_ROOT),
                capture_output=True,
                text=True,
                timeout=180.0,
            )
            wall = round(time.perf_counter() - t0, 2)
            assert proc.returncode == 0, f"Act I multi_v2 failed ({preset}):\n{proc.stderr[-600:]}"
            s = json.loads(out_p.read_text(encoding="utf-8")).get("summary") or {}
            ev = s.get("evacuation_stats") or []
            row = {
                "preset": preset,
                "seed": seed,
                "policy": "r8_multi_v2_upd90",
                "outcome": s.get("outcome"),
                "hero_deaths": int(s.get("hero_deaths", 0)),
                "wipes": int(s.get("wipes", 0)),
                "total_damage_dealt": float(s.get("total_damage_dealt", 0.0)),
                "evac_ally_rescues": sum(int(e.get("ally_rescue_orders", 0)) for e in ev),
                "evac_ability_casts": sum(int(e.get("evac_ability_casts", 0)) for e in ev),
                "evac_item_casts": sum(int(e.get("evac_item_casts", 0)) for e in ev),
                "evac_all_cleared_detached": all(
                    bool(e.get("cleared")) and bool(e.get("all_safe_detached")) for e in ev
                ) if ev else False,
                "runtime_errors": int(s.get("runtime_errors", -1)),
                "wall_s": wall,
            }
            act1_rows.append(row)
            print(
                f"[R8-MULTI-V2] {preset} s={seed}: {row['outcome']} deaths={row['hero_deaths']} "
                f"dmg={row['total_damage_dealt']:.0f} allyRescues={row['evac_ally_rescues']} "
                f"evacCasts={row['evac_ability_casts']}+{row['evac_item_casts']} err={row['runtime_errors']} ({wall}s)"
            )

    # 2. Full 3-Act Campaign (--full-campaign --r8-evac) on v1_classic (seed 942) + 3-Act Chronicle
    full_replay = ARTIFACTS_DIR / "demo_r8_full_campaign_v1_classic_acts123.json"
    t0 = time.perf_counter()
    proc_full = subprocess.run(
        [
            luajit_exe,
            str(SIM_RUNNER_LUA),
            "--demo",
            "--full-campaign",
            "--r8-evac",
            "--team-preset", "v1_classic",
            "--gift-mode", "draft",
            "--seed", "942",
            "--normal-duration", "10",
            "--trolls-duration", "10",
            "--max-stage-time", "150",
            "--out", str(full_replay),
        ],
        cwd=str(WORKTREE_ROOT),
        capture_output=True,
        text=True,
        timeout=300.0,
    )
    full_wall = round(time.perf_counter() - t0, 2)
    assert proc_full.returncode == 0, f"Full 3-Act v1_classic failed:\n{proc_full.stderr[-600:]}"
    full_doc = json.loads(full_replay.read_text(encoding="utf-8"))
    fs = full_doc.get("summary") or {}
    fev = fs.get("evacuation_stats") or []
    chronicle_entries = []
    for ev in fev:
        chronicle_entries.append(
            {
                "kind": "act123_live_evacuation",
                "preset": "v1_classic",
                "seed": 942,
                "stage": ev.get("stage"),
                "replay": full_replay.name,
                "peak_live_enemies": int(ev.get("peak_live_enemies", 0)),
                "ally_rescue_orders": int(ev.get("ally_rescue_orders", 0)),
                "evac_ability_casts": int(ev.get("evac_ability_casts", 0)),
                "evac_item_casts": int(ev.get("evac_item_casts", 0)),
                "old_year_deliveries": int(ev.get("old_year_deliveries", 0)),
                "cleared": bool(ev.get("cleared")),
                "all_safe_detached": bool(ev.get("all_safe_detached")),
            }
        )
    print(
        f"[R8-FULL-V1] {fs.get('outcome')} stages={len(fs.get('stages') or [])} "
        f"deaths={fs.get('hero_deaths')} evac={len(fev)} "
        f"evacCasts={sum(int(e.get('evac_ability_casts',0)) for e in fev)}+{sum(int(e.get('evac_item_casts',0)) for e in fev)} "
        f"err={fs.get('runtime_errors')} ({full_wall}s)"
    )

    (ARTIFACTS_DIR / "r8_multi_v2_comparison.json").write_text(
        json.dumps(
            {
                "schema": "r8_multi_v2_comparison_v1",
                "parity": parity,
                "act1_rows": act1_rows,
                "full_v1_summary": {
                    "outcome": fs.get("outcome"),
                    "stages_count": len(fs.get("stages") or []),
                    "hero_deaths": fs.get("hero_deaths"),
                    "evac_count": len(fev),
                    "runtime_errors": fs.get("runtime_errors"),
                    "saved_replay": full_replay.name,
                    "wall_s": full_wall,
                },
            },
            indent=2,
            ensure_ascii=False,
        )
        + "\n",
        encoding="utf-8",
    )
    (ARTIFACTS_DIR / "r8_full_campaign_chronicle.json").write_text(
        json.dumps({"schema": "r8_full_campaign_chronicle_v1", "entries": chronicle_entries}, indent=2, ensure_ascii=False)
        + "\n",
        encoding="utf-8",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
