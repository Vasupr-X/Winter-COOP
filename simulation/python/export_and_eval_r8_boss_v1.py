"""Export actual upd-85 fine-tuned weights from heroes_r8_boss_v1.pt, verify <1e-5 / 200/200 parity,
and run a 1-vCPU paired benchmark vs exported_hero_policy_gen2.lua on bosses (ogre_duo, treant, enigma)
and Act I live evacuation (--act1-campaign --r8-evac).
"""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile

import torch

PY_DIR = Path(__file__).resolve().parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
ARTIFACTS_DIR = SIM_DIR / "artifacts"
SIM_LUA_DIR = SIM_DIR / "lua"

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
    ckpt_path = ARTIFACTS_DIR / "generations" / "heroes_r8_boss_v1.pt"
    lua_out = SIM_LUA_DIR / "exported_hero_policy_r8_boss_v1.lua"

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
        f"[R8-EXPORT-UPD85] parity PASS actor_diff={parity['max_abs_diff']:.3e} "
        f"({parity['argmax_matches']}/{parity['num_samples']}) "
        f"draft_diff={parity['draft_max_abs_diff']:.3e}"
    )

    # Paired Act I --r8-evac comparison: gen2_lua vs r8_boss_v1 (upd 85) on v1_classic & v4_control_burst
    sim_runner = SIM_LUA_DIR / "sim_runner.lua"
    rows = []
    with tempfile.TemporaryDirectory(prefix="wc_r8_boss_eval_") as tmpdir:
        tmp = Path(tmpdir)
        for preset, seed in (("v1_classic", 921), ("v4_control_burst", 922)):
            for label, pol_path in (
                ("gen2_lua", SIM_LUA_DIR / "exported_hero_policy_gen2.lua"),
                ("r8_boss_v1_upd85", lua_out),
            ):
                out_p = tmp / f"{label}_{preset}_{seed}.json"
                proc = subprocess.run(
                    [
                        luajit_exe,
                        str(sim_runner),
                        "--demo",
                        "--act1-campaign",
                        "--r8-evac",
                        "--team-preset", preset,
                        "--gift-mode", "draft",
                        "--hero-policy", "lua_policy",
                        "--hero-policy-path", str(pol_path),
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
                assert proc.returncode == 0, f"Run failed ({label} {preset}):\n{proc.stderr[-600:]}"
                s = json.loads(out_p.read_text(encoding="utf-8")).get("summary") or {}
                ev = s.get("evacuation_stats") or []
                row = {
                    "preset": preset,
                    "seed": seed,
                    "policy": label,
                    "outcome": s.get("outcome"),
                    "hero_deaths": int(s.get("hero_deaths", 0)),
                    "wipes": int(s.get("wipes", 0)),
                    "total_damage_dealt": float(s.get("total_damage_dealt", 0.0)),
                    "evac_ally_rescues": sum(int(e.get("ally_rescue_orders", 0)) for e in ev),
                    "evac_ability_casts": sum(int(e.get("evac_ability_casts", 0)) for e in ev),
                    "evac_all_cleared_detached": all(
                        bool(e.get("cleared")) and bool(e.get("all_safe_detached")) for e in ev
                    ) if ev else False,
                    "runtime_errors": int(s.get("runtime_errors", -1)),
                }
                rows.append(row)
                print(
                    f"[R8-BOSS-EVAL] {preset} s={seed} {label}: {row['outcome']} "
                    f"deaths={row['hero_deaths']} dmg={row['total_damage_dealt']:.0f} "
                    f"allyRescues={row['evac_ally_rescues']} err={row['runtime_errors']}"
                )

    report = {"schema": "r8_boss_v1_upd85_eval_v1", "parity": parity, "rows": rows}
    (ARTIFACTS_DIR / "r8_boss_v1_upd85_eval.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
