"""Persistent LuaJIT worker bridge and parallel process pool for Winter Coop Simulation Lab.

Implements the line-delimited JSON IPC protocol frozen in ``simulation/docs/RL_CONTRACT.md`` §4.
Pure standard-library module (no NumPy/PyTorch dependency).
"""

from __future__ import annotations

from collections import deque
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import queue
import shutil
import subprocess
import threading
import time
from typing import Any, Mapping, Sequence


class LuaJITBridgeError(RuntimeError):
    """Raised when launching, communicating with, or parsing from a LuaJIT worker fails."""


class LuaJITWorkerError(LuaJITBridgeError):
    """Raised when a LuaJIT worker returns a JSON error payload (``ok: false``)."""


def discover_luajit_exe(explicit_path: str | os.PathLike[str] | None = None) -> str:
    """Locate ``luajit-cli.exe`` / ``luajit``.

    Search order:
      1. ``explicit_path`` argument (if provided)
      2. ``LUAJIT_EXE`` environment variable (if non-empty)
      3. ``%USERPROFILE%\\tools\\luajit\\bin\\luajit-cli.exe``
      4. ``luajit-cli.exe``, ``luajit-cli``, or ``luajit`` on ``PATH``
    """
    if explicit_path is not None and str(explicit_path).strip():
        candidate = Path(explicit_path).expanduser()
        if candidate.is_file():
            return str(candidate.resolve())
        raise FileNotFoundError(f"Explicit LuaJIT executable not found: {candidate}")

    env_val = os.environ.get("LUAJIT_EXE", "").strip()
    if env_val:
        candidate = Path(env_val).expanduser()
        if candidate.is_file():
            return str(candidate.resolve())
        raise FileNotFoundError(
            f"LUAJIT_EXE environment variable points to missing file: {candidate}"
        )

    searched: list[str] = []
    home_candidates: list[Path] = []
    user_profile = os.environ.get("USERPROFILE", "").strip()
    if user_profile:
        home_candidates.append(
            Path(user_profile) / "tools" / "luajit" / "bin" / "luajit-cli.exe"
        )
    fallback_home = Path.home() / "tools" / "luajit" / "bin" / "luajit-cli.exe"
    if fallback_home not in home_candidates:
        home_candidates.append(fallback_home)

    for candidate in home_candidates:
        searched.append(str(candidate))
        if candidate.is_file():
            return str(candidate.resolve())

    for cmd_name in ("luajit-cli.exe", "luajit-cli", "luajit"):
        searched.append(f"PATH:{cmd_name}")
        found = shutil.which(cmd_name)
        if found:
            return str(Path(found).resolve())

    raise FileNotFoundError(
        "Could not locate LuaJIT executable. Searched: " + ", ".join(searched)
    )


def _json_default(obj: Any) -> Any:
    """Convert scalar-like objects (e.g., numpy scalars) cleanly for JSON encoding."""
    if hasattr(obj, "item") and callable(obj.item):
        return obj.item()
    raise TypeError(f"Object of type {type(obj).__name__} is not JSON serializable")


def _sanitize_actions(actions: Mapping[str, Any] | None) -> dict[str, int]:
    if not actions:
        return {}
    clean: dict[str, int] = {}
    for unit_id, act in actions.items():
        if hasattr(act, "item") and callable(act.item):
            act = act.item()
        if isinstance(act, bool) or not isinstance(act, int):
            raise TypeError(
                f"Action for unit {unit_id!r} must be an integer, got {type(act).__name__}: {act!r}"
            )
        clean[str(unit_id)] = int(act)
    return clean


class LuaJITWorker:
    """Persistent single ``luajit-cli.exe`` subprocess communicating via JSON lines."""

    def __init__(
        self,
        worker_script: str | os.PathLike[str],
        workdir: str | os.PathLike[str] | None = None,
        luajit_exe: str | os.PathLike[str] | None = None,
        request_timeout: float = 60.0,
        extra_args: Sequence[str] | None = None,
    ) -> None:
        self.worker_script = Path(worker_script).expanduser().resolve()
        if not self.worker_script.is_file():
            raise FileNotFoundError(f"Lua worker script not found: {self.worker_script}")

        if workdir is None:
            self.workdir = self.worker_script.parent
        else:
            self.workdir = Path(workdir).expanduser().resolve()
            if not self.workdir.is_dir():
                raise FileNotFoundError(f"Lua worker workdir does not exist: {self.workdir}")

        self.luajit_exe = discover_luajit_exe(luajit_exe)
        self.request_timeout = float(request_timeout)
        self.extra_args = list(extra_args) if extra_args else []

        self._lock = threading.Lock()
        self._stderr_lines: deque[str] = deque(maxlen=200)
        self._stdout_queue: queue.Queue[str | None] = queue.Queue()
        self._closed = False

        cmd = [self.luajit_exe, str(self.worker_script), *self.extra_args]
        popen_kwargs: dict[str, Any] = {
            "cwd": str(self.workdir),
            "stdin": subprocess.PIPE,
            "stdout": subprocess.PIPE,
            "stderr": subprocess.PIPE,
            "text": True,
            "encoding": "utf-8",
            "errors": "replace",
            "bufsize": 1,
        }
        create_no_window = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        if os.name == "nt" and create_no_window:
            popen_kwargs["creationflags"] = create_no_window

        try:
            self._proc = subprocess.Popen(cmd, **popen_kwargs)
        except OSError as exc:
            raise LuaJITBridgeError(
                f"Failed to launch LuaJIT worker {cmd!r} in {self.workdir}: {exc}"
            ) from exc

        self._stdout_thread = threading.Thread(
            target=self._pump_stdout,
            name=f"luajit-stdout-{self._proc.pid}",
            daemon=True,
        )
        self._stderr_thread = threading.Thread(
            target=self._pump_stderr,
            name=f"luajit-stderr-{self._proc.pid}",
            daemon=True,
        )
        self._stdout_thread.start()
        self._stderr_thread.start()

    def _pump_stdout(self) -> None:
        stream = self._proc.stdout
        if stream is None:
            self._stdout_queue.put(None)
            return
        try:
            for line in stream:
                self._stdout_queue.put(line)
        except (OSError, ValueError):
            pass
        finally:
            self._stdout_queue.put(None)

    def _pump_stderr(self) -> None:
        stream = self._proc.stderr
        if stream is None:
            return
        try:
            for line in stream:
                self._stderr_lines.append(line.rstrip("\r\n"))
        except (OSError, ValueError):
            pass

    @property
    def is_alive(self) -> bool:
        return not self._closed and self._proc.poll() is None

    @property
    def pid(self) -> int:
        return self._proc.pid

    def stderr_tail(self, max_lines: int = 40) -> str:
        lines = list(self._stderr_lines)[-max_lines:]
        return "\n".join(lines)

    def _format_failure(self, message: str) -> str:
        rc = self._proc.poll()
        stderr = self.stderr_tail()
        parts = [message, f"script={self.worker_script}", f"returncode={rc}"]
        if stderr:
            parts.append(f"stderr:\n{stderr}")
        return " | ".join(parts[:3]) + (f"\n{parts[3]}" if len(parts) > 3 else "")

    def send(self, payload: Mapping[str, Any]) -> dict[str, Any]:
        """Send one JSON command line and parse one JSON response object."""
        encoded = json.dumps(
            payload,
            separators=(",", ":"),
            allow_nan=False,
            default=_json_default,
        )
        with self._lock:
            if self._closed:
                raise LuaJITBridgeError("Cannot send command to a closed LuaJITWorker.")
            if self._proc.poll() is not None:
                raise LuaJITBridgeError(
                    self._format_failure("LuaJIT worker exited unexpectedly before send.")
                )
            stdin = self._proc.stdin
            if stdin is None:
                raise LuaJITBridgeError("LuaJIT worker stdin pipe is unavailable.")

            try:
                stdin.write(encoded + "\n")
                stdin.flush()
            except (BrokenPipeError, OSError, ValueError) as exc:
                raise LuaJITBridgeError(
                    self._format_failure(f"Failed writing command to LuaJIT worker: {exc}")
                ) from exc

            deadline = time.monotonic() + float(self.request_timeout)
            while True:
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    self.close()
                    raise LuaJITBridgeError(
                        self._format_failure(
                            f"Timed out after {self.request_timeout:.1f}s waiting for "
                            f"response to cmd={payload.get('cmd')!r}; worker closed to prevent desync."
                        )
                    )
                try:
                    raw_line = self._stdout_queue.get(timeout=remaining)
                except queue.Empty as exc:
                    self.close()
                    raise LuaJITBridgeError(
                        self._format_failure(
                            f"Timed out after {self.request_timeout:.1f}s waiting for "
                            f"response to cmd={payload.get('cmd')!r}; worker closed to prevent desync."
                        )
                    ) from exc

                if raw_line is None:
                    # Wait briefly for process exit code and stderr drain.
                    try:
                        self._proc.wait(timeout=0.5)
                    except subprocess.TimeoutExpired:
                        pass
                    self._stderr_thread.join(timeout=0.2)
                    raise LuaJITBridgeError(
                        self._format_failure(
                            f"LuaJIT worker closed stdout (EOF) while handling cmd={payload.get('cmd')!r}."
                        )
                    )

                line = raw_line.strip()
                if not line:
                    continue

                def _reject_nonfinite(tok: str) -> Any:
                    raise ValueError(f"Non-finite JSON constant: {tok}")

                try:
                    response = json.loads(line, parse_constant=_reject_nonfinite)
                except (json.JSONDecodeError, ValueError) as exc:
                    self._stderr_thread.join(timeout=0.1)
                    raise LuaJITBridgeError(
                        self._format_failure(
                            f"Invalid JSON from LuaJIT worker ({exc}): {line[:400]!r}"
                        )
                    ) from exc

                if not isinstance(response, dict):
                    raise LuaJITBridgeError(
                        self._format_failure(
                            f"Expected JSON object response, got {type(response).__name__}: {line[:200]!r}"
                        )
                    )

                if response.get("ok") is False:
                    err_msg = response.get("error", "unspecified worker error")
                    raise LuaJITWorkerError(
                        self._format_failure(
                            f"Worker rejected cmd={payload.get('cmd')!r}: {err_msg}"
                        )
                    )
                return response

    def reset(
        self,
        *,
        seed: int | None = None,
        scenario: str = "trolls",
        hero_strategy: str = "balanced",
        domain_rand: bool = True,
        order_cadence: float = 0.2,
        max_time: float = 90.0,
        **extra: Any,
    ) -> dict[str, Any]:
        """Send a ``reset`` command matching ``RL_CONTRACT.md`` §4."""
        payload: dict[str, Any] = {
            "cmd": "reset",
            "scenario": str(scenario),
            "hero_strategy": str(hero_strategy),
            "domain_rand": bool(domain_rand),
            "order_cadence": float(order_cadence),
            "max_time": float(max_time),
        }
        if seed is not None:
            payload["seed"] = int(seed)
        payload.update(extra)
        return self.send(payload)

    def step(
        self,
        actions: Mapping[str, Any] | None = None,
        *,
        mode: str | None = None,
        **extra: Any,
    ) -> dict[str, Any]:
        """Send a ``step`` command matching ``RL_CONTRACT.md`` §4."""
        payload: dict[str, Any] = {
            "cmd": "step",
            "actions": _sanitize_actions(actions),
        }
        if mode is not None:
            payload["mode"] = str(mode)
        payload.update(extra)
        return self.send(payload)

    def eval_policy(
        self,
        policy_path: str | os.PathLike[str] | None = None,
        **extra: Any,
    ) -> dict[str, Any]:
        """Send an ``eval_policy`` command to the LuaJIT worker."""
        payload: dict[str, Any] = {"cmd": "eval_policy"}
        if policy_path is not None:
            payload["policy_path"] = str(Path(policy_path).expanduser().resolve())
        payload.update(extra)
        return self.send(payload)

    def quit(self, timeout: float = 2.0) -> None:
        """Ask the worker to shut down cleanly if it is still running."""
        with self._lock:
            if self._closed or self._proc.poll() is not None:
                return
            stdin = self._proc.stdin
            if stdin is not None:
                try:
                    stdin.write('{"cmd":"quit"}\n')
                    stdin.flush()
                except (BrokenPipeError, OSError, ValueError):
                    return
            try:
                self._proc.wait(timeout=timeout)
            except subprocess.TimeoutExpired:
                pass

    def close(self) -> None:
        """Idempotently shut down the LuaJIT subprocess and close all pipes."""
        with self._lock:
            if self._closed:
                return
            self._closed = True

            stdin = self._proc.stdin
            if self._proc.poll() is None and stdin is not None:
                try:
                    stdin.write('{"cmd":"quit"}\n')
                    stdin.flush()
                except (BrokenPipeError, OSError, ValueError):
                    pass

            if stdin is not None:
                try:
                    stdin.close()
                except (OSError, ValueError):
                    pass

            if self._proc.poll() is None:
                try:
                    self._proc.wait(timeout=1.5)
                except subprocess.TimeoutExpired:
                    self._proc.terminate()
                    try:
                        self._proc.wait(timeout=1.5)
                    except subprocess.TimeoutExpired:
                        self._proc.kill()
                        try:
                            self._proc.wait(timeout=1.0)
                        except subprocess.TimeoutExpired:
                            pass

            self._stdout_thread.join(timeout=0.5)
            self._stderr_thread.join(timeout=0.5)

            for stream in (self._proc.stdout, self._proc.stderr):
                if stream is not None:
                    try:
                        stream.close()
                    except (OSError, ValueError):
                        pass

    def __enter__(self) -> LuaJITWorker:
        return self

    def __exit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        self.close()

    def __del__(self) -> None:
        try:
            self.close()
        except Exception:
            pass


class ParallelLuaJITPool:
    """Vectorized pool of ``N`` independent LuaJIT worker processes.

    Uses ``ThreadPoolExecutor`` so Python releases the GIL while each LuaJIT process
    computes concurrently across CPU cores.
    """

    def __init__(
        self,
        num_workers: int,
        worker_script: str | os.PathLike[str],
        workdir: str | os.PathLike[str] | None = None,
        luajit_exe: str | os.PathLike[str] | None = None,
        request_timeout: float = 60.0,
        extra_args: Sequence[str] | None = None,
    ) -> None:
        if num_workers < 1:
            raise ValueError(f"num_workers must be >= 1, got {num_workers}")

        self.num_workers = int(num_workers)
        self.luajit_exe = discover_luajit_exe(luajit_exe)
        self.workers: list[LuaJITWorker] = []
        self._closed = False

        try:
            for _ in range(self.num_workers):
                self.workers.append(
                    LuaJITWorker(
                        worker_script=worker_script,
                        workdir=workdir,
                        luajit_exe=self.luajit_exe,
                        request_timeout=request_timeout,
                        extra_args=extra_args,
                    )
                )
        except Exception:
            for worker in self.workers:
                worker.close()
            self.workers.clear()
            raise

        self._executor = ThreadPoolExecutor(
            max_workers=self.num_workers,
            thread_name_prefix="wc-luajit-pool",
        )

    def __len__(self) -> int:
        return len(self.workers)

    def _ensure_open(self) -> None:
        if self._closed:
            raise LuaJITBridgeError("ParallelLuaJITPool is closed.")

    def reset_one(self, index: int, **kwargs: Any) -> dict[str, Any]:
        self._ensure_open()
        return self.workers[index].reset(**kwargs)

    def step_one(
        self,
        index: int,
        actions: Mapping[str, Any] | None = None,
        *,
        mode: str | None = None,
        **extra: Any,
    ) -> dict[str, Any]:
        self._ensure_open()
        return self.workers[index].step(actions=actions, mode=mode, **extra)

    def reset_all(
        self,
        configs: Sequence[Mapping[str, Any]] | None = None,
        **common_kwargs: Any,
    ) -> list[dict[str, Any]]:
        """Reset all workers in parallel, preserving index order ``0..N-1``."""
        self._ensure_open()
        if configs is not None and len(configs) != self.num_workers:
            raise ValueError(
                f"Expected {self.num_workers} reset configs, got {len(configs)}"
            )

        def _run(i: int) -> dict[str, Any]:
            kwargs = dict(common_kwargs)
            if configs is not None:
                kwargs.update(configs[i])
            return self.workers[i].reset(**kwargs)

        futures = [self._executor.submit(_run, i) for i in range(self.num_workers)]
        return [f.result() for f in futures]

    def step_all(
        self,
        actions_list: Sequence[Mapping[str, Any] | None],
        *,
        modes: Sequence[str | None] | None = None,
        mode: str | None = None,
    ) -> list[dict[str, Any]]:
        """Step all workers in parallel, preserving index order ``0..N-1``."""
        self._ensure_open()
        if len(actions_list) != self.num_workers:
            raise ValueError(
                f"Expected {self.num_workers} action dicts, got {len(actions_list)}"
            )
        if modes is not None and len(modes) != self.num_workers:
            raise ValueError(
                f"Expected {self.num_workers} modes, got {len(modes)}"
            )

        def _run(i: int) -> dict[str, Any]:
            worker_mode = modes[i] if modes is not None else mode
            return self.workers[i].step(actions_list[i], mode=worker_mode)

        futures = [self._executor.submit(_run, i) for i in range(self.num_workers)]
        return [f.result() for f in futures]

    def send_all(self, payloads: Sequence[Mapping[str, Any]]) -> list[dict[str, Any]]:
        """Send arbitrary JSON command payloads to all workers in parallel."""
        self._ensure_open()
        if len(payloads) != self.num_workers:
            raise ValueError(
                f"Expected {self.num_workers} payloads, got {len(payloads)}"
            )
        futures = [
            self._executor.submit(self.workers[i].send, payloads[i])
            for i in range(self.num_workers)
        ]
        return [f.result() for f in futures]

    def eval_policy_all(
        self,
        kwargs_list: Sequence[Mapping[str, Any]] | None = None,
        **common_kwargs: Any,
    ) -> list[dict[str, Any]]:
        """Run ``eval_policy`` across all workers in parallel."""
        self._ensure_open()
        if kwargs_list is not None and len(kwargs_list) != self.num_workers:
            raise ValueError(
                f"Expected {self.num_workers} eval configs, got {len(kwargs_list)}"
            )

        def _run(i: int) -> dict[str, Any]:
            kwargs = dict(common_kwargs)
            if kwargs_list is not None:
                kwargs.update(kwargs_list[i])
            return self.workers[i].eval_policy(**kwargs)

        futures = [self._executor.submit(_run, i) for i in range(self.num_workers)]
        return [f.result() for f in futures]

    def close(self) -> None:
        if self._closed:
            return
        self._closed = True
        self._executor.shutdown(wait=True)
        for worker in self.workers:
            worker.close()

    def __enter__(self) -> ParallelLuaJITPool:
        return self

    def __exit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        self.close()
