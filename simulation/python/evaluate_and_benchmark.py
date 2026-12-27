"""Rigorous quantitative evaluation & Sim-to-Real benchmark suite for Winter Coop Simulation Lab.

Evaluates baseline HordeAI, PyTorch actors (no-DR & DR), and exported zero-dependency
pure-Lua policies on held-out seeds across all 4 hero strategies under two regimes:
  1. Nominal Sim:           order_cadence=0.2s, nominal physics (1.0 / 1.0 / 1.0)
  2. Sim-to-Real Stress:    order_cadence=0.8s, turnRate=0.72, moveSpeed=0.90, windup=1.25

Also benchmarks raw LuaJIT simulation throughput across 1, 4, and 8 parallel workers.
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import time
from typing import Any, Mapping, Sequence

import torch

try:
    from .luajit_bridge import ParallelLuaJITPool
    from .train_horde_mappo import (
        ALL_TRACKED_METRIC_KEYS,
        BEHAVIORAL_METRIC_KEYS,
        DEFAULT_ARTIFACTS_DIR,
        DEFAULT_WORKDIR,
        DEFAULT_WORKER_SCRIPT,
        REWARD_COMPONENT_KEYS,
        _parse_eval_seeds,
        aggregate_episode_summaries,
        load_actor_from_checkpoint,
        run_evaluation,
    )
    from .winter_coop_env import ACT_DIM, ACTION_NAMES, HERO_STRATEGIES
except ImportError:
    from luajit_bridge import ParallelLuaJITPool
    from train_horde_mappo import (
        ALL_TRACKED_METRIC_KEYS,
        BEHAVIORAL_METRIC_KEYS,
        DEFAULT_ARTIFACTS_DIR,
        DEFAULT_WORKDIR,
        DEFAULT_WORKER_SCRIPT,
        REWARD_COMPONENT_KEYS,
        _parse_eval_seeds,
        aggregate_episode_summaries,
        load_actor_from_checkpoint,
        run_evaluation,
    )
    from winter_coop_env import ACT_DIM, ACTION_NAMES, HERO_STRATEGIES

REGIMES: dict[str, dict[str, Any]] = {
    "nominal": {
        "label": "Nominal Sim (0.2s)",
        "order_cadence": 0.2,
        "physics": {
            "turnRateScale": 1.0,
            "moveSpeedScale": 1.0,
            "windupScale": 1.0,
            "hullSeparation": True,
        },
    },
    "stress": {
        "label": "Sim-to-Real Stress (0.8s)",
        "order_cadence": 0.8,
        "physics": {
            "turnRateScale": 0.72,
            "moveSpeedScale": 0.90,
            "windupScale": 1.25,
            "hullSeparation": True,
        },
    },
}

DEFAULT_REPORT_OUT = DEFAULT_ARTIFACTS_DIR / "evaluation_report.json"


def _fmt_num(val: float | None, digits: int = 3, signed: bool = False) -> str:
    if val is None or not math.isfinite(val):
        return "N/A"
    fmt = f"{{:{'+' if signed else ''}.{digits}f}}"
    return fmt.format(val)


def _fmt_pct(val: float | None, digits: int = 1) -> str:
    if val is None or not math.isfinite(val):
        return "N/A"
    return f"{val:.{digits}f}%"


def _extract_episode_value(ep: Mapping[str, Any], key: str) -> float | None:
    if key in ("tactical_score", "mean_step_reward", "total_reward", "sim_time"):
        v = ep.get(key)
    else:
        v = ep.get("metrics", {}).get(key)
    if v is None:
        return None
    fv = float(v)
    return fv if math.isfinite(fv) else None


def compute_action_shift(
    dist_p: Sequence[float] | None,
    dist_b: Sequence[float] | None,
) -> dict[str, Any] | None:
    """Compute L1, TV, Jensen-Shannon divergence (bits), and per-action deltas."""
    if not dist_p or not dist_b or len(dist_p) != ACT_DIM or len(dist_b) != ACT_DIM:
        return None
    p = [max(0.0, float(x)) for x in dist_p]
    b = [max(0.0, float(x)) for x in dist_b]
    sp, sb = sum(p), sum(b)
    if sp <= 0.0 or sb <= 0.0:
        return None
    p = [x / sp for x in p]
    b = [x / sb for x in b]

    deltas = [p[i] - b[i] for i in range(ACT_DIM)]
    l1 = sum(abs(d) for d in deltas)
    tv = 0.5 * l1

    js = 0.0
    for pi, bi in zip(p, b):
        mi = 0.5 * (pi + bi)
        if pi > 0.0 and mi > 0.0:
            js += 0.5 * pi * math.log2(pi / mi)
        if bi > 0.0 and mi > 0.0:
            js += 0.5 * bi * math.log2(bi / mi)
    js = max(0.0, min(1.0, js))

    return {
        "l1_distance": l1,
        "tv_distance": tv,
        "js_divergence_bits": js,
        "per_action_delta": deltas,
    }


def compute_paired_deltas(
    policy_episodes: Sequence[Mapping[str, Any]],
    baseline_episodes: Sequence[Mapping[str, Any]],
    policy_summary: Mapping[str, Any],
    baseline_summary: Mapping[str, Any],
) -> dict[str, Any]:
    """Compute paired episode-level deltas (policy - baseline) on matching ``(seed, strategy)``."""
    base_map = {
        (int(ep["seed"]), str(ep["hero_strategy"])): ep for ep in baseline_episodes
    }
    pol_map = {
        (int(ep["seed"]), str(ep["hero_strategy"])): ep for ep in policy_episodes
    }
    shared_keys = sorted(set(base_map.keys()) & set(pol_map.keys()))

    metric_keys = ("tactical_score", "mean_step_reward", "sim_time") + ALL_TRACKED_METRIC_KEYS
    deltas: dict[str, dict[str, Any]] = {}
    for key in metric_keys:
        diffs: list[float] = []
        for sk in shared_keys:
            pv = _extract_episode_value(pol_map[sk], key)
            bv = _extract_episode_value(base_map[sk], key)
            if pv is not None and bv is not None:
                diffs.append(pv - bv)
        if not diffs:
            deltas[key] = {"n": 0, "mean": None, "std": None, "se": None}
            continue
        n = len(diffs)
        mean = sum(diffs) / float(n)
        if n > 1:
            var = sum((d - mean) ** 2 for d in diffs) / float(n - 1)
            std = math.sqrt(var)
            se = std / math.sqrt(float(n))
        else:
            std = 0.0
            se = 0.0
        deltas[key] = {"n": n, "mean": mean, "std": std, "se": se}

    return {
        "paired_cases": len(shared_keys),
        "deltas": deltas,
        "action_shift": compute_action_shift(
            policy_summary.get("action_distribution"),
            baseline_summary.get("action_distribution"),
        ),
    }


def compute_sim_to_real_retention(
    nominal_summary: Mapping[str, Any],
    stress_summary: Mapping[str, Any],
) -> dict[str, Any]:
    """Compute stress-minus-nominal deltas and retention ratio (%) where nominal > 0."""
    def _entry(nom: float | None, str_v: float | None) -> dict[str, float | None]:
        if nom is None or str_v is None:
            return {"nominal": nom, "stress": str_v, "delta": None, "retention_pct": None}
        delta = str_v - nom
        if nom > 1e-6:
            retention: float | None = (str_v / nom) * 100.0
        else:
            retention = None
        return {
            "nominal": float(nom),
            "stress": float(str_v),
            "delta": float(delta),
            "retention_pct": retention,
        }

    out: dict[str, Any] = {
        "tactical_score": _entry(
            nominal_summary.get("tactical_score"), stress_summary.get("tactical_score")
        ),
        "mean_step_reward": _entry(
            nominal_summary.get("mean_step_reward"), stress_summary.get("mean_step_reward")
        ),
        "metrics": {},
    }
    nom_m = nominal_summary.get("metrics", {})
    str_m = stress_summary.get("metrics", {})
    for key in ALL_TRACKED_METRIC_KEYS:
        out["metrics"][key] = _entry(nom_m.get(key), str_m.get(key))
    return out


def compute_strategy_breakdown(
    episodes: Sequence[Mapping[str, Any]],
) -> dict[str, dict[str, Any]]:
    by_strat: dict[str, list[Mapping[str, Any]]] = {s: [] for s in HERO_STRATEGIES}
    for ep in episodes:
        strat = str(ep.get("hero_strategy", "unknown"))
        by_strat.setdefault(strat, []).append(ep)
    return {
        strat: aggregate_episode_summaries(eps)
        for strat, eps in by_strat.items()
        if eps
    }


def run_throughput_benchmark(
    *,
    worker_counts: Sequence[int],
    steps_per_worker: int,
    scenario: str,
    order_cadence: float,
    max_time: float,
    worker_script: str | Path,
    workdir: str | Path,
    luajit_exe: str | None,
    request_timeout: float,
    seed_base: int = 9000,
) -> list[dict[str, Any]]:
    """Benchmark raw LuaJIT simulation speed across worker counts (baseline HordeAI)."""
    results: list[dict[str, Any]] = []
    baseline_1w_sps: float | None = None

    for n_workers in worker_counts:
        n = int(n_workers)
        if n < 1:
            continue
        with ParallelLuaJITPool(
            num_workers=n,
            worker_script=worker_script,
            workdir=workdir,
            luajit_exe=luajit_exe,
            request_timeout=request_timeout,
        ) as pool:
            reset_cfgs = [
                {
                    "seed": seed_base + w,
                    "scenario": scenario,
                    "hero_strategy": HERO_STRATEGIES[w % len(HERO_STRATEGIES)],
                    "domain_rand": False,
                    "order_cadence": order_cadence,
                    "max_time": max_time,
                    "policy_mode": "baseline",
                }
                for w in range(n)
            ]
            init_resps = pool.reset_all(reset_cfgs)
            # One untimed warmup step so JIT traces stabilize before timing.
            warm_resps = pool.step_all([{} for _ in range(n)], mode="baseline")
            prev_times: list[float] = []
            ep_counters = [n + w for w in range(n)]
            for w in range(n):
                if bool(warm_resps[w].get("done", False)):
                    rr = pool.reset_one(
                        w,
                        seed=seed_base + ep_counters[w],
                        scenario=scenario,
                        hero_strategy=HERO_STRATEGIES[w % len(HERO_STRATEGIES)],
                        domain_rand=False,
                        order_cadence=order_cadence,
                        max_time=max_time,
                        policy_mode="baseline",
                    )
                    ep_counters[w] += n
                    prev_times.append(float(rr.get("time", 0.0)))
                else:
                    prev_times.append(float(warm_resps[w].get("time", init_resps[w].get("time", 0.0))))

            total_env_steps = 0
            total_sim_s = 0.0
            total_agent_steps = 0
            empty_actions = [{} for _ in range(n)]

            t0 = time.perf_counter()
            for _ in range(steps_per_worker):
                resps = pool.step_all(empty_actions, mode="baseline")
                total_env_steps += n
                for w in range(n):
                    resp = resps[w]
                    cur_t = float(resp.get("time", prev_times[w]))
                    dt = cur_t - prev_times[w]
                    if dt > 0.0:
                        total_sim_s += dt
                    prev_times[w] = cur_t
                    raw_agents = resp.get("agents")
                    if isinstance(raw_agents, Mapping):
                        total_agent_steps += len(raw_agents)
                    if bool(resp.get("done", False)):
                        rr = pool.reset_one(
                            w,
                            seed=seed_base + ep_counters[w],
                            scenario=scenario,
                            hero_strategy=HERO_STRATEGIES[w % len(HERO_STRATEGIES)],
                            domain_rand=False,
                            order_cadence=order_cadence,
                            max_time=max_time,
                            policy_mode="baseline",
                        )
                        ep_counters[w] += n
                        prev_times[w] = float(rr.get("time", 0.0))
            wall_s = time.perf_counter() - t0

        env_sps = float(total_env_steps) / max(wall_s, 1e-9)
        sim_speedup = float(total_sim_s) / max(wall_s, 1e-9)
        agent_sps = float(total_agent_steps) / max(wall_s, 1e-9)

        if n == 1:
            baseline_1w_sps = env_sps
        scaling_eff: float | None = None
        if baseline_1w_sps is not None and baseline_1w_sps > 0.0:
            scaling_eff = (env_sps / (float(n) * baseline_1w_sps)) * 100.0

        results.append(
            {
                "num_workers": n,
                "steps_per_worker": int(steps_per_worker),
                "wall_time_s": round(wall_s, 4),
                "total_env_steps": int(total_env_steps),
                "env_steps_per_sec": round(env_sps, 2),
                "total_sim_seconds": round(total_sim_s, 3),
                "sim_seconds_per_wall_sec": round(sim_speedup, 2),
                "total_agent_steps": int(total_agent_steps),
                "agent_steps_per_sec": round(agent_sps, 1),
                "scaling_efficiency_pct": round(scaling_eff, 1) if scaling_eff is not None else None,
            }
        )

    return results


def format_markdown_report(report: Mapping[str, Any]) -> str:
    """Format a crisp Markdown summary table suitable for logs and handoff reports."""
    lines: list[str] = []
    cfg = report["config"]
    lines.append(
        f"# Winter Coop Evaluation & Sim-to-Real Report (`{cfg['scenario']}`, "
        f"{len(cfg['eval_seeds'])} held-out seeds across {len(cfg['hero_strategies'])} strategies)"
    )
    lines.append("")

    # 1. Policy comparison table
    lines.append("## 1. Policy Performance (Nominal vs Sim-to-Real Stress)")
    lines.append("")
    lines.append(
        "| Policy | Regime | Tactical | MeanRew | Spread | Clump | Role | Bal | Hazard | Stall | Ret% |"
    )
    lines.append(
        "| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
    )
    for p_name, p_data in report["policies"].items():
        s2r_ret = p_data["sim_to_real"]["tactical_score"]["retention_pct"]
        for r_name in ("nominal", "stress"):
            s = p_data[r_name]["summary"]
            m = s.get("metrics", {})
            ret_str = _fmt_pct(s2r_ret) if r_name == "stress" else "-"
            lines.append(
                f"| `{p_name}` | {r_name} | "
                f"{_fmt_num(s.get('tactical_score'))} | "
                f"{_fmt_num(s.get('mean_step_reward'))} | "
                f"{_fmt_num(m.get('angular_spread'))} | "
                f"{_fmt_num(m.get('clumping_rate'))} | "
                f"{_fmt_num(m.get('role_fidelity'))} | "
                f"{_fmt_num(m.get('pressure_balance'))} | "
                f"{_fmt_num(m.get('hazard_exposure_rate'))} | "
                f"{_fmt_num(m.get('stall_rate'))} | "
                f"{ret_str} |"
            )
    lines.append("")

    # 2. Paired deltas vs baseline
    paired = report.get("paired_deltas_vs_baseline", {})
    if paired:
        lines.append("## 2. Paired Deltas vs `baseline` (policy - baseline)")
        lines.append("")
        lines.append(
            "| Policy | Regime | ΔTactical | ΔSpread | ΔClump | ΔRole | ΔBal | ΔHazard | ΔStall | JS(bits) |"
        )
        lines.append(
            "| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
        )
        for p_name, regimes_d in paired.items():
            for r_name in ("nominal", "stress"):
                entry = regimes_d[r_name]
                d = entry["deltas"]
                shift = entry.get("action_shift")
                js_str = _fmt_num(shift["js_divergence_bits"], 4) if shift else "N/A"
                lines.append(
                    f"| `{p_name}` | {r_name} | "
                    f"{_fmt_num(d['tactical_score']['mean'], signed=True)} | "
                    f"{_fmt_num(d['angular_spread']['mean'], signed=True)} | "
                    f"{_fmt_num(d['clumping_rate']['mean'], signed=True)} | "
                    f"{_fmt_num(d['role_fidelity']['mean'], signed=True)} | "
                    f"{_fmt_num(d['pressure_balance']['mean'], signed=True)} | "
                    f"{_fmt_num(d['hazard_exposure_rate']['mean'], signed=True)} | "
                    f"{_fmt_num(d['stall_rate']['mean'], signed=True)} | "
                    f"{js_str} |"
                )
        lines.append("")

    # 3. Action distribution table
    lines.append("## 3. Action Distribution (0..8, Stress Regime)")
    lines.append("")
    header = "| Policy | " + " | ".join(f"A{i}" for i in range(ACT_DIM)) + " |"
    sep = "| :--- | " + " | ".join("---:" for _ in range(ACT_DIM)) + " |"
    lines.append(header)
    lines.append(sep)
    for p_name, p_data in report["policies"].items():
        dist = p_data["stress"]["summary"].get("action_distribution")
        if dist:
            cells = " | ".join(f"{v * 100.0:.1f}%" for v in dist)
        else:
            cells = " | ".join("N/A" for _ in range(ACT_DIM))
        lines.append(f"| `{p_name}` | {cells} |")
    lines.append("")

    # 4. Throughput benchmark table
    bench = report.get("throughput_benchmark", [])
    if bench:
        lines.append("## 4. LuaJIT Simulation Throughput Benchmark")
        lines.append("")
        lines.append(
            "| Workers | Wall (s) | Env Steps | Env Steps/s | Sim Sec / Wall Sec | Agent Steps/s | Scale Eff. |"
        )
        lines.append(
            "| ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
        )
        for row in bench:
            lines.append(
                f"| {row['num_workers']} | "
                f"{row['wall_time_s']:.3f} | "
                f"{row['total_env_steps']} | "
                f"{row['env_steps_per_sec']:.1f} | "
                f"{row['sim_seconds_per_wall_sec']:.1f}x | "
                f"{row['agent_steps_per_sec']:.0f} | "
                f"{_fmt_pct(row.get('scaling_efficiency_pct'))} |"
            )
        lines.append("")

    warnings = report.get("warnings", [])
    if warnings:
        lines.append("## Warnings")
        lines.append("")
        for w in warnings:
            lines.append(f"- {w}")
        lines.append("")

    return "\n".join(lines)


def evaluate_all(args: argparse.Namespace) -> dict[str, Any]:
    if args.torch_threads > 0:
        torch.set_num_threads(int(args.torch_threads))

    eval_seeds = _parse_eval_seeds(args.seeds)
    if args.all_strategy_pairs:
        eval_cases = [
            (seed, strategy) for seed in eval_seeds for strategy in HERO_STRATEGIES
        ]
    else:
        eval_cases = [
            (seed, HERO_STRATEGIES[i % len(HERO_STRATEGIES)])
            for i, seed in enumerate(eval_seeds)
        ]

    policies_spec: list[dict[str, Any]] = [
        {"name": "baseline", "mode": "baseline", "actor": None, "lua_path": None, "source": "native_horde_ai"}
    ]
    warnings: list[str] = []

    if args.nodr_checkpoint:
        actor_nodr, meta_nodr = load_actor_from_checkpoint(args.nodr_checkpoint)
        policies_spec.append(
            {
                "name": "rl_nodr",
                "mode": "external",
                "actor": actor_nodr,
                "lua_path": None,
                "source": str(Path(args.nodr_checkpoint).expanduser().resolve()),
                "metadata": meta_nodr,
            }
        )

    if args.dr_checkpoint:
        actor_dr, meta_dr = load_actor_from_checkpoint(args.dr_checkpoint)
        policies_spec.append(
            {
                "name": "rl_dr",
                "mode": "external",
                "actor": actor_dr,
                "lua_path": None,
                "source": str(Path(args.dr_checkpoint).expanduser().resolve()),
                "metadata": meta_dr,
            }
        )

    if args.lua_policy:
        lua_path = Path(args.lua_policy).expanduser().resolve()
        if not lua_path.is_file():
            raise FileNotFoundError(f"Exported Lua policy not found: {lua_path}")
        policies_spec.append(
            {
                "name": "exported_lua",
                "mode": "lua_policy",
                "actor": None,
                "lua_path": lua_path,
                "source": str(lua_path),
            }
        )

    pool_size = max(1, min(int(args.eval_workers), len(eval_cases)))
    policies_out: dict[str, Any] = {}

    with ParallelLuaJITPool(
        num_workers=pool_size,
        worker_script=args.worker_script,
        workdir=args.workdir,
        luajit_exe=args.luajit_exe,
        request_timeout=args.request_timeout,
    ) as pool:
        for spec in policies_spec:
            p_name = spec["name"]
            p_record: dict[str, Any] = {
                "mode": spec["mode"],
                "source": spec["source"],
            }
            for r_name in ("nominal", "stress"):
                r_cfg = REGIMES[r_name]
                summary, episodes = run_evaluation(
                    pool,
                    eval_cases=eval_cases,
                    scenario=args.scenario,
                    max_time=args.max_time,
                    order_cadence=r_cfg["order_cadence"],
                    physics=r_cfg["physics"],
                    policy_mode=spec["mode"],
                    actor=spec["actor"],
                    lua_policy_path=spec["lua_path"],
                )
                p_record[r_name] = {
                    "summary": summary,
                    "by_strategy": compute_strategy_breakdown(episodes),
                    "episodes": episodes,
                }

                # Surface missing telemetry explicitly rather than masking it.
                missing_keys = [
                    k for k in ALL_TRACKED_METRIC_KEYS if summary["metrics"].get(k) is None
                ]
                if missing_keys:
                    warnings.append(
                        f"{p_name}/{r_name}: missing worker metrics {missing_keys}"
                    )
                if summary.get("action_distribution") is None:
                    warnings.append(
                        f"{p_name}/{r_name}: action_distribution unavailable from worker"
                    )
                if summary.get("hang_count", 0) > 0:
                    warnings.append(
                        f"{p_name}/{r_name}: {summary['hang_count']} episode(s) reported hang/softlock"
                    )

            p_record["sim_to_real"] = compute_sim_to_real_retention(
                p_record["nominal"]["summary"],
                p_record["stress"]["summary"],
            )
            policies_out[p_name] = p_record

    baseline_data = policies_out["baseline"]
    paired_out: dict[str, Any] = {}
    for p_name, p_data in policies_out.items():
        if p_name == "baseline":
            continue
        paired_out[p_name] = {
            r_name: compute_paired_deltas(
                p_data[r_name]["episodes"],
                baseline_data[r_name]["episodes"],
                p_data[r_name]["summary"],
                baseline_data[r_name]["summary"],
            )
            for r_name in ("nominal", "stress")
        }

    benchmark_rows: list[dict[str, Any]] = []
    if not args.skip_benchmark:
        worker_counts = [int(x.strip()) for x in args.bench_workers.split(",") if x.strip()]
        benchmark_rows = run_throughput_benchmark(
            worker_counts=worker_counts,
            steps_per_worker=args.bench_steps,
            scenario=args.scenario,
            order_cadence=args.bench_cadence,
            max_time=args.max_time,
            worker_script=args.worker_script,
            workdir=args.workdir,
            luajit_exe=args.luajit_exe,
            request_timeout=args.request_timeout,
        )

    report: dict[str, Any] = {
        "config": {
            "scenario": str(args.scenario),
            "eval_seeds": eval_seeds,
            "all_strategy_pairs": bool(args.all_strategy_pairs),
            "eval_cases_count": len(eval_cases),
            "hero_strategies": list(HERO_STRATEGIES),
            "action_names": list(ACTION_NAMES),
            "reward_component_keys": list(REWARD_COMPONENT_KEYS),
            "behavioral_metric_keys": list(BEHAVIORAL_METRIC_KEYS),
            "regimes": REGIMES,
            "max_time": float(args.max_time),
            "nodr_checkpoint": str(args.nodr_checkpoint) if args.nodr_checkpoint else None,
            "dr_checkpoint": str(args.dr_checkpoint) if args.dr_checkpoint else None,
            "lua_policy": str(args.lua_policy) if args.lua_policy else None,
        },
        "policies": policies_out,
        "paired_deltas_vs_baseline": paired_out,
        "throughput_benchmark": benchmark_rows,
        "warnings": sorted(set(warnings)),
    }

    out_path = Path(args.out).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")

    print(format_markdown_report(report))
    print(f"Saved evaluation report to: {out_path}")
    return report


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Evaluate & benchmark Winter Coop HordeAI policies (Nominal vs Sim-to-Real Stress)."
    )
    parser.add_argument("--scenario", default="trolls")
    parser.add_argument("--seeds", default="5000..5011")
    parser.add_argument(
        "--all-strategy-pairs",
        action="store_true",
        help="Evaluate every (seed, strategy) combination instead of balanced pairing.",
    )
    parser.add_argument("--max-time", type=float, default=90.0)
    parser.add_argument("--eval-workers", type=int, default=6)
    parser.add_argument("--nodr-checkpoint", default=None)
    parser.add_argument("--dr-checkpoint", default=None)
    parser.add_argument("--lua-policy", default=None)
    parser.add_argument("--bench-workers", default="1,4,8")
    parser.add_argument("--bench-steps", type=int, default=60)
    parser.add_argument("--bench-cadence", type=float, default=0.2)
    parser.add_argument("--skip-benchmark", action="store_true")
    parser.add_argument("--torch-threads", type=int, default=2)
    parser.add_argument("--request-timeout", type=float, default=60.0)
    parser.add_argument("--worker-script", default=str(DEFAULT_WORKER_SCRIPT))
    parser.add_argument("--workdir", default=str(DEFAULT_WORKDIR))
    parser.add_argument("--luajit-exe", default=None)
    parser.add_argument("--out", default=str(DEFAULT_REPORT_OUT))
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    if args.max_time <= 0.0:
        parser.error("--max-time must be > 0")
    if args.eval_workers < 1:
        parser.error("--eval-workers must be >= 1")
    if args.bench_steps < 1:
        parser.error("--bench-steps must be >= 1")
    evaluate_all(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
