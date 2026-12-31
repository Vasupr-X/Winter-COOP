"""Independent Black-Box QA Suite for Winter Coop Simulation Lab.

Validates frozen contracts in ``simulation/docs/RL_CONTRACT.md`` and
``simulation/docs/CONFORMANCE_AND_GAPS.md`` strictly through public entrypoints
(CLI flags, PettingZoo/Gymnasium APIs, JSON IPC worker, parity verifier, and
serialized artifact schemas).

Run with:
    simulation\\.venv\\Scripts\\python.exe simulation\\python\\tests\\test_sim_lab.py
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest
from typing import Any
import zipfile

import numpy as np

TESTS_DIR = Path(__file__).resolve().parent
PY_DIR = TESTS_DIR.parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
SIM_LUA_DIR = SIM_DIR / "lua"
ARTIFACTS_DIR = SIM_DIR / "artifacts"
DIST_DIR = SIM_DIR / "dist"

SIM_RUNNER_LUA = SIM_LUA_DIR / "sim_runner.lua"
RL_WORKER_LUA = SIM_LUA_DIR / "rl_worker.lua"
EXPORTED_POLICY_LUA = SIM_LUA_DIR / "exported_horde_policy.lua"
BEST_CHECKPOINT_PT = ARTIFACTS_DIR / "horde_policy_checkpoint_best.pt"
DEMO_TRACE_JSON = ARTIFACTS_DIR / "demo_run_trace.json"
TRAINING_METRICS_JSON = ARTIFACTS_DIR / "training_metrics.json"
EVAL_REPORT_JSON = ARTIFACTS_DIR / "evaluation_report.json"
EXPORTED_HERO_POLICY_LUA = SIM_LUA_DIR / "exported_hero_policy.lua"
HERO_BEST_CHECKPOINT_PT = ARTIFACTS_DIR / "hero_policy_checkpoint_best.pt"
HERO_TRAINING_METRICS_JSON = ARTIFACTS_DIR / "hero_training_metrics.json"
COEVOLUTION_REPORT_JSON = ARTIFACTS_DIR / "coevolution_report.json"
PORTABLE_VIEWER_ZIP = DIST_DIR / "winter_coop_viewer_portable.zip"

HERO_OBS_DIM = 44
HERO_GLOBAL_DIM = 10
HERO_ACT_DIM = 10
HERO_DRAFT_FEAT_DIM = 12

if str(PY_DIR) not in sys.path:
    sys.path.insert(0, str(PY_DIR))

from luajit_bridge import LuaJITWorker, discover_luajit_exe
from winter_coop_env import (
    ACT_DIM,
    GLOBAL_DIM,
    HERO_STRATEGIES,
    OBS_DIM,
    WinterCoopHordeGymEnv,
    WinterCoopHordeMARLEnv,
)

_GAME_SYNC_BASE_SHA = "389e226a2cec825368987642e61c0beeb59a7cdb"
_WHITELISTED_SHARED_FIX_PATHS = {
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/boss_immunity.lua",
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/chen.lua",
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/pack_common.lua",
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_drow_vertical_r7.lua",
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_chen_ta_r7.lua",
    "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_pkg9_bosses_b.lua",
}
_MAIN_GAME_PATHS = ("files-mentioned-by-the-user-dota", "tools", "handoff")
_HEX16_RE = re.compile(r"^[0-9a-f]{16}$")
_REPRO_RE = re.compile(
    r"\[SIM\]\[REPRO\]\s+seed=(\d+)\s+hash1=([0-9a-f]+)\s+hash2=([0-9a-f]+)"
    r"\s+hash_match=(true|false)\s+summary_match=(true|false)\s+outcome=(\S+)"
)
_SOFTLOCK_RE = re.compile(
    r"\[SIM\]\[SOFTLOCK\]\s+outcome=(\S+)\s+reason=(\S+)\s+dur=([0-9.]+)s"
)
_BEHAVIORAL_RATE_KEYS = (
    "mean_angular_spread",
    "clumping_rate",
    "role_fidelity",
    "pressure_balance",
    "hazard_exposure_rate",
    "stall_rate",
)
_REQUIRED_POLICY_METRICS = _BEHAVIORAL_RATE_KEYS + (
    "decisions",
    "mean_reward",
    "total_reward",
)


def _reject_non_finite_json_constant(token: str) -> Any:
    raise ValueError(f"Non-finite JSON constant encountered: {token}")


def _load_strict_json(path: Path) -> Any:
    text = path.read_text(encoding="utf-8")
    return json.loads(text, parse_constant=_reject_non_finite_json_constant)


def _assert_all_numbers_finite(
    testcase: unittest.TestCase,
    obj: Any,
    path: str = "$",
) -> None:
    if isinstance(obj, bool) or obj is None or isinstance(obj, str):
        return
    if isinstance(obj, (int, float)):
        testcase.assertTrue(
            math.isfinite(float(obj)),
            f"Non-finite number at {path}: {obj!r}",
        )
        return
    if isinstance(obj, list):
        for idx, item in enumerate(obj):
            _assert_all_numbers_finite(testcase, item, f"{path}[{idx}]")
        return
    if isinstance(obj, dict):
        for key, val in obj.items():
            _assert_all_numbers_finite(testcase, val, f"{path}.{key}")
        return
    testcase.fail(f"Unexpected JSON value type at {path}: {type(obj).__name__}")


def _run_subprocess(
    cmd: list[str],
    *,
    cwd: Path,
    timeout: float,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        cwd=str(cwd),
        text=True,
        encoding="utf-8",
        errors="replace",
        capture_output=True,
        timeout=timeout,
    )


def _validate_obs_vector(
    testcase: unittest.TestCase,
    vec: np.ndarray,
    label: str,
) -> None:
    testcase.assertIsInstance(vec, np.ndarray, f"{label} must be np.ndarray")
    testcase.assertEqual(vec.shape, (OBS_DIM,), f"{label} shape mismatch")
    testcase.assertEqual(vec.dtype, np.float32, f"{label} dtype must be float32")
    testcase.assertTrue(np.all(np.isfinite(vec)), f"{label} contains non-finite values")
    testcase.assertTrue(
        bool(np.all(vec >= -2.0) and np.all(vec <= 2.0)),
        f"{label} out of [-2, 2] bounds: min={vec.min()}, max={vec.max()}",
    )
    role_onehot = vec[0:5]
    testcase.assertAlmostEqual(
        float(np.sum(role_onehot)),
        1.0,
        places=5,
        msg=f"{label} role_onehot must sum to 1.0, got {role_onehot.tolist()}",
    )
    for idx, val in enumerate(role_onehot):
        testcase.assertIn(
            round(float(val), 5),
            (0.0, 1.0),
            f"{label} role_onehot[{idx}] must be binary 0/1, got {val}",
        )
    self_hp_pct = float(vec[5])
    testcase.assertGreaterEqual(self_hp_pct, 0.0, f"{label} self_hp_pct < 0")
    testcase.assertLessEqual(self_hp_pct, 1.0001, f"{label} self_hp_pct > 1")


def _validate_global_obs(
    testcase: unittest.TestCase,
    gvec: np.ndarray,
    label: str = "global_obs",
) -> None:
    testcase.assertIsInstance(gvec, np.ndarray, f"{label} must be np.ndarray")
    testcase.assertEqual(gvec.shape, (GLOBAL_DIM,), f"{label} shape mismatch")
    testcase.assertEqual(gvec.dtype, np.float32, f"{label} dtype must be float32")
    testcase.assertTrue(np.all(np.isfinite(gvec)), f"{label} contains non-finite values")
    testcase.assertTrue(
        bool(np.all(gvec >= -2.0) and np.all(gvec <= 4.0)),
        f"{label} out of [-2, 4] bounds: min={gvec.min()}, max={gvec.max()}",
    )


def _parse_seed_set(raw: Any) -> set[int]:
    if isinstance(raw, (list, tuple)):
        seeds: set[int] = set()
        for item in raw:
            if isinstance(item, bool) or not isinstance(item, int):
                raise ValueError(f"Seed must be an integer, got {item!r}")
            seeds.add(item)
        return seeds
    if isinstance(raw, str):
        spec = raw.strip()
        if not spec:
            return set()
        if ".." in spec:
            left, right = spec.split("..", 1)
            start, end = int(left.strip()), int(right.strip())
            if end < start:
                raise ValueError(f"Invalid seed range: {spec!r}")
            return set(range(start, end + 1))
        return {int(tok.strip()) for tok in spec.split(",") if tok.strip()}
    raise ValueError(f"Unsupported eval_seeds representation: {raw!r}")


def _validate_hero_obs_vector(
    testcase: unittest.TestCase,
    raw_vec: Any,
    label: str,
) -> None:
    testcase.assertIsInstance(raw_vec, list, f"{label} must be a list of floats")
    testcase.assertEqual(len(raw_vec), HERO_OBS_DIM, f"{label} must have length {HERO_OBS_DIM}")
    vals: list[float] = []
    for idx, item in enumerate(raw_vec):
        testcase.assertFalse(isinstance(item, bool), f"{label}[{idx}] must not be bool")
        testcase.assertIsInstance(item, (int, float), f"{label}[{idx}] must be numeric")
        fval = float(item)
        testcase.assertTrue(math.isfinite(fval), f"{label}[{idx}] is non-finite: {item!r}")
        testcase.assertGreaterEqual(fval, -2.0, f"{label}[{idx}] below -2.0: {fval}")
        testcase.assertLessEqual(fval, 2.0, f"{label}[{idx}] above 2.0: {fval}")
        vals.append(fval)
    hero_onehot = vals[0:7]
    testcase.assertAlmostEqual(
        sum(hero_onehot),
        1.0,
        places=5,
        msg=f"{label} hero_id_onehot must sum to 1.0, got {hero_onehot}",
    )
    for idx, oval in enumerate(hero_onehot):
        testcase.assertIn(
            round(oval, 5),
            (0.0, 1.0),
            f"{label} hero_id_onehot[{idx}] must be binary 0/1, got {oval}",
        )
    for idx, name in ((7, "hp_pct"), (8, "mana_pct")):
        testcase.assertGreaterEqual(vals[idx], 0.0, f"{label} {name} < 0: {vals[idx]}")
        testcase.assertLessEqual(vals[idx], 1.0001, f"{label} {name} > 1: {vals[idx]}")


def _validate_hero_global_obs(
    testcase: unittest.TestCase,
    raw_gvec: Any,
    label: str = "hero_global_obs",
) -> None:
    testcase.assertIsInstance(raw_gvec, list, f"{label} must be a list of floats")
    testcase.assertEqual(len(raw_gvec), HERO_GLOBAL_DIM, f"{label} must have length {HERO_GLOBAL_DIM}")
    for idx, item in enumerate(raw_gvec):
        testcase.assertFalse(isinstance(item, bool), f"{label}[{idx}] must not be bool")
        testcase.assertIsInstance(item, (int, float), f"{label}[{idx}] must be numeric")
        fval = float(item)
        testcase.assertTrue(math.isfinite(fval), f"{label}[{idx}] is non-finite: {item!r}")
        testcase.assertGreaterEqual(fval, -2.0, f"{label}[{idx}] below -2.0: {fval}")
        testcase.assertLessEqual(fval, 4.0, f"{label}[{idx}] above 4.0: {fval}")


class TestWinterCoopSimLab(unittest.TestCase):
    """Black-box behavioral QA tests for the Winter Coop Simulation Lab."""

    def test_isolation_no_main_game_edits(self) -> None:
        """Main-game tools/handoff untouched; addon diffs since the pinned game sync limited to the existing shared fixes."""
        diff_proc = _run_subprocess(
            ["git", "-C", str(WORKTREE_ROOT), "diff", "--name-only", _GAME_SYNC_BASE_SHA, "--", *_MAIN_GAME_PATHS],
            cwd=WORKTREE_ROOT,
            timeout=30.0,
        )
        self.assertEqual(
            diff_proc.returncode,
            0,
            f"git diff failed (rc={diff_proc.returncode}): {diff_proc.stderr}",
        )
        modified = [line.strip() for line in diff_proc.stdout.splitlines() if line.strip()]
        unexpected = [p for p in modified if p not in _WHITELISTED_SHARED_FIX_PATHS]
        self.assertEqual(
            unexpected,
            [],
            f"Unexpected main-game files modified since game baseline {_GAME_SYNC_BASE_SHA}: {unexpected}",
        )

        untracked_proc = _run_subprocess(
            [
                "git",
                "-C",
                str(WORKTREE_ROOT),
                "ls-files",
                "--others",
                "--exclude-standard",
                "--",
                *_MAIN_GAME_PATHS,
            ],
            cwd=WORKTREE_ROOT,
            timeout=30.0,
        )
        self.assertEqual(
            untracked_proc.returncode,
            0,
            f"git ls-files failed (rc={untracked_proc.returncode}): {untracked_proc.stderr}",
        )
        untracked = [line.strip() for line in untracked_proc.stdout.splitlines() if line.strip()]
        self.assertEqual(
            untracked,
            [],
            f"Untracked files appeared inside main-game paths: {untracked}",
        )

    def _assert_repro_passes(self, luajit_exe: str, policy: str, seed: int = 77) -> None:
        proc = _run_subprocess(
            [
                luajit_exe,
                str(SIM_RUNNER_LUA),
                "--repro-check",
                "--seed",
                str(seed),
                "--policy",
                policy,
            ],
            cwd=WORKTREE_ROOT,
            timeout=180.0,
        )
        self.assertEqual(
            proc.returncode,
            0,
            f"repro-check failed for policy={policy} (rc={proc.returncode})\n"
            f"STDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}",
        )
        match = _REPRO_RE.search(proc.stdout)
        self.assertIsNotNone(
            match,
            f"Missing [SIM][REPRO] line for policy={policy}.\nSTDOUT:\n{proc.stdout}",
        )
        assert match is not None
        got_seed, hash1, hash2, hash_match, summary_match, outcome = match.groups()
        self.assertEqual(int(got_seed), seed, f"Seed mismatch for policy={policy}")
        self.assertRegex(hash1, _HEX16_RE, f"Invalid 64-bit FNV hash1 for policy={policy}: {hash1}")
        self.assertRegex(hash2, _HEX16_RE, f"Invalid 64-bit FNV hash2 for policy={policy}: {hash2}")
        self.assertEqual(hash1, hash2, f"Replay hash mismatch for policy={policy}: {hash1} != {hash2}")
        self.assertEqual(hash_match, "true", f"hash_match != true for policy={policy}")
        self.assertEqual(summary_match, "true", f"summary_match != true for policy={policy}")
        self.assertNotEqual(outcome, "SOFTLOCK_HANG", f"Repro hit SOFTLOCK_HANG for policy={policy}")
        self.assertIn(
            "PASS: exact deterministic replay verified.",
            proc.stdout,
            f"Missing PASS confirmation for policy={policy}",
        )

    def test_deterministic_replay_baseline_and_lua_policy(self) -> None:
        """Exact deterministic 64-bit replay hash match for baseline and exported lua_policy."""
        luajit_exe = discover_luajit_exe()
        self._assert_repro_passes(luajit_exe, policy="baseline", seed=77)
        if not EXPORTED_POLICY_LUA.is_file():
            self.skipTest(f"Baseline passed; skipping lua_policy check because {EXPORTED_POLICY_LUA} does not exist yet.")
        self._assert_repro_passes(luajit_exe, policy="lua_policy", seed=77)

    def test_softlock_vs_wipe_detection(self) -> None:
        """Synthetic stuck/OOB enemy must be classified as SOFTLOCK_HANG, never WIPE or VICTORY."""
        luajit_exe = discover_luajit_exe()
        proc = _run_subprocess(
            [luajit_exe, str(SIM_RUNNER_LUA), "--test-softlock"],
            cwd=WORKTREE_ROOT,
            timeout=120.0,
        )
        self.assertEqual(
            proc.returncode,
            0,
            f"--test-softlock failed (rc={proc.returncode})\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}",
        )
        match = _SOFTLOCK_RE.search(proc.stdout)
        self.assertIsNotNone(
            match,
            f"Missing [SIM][SOFTLOCK] report line.\nSTDOUT:\n{proc.stdout}",
        )
        assert match is not None
        outcome, reason, dur_str = match.groups()
        self.assertEqual(outcome, "SOFTLOCK_HANG", f"Unexpected softlock outcome: {outcome}")
        self.assertNotIn(outcome, ("LEGITIMATE_WIPE", "VICTORY"))
        self.assertTrue(len(reason) > 0, "Expected non-empty softlock reason")
        self.assertGreater(float(dur_str), 0.0, "Expected positive elapsed duration")
        self.assertIn("PASS", proc.stdout)

    def test_marl_env_contract_dynamic_population(self) -> None:
        """PettingZoo MARL env obeys obs/global/reward/action/death-drop contracts across all 4 strategies."""
        env = WinterCoopHordeMARLEnv(
            scenario="trolls",
            hero_strategy="balanced",
            order_cadence=0.2,
            domain_rand=False,
            max_time=60.0,
        )
        try:
            obs, infos = env.reset(seed=99)
            self.assertGreater(len(obs), 0, "reset() must return at least one alive Horde agent")
            self.assertEqual(set(obs.keys()), set(env.agents))
            self.assertEqual(set(obs.keys()), set(infos.keys()))
            self.assertEqual(env.active_hero_strategy, "balanced")
            _validate_global_obs(self, env.last_global_obs, "reset.last_global_obs")
            np.testing.assert_array_equal(env.state(), env.last_global_obs)

            for uid, vec in obs.items():
                _validate_obs_vector(self, vec, f"reset.obs[{uid}]")
                self.assertEqual(infos[uid]["hero_strategy"], "balanced")
                self.assertTrue(infos[uid]["alive"])

            # Negative boundary checks: out-of-range and non-int actions must fail fast.
            sample_uid = env.agents[0]
            with self.assertRaises(ValueError):
                env.step({sample_uid: ACT_DIM})
            with self.assertRaises(ValueError):
                env.step({sample_uid: -1})
            with self.assertRaises(TypeError):
                env.step({sample_uid: 1.5})

            prev_time = env.last_time
            dead_events = 0
            actions_exercised: set[int] = set()
            for step_idx in range(15):
                if not env.agents:
                    break
                action_map = {}
                for agent_idx, uid in enumerate(env.agents):
                    act = (step_idx + agent_idx) % ACT_DIM
                    action_map[uid] = act
                    actions_exercised.add(act)

                prev_agents = set(env.agents)
                next_obs, rewards, terms, truncs, step_infos = env.step(action_map)

                self.assertEqual(set(next_obs.keys()), set(rewards.keys()))
                self.assertEqual(set(next_obs.keys()), set(terms.keys()))
                self.assertEqual(set(next_obs.keys()), set(truncs.keys()))
                self.assertEqual(set(next_obs.keys()), set(step_infos.keys()))
                self.assertTrue(
                    prev_agents.issubset(set(next_obs.keys())),
                    "Every previously alive agent must emit a terminal or continuing transition.",
                )
                self.assertGreaterEqual(env.last_time, prev_time)
                prev_time = env.last_time

                _validate_global_obs(self, env.last_global_obs, f"step[{step_idx}].last_global_obs")
                active_after = set(env.agents)
                for uid in next_obs:
                    _validate_obs_vector(self, next_obs[uid], f"step[{step_idx}].obs[{uid}]")
                    rew = rewards[uid]
                    self.assertIsInstance(rew, float)
                    self.assertTrue(math.isfinite(rew), f"Non-finite reward for {uid} at step {step_idx}: {rew}")
                    self.assertIsInstance(terms[uid], bool)
                    self.assertIsInstance(truncs[uid], bool)
                    self.assertFalse(
                        terms[uid] and truncs[uid],
                        f"Agent {uid} cannot be both terminated and truncated at step {step_idx}",
                    )
                    if (not step_infos[uid]["alive"]) or terms[uid] or truncs[uid]:
                        self.assertNotIn(
                            uid,
                            active_after,
                            f"Dead/terminated agent {uid} was not dropped from env.agents at step {step_idx}",
                        )
                        dead_events += 1
                    else:
                        self.assertIn(uid, active_after)

            self.assertEqual(
                actions_exercised,
                set(range(ACT_DIM)),
                f"Expected all actions 0..{ACT_DIM - 1} exercised, got {sorted(actions_exercised)}",
            )

            # Verify all 4 hero strategies reset and step cleanly with finite outputs.
            for idx, strategy in enumerate(HERO_STRATEGIES):
                s_obs, s_infos = env.reset(
                    seed=200 + idx,
                    options={"hero_strategy": strategy, "order_cadence": 0.4},
                )
                self.assertEqual(env.active_hero_strategy, strategy)
                self.assertGreater(len(s_obs), 0, f"Strategy {strategy} returned empty obs on reset")
                _validate_global_obs(self, env.last_global_obs, f"{strategy}.reset.global_obs")
                for uid, vec in s_obs.items():
                    _validate_obs_vector(self, vec, f"{strategy}.reset.obs[{uid}]")
                    self.assertEqual(s_infos[uid]["hero_strategy"], strategy)

                # Run several combat steps to verify dead-agent pruning under live damage as well.
                steps_for_strategy = 15 if strategy == "aggressive_focus" else 4
                for s_step in range(steps_for_strategy):
                    if not env.agents:
                        break
                    s_acts = {
                        uid: (s_step + a_i) % ACT_DIM
                        for a_i, uid in enumerate(env.agents)
                    }
                    n_obs, n_rew, n_term, n_trunc, n_info = env.step(s_acts)
                    _validate_global_obs(self, env.last_global_obs, f"{strategy}.step[{s_step}].global_obs")
                    active_now = set(env.agents)
                    for uid in n_obs:
                        _validate_obs_vector(self, n_obs[uid], f"{strategy}.step[{s_step}].obs[{uid}]")
                        self.assertTrue(math.isfinite(n_rew[uid]))
                        if (not n_info[uid]["alive"]) or n_term[uid] or n_trunc[uid]:
                            self.assertNotIn(
                                uid,
                                active_now,
                                f"{strategy}: dead agent {uid} remained in env.agents",
                            )
                            dead_events += 1
        finally:
            env.close()

    def test_gym_env_contract(self) -> None:
        """Gymnasium wrapper satisfies Dict obs/mask/global bounds, action checks, and reset determinism."""
        env = WinterCoopHordeGymEnv(
            max_agents=20,
            scenario="trolls",
            hero_strategy="balanced",
            order_cadence=0.2,
            domain_rand=False,
            max_time=60.0,
        )
        try:
            obs1, info1 = env.reset(seed=101)
            obs2, info2 = env.reset(seed=101)
            np.testing.assert_allclose(obs1["obs"], obs2["obs"], atol=1e-6)
            np.testing.assert_array_equal(obs1["action_mask"], obs2["action_mask"])
            np.testing.assert_allclose(obs1["global_obs"], obs2["global_obs"], atol=1e-6)
            self.assertEqual(info1["active_agents"], info2["active_agents"])

            def _check_packed(packed: dict[str, np.ndarray], info: dict[str, Any], label: str) -> None:
                self.assertEqual(set(packed.keys()), {"obs", "action_mask", "global_obs"})
                self.assertTrue(
                    env.observation_space.contains(packed),
                    f"{label} failed observation_space.contains()",
                )
                obs_mat = packed["obs"]
                mask = packed["action_mask"]
                gvec = packed["global_obs"]
                self.assertEqual(obs_mat.shape, (20, OBS_DIM))
                self.assertEqual(obs_mat.dtype, np.float32)
                self.assertTrue(np.all(np.isfinite(obs_mat)))
                self.assertEqual(mask.shape, (20,))
                self.assertEqual(mask.dtype, np.float32)
                self.assertTrue(np.all(np.isfinite(mask)))
                _validate_global_obs(self, gvec, f"{label}.global_obs")

                slot_map = info["slot_map"]
                active_agents = info["active_agents"]
                overflow_agents = info["overflow_agents"]
                self.assertEqual(len(slot_map), 20)
                occupied_ids = [uid for uid in slot_map if uid is not None]
                self.assertEqual(len(occupied_ids), len(set(occupied_ids)), f"{label}: duplicate slot IDs")
                for slot in range(20):
                    mval = float(mask[slot])
                    self.assertIn(mval, (0.0, 1.0), f"{label}: non-binary mask[{slot}]={mval}")
                    if mval == 1.0:
                        self.assertIsNotNone(slot_map[slot])
                        _validate_obs_vector(self, obs_mat[slot], f"{label}.obs[{slot}]")
                    else:
                        self.assertIsNone(slot_map[slot])
                        self.assertTrue(
                            bool(np.all(obs_mat[slot] == 0.0)),
                            f"{label}: masked-out slot {slot} must be zeroed",
                        )
                self.assertEqual(
                    int(np.sum(mask)) + len(overflow_agents),
                    len(active_agents),
                    f"{label}: slot mask + overflow mismatch with active_agents",
                )

            _check_packed(obs1, info1, "reset")
            self.assertGreater(int(np.sum(obs1["action_mask"])), 0, "Expected active units on reset")

            # Negative boundary check: wrong action vector length fails fast.
            with self.assertRaises(ValueError):
                env.step(np.zeros((19,), dtype=np.int64))

            for step_idx in range(5):
                action = np.array([(step_idx + slot) % ACT_DIM for slot in range(20)], dtype=np.int64)
                self.assertTrue(env.action_space.contains(action))
                next_obs, reward, terminated, truncated, info = env.step(action)
                _check_packed(next_obs, info, f"step[{step_idx}]")
                self.assertIsInstance(reward, float)
                self.assertTrue(math.isfinite(reward), f"step[{step_idx}]: non-finite scalar reward {reward}")
                self.assertIsInstance(terminated, bool)
                self.assertIsInstance(truncated, bool)
                self.assertFalse(terminated and truncated)
        finally:
            env.close()

    def test_lua_policy_export_parity_and_execution(self) -> None:
        """Exported pure-Lua policy matches PyTorch logits (<1e-5, 100% argmax) and runs in rl_worker."""
        if not BEST_CHECKPOINT_PT.is_file() or not EXPORTED_POLICY_LUA.is_file():
            self.skipTest(
                f"Skipping parity/execution check; missing {BEST_CHECKPOINT_PT.name} "
                f"or {EXPORTED_POLICY_LUA.name}"
            )

        import torch
        from export_policy_lua import build_actor_module_from_state_dict, verify_python_lua_parity

        ckpt = torch.load(BEST_CHECKPOINT_PT, map_location="cpu", weights_only=True)
        self.assertIsInstance(ckpt, dict)
        actor_sd = dict(ckpt.get("actor_state_dict", ckpt.get("actor", ckpt.get("state_dict", ckpt))))
        for norm_key in ("obs_mean", "obs_std", "norm_mean", "norm_std"):
            if norm_key in ckpt and norm_key not in actor_sd:
                actor_sd[norm_key] = ckpt[norm_key]

        actor_module, obs_mean, obs_std = build_actor_module_from_state_dict(actor_sd)
        parity = verify_python_lua_parity(
            actor_module,
            EXPORTED_POLICY_LUA,
            num_samples=200,
            atol=1e-5,
            obs_mean=obs_mean,
            obs_std=obs_std,
        )
        self.assertTrue(parity["passed"], f"Parity check did not pass: {parity}")
        self.assertLess(float(parity["max_abs_diff"]), 1e-5)
        self.assertEqual(float(parity["argmax_agreement"]), 1.0)
        self.assertEqual(int(parity["argmax_matches"]), 200)

        # Black-box check that exported module is pure Lua 5.1 (no FFI / OS / I/O).
        lua_src = EXPORTED_POLICY_LUA.read_text(encoding="utf-8")
        for forbidden in ("require(\"ffi\")", "require('ffi')", "io.open", "os.execute", "os.exit"):
            self.assertNotIn(forbidden, lua_src, f"Forbidden construct {forbidden!r} in exported Lua policy")

        with LuaJITWorker(RL_WORKER_LUA, workdir=WORKTREE_ROOT, request_timeout=90.0) as worker:
            # Verify multi-step lua_policy loads policy file exactly once (no reload-per-step) and has 0 runtime errors.
            r_init = worker.reset(
                seed=123,
                scenario="trolls",
                hero_strategy="balanced",
                domain_rand=False,
                order_cadence=0.2,
                max_time=45.0,
                policy_mode="lua_policy",
                policy_path=str(EXPORTED_POLICY_LUA),
            )
            self.assertIs(r_init.get("ok"), True)
            self.assertIs(r_init.get("metrics", {}).get("policy_loaded"), True)
            for _ in range(8):
                r_step = worker.step({}, mode="lua_policy")
                self.assertIs(r_step.get("ok"), True)
                self.assertEqual(int(r_step.get("metrics", {}).get("runtime_error_count", 0)), 0)
                if r_step.get("done"):
                    break
            self.assertEqual(
                int(r_step.get("metrics", {}).get("policy_load_count", 0)),
                1,
                f"Expected lua_policy loaded once, got {r_step.get('metrics', {}).get('policy_load_count')}",
            )

            resp = worker.eval_policy(
                policy_path=EXPORTED_POLICY_LUA,
                policy_mode="lua_policy",
                scenario="trolls",
                hero_strategy="balanced",
                seed=123,
                domain_rand=False,
                order_cadence=0.2,
                max_time=45.0,
            )
        self.assertIs(resp.get("ok"), True, f"eval_policy returned ok!=True: {resp}")
        summary = resp.get("summary")
        metrics = resp.get("metrics")
        self.assertIsInstance(summary, dict)
        self.assertIsInstance(metrics, dict)
        self.assertIs(summary.get("policy_loaded"), True, f"policy_loaded must be True: {summary}")
        self.assertEqual(summary.get("policy_mode"), "lua_policy")
        self.assertGreater(int(metrics.get("decisions", 0)), 0, "Expected non-zero policy decisions")
        for key in _REQUIRED_POLICY_METRICS:
            self.assertIn(key, metrics, f"Missing metric {key!r} in eval_policy response")
            val = float(metrics[key])
            self.assertTrue(math.isfinite(val), f"Non-finite eval metric {key}={val!r}")
        for rate_key in _BEHAVIORAL_RATE_KEYS:
            val = float(metrics[rate_key])
            self.assertGreaterEqual(val, 0.0, f"{rate_key} < 0: {val}")
            self.assertLessEqual(val, 1.0001, f"{rate_key} > 1: {val}")

    def test_eval_artifacts_exist_and_valid(self) -> None:
        """Present trace, training metrics, and evaluation report artifacts obey schema with finite numbers."""
        present = [
            p for p in (DEMO_TRACE_JSON, TRAINING_METRICS_JSON, EVAL_REPORT_JSON) if p.is_file()
        ]
        if not present:
            self.skipTest("No simulation artifacts exist yet in simulation/artifacts/.")

        if DEMO_TRACE_JSON.is_file():
            with self.subTest(artifact=DEMO_TRACE_JSON.name):
                trace = _load_strict_json(DEMO_TRACE_JSON)
                self.assertIsInstance(trace, dict)
                _assert_all_numbers_finite(self, trace, "demo_run_trace")
                for key in ("meta", "summary", "frames"):
                    self.assertIn(key, trace, f"demo_run_trace missing {key!r}")
                meta = trace["meta"]
                summary = trace["summary"]
                frames = trace["frames"]
                self.assertIn("arena", meta)
                self.assertEqual(meta["arena"].get("court_half"), 1920)
                self.assertEqual(meta["arena"].get("curb_half"), 2160)
                self.assertEqual(meta["arena"].get("court_limit"), 1720)
                self.assertRegex(str(summary.get("replay_hash", "")), _HEX16_RE)
                self.assertGreater(float(summary.get("duration_s", 0.0)), 0.0)
                self.assertGreater(int(summary.get("total_ticks", 0)), 0)
                self.assertNotEqual(summary.get("outcome"), "SOFTLOCK_HANG")
                self.assertIsInstance(frames, list)
                self.assertGreater(len(frames), 0, "demo_run_trace frames must be non-empty")
                stages_seen: set[str] = set()
                prev_t = -1.0
                for idx, frame in enumerate(frames):
                    self.assertIsInstance(frame, dict)
                    for fkey in ("t", "stage", "director", "units"):
                        self.assertIn(fkey, frame, f"frame[{idx}] missing {fkey!r}")
                    cur_t = float(frame["t"])
                    self.assertGreaterEqual(cur_t, prev_t, f"frame[{idx}] timestamp went backwards")
                    prev_t = cur_t
                    stages_seen.add(str(frame["stage"]))
                self.assertIn("trolls", stages_seen, f"Missing 'trolls' stage frames: {sorted(stages_seen)}")
                self.assertIn("ogre_duo", stages_seen, f"Missing 'ogre_duo' stage frames: {sorted(stages_seen)}")

        if TRAINING_METRICS_JSON.is_file():
            with self.subTest(artifact=TRAINING_METRICS_JSON.name):
                tm = _load_strict_json(TRAINING_METRICS_JSON)
                self.assertIsInstance(tm, dict)
                _assert_all_numbers_finite(self, tm, "training_metrics")
                for key in ("config", "summary", "history", "eval_history"):
                    self.assertIn(key, tm, f"training_metrics missing {key!r}")
                self.assertGreater(float(tm["summary"].get("wall_time_s", 0.0)), 0.0)
                self.assertGreater(int(tm["summary"].get("total_env_steps", 0)), 0)
                self.assertGreater(int(tm["summary"].get("total_agent_transitions", 0)), 0)
                self.assertIsInstance(tm["history"], list)
                self.assertGreater(len(tm["history"]), 0)
                self.assertIsInstance(tm["eval_history"], list)
                self.assertGreater(len(tm["eval_history"]), 0)

        if EVAL_REPORT_JSON.is_file():
            with self.subTest(artifact=EVAL_REPORT_JSON.name):
                rep = _load_strict_json(EVAL_REPORT_JSON)
                self.assertIsInstance(rep, dict)
                _assert_all_numbers_finite(self, rep, "evaluation_report")
                for key in ("config", "policies", "paired_deltas_vs_baseline", "throughput_benchmark", "warnings"):
                    self.assertIn(key, rep, f"evaluation_report missing {key!r}")
                policies = rep["policies"]
                self.assertIsInstance(policies, dict)
                self.assertIn("baseline", policies, "evaluation_report must include baseline policy")
                for p_name, p_data in policies.items():
                    for regime in ("nominal", "stress"):
                        self.assertIn(regime, p_data, f"policy {p_name} missing regime {regime}")
                        r_summary = p_data[regime]["summary"]
                        r_episodes = p_data[regime]["episodes"]
                        self.assertGreater(int(r_summary.get("num_episodes", 0)), 0)
                        self.assertIsInstance(r_episodes, list)
                        self.assertGreater(len(r_episodes), 0)
                        self.assertIn("tactical_score", r_summary)
                        self.assertIn("mean_step_reward", r_summary)
                    self.assertIn("sim_to_real", p_data)

                if TRAINING_METRICS_JSON.is_file():
                    tm_val_seeds = set(_load_strict_json(TRAINING_METRICS_JSON).get("config", {}).get("eval_seeds", []))
                    rep_test_seeds = set(rep.get("config", {}).get("eval_seeds", []))
                    self.assertGreater(len(tm_val_seeds), 0, "training_metrics eval_seeds must be non-empty")
                    self.assertGreater(len(rep_test_seeds), 0, "evaluation_report eval_seeds must be non-empty")
                    overlap = sorted(tm_val_seeds & rep_test_seeds)
                    self.assertEqual(
                        overlap,
                        [],
                        f"Final test seeds overlap with validation/model-selection seeds: {overlap}",
                    )

    def test_stage4_hero_export_parity_and_execution(self) -> None:
        """Stage 4 hero actor + gift draft Lua export matches PyTorch (<1e-5, 100%) and runs in rl_worker."""
        if not HERO_BEST_CHECKPOINT_PT.is_file() or not EXPORTED_HERO_POLICY_LUA.is_file():
            self.skipTest(
                f"Skipping Stage 4 hero parity check; missing {HERO_BEST_CHECKPOINT_PT.name} "
                f"or {EXPORTED_HERO_POLICY_LUA.name}"
            )

        import torch
        from train_heroes_mappo import (
            GiftDraftNet,
            HeroActor,
            load_hero_checkpoint,
            verify_hero_python_lua_parity,
        )

        ckpt = torch.load(HERO_BEST_CHECKPOINT_PT, map_location="cpu", weights_only=True)
        self.assertIsInstance(ckpt, dict)
        self.assertIn("actor_state_dict", ckpt)
        self.assertIn("draft_state_dict", ckpt)
        actor_sd = ckpt["actor_state_dict"]
        draft_sd = ckpt["draft_state_dict"]
        self.assertEqual(int(actor_sd["net.0.weight"].shape[1]), HERO_OBS_DIM)
        self.assertEqual(int(actor_sd["net.4.weight"].shape[0]), HERO_ACT_DIM)
        self.assertEqual(int(draft_sd["net.0.weight"].shape[1]), HERO_DRAFT_FEAT_DIM)

        h1 = int(actor_sd["net.0.weight"].shape[0])
        h2 = int(actor_sd["net.2.weight"].shape[0])
        dh = int(draft_sd["net.0.weight"].shape[0])
        actor = HeroActor(obs_dim=HERO_OBS_DIM, act_dim=HERO_ACT_DIM, hidden=(h1, h2))
        draft_net = GiftDraftNet(feat_dim=HERO_DRAFT_FEAT_DIM, hidden=dh)
        load_hero_checkpoint(HERO_BEST_CHECKPOINT_PT, actor=actor, draft_net=draft_net)

        parity = verify_hero_python_lua_parity(
            actor,
            draft_net,
            EXPORTED_HERO_POLICY_LUA,
            num_samples=200,
            atol=1e-5,
        )
        self.assertIs(parity["passed"], True, f"Hero parity check did not pass: {parity}")
        self.assertLess(float(parity["max_abs_diff"]), 1e-5)
        self.assertLess(float(parity["draft_max_abs_diff"]), 1e-5)
        self.assertEqual(float(parity["argmax_agreement"]), 1.0)
        self.assertEqual(int(parity["argmax_matches"]), 200)
        self.assertEqual(float(parity["draft_argmax_agreement"]), 1.0)
        self.assertEqual(int(parity["draft_argmax_matches"]), 200)

        # Pure-Lua hygiene check (ignore Lua comments starting with '--').
        lua_src = EXPORTED_HERO_POLICY_LUA.read_text(encoding="utf-8")
        lua_code = "\n".join(re.sub(r"--.*$", "", line) for line in lua_src.splitlines())
        for forbidden in ('require("ffi")', "require('ffi')", "io.open", "os.execute", "os.exit"):
            self.assertNotIn(
                forbidden,
                lua_code,
                f"Forbidden construct {forbidden!r} in exported Lua hero policy",
            )
        self.assertIsNone(
            re.search(r"\bffi\b", lua_code),
            "Forbidden 'ffi' reference in exported Lua hero policy code",
        )

        with LuaJITWorker(RL_WORKER_LUA, workdir=WORKTREE_ROOT, request_timeout=90.0) as worker:
            r_init = worker.reset(
                seed=123,
                train_side="heroes",
                team_preset="v2_core",
                gift_mode="draft",
                hero_policy_mode="lua_policy",
                hero_policy_path=str(EXPORTED_HERO_POLICY_LUA),
                scenario="trolls",
                hero_strategy="balanced",
                domain_rand=False,
                order_cadence=0.2,
                max_time=45.0,
            )
            self.assertIs(r_init.get("ok"), True, f"Hero reset failed: {r_init}")
            self.assertIs(
                r_init.get("metrics", {}).get("policy_loaded"),
                True,
                f"Expected hero lua_policy loaded on reset: {r_init.get('metrics')}",
            )
            self.assertGreaterEqual(
                int(r_init.get("metrics", {}).get("gift_draft_count", 0)),
                1,
                "Expected Stage 1 gift draft event(s) during reset with gift_mode='draft'",
            )
            _validate_hero_global_obs(self, r_init.get("global_obs"), "hero.reset.global_obs")
            init_agents = r_init.get("agents")
            self.assertIsInstance(init_agents, dict)
            self.assertEqual(len(init_agents), 4, f"Expected 4 v2_core heroes, got {list(init_agents.keys())}")
            for hid, entry in init_agents.items():
                self.assertIsInstance(entry, dict)
                _validate_hero_obs_vector(self, entry.get("obs"), f"hero.reset.obs[{hid}]")

            last_step: dict[str, Any] = r_init
            steps_run = 0
            for step_idx in range(6):
                r_step = worker.step({}, mode="lua_policy")
                steps_run += 1
                self.assertIs(r_step.get("ok"), True, f"Hero step {step_idx} failed: {r_step}")
                self.assertEqual(
                    int(r_step.get("metrics", {}).get("runtime_error_count", -1)),
                    0,
                    f"Runtime errors at hero step {step_idx}: {r_step.get('metrics')}",
                )
                _validate_hero_global_obs(self, r_step.get("global_obs"), f"hero.step[{step_idx}].global_obs")
                step_agents = r_step.get("agents")
                self.assertIsInstance(step_agents, dict)
                self.assertGreater(len(step_agents), 0, f"Empty hero agents at step {step_idx}")
                for hid, entry in step_agents.items():
                    self.assertIsInstance(entry, dict)
                    _validate_hero_obs_vector(self, entry.get("obs"), f"hero.step[{step_idx}].obs[{hid}]")
                    self.assertIn("reward", entry, f"Missing reward for {hid} at step {step_idx}")
                    rew = entry["reward"]
                    self.assertFalse(isinstance(rew, bool), f"Bool reward for {hid} at step {step_idx}")
                    self.assertIsInstance(rew, (int, float), f"Non-numeric reward for {hid} at step {step_idx}")
                    self.assertTrue(
                        math.isfinite(float(rew)),
                        f"Non-finite reward for {hid} at step {step_idx}: {rew!r}",
                    )
                last_step = r_step
                if r_step.get("done"):
                    break

            self.assertGreaterEqual(steps_run, 1)
            self.assertEqual(
                int(last_step.get("metrics", {}).get("policy_load_count", 0)),
                1,
                f"Expected hero lua_policy loaded once, got {last_step.get('metrics', {}).get('policy_load_count')}",
            )

    def test_stage4_coevolution_parity_and_disjoint_seeds(self) -> None:
        """Stage 4 coevolution report obeys finite JSON, step_sync parity, disjoint seeds, and 0 errors."""
        if not COEVOLUTION_REPORT_JSON.is_file():
            self.skipTest(f"Skipping coevolution report check; {COEVOLUTION_REPORT_JSON} does not exist yet.")

        rep = _load_strict_json(COEVOLUTION_REPORT_JSON)
        self.assertIsInstance(rep, dict)
        _assert_all_numbers_finite(self, rep, "coevolution_report")

        parity = rep.get("step_sync_behavioral_parity")
        self.assertIsInstance(parity, dict, "Missing step_sync_behavioral_parity block")
        self.assertIsNotNone(
            rep.get("train_gen2_horde"),
            "coevolution_report.train_gen2_horde must be populated (not a --skip-train run)",
        )
        self.assertIs(
            parity.get("exact_behavioral_parity"),
            True,
            f"step_sync exact_behavioral_parity must be True: {parity}",
        )
        self.assertIn("step_sync_mean_reward_diff", parity)
        rew_diff = float(parity["step_sync_mean_reward_diff"])
        self.assertGreaterEqual(rew_diff, 0.0)
        self.assertLess(rew_diff, 1e-6, f"step_sync_mean_reward_diff too large: {rew_diff}")
        horde_cases = parity.get("horde_cases") or []
        self.assertGreaterEqual(len(horde_cases), 2, "Expected multi-seed horde_cases in step_sync_behavioral_parity")
        for hc in horde_cases:
            self.assertIs(hc.get("hash_match"), True, f"Horde step_sync hash mismatch: {hc}")
            self.assertIs(hc.get("exact_match"), True, f"Horde step_sync exact mismatch: {hc}")
        hero_sync = parity.get("hero_step_sync")
        if hero_sync is not None:
            self.assertIs(hero_sync.get("hash_match"), True, f"Hero step_sync hash mismatch: {hero_sync}")
            self.assertIs(hero_sync.get("exact_match"), True, f"Hero step_sync exact mismatch: {hero_sync}")

        raw_unseen = rep.get("unseen_seeds")
        self.assertIsInstance(raw_unseen, list, "coevolution_report.unseen_seeds must be a list")
        unseen_seeds = _parse_seed_set(raw_unseen)
        self.assertEqual(
            unseen_seeds,
            set(range(5200, 5208)),
            f"Expected unseen_seeds 5200..5207, got {sorted(unseen_seeds)}",
        )
        eval_rep_path = SIM_DIR / "artifacts" / "evaluation_report.json"
        if eval_rep_path.is_file():
            ev_rep = _load_strict_json(eval_rep_path)
            stage3_seeds = _parse_seed_set(ev_rep.get("unseen_seeds") or [])
            self.assertEqual(
                sorted(unseen_seeds & stage3_seeds),
                [],
                f"Stage 4 unseen_seeds overlap Stage 3 evaluation_report seeds: {sorted(unseen_seeds & stage3_seeds)}",
            )
        for metrics_path in (TRAINING_METRICS_JSON, HERO_TRAINING_METRICS_JSON):
            if metrics_path.is_file():
                with self.subTest(disjoint_from=metrics_path.name):
                    m_data = _load_strict_json(metrics_path)
                    raw_eval_seeds = m_data.get("config", {}).get("eval_seeds")
                    self.assertIsNotNone(raw_eval_seeds, f"{metrics_path.name} missing config.eval_seeds")
                    eval_seeds = _parse_seed_set(raw_eval_seeds)
                    self.assertGreater(len(eval_seeds), 0, f"{metrics_path.name} eval_seeds must be non-empty")
                    overlap = sorted(unseen_seeds & eval_seeds)
                    self.assertEqual(
                        overlap,
                        [],
                        f"unseen_seeds overlap with {metrics_path.name} eval_seeds: {overlap}",
                    )

        hero_eval = rep.get("hero_evaluation")
        self.assertIsInstance(hero_eval, dict)
        self.assertGreater(len(hero_eval), 0, "hero_evaluation must be non-empty")
        for mode_name, block in hero_eval.items():
            self.assertIsInstance(block, dict, f"hero_evaluation[{mode_name}] must be a dict")
            self.assertIn("action_distribution", block, f"hero_evaluation[{mode_name}] missing action_distribution")
            self.assertIn("runtime_errors", block, f"hero_evaluation[{mode_name}] missing runtime_errors")
            self.assertEqual(
                int(block["runtime_errors"]),
                0,
                f"Non-zero runtime_errors in hero_evaluation[{mode_name}]: {block['runtime_errors']}",
            )

        horde_eval = rep.get("horde_evaluation")
        self.assertIsInstance(horde_eval, dict)
        self.assertGreater(len(horde_eval), 0, "horde_evaluation must be non-empty")
        for gen_name, gen_data in horde_eval.items():
            self.assertIsInstance(gen_data, dict, f"horde_evaluation[{gen_name}] must be a dict")
            for regime in ("nominal", "physics_perturbed"):
                self.assertIn(regime, gen_data, f"horde_evaluation[{gen_name}] missing regime {regime!r}")
                r_block = gen_data[regime]
                self.assertIsInstance(r_block, dict)
                self.assertIn(
                    "runtime_errors",
                    r_block,
                    f"horde_evaluation[{gen_name}][{regime}] missing runtime_errors",
                )
                self.assertEqual(
                    int(r_block["runtime_errors"]),
                    0,
                    f"Non-zero runtime_errors in horde_evaluation[{gen_name}][{regime}]: {r_block['runtime_errors']}",
                )
            for extra_key, extra_val in gen_data.items():
                if extra_key not in ("nominal", "physics_perturbed") and isinstance(extra_val, dict):
                    if "runtime_errors" in extra_val:
                        self.assertEqual(
                            int(extra_val["runtime_errors"]),
                            0,
                            f"Non-zero runtime_errors in horde_evaluation[{gen_name}][{extra_key}]",
                        )

    def test_stage4_lab_server_security_and_portable_bundle(self) -> None:
        """lab_server enforces catalog & whitelist security; portable ZIP is self-contained and offline."""
        import lab_server

        catalog = lab_server.build_catalog()
        self.assertEqual(len(catalog["heroes"]), 18, f"Expected 18 heroes, got {catalog['heroes']}")
        self.assertEqual(len(catalog["team_presets"]), 5, f"Expected 5 presets, got {list(catalog['team_presets'].keys())}")
        self.assertEqual(len(catalog["encounters"]), 9, f"Expected 9 encounters, got {catalog['encounters']}")
        self.assertEqual(len(catalog["bosses"]), 8, f"Expected 8 bosses, got {catalog['bosses']}")

        valid = lab_server.validate_experiment_request(
            {
                "team_preset": "v2_core",
                "gift_mode": "draft",
                "campaign": True,
                "full_campaign": True,
                "seed": 42,
                "hero_strategy": "balanced",
                "order_cadence": 0.2,
            }
        )
        self.assertEqual(valid["team_preset"], "v2_core")
        self.assertEqual(valid["gift_mode"], "draft")
        self.assertIs(valid["campaign"], True)
        self.assertIs(valid["full_campaign"], True)
        self.assertEqual(len(valid["heroes"]), 4)
        self.assertEqual(len(set(valid["heroes"])), 4)
        self.assertAlmostEqual(float(valid["order_cadence"]), 0.2, places=6)

        invalid_requests = {
            "unknown_hero": {"heroes": ["sven", "drow_ranger", "wisp", "invoker"]},
            "duplicate_heroes": {"heroes": ["sven", "sven", "drow_ranger", "wisp"]},
            "horde_path_traversal": {"horde_policy": "../evil.lua"},
            "hero_path_traversal": {"hero_policy": "../evil.lua"},
            "non_whitelisted_scenario": {"scenario": "roshan_pit; rm -rf /"},
            "nan_cadence": {"order_cadence": float("nan")},
            "inf_cadence": {"order_cadence": float("inf")},
        }
        for case_name, bad_payload in invalid_requests.items():
            with self.subTest(rejected_case=case_name):
                with self.assertRaises(lab_server.LabValidationError):
                    lab_server.validate_experiment_request(bad_payload)

        if PORTABLE_VIEWER_ZIP.is_file():
            with self.subTest(artifact=PORTABLE_VIEWER_ZIP.name):
                with zipfile.ZipFile(PORTABLE_VIEWER_ZIP, "r") as zf:
                    names = set(zf.namelist())
                    for required in ("index.html", "portable_data.js", "VIEWER_README.txt"):
                        self.assertIn(required, names, f"Portable ZIP missing {required!r}")
                    trace_files = [n for n in names if n.startswith("traces/") and n.endswith(".json")]
                    self.assertGreaterEqual(
                        len(trace_files),
                        2,
                        f"Expected at least 2 traces/*.json files, got {sorted(trace_files)}",
                    )
                    portable_js = zf.read("portable_data.js").decode("utf-8")
                    self.assertTrue(
                        portable_js.startswith("window.WC_PORTABLE_BUNDLE ="),
                        "portable_data.js must start with window.WC_PORTABLE_BUNDLE =",
                    )
                    self.assertIn("WC_PORTABLE_BUNDLE", portable_js)
                    self.assertNotIn(
                        "http://",
                        portable_js,
                        "portable_data.js must not contain http:// external references",
                    )
                    self.assertNotIn(
                        "https://",
                        portable_js,
                        "portable_data.js must not contain https:// external references",
                    )
                    self.assertIsNone(
                        re.search(r"<script[^>]+src=[\"']https?://", portable_js, re.IGNORECASE),
                        "portable_data.js must not contain external script tags",
                    )
                    index_html = zf.read("index.html").decode("utf-8")
                    self.assertIsNone(
                        re.search(r"<script[^>]+src=[\"']https?://", index_html, re.IGNORECASE),
                        "Bundled index.html must not contain external http(s) script tags",
                    )

    def test_stage4_gift_draft_release_rules_and_http_security(self) -> None:
        """Black-box check of 3x3 gift draft release guardrails and lab_server HTTP security."""
        import threading
        import urllib.error
        import urllib.request
        import lab_server

        # 1. Verify 3x3 GiftDraft release rules directly in LuaJIT
        luajit_exe = str(discover_luajit_exe())
        lua_check = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local Runtime=require('wc_runtime');"
            "local GiftDraft=require('gift_draft');"
            "local rt=Runtime.create({repoRoot='.',seed=42,teamPreset='v2_core',giftMode='draft'});"
            "for pid=0,3 do "
            "  local m=rt.heroGifts[pid];"
            "  for s=1,4 do assert(m.on[s]==0, 'pre-draft personal gift must be 0') end;"
            "  local h=rt.team[pid];"
            "  assert(not h:FindAbilityByName('wc_sven_storm_bolt'), 'no free wc_* before draft');"
            "  assert(not h:FindAbilityByName('wc_link'), 'no free wc_link before draft');"
            "end;"
            "for stg=1,3 do "
            "  for pid=0,3 do "
            "    local opts=GiftDraft.generateOffer(rt, pid, stg);"
            "    assert(#opts==3, 'must offer 3 options');"
            "    local seen={};"
            "    for _,o in ipairs(opts) do "
            "      local k=tostring(o.kind)..':'..tostring(o.id);"
            "      assert(not seen[k], 'duplicate draft option '..k); seen[k]=true;"
            "    end;"
            "    local res=GiftDraft.applyChoice(rt, pid, opts, 1, stg);"
            "    assert(res and res.type=='gift_draft', 'applyChoice failed');"
            "  end;"
            "end;"
            "for pid=0,3 do "
            "  local m=rt.heroGifts[pid]; local p=0;"
            "  for s=1,4 do if m.on[s]==1 then p=p+1 end end;"
            "  local c=#(rt.modules.CommonGifts.listActive(pid) or {});"
            "  assert(p<=2, 'max 2 personal violated: '..p);"
            "  assert(p+c<=3, 'max 3 total violated: '..(p+c));"
            "end;"
            "print('GIFT_DRAFT_RULES_OK')"
        )
        proc = _run_subprocess([luajit_exe, "-e", lua_check], cwd=WORKTREE_ROOT, timeout=30.0)
        self.assertEqual(proc.returncode, 0, f"GiftDraft Lua check failed:\n{proc.stderr}\n{proc.stdout}")
        self.assertIn("GIFT_DRAFT_RULES_OK", proc.stdout)

        # 2. Verify live HTTP static allowlist + CSRF Origin / Content-Type guards on lab_server
        srv = lab_server.create_server("127.0.0.1", 0)
        port = srv.server_address[1]
        t = threading.Thread(target=srv.serve_forever, daemon=True)
        t.start()
        try:
            base_url = f"http://127.0.0.1:{port}"
            for forbidden_path in (
                "/python/lab_server.py",
                "/lua/wc_runtime.lua",
                "/artifacts/hero_policy_checkpoint.pt",
            ):
                with self.subTest(blocked_static=forbidden_path):
                    with self.assertRaises(urllib.error.HTTPError) as ctx:
                        urllib.request.urlopen(base_url + forbidden_path, timeout=5)
                    self.assertEqual(ctx.exception.code, 404)

            # Cross-origin POST must be rejected (403)
            req_csrf = urllib.request.Request(
                base_url + "/api/run_experiment",
                data=b'{"seed":42}',
                headers={"Content-Type": "application/json", "Origin": "https://evil.example"},
                method="POST",
            )
            with self.assertRaises(urllib.error.HTTPError) as ctx:
                urllib.request.urlopen(req_csrf, timeout=5)
            self.assertEqual(ctx.exception.code, 403)

            # text/plain simple POST must be rejected (415)
            req_ct = urllib.request.Request(
                base_url + "/api/run_experiment",
                data=b'{"seed":42}',
                headers={"Content-Type": "text/plain"},
                method="POST",
            )
            with self.assertRaises(urllib.error.HTTPError) as ctx:
                urllib.request.urlopen(req_ct, timeout=5)
            self.assertEqual(ctx.exception.code, 415)
        finally:
            srv.shutdown()
            srv.server_close()
            t.join(timeout=5)

    def test_stage5_full_campaign_economy_and_all_scenarios(self) -> None:
        """Stage 5 black-box check: all 17 encounters/bosses, Evacuation, Duels, Economy/NPCs, full Act I-III run."""
        luajit_exe = str(discover_luajit_exe())

        # 1. All 9 encounters + all 8 bosses must boot and execute live combat with 0 runtime errors (real runtimeErrors field!)
        lua_all17 = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local Runtime=require('wc_runtime');"
            "local rt=Runtime.create({repoRoot='.',seed=901,teamPreset='v2_core',giftMode='draft',trollsDuration=12});"
            "local Bots=require('hero_bots');"
            "local scens={'trolls','forest','bears','mechanical','wolf','ghost','stone','winged','meepo',"
            "'ogre_duo','treant','enigma','razor','jakiro','aa','et','mirror_copies'};"
            "for i,sc in ipairs(scens) do "
            "  if i>1 then rt:reset({seed=900+i,teamPreset='v2_core',giftMode='draft',trollsDuration=12}) end;"
            "  assert(rt:startEncounter(sc), 'startEncounter failed: '..sc);"
            "  local bots=Bots.new({strategy='balanced',orderInterval=0.2});"
            "  for step=1,80 do rt:tick(0.1); bots:step(rt, 0.1) end;"
            "  local st=rt.adapter.getStats();"
            "  assert(type(st.runtimeErrors)=='number' and st.runtimeErrors==0, 'runtimeErrors in '..sc..': '..tostring(st.runtimeErrors));"
            "end;"
            "print('ALL_17_SCENARIOS_OK')"
        )
        p17 = _run_subprocess([luajit_exe, "-e", lua_all17], cwd=WORKTREE_ROOT, timeout=120.0)
        self.assertEqual(p17.returncode, 0, f"All-17 scenarios check failed:\n{p17.stderr}\n{p17.stdout}")
        self.assertIn("ALL_17_SCENARIOS_OK", p17.stdout)

        # 1b. All 5 team presets (covering all 18/18 active beta heroes!) boot, run 3x3 gift draft, and execute live combat with 0 runtimeErrors
        lua_all18 = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local Runtime=require('wc_runtime');"
            "local GiftDraft=require('gift_draft');"
            "local presets={'v1_classic','v2_core','v3_magic_summon','v4_control_burst','v5_skirmish'};"
            "local seen={};"
            "local rt=nil; local Bridge=nil;"
            "for i,pr in ipairs(presets) do "
            "  if i==1 then rt=Runtime.create({repoRoot='.',seed=1200+i,teamPreset=pr,giftMode='draft',trollsDuration=12}); Bridge=require('hero_policy_bridge') "
            "  else rt:reset({seed=1200+i,teamPreset=pr,giftMode='draft',trollsDuration=12}) end;"
            "  for pid=0,3 do local h=rt.team[pid]; seen[h:GetUnitName():sub(15)]=true end;"
            "  for stg=1,3 do "
            "    local evs=GiftDraft.runDraftStage(rt, stg);"
            "    assert(#evs==4, 'expected 4 drafts in '..pr..' stg '..stg);"
            "  end;"
            "  local bridge=Bridge.new({mode='lua_policy',policyPath='simulation/lua/exported_hero_policy.lua'});"
            "  bridge:attach(rt);"
            "  assert(rt:startEncounter('trolls'), 'startEncounter failed for '..pr);"
            "  for step=1,50 do rt:tick(0.1); bridge:step(rt, 0.1) end;"
            "  local st=rt.adapter.getStats();"
            "  assert(type(st.runtimeErrors)=='number' and st.runtimeErrors==0, 'runtimeErrors in '..pr..': '..tostring(st.runtimeErrors));"
            "  bridge:detach();"
            "end;"
            "local cnt=0; for _ in pairs(seen) do cnt=cnt+1 end;"
            "assert(cnt==18, 'expected 18 unique heroes across 5 presets, got '..cnt);"
            "print('ALL_18_HEROES_5_PRESETS_OK count='..cnt)"
        )
        p18 = _run_subprocess([luajit_exe, "-e", lua_all18], cwd=WORKTREE_ROOT, timeout=120.0)
        self.assertEqual(p18.returncode, 0, f"All-18 heroes 5-presets check failed:\n{p18.stderr}\n{p18.stdout}")
        self.assertIn("ALL_18_HEROES_5_PRESETS_OK", p18.stdout)

        # 2. Evacuation + 16 Greevils + Old Year AND Act II 3-Round PvP Duels (assert genuine combat kills before timeout!)
        lua_special = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local Runtime=require('wc_runtime');"
            "local RestEconomy=require('rest_economy_driver');"
            "local rt=Runtime.create({repoRoot='.',seed=777,teamPreset='v2_core',giftMode='draft'});"
            "assert(rt:startEvacuation(), 'startEvacuation failed');"
            "local cleared=false;"
            "for step=1,600 do "
            "  local done=rt:tickEvacuation(0.1);"
            "  if done then cleared=true; break end;"
            "end;"
            "assert(cleared, 'evacuation did not clear');"
            "local stE=rt.adapter.getStats();"
            "assert(type(stE.runtimeErrors)=='number' and stE.runtimeErrors==0, 'evac runtimeErrors');"
            "rt:reset({seed=778,teamPreset='v2_core',giftMode='draft'});"
            "assert(rt:startDuels(), 'startDuels failed');"
            "local dCleared, dSteps=false, 0;"
            "for step=1,1200 do "
            "  dSteps=step;"
            "  local done=rt:tickDuels(0.1);"
            "  if done then dCleared=true; break end;"
            "end;"
            "assert(dCleared, 'duels did not clear');"
            "local stD=rt.adapter.getStats();"
            "assert(type(stD.runtimeErrors)=='number' and stD.runtimeErrors==0, 'duels runtimeErrors');"
            "assert((stD.damageDealt or 0)>5000, 'duels had insufficient real combat damage: '..tostring(stD.damageDealt));"
            "assert((stD.kills or 0)>=3, 'duels must produce genuine lethal kills, got '..tostring(stD.kills));"
            "assert(dSteps<1300, 'duels only ended via 3x45s timeout tiebreak! steps='..tostring(dSteps));"
            "rt:reset({seed=779,teamPreset='v2_core',giftMode='draft'});"
            "for pid=0,3 do rt.team[pid]:ModifyGold(5000, true, 0) end;"
            "local r1=RestEconomy.runRestPhase(rt,{act=1,normalIndex=1,isBossRest=false});"
            "local pool=rt.modules.Snowflakes.getEligiblePool({hero='sven',personalGifts={},commonGifts={}});"
            "assert(#pool>0, 'Snowflakes eligible pool is empty!');"
            "assert(r1.mephistoAccepted>=1, 'Mephisto deal was not accepted: '..tostring(r1.mephistoAccepted));"
            "assert(r1.yaykinTaken==1, 'Yaykin must grant exactly 1 egg per rest, got '..tostring(r1.yaykinTaken));"
            "local f1=RestEconomy.onFightComplete(rt,{stars=3,isBoss=true});"
            "assert(f1.oracleCards>=1, 'Oracle prediction did not resolve into card: '..tostring(f1.oracleCards));"
            "assert(f1.yaykinSettled>=1, 'Yaykin egg did not settle on boss: '..tostring(f1.yaykinSettled));"
            "print('EVAC_DUELS_NPCS_OK steps='..dSteps..' dmg='..math.floor(stD.damageDealt or 0)..' pool='..#pool)"
        )
        psp = _run_subprocess([luajit_exe, "-e", lua_special], cwd=WORKTREE_ROOT, timeout=90.0)
        self.assertEqual(psp.returncode, 0, f"Evac+Duels+NPCs check failed:\n{psp.stderr}\n{psp.stdout}")
        self.assertIn("EVAC_DUELS_NPCS_OK", psp.stdout)

        # 3. Full Act I -> Act II -> Act III release-rules campaign (Economy + Shop + Snowflakes + NPCs + Drafts + Duels + Mirrors)
        out_trace = SIM_DIR / "runs" / "qa_stage5_full_campaign_seed10.json"
        if out_trace.exists():
            out_trace.unlink()
        pfull = _run_subprocess(
            [
                luajit_exe,
                str(SIM_RUNNER_LUA),
                "--full-campaign",
                "--team-preset",
                "v2_core",
                "--gift-mode",
                "draft",
                "--hero-policy",
                "lua_policy",
                "--hero-policy-path",
                str(EXPORTED_HERO_POLICY_LUA),
                "--policy",
                "lua_policy",
                "--policy-path",
                str(SIM_LUA_DIR / "exported_horde_policy_gen2.lua"),
                "--seed",
                "10",
                "--density-mode",
                "legacy",
                "--trolls-duration",
                "12",
                "--max-stage-time",
                "180",
                "--out",
                str(out_trace),
            ],
            cwd=WORKTREE_ROOT,
            timeout=120.0,
        )
        self.assertEqual(pfull.returncode, 0, f"Full campaign run failed:\n{pfull.stderr}\n{pfull.stdout}")
        self.assertTrue(out_trace.is_file(), "Full campaign trace JSON not written")
        trace = _load_strict_json(out_trace)
        _assert_all_numbers_finite(self, trace, "stage5_full_campaign_trace")
        summary = trace.get("summary") or {}
        self.assertEqual(summary.get("outcome"), "VICTORY", f"Expected VICTORY on seed 10, got {summary}")
        self.assertEqual(int(summary.get("runtime_errors", -1)), 0, f"Non-zero runtime_errors: {summary}")
        drafts = summary.get("gift_drafts") or []
        self.assertEqual(len(drafts), 12, f"Expected 12 gift drafts (3x4 heroes): len={len(drafts)}")
        self.assertGreater(int(summary.get("enemy_kills", 0)), 100, f"Expected >100 enemy_kills: {summary}")
        econ = summary.get("economy") or {}
        self.assertGreater(int(econ.get("goldSpent", 0)), 0, f"Expected goldSpent > 0: {econ}")
        self.assertGreater(int(econ.get("itemsBought", 0)), 0, f"Expected itemsBought > 0: {econ}")
        self.assertGreater(int(econ.get("snowflakesBought", 0)), 0, f"Expected snowflakesBought > 0: {econ}")
        self.assertGreater(int(econ.get("mephistoAccepted", 0)), 0, f"Expected mephistoAccepted > 0: {econ}")
        self.assertGreater(int(econ.get("npcActions", 0)), 0, f"Expected npcActions > 0: {econ}")
        self.assertGreater(int(econ.get("oracleCards", 0)), 0, f"Expected oracleCards > 0: {econ}")
        # Verify zero ghost h_-1 player hero references in trace
        raw_trace_text = out_trace.read_text(encoding="utf-8")
        self.assertNotIn('"h_-1"', raw_trace_text, "Found ghost player hero h_-1 in Stage 5 trace!")
        stages = [str(s) for s in (summary.get("stages") or [])]
        self.assertIn("duels", stages, f"Full campaign missing Act II duels: {stages}")
        self.assertIn("mirror_copies", stages, f"Full campaign missing Act III mirror_copies: {stages}")

    def test_stage6a_specialized_ai_exports_and_reports(self) -> None:
        """Stage 6A black-box QA: AI Director v2 PPO, MirrorCopies v2 IL, and GreevilAI v2 MARL exports & reports."""
        luajit_exe = str(discover_luajit_exe())
        forbidden_re = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load)\b\s*[\(\.]")

        # 1. Verify all 3 pure-Lua exported policies exist, have zero forbidden deps across ENTIRE file, and execute in LuaJIT
        specs = [
            ("exported_director_policy.lua", 24, 6, True),
            ("exported_mirror_policy.lua", 32, 8, True),
            ("exported_greevil_policy.lua", 22, 5, False),
        ]
        for fname, obs_dim, act_dim, has_mask in specs:
            p = SIM_LUA_DIR / fname
            self.assertTrue(p.is_file(), f"Missing exported Stage 6A policy: {p}")
            code_lines = [ln for ln in p.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")]
            code_body = "\n".join(code_lines)
            self.assertIsNone(forbidden_re.search(code_body), f"{fname} matched forbidden dependency pattern")
            self.assertNotIn("ffi", code_body, f"{fname} contains forbidden 'ffi' token")
            mask_arg = ", {" + ",".join(["1"] * act_dim) + "}" if has_mask else ""
            lua_check = (
                "package.path='simulation/lua/?.lua;'..package.path;"
                f"local M=require('{fname[:-4]}');"
                f"local obs={{}}; for i=1,{obs_dim} do obs[i]=(i%3-1)*0.25 end;"
                f"local a,logits=M.act(obs{mask_arg});"
                f"assert(type(a)=='number' and a>=0 and a<{act_dim}, 'bad action '..tostring(a));"
                "print('POLICY_OK '..tostring(a))"
            )
            proc = _run_subprocess([luajit_exe, "-e", lua_check], cwd=WORKTREE_ROOT, timeout=20.0)
            self.assertEqual(proc.returncode, 0, f"{fname} LuaJIT check failed:\n{proc.stderr}\n{proc.stdout}")
            self.assertIn("POLICY_OK", proc.stdout)

        # 2. Verify AI Director v2 PPO: finite, parity, 0 errors/caps/fallbacks, NO motif-strobing, real dwell & respite gain
        dir_rep = _load_strict_json(ARTIFACTS_DIR / "director_training_metrics.json")
        _assert_all_numbers_finite(self, dir_rep, "director_training_metrics")
        self.assertIs(dir_rep.get("export_parity", {}).get("passed"), True)
        self.assertLess(float(dir_rep["export_parity"]["max_abs_diff"]), 1e-5)
        self.assertGreater(len(dir_rep.get("training_history") or []), 0, "director_training_metrics missing training_history")
        dir_unseen = dir_rep.get("unseen_test_eval") or {}
        dir_lua = dir_unseen.get("trained_director_lua") or {}
        self.assertEqual(int(dir_lua.get("runtime_errors", -1)), 0)
        self.assertEqual(int(dir_lua.get("cap_violations", -1)), 0)
        self.assertEqual(int(dir_lua.get("illegal_action_fallbacks", -1)), 0)
        self.assertLessEqual(float((dir_lua.get("motif_switches") or {}).get("mean", 99.0)), 8.0, "AI Director motif strobing detected!")
        self.assertGreaterEqual(float((dir_lua.get("avg_dwell_s") or {}).get("mean", 0.0)), 6.0, "AI Director dwell < 6.0s")
        dir_contrib = dir_unseen.get("delta_contributions_lua_vs_baseline") or {}
        self.assertLess(
            float(dir_contrib.get("motif_variety_share_of_delta", 1.0)),
            0.50,
            f"AI Director gain still dominated by motif variety: {dir_contrib}",
        )
        self.assertLessEqual(float(dir_rep.get("py_vs_lua_max_episode_drama_diff", 1.0)), 1e-6)
        self.assertGreater(
            float(((dir_unseen.get("paired_delta_lua_vs_baseline") or {}).get("drama_score") or {}).get("mean", 0.0)),
            0.05,
            "Trained AI Director must improve dramaturgy score over baseline on unseen seeds",
        )

        # 3. Verify MirrorCopies v2 IL: >=75% real demos, 18/18 hero coverage, parity, 0 errors, lower TVD, non-collapsed hold_attack
        mir_rep = _load_strict_json(ARTIFACTS_DIR / "mirror_imitation_report.json")
        _assert_all_numbers_finite(self, mir_rep, "mirror_imitation_report")
        self.assertIs(mir_rep.get("export_parity", {}).get("passed"), True)
        self.assertLess(float(mir_rep["export_parity"]["max_abs_diff"]), 1e-5)
        self.assertEqual(int(mir_rep.get("hero_coverage_count", 0)), 18, "MirrorCopies v2 must cover all 18 active heroes")
        tr_src = (mir_rep.get("source_counts") or {}).get("train") or {}
        tr_real = int(tr_src.get("hero_controller", 0))
        tr_tot = tr_real + int(tr_src.get("synthetic_live", 0))
        self.assertGreater(tr_tot, 0)
        self.assertGreaterEqual(tr_real / tr_tot, 0.75, f"MirrorCopies train real fraction < 75%: {tr_src}")
        unseen_m = mir_rep.get("unseen_evaluation") or {}
        for suite_key in ("real_hero_bots", "synthetic_4style"):
            sb = unseen_m.get(suite_key) or {}
            self.assertEqual(int((sb.get("lua_policy") or {}).get("runtime_errors", -1)), 0)
            tvd_delta = float(((sb.get("paired_delta_trained_minus_baseline") or {}).get("action_tvd_delta_mean", 1.0)))
            self.assertLess(tvd_delta, 0.0, f"MirrorCopies Imitation must lower action TVD on {suite_key}: {tvd_delta}")
        synth_dist = ((unseen_m.get("synthetic_4style") or {}).get("lua_policy") or {}).get("action_distribution") or {}
        self.assertGreater(float(synth_dist.get("hold_attack", 0.0)), 0.01, "MirrorCopies hold_attack collapsed on synthetic_4style")

        # 4. Verify GreevilAI v2 MARL: parity, live_decide 0 fallbacks/errors/violations, beats baseline on reward, HARASS_RESCUER > 2%
        grv_rep = _load_strict_json(ARTIFACTS_DIR / "greevil_training_metrics.json")
        _assert_all_numbers_finite(self, grv_rep, "greevil_training_metrics")
        self.assertIs(grv_rep.get("export_parity", {}).get("passed"), True)
        self.assertLess(float(grv_rep["export_parity"]["max_abs_diff"]), 1e-5)
        grv_live = (grv_rep.get("test_evaluation") or {}).get("trained_greevil_lua_live") or {}
        self.assertEqual(int(grv_live.get("total_runtime_errors", -1)), 0)
        self.assertEqual(int(grv_live.get("total_invariant_violations", -1)), 0)
        self.assertEqual(float((grv_live.get("unassigned_fallbacks") or {}).get("mean", -1.0)), 0.0)
        grv_delta = (grv_rep.get("paired_deltas") or {}).get("trained_lua_live_minus_baseline") or {}
        self.assertGreater(
            float((grv_delta.get("mean_step_reward") or {}).get("mean", -1.0)),
            0.0,
            f"GreevilAI v2 live_decide must beat baseline mean_step_reward: {grv_delta.get('mean_step_reward')}",
        )
        grv_act = grv_live.get("action_distribution") or {}
        harass_rate = float(grv_act.get("HARASS_RESCUER", grv_act.get("4", 0.0)))
        self.assertGreater(harass_rate, 0.02, f"GreevilAI HARASS_RESCUER collapsed: {grv_act}")
        grv_sync_diff = (grv_rep.get("paired_deltas") or {}).get("trained_lua_step_sync_minus_py") or {}
        self.assertLessEqual(
            abs(float((grv_sync_diff.get("mean_step_reward") or {}).get("mean", 1.0))),
            1e-9,
            f"GreevilAI step_sync vs Py parity drift: {grv_sync_diff}",
        )

    def test_stage6b_18hero_gen2_export_and_unseen_eval(self) -> None:
        """Stage 6B black-box QA: Gen-2 18-hero Lua export parity, purity, C4 slot contract, and 200-ep unseen report."""
        gen2_lua = SIM_LUA_DIR / "exported_hero_policy_gen2.lua"
        gen2_pt = ARTIFACTS_DIR / "generations" / "heroes_gen2_18hero_best.pt"
        gen2_eval_json = ARTIFACTS_DIR / "hero_gen2_unseen_eval.json"
        self.assertTrue(gen2_lua.is_file(), f"Missing {gen2_lua}")
        self.assertTrue(gen2_pt.is_file(), f"Missing {gen2_pt}")
        self.assertTrue(gen2_eval_json.is_file(), f"Missing {gen2_eval_json}")

        # Pure-Lua hygiene check (regex across full non-comment code)
        forbidden_re = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load)\b\s*[\(\.]")
        code_lines = [ln for ln in gen2_lua.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")]
        code_body = "\n".join(code_lines)
        self.assertIsNone(forbidden_re.search(code_body), "exported_hero_policy_gen2.lua matched forbidden dependency pattern")
        self.assertNotIn("ffi", code_body, "exported_hero_policy_gen2.lua contains forbidden 'ffi' token")

        # Verify C4 HERO_SLOT_SPECS contract matches real winter/*.lua swaps across ALL 7 C4 heroes (all 4 slots each)
        luajit_exe = str(discover_luajit_exe())
        lua_slots = (
            "package.path='simulation/lua/?.lua;files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;'..package.path;"
            "local Bridge=require('hero_policy_bridge');"
            "local S=Bridge.HERO_SLOT_SPECS or {};"
            "local function hasName(slot, n) for _,x in ipairs(slot.names or {}) do if x==n then return true end end return false end;"
            "assert(S.lich[1].transformed=='wc_snow' and hasName(S.lich[2],'lich_frost_shield') and S.lich[3].transformed=='wc_orbit' and hasName(S.lich[4],'lich_sinister_gaze'), 'lich C4 mismatch');"
            "assert(hasName(S.lycan[1],'lycan_summon_wolves') and hasName(S.lycan[2],'lycan_howl') and hasName(S.lycan[3],'lycan_shapeshift') and not hasName(S.lycan[3],'wc_lycan_pounce') and S.lycan[4].transformed=='wc_lycan_pounce' and hasName(S.lycan[4],'lycan_feral_impulse'), 'lycan C4 mismatch');"
            "assert(S.techies[1].transformed=='wc_techies_sticky_bomb' and S.techies[2].transformed=='wc_techies_reactive_tazer' and S.techies[3].transformed=='wc_techies_suicide' and hasName(S.techies[4],'techies_land_mines'), 'techies C4 mismatch');"
            "assert(hasName(S.earth_spirit[1],'earth_spirit_boulder_smash') and hasName(S.earth_spirit[2],'earth_spirit_magnetize') and S.earth_spirit[3].transformed=='wc_gripstone' and hasName(S.earth_spirit[3],'earth_spirit_geomagnetic_grip') and S.earth_spirit[4].transformed=='wc_rolling' and hasName(S.earth_spirit[4],'earth_spirit_rolling_boulder'), 'earth_spirit C4 mismatch');"
            "assert(hasName(S.templar_assassin[1],'templar_assassin_refraction') and hasName(S.templar_assassin[2],'templar_assassin_meld') and hasName(S.templar_assassin[3],'templar_assassin_psionic_trap') and hasName(S.templar_assassin[4],'templar_assassin_psi_blades'), 'ta C4 mismatch');"
            "assert(hasName(S.faceless_void[1],'faceless_void_time_walk') and S.faceless_void[2].transformed=='wc_dilate' and S.faceless_void[3].transformed=='wc_zone' and hasName(S.faceless_void[4],'faceless_void_time_lock'), 'void C4 mismatch');"
            "assert(S.primal_beast[1].transformed=='wc_momentum' and S.primal_beast[2].transformed=='wc_primal_beast_trample' and S.primal_beast[3].transformed=='wc_primal_beast_rock_throw' and hasName(S.primal_beast[3],'primal_beast_rock_throw') and S.primal_beast[4].transformed=='wc_primal_beast_pulverize', 'pb C4 mismatch');"
            "print('C4_SLOT_CONTRACT_OK')"
        )
        pslot = _run_subprocess([luajit_exe, "-e", lua_slots], cwd=WORKTREE_ROOT, timeout=20.0)
        self.assertEqual(pslot.returncode, 0, f"C4 slot contract check failed:\n{pslot.stderr}\n{pslot.stdout}")
        self.assertIn("C4_SLOT_CONTRACT_OK", pslot.stdout)

        import torch
        from train_heroes_mappo import GiftDraftNet, HeroActor, load_hero_checkpoint, verify_hero_python_lua_parity

        ckpt = torch.load(gen2_pt, map_location="cpu", weights_only=True)
        actor_sd = ckpt["actor_state_dict"]
        draft_sd = ckpt["draft_state_dict"]
        actor = HeroActor(
            obs_dim=HERO_OBS_DIM,
            act_dim=HERO_ACT_DIM,
            hidden=(int(actor_sd["net.0.weight"].shape[0]), int(actor_sd["net.2.weight"].shape[0])),
        )
        draft_net = GiftDraftNet(feat_dim=HERO_DRAFT_FEAT_DIM, hidden=int(draft_sd["net.0.weight"].shape[0]))
        load_hero_checkpoint(gen2_pt, actor=actor, draft_net=draft_net)
        parity = verify_hero_python_lua_parity(actor, draft_net, gen2_lua, num_samples=200, atol=1e-5)
        self.assertIs(parity["passed"], True, f"Gen-2 hero parity failed: {parity}")
        self.assertLess(float(parity["max_abs_diff"]), 1e-5)
        self.assertLess(float(parity["draft_max_abs_diff"]), 1e-5)
        self.assertEqual(int(parity["argmax_matches"]), 200)
        self.assertEqual(int(parity["draft_argmax_matches"]), 200)

        # Verify 200-episode unseen 18-hero eval report
        rep = _load_strict_json(gen2_eval_json)
        _assert_all_numbers_finite(self, rep, "hero_gen2_unseen_eval")
        self.assertEqual(len(rep.get("presets") or []), 5)
        self.assertEqual(int(rep.get("episodes_per_mode", 0)), 50)
        summary = rep.get("summary") or {}
        for mode_name in ("scripted_heroes", "gen1_heroes_lua", "gen2_heroes_lua", "mixed_2gen2_2scripted"):
            self.assertIn(mode_name, summary, f"Missing mode {mode_name} in hero_gen2_unseen_eval.json")
            self.assertEqual(int(summary[mode_name].get("episodes", 0)), 50)
            self.assertEqual(int(summary[mode_name].get("runtime_errors", -1)), 0)

    def test_stage7_gen3_economy_blueprint_and_showcase(self) -> None:
        """Stage 7 black-box QA: Gen-3 HordeAI, Economy RL, 18-Hero Showcase, and Source 2 Transfer Blueprint."""
        luajit_exe = str(discover_luajit_exe())
        forbidden_re = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load)\b\s*[\(\.]")

        # 1. Pure-Lua exported Gen-3 HordeAI & Economy RL policies: purity + LuaJIT execution
        for fname, obs_dim, act_dim, has_mask in (
            ("exported_horde_policy_gen3.lua", 28, 9, False),
            ("exported_economy_policy.lua", 18, 7, True),
        ):
            p = SIM_LUA_DIR / fname
            self.assertTrue(p.is_file(), f"Missing Stage 7 exported policy: {p}")
            code_body = "\n".join(
                ln for ln in p.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")
            )
            self.assertIsNone(forbidden_re.search(code_body), f"{fname} matched forbidden dependency pattern")
            self.assertNotIn("ffi", code_body, f"{fname} contains forbidden 'ffi' token")
            mask_arg = ", {" + ",".join(["1"] * act_dim) + "}" if has_mask else ""
            lua_check = (
                "package.path='simulation/lua/?.lua;'..package.path;"
                f"local M=require('{fname[:-4]}');"
                f"local obs={{}}; for i=1,{obs_dim} do obs[i]=(i%3-1)*0.25 end;"
                f"local a=M.act(obs{mask_arg});"
                f"assert(type(a)=='number' and a>=0 and a<{act_dim}, 'bad action '..tostring(a));"
                "print('STAGE7_POLICY_OK '..tostring(a))"
            )
            proc = _run_subprocess([luajit_exe, "-e", lua_check], cwd=WORKTREE_ROOT, timeout=20.0)
            self.assertEqual(proc.returncode, 0, f"{fname} LuaJIT check failed:\n{proc.stderr}\n{proc.stdout}")
            self.assertIn("STAGE7_POLICY_OK", proc.stdout)

        # 2. Gen-3 All-9-Encounter HordeAI report: finite, parity, step_sync exact, 0 runtime errors, #1 perturbed
        g3 = _load_strict_json(ARTIFACTS_DIR / "horde_gen3_report.json")
        _assert_all_numbers_finite(self, g3, "horde_gen3_report")
        exp3 = g3.get("lua_export") or {}
        self.assertIs((exp3.get("numerical_parity") or {}).get("passed"), True)
        self.assertLess(float((exp3.get("numerical_parity") or {}).get("max_abs_diff", 1.0)), 1e-5)
        self.assertIs((exp3.get("step_sync_trajectory_parity") or {}).get("exact_behavioral_parity"), True)
        unseen3 = g3.get("policies") or {}
        for pname in ("gen0_baseline", "gen1_horde_lua", "gen2_horde_lua", "gen3_horde_lua"):
            self.assertIn(pname, unseen3, f"Missing {pname} in horde_gen3_report.json")
            for reg in ("nominal", "physics_perturbed"):
                rsum = (unseen3[pname].get(reg) or {}).get("summary") or {}
                self.assertEqual(int(rsum.get("runtime_errors", -1)), 0)
        g3_pert_delta = ((((g3.get("paired_deltas") or {}).get("gen3_minus_baseline") or {}).get("physics_perturbed") or {}).get("deltas") or {}).get("tactical_score") or {}
        self.assertGreater(float(g3_pert_delta.get("mean", -1.0)), 0.0, f"Gen-3 must beat baseline in perturbed: {g3_pert_delta}")

        # 3. Economy & Shop RL report: finite, parity, 0 errors, beats no_spend, >=5 active actions
        econ_rep = _load_strict_json(ARTIFACTS_DIR / "economy_rl_report.json")
        _assert_all_numbers_finite(self, econ_rep, "economy_rl_report")
        self.assertIs((econ_rep.get("export_parity") or {}).get("passed"), True)
        self.assertLess(float((econ_rep.get("export_parity") or {}).get("max_abs_diff", 1.0)), 1e-5)
        self.assertEqual(int(econ_rep.get("runtime_errors", -1)), 0)
        eval_e = econ_rep.get("strategies") or {}
        trained_e = eval_e.get("trained_economy_lua") or {}
        nospend_e = eval_e.get("no_spend_baseline") or {}
        self.assertGreater(
            float(trained_e.get("campaign_return", -999.0)),
            float(nospend_e.get("campaign_return", 999.0)),
            f"trained_economy_lua must beat no_spend_baseline: {trained_e.get('campaign_return')} vs {nospend_e.get('campaign_return')}",
        )
        act_dist = trained_e.get("action_distribution") or {}
        nonzero_acts = sum(1 for v in act_dist.values() if float(v) > 0)
        self.assertGreaterEqual(nonzero_acts, 5, f"Economy RL collapsed to {nonzero_acts} actions: {act_dist}")

        # 4. Stage 7 18-Hero Full Campaign Showcase trace: VICTORY, 0 errors, 0 ghost h_-1
        showcase_path = ARTIFACTS_DIR / "demo_stage7_18hero_campaign.json"
        self.assertTrue(showcase_path.is_file(), f"Missing {showcase_path}")
        raw_show = showcase_path.read_text(encoding="utf-8")
        self.assertNotIn('"h_-1"', raw_show, "Ghost h_-1 found in demo_stage7_18hero_campaign.json")
        show = json.loads(raw_show)
        show_sum = show.get("summary") or {}
        self.assertEqual(show_sum.get("outcome"), "VICTORY")
        self.assertEqual(int(show_sum.get("runtime_errors", -1)), 0)
        self.assertEqual(len(show_sum.get("gift_drafts") or []), 12)

        # 5. Stage H Transfer Blueprint & Inference Benchmark (verify API name M.pickGift and non-stale benchmark sync)
        bp_path = SIM_DIR / "docs" / "SOURCE2_TRANSFER_BLUEPRINT.md"
        self.assertTrue(bp_path.is_file())
        bp_text = bp_path.read_text(encoding="utf-8")
        self.assertIn("M.pickGift", bp_text, "Blueprint must reference actual exported M.pickGift API")
        self.assertNotIn("M.choose_gift", bp_text, "Blueprint contains nonexistent M.choose_gift API")
        bench = _load_strict_json(ARTIFACTS_DIR / "policy_inference_benchmark.json")
        _assert_all_numbers_finite(self, bench, "policy_inference_benchmark")
        self.assertGreaterEqual(len(bench.get("policies") or []), 10)
        for p_entry in bench.get("policies") or []:
            self.assertIs(p_entry.get("pure_lua_verified"), True, f"Policy failed purity check: {p_entry}")
            self.assertIn(Path(p_entry["path"]).name, bp_text, f"Blueprint missing benchmarked policy {p_entry['path']}")

    def test_stage8_determinism_fullstack_and_gen3_heroes(self) -> None:
        """Stage 8 black-box QA: Gen-3 55-D 18-hero policy, All-6-AI Full-Stack trace, and 6-system Lab catalog."""
        luajit_exe = str(discover_luajit_exe())
        forbidden_re = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load|getfenv|setfenv|coroutine)\b\s*[\(\.]")

        # 1. Pure-Lua Gen-3 55-D Hero Policy: purity + LuaJIT execution (55-D obs + 10-D mask + pickGift)
        gen3_lua = SIM_LUA_DIR / "exported_hero_policy_gen3.lua"
        self.assertTrue(gen3_lua.is_file(), f"Missing {gen3_lua}")
        code_body = "\n".join(
            ln for ln in gen3_lua.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")
        )
        self.assertIsNone(forbidden_re.search(code_body), "exported_hero_policy_gen3.lua matched forbidden pattern")
        self.assertNotIn("ffi", code_body)
        lua_check = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local M=require('exported_hero_policy_gen3');"
            "assert(M.OBS_DIM==55 and M.ACT_DIM==10, 'bad dims');"
            "local obs={}; for i=1,55 do obs[i]=(i%5-2)*0.2 end;"
            "local mask={1,1,1,1,1,1,1,1,1,1};"
            "local a=M.act(obs, mask);"
            "assert(type(a)=='number' and a>=0 and a<10, 'bad act '..tostring(a));"
            "local c={}; for k=1,3 do c[k]={}; for j=1,12 do c[k][j]=(j+k)*0.05 end end;"
            "local g=M.pickGift(c);"
            "assert(type(g)=='number' and g>=1 and g<=3, 'bad gift '..tostring(g));"
            "print('GEN3_HERO_55D_OK '..a..' '..g)"
        )
        proc = _run_subprocess([luajit_exe, "-e", lua_check], cwd=WORKTREE_ROOT, timeout=20.0)
        self.assertEqual(proc.returncode, 0, f"exported_hero_policy_gen3.lua check failed:\n{proc.stderr}\n{proc.stdout}")
        self.assertIn("GEN3_HERO_55D_OK", proc.stdout)

        # 2. Gen-3 240-ep 12x5 unseen eval report: finite, parity, 55-D equivalence, step_sync 0.0, 0 errors
        g3h = _load_strict_json(ARTIFACTS_DIR / "hero_gen3_report.json")
        _assert_all_numbers_finite(self, g3h, "hero_gen3_report")
        ver3 = g3h.get("verification") or {}
        ep3 = ver3.get("numerical_parity") or {}
        self.assertLess(float(ep3.get("max_abs_diff", 1.0)), 1e-5)
        self.assertLess(float(ep3.get("draft_max_abs_diff", 1.0)), 1e-5)
        self.assertEqual(float((ver3.get("obs55_equivalence_and_legacy_compat") or {}).get("obs55_py_vs_lua_max_abs_diff", 1.0)), 0.0)
        ss3 = ver3.get("step_sync_parity") or {}
        self.assertGreaterEqual(len(ss3), 4)
        for cname, cdata in ss3.items():
            self.assertIs(cdata.get("passed"), True, f"step_sync failed on {cname}: {cdata}")
            self.assertEqual(float(cdata.get("max_rew_diff", 1.0)), 0.0)
        modes3 = (g3h.get("unseen_evaluation") or {}).get("summary") or {}
        for mname in ("scripted_heroes", "gen2_heroes_lua", "gen3_heroes_lua", "mixed_2gen3_2scripted"):
            self.assertIn(mname, modes3, f"Missing mode {mname} in hero_gen3_report.json")
            self.assertEqual(int(modes3[mname].get("runtime_errors", -1)), 0)

        # 3. Stage 8 Full-Stack All-6-AI Act I-III Campaign trace: VICTORY, 0 errors, 0 ghost h_-1, all 6 AI active
        fs_path = ARTIFACTS_DIR / "demo_stage8_fullstack_all6_ai.json"
        self.assertTrue(fs_path.is_file(), f"Missing {fs_path}")
        raw_fs = fs_path.read_text(encoding="utf-8")
        self.assertNotIn('"h_-1"', raw_fs, "Ghost h_-1 found in demo_stage8_fullstack_all6_ai.json")
        fs = json.loads(raw_fs)
        fs_sum = fs.get("summary") or {}
        self.assertEqual(fs_sum.get("outcome"), "VICTORY")
        self.assertEqual(int(fs_sum.get("runtime_errors", -1)), 0)
        self.assertEqual(len(fs_sum.get("gift_drafts") or []), 12)
        ai_stack = fs_sum.get("ai_stack") or {}
        for k in ("horde_decisions", "hero_decisions", "director_decisions", "mirror_decisions", "greevil_decisions", "economy_decisions"):
            self.assertGreater(int(ai_stack.get(k, 0)), 0, f"Full-stack trace missing active {k}: {ai_stack}")

        # 4. Lab Server catalog exposes all 6 AI policy families + Gen-3 Horde & Gen-3 Heroes
        import lab_server
        cat = lab_server.build_catalog()
        for cat_key in ("horde_policies", "hero_policies", "director_policies", "mirror_policies", "greevil_policies", "economy_policies"):
            self.assertIn(cat_key, cat, f"Catalog missing {cat_key}")
            self.assertGreaterEqual(len(cat[cat_key]), 2, f"Catalog {cat_key} too short: {cat[cat_key]}")
        horde_paths = [str(x.get("path", "")) for x in cat["horde_policies"]]
        hero_paths = [str(x.get("path", "")) for x in cat["hero_policies"]]
        self.assertTrue(any("exported_horde_policy_gen3.lua" in p for p in horde_paths), f"Missing Horde Gen-3 in {horde_paths}")
        self.assertTrue(any("exported_hero_policy_gen3.lua" in p for p in hero_paths), f"Missing Hero Gen-3 in {hero_paths}")

    def test_stage9_pudge_junior_boss_tactics_and_continuity_sweep(self) -> None:
        """Stage 9 black-box QA: PudgeJunior CMA-ES, BossAI Hybrid PPO, and 25-Seed Full-Campaign Continuity Sweep."""
        luajit_exe = str(discover_luajit_exe())
        forbidden_re = re.compile(r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load|getfenv|setfenv|coroutine)\b\s*[\(\.]")

        # 1. Pure-Lua exported PudgeJunior weights & BossAI tactical policy: purity + LuaJIT execution
        pj_lua = SIM_LUA_DIR / "exported_pudge_junior_weights.lua"
        boss_lua = SIM_LUA_DIR / "exported_boss_tactics_policy.lua"
        for p in (pj_lua, boss_lua):
            self.assertTrue(p.is_file(), f"Missing Stage 9 exported Lua module: {p}")
            code_body = "\n".join(
                ln for ln in p.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")
            )
            self.assertIsNone(forbidden_re.search(code_body), f"{p.name} matched forbidden dependency pattern")
            self.assertNotIn("ffi", code_body)

        lua_check = (
            "package.path='simulation/lua/?.lua;'..package.path;"
            "local PJ=require('exported_pudge_junior_weights');"
            "assert(type(PJ.CFG_WEIGHTS)=='table' and type(PJ.UTILITY_WEIGHTS)=='table' and type(PJ.apply)=='function', 'bad pj export');"
            "local cfg={}; PJ.apply(cfg); assert(type(cfg.hysteresisBonus)=='number', 'pj apply failed');"
            "local B=require('exported_boss_tactics_policy');"
            "local obs={}; for i=1,16 do obs[i]=(i%4-1.5)*0.2 end;"
            "local a=B.act(obs);"
            "assert(type(a)=='number' and a>=0 and a<5, 'bad boss act '..tostring(a));"
            "print('STAGE9_LUA_OK '..a)"
        )
        proc = _run_subprocess([luajit_exe, "-e", lua_check], cwd=WORKTREE_ROOT, timeout=20.0)
        self.assertEqual(proc.returncode, 0, f"Stage 9 LuaJIT check failed:\n{proc.stderr}\n{proc.stdout}")
        self.assertIn("STAGE9_LUA_OK", proc.stdout)

        # 2. PudgeJunior CMA-ES report: finite, parity, 0 errors, beats baseline on unseen fitness
        pj_rep = _load_strict_json(ARTIFACTS_DIR / "pudge_junior_opt_report.json")
        _assert_all_numbers_finite(self, pj_rep, "pudge_junior_opt_report")
        self.assertIs((pj_rep.get("export_verification") or {}).get("passed"), True)
        self.assertEqual(float((pj_rep.get("export_verification") or {}).get("max_abs_diff", 1.0)), 0.0)
        self.assertEqual(int(pj_rep.get("runtime_errors", -1)), 0)
        self.assertGreater(
            float(((pj_rep.get("paired_deltas") or {}).get("fitness") or {}).get("delta_mean", -1.0)),
            0.0,
            f"Optimized PudgeJunior must beat baseline on unseen fitness: {pj_rep.get('paired_deltas', {}).get('fitness')}",
        )

        # 3. BossAI Hybrid PPO report: finite, parity, strict invariants (0 telegraph/stat violations), py==lua 0.0
        boss_rep = _load_strict_json(ARTIFACTS_DIR / "boss_tactics_report.json")
        _assert_all_numbers_finite(self, boss_rep, "boss_tactics_report")
        inv = boss_rep.get("strict_invariants") or {}
        self.assertIs(inv.get("boss_hp_damage_cd_telegraph_modified"), False)
        self.assertEqual(int(inv.get("telegraph_violations_hybrid", -1)), 0)
        self.assertEqual(int(inv.get("mutated_boss_stats_hybrid", -1)), 0)
        self.assertEqual(int(inv.get("runtime_errors_total", -1)), 0)
        self.assertIs((boss_rep.get("export_parity") or {}).get("passed"), True)
        self.assertLess(float((boss_rep.get("export_parity") or {}).get("max_abs_diff", 1.0)), 1e-5)
        self.assertIs((boss_rep.get("closed_loop_parity") or {}).get("passed"), True)
        self.assertEqual(float((boss_rep.get("closed_loop_parity") or {}).get("py_vs_lua_diff", 1.0)), 0.0)

        # 4. 25-Seed All-5-Preset Continuity Sweep: finite, 25 runs, 18 heroes, 0 runtime errors, 0 ghost h_-1
        sw = _load_strict_json(ARTIFACTS_DIR / "continuity_sweep_25ep.json")
        _assert_all_numbers_finite(self, sw, "continuity_sweep_25ep")
        self.assertEqual(int(sw.get("unique_heroes_count", 0)), 18)
        ov = sw.get("overall") or {}
        self.assertEqual(int(ov.get("runs", 0)), 25)
        self.assertEqual(int(ov.get("runtime_errors_total", -1)), 0)
        self.assertEqual(int(ov.get("ghost_h_minus_1_frames_total", -1)), 0)
        self.assertTrue((SIM_DIR / "docs" / "CONTINUITY_SWEEP_REPORT.md").is_file())

    def test_phase2_wave1_boss_cc_chen_allowlist_18hero_audit_and_bridge_comparator(self) -> None:
        """Phase 2 Wave 1 QA: §§3-5.1 Boss CC/Chen tests, 18-hero full action audit + Puck jaunt, WcDotaBridge comparator, patch integrity."""
        luajit_exe = str(discover_luajit_exe())

        # 1. Boss CC immunity (§3, §3.1, §4) + Chen §5/5.1 fail-closed allowlist regression suite
        p_cc = _run_subprocess(
            [luajit_exe, str(SIM_LUA_DIR / "check_boss_cc_and_chen_tame.lua")],
            cwd=WORKTREE_ROOT,
            timeout=60.0,
        )
        self.assertEqual(p_cc.returncode, 0, f"check_boss_cc_and_chen_tame.lua failed:\n{p_cc.stdout}\n{p_cc.stderr}")
        self.assertIn("failed=0", p_cc.stdout)

        # 2. 18-Hero deep action-space audit (including Puck wc_orb->wc_jaunt + Package 9 density A/B)
        p_audit = _run_subprocess(
            [luajit_exe, str(SIM_LUA_DIR / "audit_18_heroes_actions.lua")],
            cwd=WORKTREE_ROOT,
            timeout=120.0,
        )
        self.assertEqual(p_audit.returncode, 0, f"audit_18_heroes_actions.lua failed:\n{p_audit.stdout}\n{p_audit.stderr}")
        audit_rep = _load_strict_json(ARTIFACTS_DIR / "hero_action_audit_18.json")
        _assert_all_numbers_finite(self, audit_rep, "hero_action_audit_18")
        self.assertIs(audit_rep.get("summary", {}).get("overall_passed"), True)
        self.assertEqual(int(audit_rep.get("summary", {}).get("heroes_passed", 0)), 18)
        self.assertEqual(int(audit_rep.get("summary", {}).get("total_heroes", 0)), 18)
        self.assertEqual(int(audit_rep.get("summary", {}).get("runtime_errors", -1)), 0)
        self.assertIs(audit_rep.get("puck_jaunt_suite", {}).get("passed"), True)
        self.assertIs(audit_rep.get("chen_guard_check", {}).get("passed"), True)
        self.assertIs(audit_rep.get("active_items_check", {}).get("passed"), True)
        self.assertIs(audit_rep.get("behavior_enum_check", {}).get("passed"), True)

        # 3. WcDotaBridge comparative telemetry comparator self-test (§11)
        p_cmp = _run_subprocess(
            [sys.executable, str(PY_DIR / "compare_sim_vs_bridge.py"), "--self-test"],
            cwd=WORKTREE_ROOT,
            timeout=60.0,
        )
        self.assertEqual(p_cmp.returncode, 0, f"compare_sim_vs_bridge.py --self-test failed:\n{p_cmp.stdout}\n{p_cmp.stderr}")

        # Verify the historical Package 9 patch against its pre-merge postimage.
        # The merged runtime is checked behaviorally above.
        patch_path = SIM_DIR / "patches" / "pkg9_boss_cc_and_chen_tame_fix.patch"
        self.assertTrue(patch_path.is_file(), f"Missing main-team patch: {patch_path}")
        with tempfile.TemporaryDirectory() as temp:
            env = {**os.environ, "GIT_INDEX_FILE": str(Path(temp) / "index")}
            for args in (
                ["read-tree", "404ce2b13199db324bd4a309d7d77769e45d65a4"],
                ["apply", "--cached", "--check", "--reverse", str(patch_path)],
            ):
                result = subprocess.run(
                    ["git", *args], cwd=WORKTREE_ROOT, env=env,
                    text=True, capture_output=True, timeout=30.0,
                )
                self.assertEqual(result.returncode, 0, f"Historical patch check failed: {result.stderr}")

    def test_phase2_wave2_zeroshot_act1_demos_and_inspector_viewer(self) -> None:
        """Phase 2 Wave 2 QA (#19): 728-ep zero-shot benchmark, 3 continuous Act I demos, and portable ZIP."""
        # 1. Zero-shot control-group benchmark on Package 9 (728 episodes, 0 errors, 0 CC leaks, 0 illegal Chen tames)
        zs = _load_strict_json(ARTIFACTS_DIR / "pkg9_zeroshot_benchmark.json")
        _assert_all_numbers_finite(self, zs, "pkg9_zeroshot_benchmark")
        zs_meta = zs.get("metadata") or {}
        self.assertEqual(int(zs_meta.get("total_episodes", -1)), 728)
        self.assertEqual(int(zs_meta.get("total_runtime_errors", -1)), 0)
        for sec in ("horde", "hero", "director", "boss", "mirror", "greevil"):
            self.assertEqual(int((zs.get(sec) or {}).get("runtime_errors_total", -1)), 0, f"Errors in {sec}")
        self.assertEqual(int((zs.get("hero") or {}).get("boss_cc_leaked_total", -1)), 0)
        self.assertEqual(int((zs.get("boss") or {}).get("boss_cc_leaked_total", -1)), 0)
        self.assertEqual(int((zs.get("hero") or {}).get("chen_tame_illegal_succeeded_total", -1)), 0)
        self.assertEqual(int((zs.get("boss") or {}).get("chen_tame_illegal_succeeded_total", -1)), 0)
        self.assertEqual(int((zs.get("mirror") or {}).get("chen_tame_illegal_succeeded_total", -1)), 0)
        self.assertEqual(int((zs.get("mirror") or {}).get("mirror_cc_blocked_total", -1)), 0)

        # 2. All 3 continuous Act I demos: 0 errors, 0 ghost h_-1, peak_live >= 50, Puck orb/jaunt, Chen guard
        act1_demos = (
            "demo_act1_v1_classic_puck.json",
            "demo_act1_v2_core_pkg9.json",
            "demo_act1_v4_control_pkg9.json",
        )
        for fname in act1_demos:
            fpath = ARTIFACTS_DIR / fname
            self.assertTrue(fpath.is_file(), f"Missing Act I demo: {fpath}")
            raw = fpath.read_text(encoding="utf-8")
            self.assertNotIn('"h_-1"', raw, f"Ghost h_-1 found in {fname}")
            doc = json.loads(raw, parse_constant=_reject_non_finite_json_constant)
            _assert_all_numbers_finite(self, doc.get("summary") or {}, f"{fname}.summary")
            summ = doc.get("summary") or {}
            self.assertEqual(int(summ.get("runtime_errors", -1)), 0, f"runtime_errors in {fname}")
            self.assertGreaterEqual(int(summ.get("peak_live_enemies", 0)), 50, f"low peak_live in {fname}")
            self.assertGreaterEqual(len(doc.get("frames") or []), 100, f"too few frames in {fname}")
            if fname == "demo_act1_v1_classic_puck.json":
                self.assertGreater(int(summ.get("puck_orb_casts", 0)), 0, "Puck orb casts must be > 0 in v1")
                self.assertGreater(int(summ.get("puck_jaunt_displacements", 0)), 0, "Puck jaunt displacements must be > 0 in v1")
            if fname == "demo_act1_v4_control_pkg9.json":
                self.assertGreater(int(summ.get("chen_tamed_small_medium", 0)), 0, "Chen tamed_ok must be > 0 in v4")
                self.assertEqual(int(summ.get("chen_tamed_illegal", -1)), 0, "Chen tamed_bad must be 0 in v4")

        # 3. Portable offline ZIP: 0 http(s):// references, all 3 Act I demos bundled with stride == 1
        self.assertTrue(PORTABLE_VIEWER_ZIP.is_file(), f"Missing {PORTABLE_VIEWER_ZIP}")
        url_re = re.compile(r"https?://", re.IGNORECASE)
        with zipfile.ZipFile(PORTABLE_VIEWER_ZIP, "r") as zf:
            names = set(zf.namelist())
            self.assertIn("index.html", names)
            self.assertIn("portable_data.js", names)
            html_txt = zf.read("index.html").decode("utf-8")
            pjs_txt = zf.read("portable_data.js").decode("utf-8")
            self.assertIsNone(url_re.search(html_txt), "index.html must not contain http(s):// URLs")
            self.assertIsNone(url_re.search(pjs_txt), "portable_data.js must not contain http(s):// URLs")
            stripped = pjs_txt.strip()
            prefix = "window.WC_PORTABLE_BUNDLE = "
            self.assertTrue(stripped.startswith(prefix), "portable_data.js missing WC_PORTABLE_BUNDLE header")
            bundle = json.loads(
                stripped[len(prefix):].rstrip(";").strip(),
                parse_constant=_reject_non_finite_json_constant,
            )
            trace_meta = bundle.get("trace_meta") or {}
            traces = bundle.get("traces") or {}
            for fname in act1_demos:
                self.assertIn(f"traces/{fname}", names, f"ZIP missing traces/{fname}")
                self.assertIn(fname, traces, f"portable_data.js missing trace {fname}")
                meta_entry = trace_meta.get(fname) or {}
                self.assertEqual(int(meta_entry.get("stride", -1)), 1, f"Expected stride==1 for {fname}: {meta_entry}")
                self.assertIs(meta_entry.get("subsampled"), False, f"Expected subsampled==False for {fname}: {meta_entry}")

    def test_phase2_wave3_pkg9_retrained_models_and_integration_proposals(self) -> None:
        """Phase 2 Wave 3 QA (#20): 4 Pkg9 pure-Lua models, retrain reports, 16-policy bench, proposals & catalog."""
        luajit_exe = str(discover_luajit_exe())
        forbidden_re = re.compile(
            r"\b(?:ffi|io|os|debug|package|require|loadfile|dofile|loadstring|load|getfenv|setfenv|coroutine)\b\s*[\(\.]"
        )

        # 1. Purity + LuaJIT execution check on all 4 new *_pkg9_v1.lua exports
        pkg9_exports = (
            ("exported_horde_policy_pkg9_v1", 32, 9, False, False),
            ("exported_boss_tactics_pkg9_v1", 28, 5, False, False),
            ("exported_director_policy_pkg9_v1", 24, 6, True, False),
            ("exported_hero_policy_pkg9_v1", 55, 10, True, True),
        )
        for mod_name, exp_obs, exp_act, masked, has_draft in pkg9_exports:
            lua_path = SIM_LUA_DIR / f"{mod_name}.lua"
            self.assertTrue(lua_path.is_file(), f"Missing Pkg9 export: {lua_path}")
            code_body = "\n".join(
                ln for ln in lua_path.read_text(encoding="utf-8").splitlines() if not ln.lstrip().startswith("--")
            )
            self.assertIsNone(forbidden_re.search(code_body), f"{mod_name}.lua matched forbidden pattern")
            self.assertNotIn("ffi", code_body, f"{mod_name}.lua references ffi")
            mask_expr = f"{{ {', '.join(['1'] * exp_act)} }}" if masked else "nil"
            draft_snippet = (
                "local c={}; for k=1,3 do c[k]={}; for j=1,12 do c[k][j]=(j+k)*0.05 end end;"
                "local g=M.pickGift(c); assert(type(g)=='number' and g>=1 and g<=3, 'bad gift');"
                if has_draft else ""
            )
            lua_cmd = (
                "package.path='simulation/lua/?.lua;'..package.path;"
                f"local M=require('{mod_name}');"
                f"assert(M.OBS_DIM=={exp_obs} and M.ACT_DIM=={exp_act}, 'dim mismatch');"
                f"local obs={{}}; for i=1,{exp_obs} do obs[i]=((i*5)%9-4)*0.15 end;"
                f"local a=M.act(obs, {mask_expr});"
                f"assert(type(a)=='number' and a>=0 and a<{exp_act}, 'bad act '..tostring(a));"
                f"{draft_snippet}"
                "print('PKG9_EXPORT_OK '..a)"
            )
            proc = _run_subprocess([luajit_exe, "-e", lua_cmd], cwd=WORKTREE_ROOT, timeout=20.0)
            self.assertEqual(proc.returncode, 0, f"{mod_name} LuaJIT check failed:\n{proc.stderr}\n{proc.stdout}")
            self.assertIn("PKG9_EXPORT_OK", proc.stdout)

        # 2. BossAI Pkg9 report: all 6 (boss, preset) cells beat baseline with 95% CI > 0, 0 violations, closed-loop 0.0
        boss_rep = _load_strict_json(ARTIFACTS_DIR / "boss_tactics_pkg9_report.json")
        _assert_all_numbers_finite(self, boss_rep, "boss_tactics_pkg9_report")
        b_inv = boss_rep.get("strict_invariants") or {}
        self.assertIs(b_inv.get("boss_hp_damage_cd_telegraph_modified"), False)
        self.assertEqual(int(b_inv.get("telegraph_violations_total", -1)), 0)
        self.assertEqual(int(b_inv.get("mutated_boss_stats_total", -1)), 0)
        self.assertEqual(int(b_inv.get("boss_cc_leaks_total", -1)), 0)
        self.assertEqual(int(b_inv.get("runtime_errors_total", -1)), 0)
        per_cell = boss_rep.get("per_cell") or {}
        self.assertEqual(len(per_cell), 6, f"Expected 6 (boss, preset) cells, got {list(per_cell.keys())}")
        for cname, cdata in per_cell.items():
            ds = ((cdata.get("pkg9_vs_baseline") or {}).get("dramatic_score") or {})
            self.assertGreater(float(ds.get("ci95_lo", -1.0)), 0.0, f"Cell {cname} 95% CI lower bound <= 0: {ds}")
        cl_per_boss = (boss_rep.get("closed_loop_parity") or {}).get("per_boss") or {}
        self.assertEqual(len(cl_per_boss), 3)
        for bname, bpar in cl_per_boss.items():
            self.assertIs(bpar.get("passed"), True, f"Boss closed-loop parity failed on {bname}")
            self.assertEqual(float(bpar.get("py_vs_lua_diff", 1.0)), 0.0, f"Non-zero closed-loop diff on {bname}")

        # 3. HordeAI Pkg9 report: 10/10 unseen gates, step_sync == True, 0 runtime errors
        horde_rep = _load_strict_json(ARTIFACTS_DIR / "horde_pkg9_report.json")
        _assert_all_numbers_finite(self, horde_rep, "horde_pkg9_report")
        self.assertEqual(int(horde_rep.get("unseen_gates_passed", -1)), 10)
        self.assertEqual(int(horde_rep.get("unseen_gates_total", -1)), 10)
        ss_h = ((horde_rep.get("lua_export") or {}).get("step_sync_trajectory_parity") or {})
        self.assertIs(ss_h.get("exact_behavioral_parity"), True)
        for pk, pv in (horde_rep.get("policies") or {}).items():
            self.assertEqual(int(pv.get("runtime_errors", -1)), 0, f"Horde policy {pk} had runtime errors")

        # 4. Director Pkg9 report: 0 cap violations, 0 fallbacks, motif_switches <= 8, dwell >= 6.0, py_vs_lua <= 1e-6
        dir_rep = _load_strict_json(ARTIFACTS_DIR / "director_pkg9_report.json")
        _assert_all_numbers_finite(self, dir_rep, "director_pkg9_report")
        self.assertLessEqual(float(dir_rep.get("py_vs_lua_max_episode_drama_diff", 1.0)), 1e-6)
        d_pkg9 = (dir_rep.get("unseen_test_eval") or {}).get("director_pkg9_v1") or {}
        self.assertEqual(int(d_pkg9.get("cap_violations", -1)), 0)
        self.assertEqual(int(d_pkg9.get("illegal_action_fallbacks", -1)), 0)
        self.assertEqual(int(d_pkg9.get("runtime_errors", -1)), 0)
        self.assertLessEqual(float((d_pkg9.get("motif_switches") or {}).get("max", 99.0)), 8.0)
        self.assertGreaterEqual(float((d_pkg9.get("avg_dwell_s") or {}).get("mean", 0.0)), 6.0)

        # 5. Hero Pkg9 report: 0 errors, obs55_diff == 0.0, step_sync == 0.0, 0 illegal Chen tames
        hero_rep = _load_strict_json(ARTIFACTS_DIR / "hero_pkg9_report.json")
        _assert_all_numbers_finite(self, hero_rep, "hero_pkg9_report")
        h_ver = hero_rep.get("verification") or {}
        self.assertEqual(
            float((h_ver.get("obs55_equivalence_and_legacy_compat") or {}).get("obs55_py_vs_lua_max_abs_diff", 1.0)),
            0.0,
        )
        for cname, cdata in (h_ver.get("step_sync_parity") or {}).items():
            self.assertIs(cdata.get("passed"), True, f"Hero step_sync failed on {cname}")
            self.assertEqual(float(cdata.get("max_obs_diff", 1.0)), 0.0)
            self.assertEqual(float(cdata.get("max_rew_diff", 1.0)), 0.0)
            self.assertEqual(float(cdata.get("max_glob_diff", 1.0)), 0.0)
        for mname, mdata in ((hero_rep.get("unseen_evaluation") or {}).get("summary") or {}).items():
            self.assertEqual(int(mdata.get("runtime_errors", -1)), 0, f"Hero mode {mname} had errors")
            self.assertEqual(int(mdata.get("boss_cc_leaked_total", -1)), 0, f"Boss CC leak in hero mode {mname}")
            self.assertEqual(
                int((mdata.get("chen_focus_v4_control_burst") or {}).get("tame_illegal_succeeded_total", -1)),
                0,
                f"Illegal Chen tame in hero mode {mname}",
            )

        # 6. 16-Policy JIT & -joff CPU benchmark JSON
        bench_pkg9 = _load_strict_json(ARTIFACTS_DIR / "policy_inference_benchmark_pkg9.json")
        _assert_all_numbers_finite(self, bench_pkg9, "policy_inference_benchmark_pkg9")
        self.assertEqual(int(bench_pkg9.get("policy_count", 0)), 16)
        self.assertIs(bench_pkg9.get("all_pure_lua_verified"), True)
        self.assertEqual(len(bench_pkg9.get("policies") or []), 16)
        for pe in bench_pkg9.get("policies") or []:
            self.assertIs(pe.get("pure_lua_verified"), True)
            self.assertIn("jit_us_per_call", pe)
            self.assertIn("joff_us_per_call", pe)
            for nkey in ("N_80", "N_100", "N_120"):
                self.assertIn(nkey, pe.get("projected_tick_cost_jit") or {})
                self.assertIn(nkey, pe.get("projected_tick_cost_joff") or {})

        # 7. Integration proposals document covers all 8 AI systems, verdicts & guardrails
        prop_path = SIM_DIR / "docs" / "MODEL_INTEGRATION_PROPOSALS.md"
        self.assertTrue(prop_path.is_file(), f"Missing {prop_path}")
        prop_txt = prop_path.read_text(encoding="utf-8")
        for token in (
            "exported_boss_tactics_pkg9_v1.lua",
            "exported_director_policy_pkg9_v1.lua",
            "exported_horde_policy_pkg9_v1.lua",
            "exported_hero_policy_pkg9_v1.lua",
            "exported_mirror_policy.lua",
            "exported_pudge_junior_weights.lua",
            "exported_economy_policy.lua",
            "exported_greevil_policy.lua",
            "READY_FOR_L3_PILOT",
            "SHADOW_PILOT_PENDING_CLEAN_ABLATION",
            "SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2",
            "READY_FOR_SHADOW_PILOT",
            "NEEDS_TUNING",
            "WinterAIConfig",
            "pcall",
        ):
            self.assertIn(token, prop_txt, f"MODEL_INTEGRATION_PROPOSALS.md missing required token: {token}")

        # 8. Lab Server catalog exposes all 4 new *_pkg9_v1.lua policies alongside frozen Pkg8c models + Act I demos
        import lab_server
        cat = lab_server.build_catalog()
        expected_catalog_files = (
            ("horde_policies", "exported_horde_policy_pkg9_v1.lua"),
            ("hero_policies", "exported_hero_policy_pkg9_v1.lua"),
            ("director_policies", "exported_director_policy_pkg9_v1.lua"),
            ("boss_policies", "exported_boss_tactics_pkg9_v1.lua"),
        )
        for cat_key, fname in expected_catalog_files:
            self.assertIn(cat_key, cat, f"Catalog missing {cat_key}")
            paths = [str(x.get("path", "")) for x in cat[cat_key]]
            self.assertTrue(any(fname in p for p in paths), f"Catalog {cat_key} missing {fname}: {paths}")
        saved_labels = {str(x.get("label", "")) for x in (cat.get("saved_traces") or [])}
        self.assertIn("demo_act1_v1_classic_puck.json", saved_labels)
        self.assertIn("demo_act1_v2_core_pkg9.json", saved_labels)
        self.assertIn("demo_act1_v4_control_pkg9.json", saved_labels)



if __name__ == "__main__":
    unittest.main(verbosity=2)
