"""Pure-Lua policy exporter and Python<->LuaJIT numerical parity verifier.

Exports a 3-layer MLP actor (``28 -> H1 [tanh] -> H2 [tanh] -> 9``) into a
zero-dependency, zero-GC pure Lua 5.1 / LuaJIT module matching
``simulation/docs/RL_CONTRACT.md`` §5.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
from typing import Any, Mapping

import numpy as np
import torch
from torch import nn

try:
    from .luajit_bridge import discover_luajit_exe
except ImportError:
    from luajit_bridge import discover_luajit_exe

OBS_DIM = 28
ACT_DIM = 9

_NATURAL_RE = re.compile(r"(\d+)")


def _natural_key(text: str) -> list[Any]:
    return [int(tok) if tok.isdigit() else tok for tok in _NATURAL_RE.split(text)]


def _to_numpy(value: Any, name: str) -> np.ndarray:
    if isinstance(value, torch.Tensor):
        arr = value.detach().cpu().to(dtype=torch.float32).numpy()
    else:
        arr = np.asarray(value, dtype=np.float32)
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"Non-finite values found in {name!r}.")
    return arr


def _extract_linear_layers(
    actor_state_dict: Mapping[str, Any],
) -> tuple[list[tuple[str, np.ndarray, np.ndarray]], np.ndarray | None, np.ndarray | None]:
    """Extract the 3 linear layers (weight, bias) and optional obs normalization vectors."""
    obs_mean: np.ndarray | None = None
    obs_std: np.ndarray | None = None

    for key in ("obs_mean", "norm_mean"):
        if key in actor_state_dict:
            obs_mean = _to_numpy(actor_state_dict[key], key).reshape(-1)
            break
    for key in ("obs_std", "norm_std"):
        if key in actor_state_dict:
            obs_std = _to_numpy(actor_state_dict[key], key).reshape(-1)
            break

    # Exclude any critic/value tensors if a full actor-critic state dict is accidentally passed.
    ignored_prefixes = ("critic.", "value.", "v_net.", "vf.")
    layer_candidates: list[tuple[str, np.ndarray, np.ndarray]] = []
    for key, raw_val in actor_state_dict.items():
        if not key.endswith(".weight"):
            continue
        if key.startswith(ignored_prefixes):
            continue
        prefix = key[: -len(".weight")]
        bias_key = prefix + ".bias"
        if bias_key not in actor_state_dict:
            continue
        w = _to_numpy(raw_val, key)
        b = _to_numpy(actor_state_dict[bias_key], bias_key)
        if w.ndim != 2 or b.ndim != 1 or w.shape[0] != b.shape[0]:
            continue
        layer_candidates.append((prefix, w, b))

    # Preserve canonical definition order if keys use numeric Sequential indices.
    if len(layer_candidates) != 3:
        found = [(p, list(w.shape)) for p, w, _ in layer_candidates]
        raise ValueError(
            f"Expected exactly 3 linear layers (28 -> H1 -> H2 -> 9), "
            f"found {len(layer_candidates)}: {found}"
        )

    # Sort only if numeric layer naming clearly indicates sequence order.
    if all(_NATURAL_RE.search(p) for p, _, _ in layer_candidates):
        layer_candidates.sort(key=lambda item: _natural_key(item[0]))

    (_, w1, b1), (_, w2, b2), (_, w3, b3) = layer_candidates
    if w1.shape[1] != OBS_DIM:
        raise ValueError(f"Layer 1 input dim must be {OBS_DIM}, got shape {w1.shape}")
    if w2.shape[1] != w1.shape[0]:
        raise ValueError(
            f"Layer 2 input dim {w2.shape[1]} does not match Layer 1 output dim {w1.shape[0]}"
        )
    if w3.shape[1] != w2.shape[0]:
        raise ValueError(
            f"Layer 3 input dim {w3.shape[1]} does not match Layer 2 output dim {w2.shape[0]}"
        )
    if w3.shape[0] != ACT_DIM:
        raise ValueError(f"Layer 3 output dim must be {ACT_DIM}, got shape {w3.shape}")

    if (obs_mean is None) != (obs_std is None):
        raise ValueError("obs_mean and obs_std must either both be provided or both be omitted.")
    if obs_mean is not None and obs_std is not None:
        if obs_mean.shape != (OBS_DIM,) or obs_std.shape != (OBS_DIM,):
            raise ValueError(
                f"obs_mean/obs_std must have shape ({OBS_DIM},), "
                f"got {obs_mean.shape} and {obs_std.shape}"
            )
        obs_std = np.where(np.abs(obs_std) < 1e-8, 1.0, obs_std).astype(np.float32)

    return layer_candidates, obs_mean, obs_std


def _fmt_float(x: float) -> str:
    val = float(x)
    if val == 0.0:
        return "0.0"
    return f"{val:.9g}"


def _format_lua_array_1d(arr: np.ndarray, *, indent: str = "    ", per_line: int = 8) -> str:
    flat = np.asarray(arr, dtype=np.float32).reshape(-1)
    lines: list[str] = ["{"]
    for start in range(0, len(flat), per_line):
        chunk = ", ".join(_fmt_float(float(v)) for v in flat[start : start + per_line])
        suffix = "," if start + per_line < len(flat) else ""
        lines.append(f"{indent}{chunk}{suffix}")
    lines.append("}")
    return "\n".join(lines)


def _format_lua_value(value: Any, *, indent_level: int = 1) -> str:
    indent = "    " * indent_level
    inner_indent = "    " * (indent_level + 1)
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        if not np.isfinite(value):
            raise ValueError(f"Non-finite metadata float: {value}")
        return f"{value:.9g}"
    if isinstance(value, str):
        escaped = (
            value.replace("\\", "\\\\")
            .replace('"', '\\"')
            .replace("\r", "\\r")
            .replace("\n", "\\n")
            .replace("\t", "\\t")
        )
        return f'"{escaped}"'
    if value is None:
        return "nil"
    if isinstance(value, Mapping):
        if not value:
            return "{}"
        lines = ["{"]
        items = list(value.items())
        for idx, (k, v) in enumerate(items):
            key_str = str(k)
            if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key_str):
                lua_key = key_str
            else:
                lua_key = f"[{_format_lua_value(key_str)}]"
            comma = "," if idx < len(items) - 1 else ""
            lines.append(
                f"{inner_indent}{lua_key} = {_format_lua_value(v, indent_level=indent_level + 1)}{comma}"
            )
        lines.append(f"{indent}}}")
        return "\n".join(lines)
    if isinstance(value, (list, tuple)):
        if not value:
            return "{}"
        rendered = ", ".join(
            _format_lua_value(v, indent_level=indent_level + 1) for v in value
        )
        return "{ " + rendered + " }"
    if isinstance(value, (np.integer, np.floating, np.bool_)):
        return _format_lua_value(value.item(), indent_level=indent_level)
    raise TypeError(f"Unsupported metadata type for Lua export: {type(value).__name__}")


def export_actor_to_lua(
    actor_state_dict: Mapping[str, Any],
    output_lua_path: str | os.PathLike[str],
    metadata: Mapping[str, Any] | None = None,
) -> Path:
    """Export an actor ``state_dict`` (28 -> H1 -> H2 -> 9, tanh) to pure Lua 5.1/LuaJIT.

    Parameters
    ----------
    actor_state_dict:
        PyTorch ``state_dict`` (or dict with NumPy arrays) containing 3 linear layers
        and optional ``obs_mean`` / ``obs_std`` vectors.
    output_lua_path:
        Destination path for the generated Lua module (e.g. ``exported_horde_policy.lua``).
    metadata:
        Optional JSON/Lua-serializable metadata dict (also inspected for ``obs_mean`` /
        ``obs_std`` if absent from ``actor_state_dict``).
    """
    layers, obs_mean, obs_std = _extract_linear_layers(actor_state_dict)
    meta_clean: dict[str, Any] = dict(metadata) if metadata else {}

    if obs_mean is None and "obs_mean" in meta_clean and "obs_std" in meta_clean:
        obs_mean = _to_numpy(meta_clean.pop("obs_mean"), "metadata.obs_mean").reshape(-1)
        obs_std = _to_numpy(meta_clean.pop("obs_std"), "metadata.obs_std").reshape(-1)
        if obs_mean.shape != (OBS_DIM,) or obs_std.shape != (OBS_DIM,):
            raise ValueError(
                f"metadata obs_mean/obs_std must have shape ({OBS_DIM},), "
                f"got {obs_mean.shape} and {obs_std.shape}"
            )
        obs_std = np.where(np.abs(obs_std) < 1e-8, 1.0, obs_std).astype(np.float32)

    (_, w1, b1), (_, w2, b2), (_, w3, b3) = layers
    h1 = int(w1.shape[0])
    h2 = int(w2.shape[0])
    use_norm = obs_mean is not None and obs_std is not None

    norm_lua = ""
    if use_norm:
        assert obs_mean is not None and obs_std is not None
        norm_lua = (
            "local OBS_MEAN = " + _format_lua_array_1d(obs_mean, per_line=7) + "\n\n"
            "local OBS_STD = " + _format_lua_array_1d(obs_std, per_line=7) + "\n"
        )
    else:
        norm_lua = "local OBS_MEAN = nil\nlocal OBS_STD = nil\n"

    # Preallocate exact scratch arrays so M.forward / M.act allocate zero tables on hot path.
    zeros_x = ", ".join(["0.0"] * OBS_DIM)
    zeros_h1 = ", ".join(["0.0"] * h1)
    zeros_h2 = ", ".join(["0.0"] * h2)
    zeros_out = ", ".join(["0.0"] * ACT_DIM)

    lua_source = f"""-- Auto-generated by simulation/python/export_policy_lua.py
-- Frozen contract: simulation/docs/RL_CONTRACT.md §5
-- Pure Lua 5.1 / LuaJIT module: zero FFI, zero I/O, zero dynamic table allocation per call.
-- Note: M.forward(obs) returns a reused scratch table (_logits[1..9]); copy values if retaining.

local M = {{}}

M.OBS_DIM = {OBS_DIM}
M.ACT_DIM = {ACT_DIM}
M.HIDDEN = {{ {h1}, {h2} }}
M.USE_NORM = {"true" if use_norm else "false"}
M.METADATA = {_format_lua_value(meta_clean, indent_level=0)}

local exp = math.exp
local tanh = math.tanh
if not tanh then
    tanh = function(x)
        if x >= 20.0 then return 1.0 end
        if x <= -20.0 then return -1.0 end
        local e2 = exp(2.0 * x)
        return (e2 - 1.0) / (e2 + 1.0)
    end
end

local OBS_DIM = {OBS_DIM}
local H1 = {h1}
local H2 = {h2}
local ACT_DIM = {ACT_DIM}
local USE_NORM = {"true" if use_norm else "false"}

{norm_lua}
-- Row-major weights: W1[H1 x OBS_DIM], W2[H2 x H1], W3[ACT_DIM x H2]
local W1 = {_format_lua_array_1d(w1, per_line=8)}

local B1 = {_format_lua_array_1d(b1, per_line=8)}

local W2 = {_format_lua_array_1d(w2, per_line=8)}

local B2 = {_format_lua_array_1d(b2, per_line=8)}

local W3 = {_format_lua_array_1d(w3, per_line=8)}

local B3 = {_format_lua_array_1d(b3, per_line=8)}

-- Preallocated scratch buffers (zero GC per inference call)
local _x = {{ {zeros_x} }}
local _h1 = {{ {zeros_h1} }}
local _h2 = {{ {zeros_h2} }}
local _logits = {{ {zeros_out} }}

--- Compute action logits[1..9] from 1-based observation table obs[1..28].
function M.forward(obs)
    local x = obs
    if USE_NORM then
        for i = 1, OBS_DIM do
            _x[i] = ((obs[i] or 0.0) - OBS_MEAN[i]) / OBS_STD[i]
        end
        x = _x
    end

    local rowOffset = 0
    for j = 1, H1 do
        local acc = B1[j]
        for i = 1, OBS_DIM do
            acc = acc + W1[rowOffset + i] * (x[i] or 0.0)
        end
        _h1[j] = tanh(acc)
        rowOffset = rowOffset + OBS_DIM
    end

    rowOffset = 0
    for j = 1, H2 do
        local acc = B2[j]
        for i = 1, H1 do
            acc = acc + W2[rowOffset + i] * _h1[i]
        end
        _h2[j] = tanh(acc)
        rowOffset = rowOffset + H1
    end

    rowOffset = 0
    for j = 1, ACT_DIM do
        local acc = B3[j]
        for i = 1, H2 do
            acc = acc + W3[rowOffset + i] * _h2[i]
        end
        _logits[j] = acc
        rowOffset = rowOffset + H2
    end

    return _logits
end

--- Deterministic greedy action selection.
--- Returns 0-based action_id (0..8) and reused logits[1..9] table.
function M.act(obs)
    local logits = M.forward(obs)
    local bestIdx = 1
    local bestVal = logits[1]
    for i = 2, ACT_DIM do
        local v = logits[i]
        if v > bestVal then
            bestVal = v
            bestIdx = i
        end
    end
    return bestIdx - 1, logits
end

return M
"""
    out_path = Path(output_lua_path).expanduser().resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(lua_source, encoding="utf-8", newline="\n")
    return out_path


def build_actor_module_from_state_dict(
    actor_state_dict: Mapping[str, Any],
) -> tuple[nn.Sequential, np.ndarray | None, np.ndarray | None]:
    """Reconstruct a matching ``nn.Sequential`` actor from a 3-layer state dict."""
    layers, obs_mean, obs_std = _extract_linear_layers(actor_state_dict)
    (_, w1, b1), (_, w2, b2), (_, w3, b3) = layers
    h1 = int(w1.shape[0])
    h2 = int(w2.shape[0])

    model = nn.Sequential(
        nn.Linear(OBS_DIM, h1),
        nn.Tanh(),
        nn.Linear(h1, h2),
        nn.Tanh(),
        nn.Linear(h2, ACT_DIM),
    )
    with torch.no_grad():
        model[0].weight.copy_(torch.from_numpy(w1))
        model[0].bias.copy_(torch.from_numpy(b1))
        model[2].weight.copy_(torch.from_numpy(w2))
        model[2].bias.copy_(torch.from_numpy(b2))
        model[4].weight.copy_(torch.from_numpy(w3))
        model[4].bias.copy_(torch.from_numpy(b3))
    model.eval()
    return model, obs_mean, obs_std


def verify_python_lua_parity(
    actor_module: nn.Module,
    lua_path: str | os.PathLike[str],
    num_samples: int = 200,
    seed: int = 12345,
    *,
    atol: float = 1e-5,
    obs_mean: np.ndarray | torch.Tensor | None = None,
    obs_std: np.ndarray | torch.Tensor | None = None,
    luajit_exe: str | os.PathLike[str] | None = None,
) -> dict[str, Any]:
    """Verify exact numerical parity between PyTorch ``actor_module`` and exported Lua.

    Asserts ``max(|python_logits - lua_logits|) < atol`` (default ``1e-5``) and
    ``100%`` argmax action agreement across ``num_samples`` deterministic observations.

    Note: If ``obs_mean`` and ``obs_std`` are passed explicitly, observations are
    normalized before calling ``actor_module`` (matching an un-normalized Sequential
    actor paired with exported normalization stats). If the module applies its own
    internal normalization, leave both arguments as ``None``.
    """
    if num_samples < 1:
        raise ValueError(f"num_samples must be >= 1, got {num_samples}")

    lua_file = Path(lua_path).expanduser().resolve()
    if not lua_file.is_file():
        raise FileNotFoundError(f"Exported Lua policy not found: {lua_file}")
    exe = discover_luajit_exe(luajit_exe)

    rng = np.random.default_rng(seed)
    obs = np.empty((num_samples, OBS_DIM), dtype=np.float32)
    half = num_samples // 2
    obs[:half] = rng.uniform(-1.5, 1.5, size=(half, OBS_DIM)).astype(np.float32)
    obs[half:] = np.clip(rng.normal(0.0, 0.85, size=(num_samples - half, OBS_DIM)), -2.0, 2.0).astype(
        np.float32
    )
    if num_samples >= 3:
        obs[0].fill(0.0)
        obs[1].fill(1.0)
        obs[2].fill(-1.0)

    py_input = obs
    if obs_mean is not None or obs_std is not None:
        if obs_mean is None or obs_std is None:
            raise ValueError("obs_mean and obs_std must both be provided or both be None.")
        mean_arr = _to_numpy(obs_mean, "obs_mean").reshape(1, OBS_DIM)
        std_arr = _to_numpy(obs_std, "obs_std").reshape(1, OBS_DIM)
        std_arr = np.where(np.abs(std_arr) < 1e-8, 1.0, std_arr).astype(np.float32)
        py_input = (obs - mean_arr) / std_arr

    was_training = actor_module.training
    actor_module.eval()
    try:
        with torch.no_grad():
            py_logits = actor_module(torch.from_numpy(py_input)).detach().cpu().numpy()
    finally:
        if was_training:
            actor_module.train()

    if py_logits.shape != (num_samples, ACT_DIM):
        raise ValueError(
            f"PyTorch actor returned shape {py_logits.shape}, expected ({num_samples}, {ACT_DIM})"
        )

    lua_path_escaped = str(lua_file).replace("\\", "\\\\").replace('"', '\\"')
    harness_code = f"""
local policy = dofile("{lua_path_escaped}")
assert(policy.OBS_DIM == {OBS_DIM}, "OBS_DIM mismatch")
assert(policy.ACT_DIM == {ACT_DIM}, "ACT_DIM mismatch")

for line in io.stdin:lines() do
    local obs = {{}}
    local idx = 0
    for tok in string.gmatch(line, "%S+") do
        idx = idx + 1
        obs[idx] = tonumber(tok)
    end
    assert(idx == {OBS_DIM}, "expected {OBS_DIM} floats, got " .. tostring(idx))
    local act, logits = policy.act(obs)
    local out = {{ tostring(act) }}
    for j = 1, {ACT_DIM} do
        out[j + 1] = string.format("%.17g", logits[j])
    end
    io.write(table.concat(out, " "), "\\n")
end
io.flush()
"""
    stdin_payload = "\n".join(
        " ".join(f"{float(v):.9g}" for v in row) for row in obs
    ) + "\n"

    with tempfile.TemporaryDirectory(prefix="wc_lua_parity_") as tmp_dir:
        harness_path = Path(tmp_dir) / "verify_parity.lua"
        harness_path.write_text(harness_code, encoding="utf-8", newline="\n")

        popen_kwargs: dict[str, Any] = {
            "input": stdin_payload,
            "text": True,
            "encoding": "utf-8",
            "capture_output": True,
            "timeout": 60.0,
        }
        create_no_window = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and create_no_window:
            popen_kwargs["creationflags"] = create_no_window

        proc = subprocess.run([exe, str(harness_path)], **popen_kwargs)
        if proc.returncode != 0:
            raise RuntimeError(
                f"LuaJIT parity verification failed (rc={proc.returncode}):\n{proc.stderr}"
            )

    out_lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip()]
    if len(out_lines) != num_samples:
        raise RuntimeError(
            f"Expected {num_samples} output lines from LuaJIT, got {len(out_lines)}"
        )

    lua_acts = np.empty((num_samples,), dtype=np.int64)
    lua_logits = np.empty((num_samples, ACT_DIM), dtype=np.float64)
    for i, line in enumerate(out_lines):
        parts = line.split()
        if len(parts) != ACT_DIM + 1:
            raise RuntimeError(
                f"Malformed LuaJIT output on row {i}: expected {ACT_DIM + 1} tokens, got {len(parts)}"
            )
        lua_acts[i] = int(parts[0])
        lua_logits[i] = [float(x) for x in parts[1:]]

    diffs = np.abs(py_logits.astype(np.float64) - lua_logits)
    max_abs_diff = float(np.max(diffs))
    mean_abs_diff = float(np.mean(diffs))
    py_acts = np.argmax(py_logits, axis=1)
    matches = int(np.sum(py_acts == lua_acts))
    agreement = float(matches) / float(num_samples)

    report = {
        "num_samples": int(num_samples),
        "seed": int(seed),
        "atol": float(atol),
        "max_abs_diff": max_abs_diff,
        "mean_abs_diff": mean_abs_diff,
        "argmax_matches": matches,
        "argmax_agreement": agreement,
        "passed": bool(max_abs_diff < atol and matches == num_samples),
    }

    if max_abs_diff >= atol:
        raise AssertionError(
            f"Python/LuaJIT logit parity FAILED: max_abs_diff={max_abs_diff:.3e} >= atol={atol:.3e}"
        )
    if matches != num_samples:
        raise AssertionError(
            f"Python/LuaJIT argmax agreement FAILED: {matches}/{num_samples} ({agreement:.2%})"
        )
    return report


def _unwrap_checkpoint(ckpt: Any) -> tuple[dict[str, Any], dict[str, Any]]:
    if not isinstance(ckpt, Mapping):
        raise TypeError(f"Checkpoint must be a mapping/state_dict, got {type(ckpt).__name__}")

    metadata: dict[str, Any] = {}
    if isinstance(ckpt.get("metadata"), Mapping):
        metadata.update(ckpt["metadata"])

    for key in ("algorithm", "seed", "trained_steps", "scenario", "notes"):
        if key in ckpt and key not in metadata:
            metadata[key] = ckpt[key]

    state_dict: Mapping[str, Any] | None = None
    for sd_key in ("actor_state_dict", "actor", "state_dict"):
        if sd_key in ckpt and isinstance(ckpt[sd_key], Mapping):
            state_dict = ckpt[sd_key]
            break
    if state_dict is None:
        state_dict = ckpt

    merged_sd = dict(state_dict)
    for norm_key in ("obs_mean", "obs_std", "norm_mean", "norm_std"):
        if norm_key in ckpt and norm_key not in merged_sd:
            merged_sd[norm_key] = ckpt[norm_key]

    return merged_sd, metadata


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Export a trained Winter Coop Horde actor checkpoint to pure Lua 5.1/LuaJIT."
    )
    parser.add_argument("--checkpoint", required=True, help="Path to PyTorch .pt checkpoint.")
    parser.add_argument(
        "--out",
        required=True,
        help="Destination path for exported Lua policy module.",
    )
    parser.add_argument(
        "--verify",
        action="store_true",
        help="Run Python vs LuaJIT numerical parity verification after export.",
    )
    parser.add_argument(
        "--num-samples",
        type=int,
        default=200,
        help="Number of random observations for parity verification (default: 200).",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=12345,
        help="RNG seed for parity verification (default: 12345).",
    )
    parser.add_argument(
        "--atol",
        type=float,
        default=1e-5,
        help="Maximum allowed absolute logit difference (default: 1e-5).",
    )
    parser.add_argument(
        "--luajit-exe",
        default=None,
        help="Optional explicit path to luajit-cli.exe.",
    )
    args = parser.parse_args(argv)

    ckpt_path = Path(args.checkpoint).expanduser().resolve()
    if not ckpt_path.is_file():
        raise FileNotFoundError(f"Checkpoint file not found: {ckpt_path}")

    ckpt = torch.load(ckpt_path, map_location="cpu", weights_only=True)
    actor_sd, metadata = _unwrap_checkpoint(ckpt)
    out_path = export_actor_to_lua(actor_sd, args.out, metadata=metadata)

    summary: dict[str, Any] = {"exported_lua": str(out_path)}
    if args.verify:
        model, obs_mean, obs_std = build_actor_module_from_state_dict(actor_sd)
        parity = verify_python_lua_parity(
            model,
            out_path,
            num_samples=args.num_samples,
            seed=args.seed,
            atol=args.atol,
            obs_mean=obs_mean,
            obs_std=obs_std,
            luajit_exe=args.luajit_exe,
        )
        summary["parity"] = parity

    print(json.dumps(summary, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
