"""Run a real LuaJIT trace in a new directory, without modifying saved runs."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import tempfile
import unittest


class TraceDirectoryTest(unittest.TestCase):
    def test_create_trace_in_nested_directory(self):
        root = Path(__file__).resolve().parents[3]
        lua = os.getenv("LUAJIT_EXE") or shutil.which("luajit")
        self.assertTrue(lua, "Set LUAJIT_EXE to the LuaJIT executable")
        with tempfile.TemporaryDirectory() as work:
            folder = "simulation output" if os.name == "nt" else "simulation's $HOME output"
            dest = Path(work) / folder / "nested" / "trace.json"
            result = subprocess.run(
                [lua, "simulation/lua/sim_runner.lua", "--seed", "10",
                 "--max-stage-time", "2", "--out", str(dest)],
                cwd=root, capture_output=True, timeout=60, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertNotIn("Syntax error", result.stderr)
            trace = json.loads(dest.read_text(encoding="utf-8"))
            self.assertTrue(trace["frames"])
            self.assertIn("replay_hash", trace["summary"])

