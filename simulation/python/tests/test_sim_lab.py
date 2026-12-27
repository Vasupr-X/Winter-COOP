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
from pathlib import Path
import re
import subprocess
import sys
import unittest
from typing import Any

import numpy as np

TESTS_DIR = Path(__file__).resolve().parent
PY_DIR = TESTS_DIR.parent
SIM_DIR = PY_DIR.parent
WORKTREE_ROOT = SIM_DIR.parent
SIM_LUA_DIR = SIM_DIR / "lua"
ARTIFACTS_DIR = SIM_DIR / "artifacts"

SIM_RUNNER_LUA = SIM_LUA_DIR / "sim_runner.lua"
RL_WORKER_LUA = SIM_LUA_DIR / "rl_worker.lua"
EXPORTED_POLICY_LUA = SIM_LUA_DIR / "exported_horde_policy.lua"
BEST_CHECKPOINT_PT = ARTIFACTS_DIR / "horde_policy_checkpoint_best.pt"
DEMO_TRACE_JSON = ARTIFACTS_DIR / "demo_run_trace.json"
TRAINING_METRICS_JSON = ARTIFACTS_DIR / "training_metrics.json"
EVAL_REPORT_JSON = ARTIFACTS_DIR / "evaluation_report.json"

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


class TestWinterCoopSimLab(unittest.TestCase):
    """Black-box behavioral QA tests for the Winter Coop Simulation Lab."""

    def test_isolation_no_main_game_edits(self) -> None:
        """Main-game addon, tools, and handoff dirs must be untouched in this worktree."""
        diff_proc = _run_subprocess(
            ["git", "-C", str(WORKTREE_ROOT), "diff", "--name-only", "HEAD", "--", *_MAIN_GAME_PATHS],
            cwd=WORKTREE_ROOT,
            timeout=30.0,
        )
        self.assertEqual(
            diff_proc.returncode,
            0,
            f"git diff failed (rc={diff_proc.returncode}): {diff_proc.stderr}",
        )
        modified = [line.strip() for line in diff_proc.stdout.splitlines() if line.strip()]
        self.assertEqual(
            modified,
            [],
            f"Main-game files were modified in experimental worktree: {modified}",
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


if __name__ == "__main__":
    unittest.main(verbosity=2)
