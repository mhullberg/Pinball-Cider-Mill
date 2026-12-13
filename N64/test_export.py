"""Run with python3 N64/test_export.py or python3 -O N64/test_export.py."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

N64 = Path(__file__).resolve().parent
RESEARCH = N64.parent / "Research"


class ExportTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.cwd = Path(tmp.name) / "N64"
        (self.cwd / "build").mkdir(parents=True)
        ref = self.cwd.parent / "Research"
        ref.mkdir()
        (ref / "probe.json").write_bytes((RESEARCH / "probe.json").read_bytes())
        self.table = json.loads((RESEARCH / "probe-interactive.json").read_text())
        self.header = self.cwd / "build/table.h"
        self.rom = self.cwd / "PCM-Mill-Test.z64"
        self.boot = self.cwd / "ipl3.bin"
        self.game = self.cwd / "build/game.bin"

    def run_script(self, script, *args):
        flags = ["-O"] if sys.flags.optimize else []
        return subprocess.run([sys.executable, *flags, N64 / script, *args],
                              cwd=self.cwd, capture_output=True, text=True)

    def reject(self, result, reason, output):
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(reason, result.stderr.lower())
        self.assertNotIn("Traceback", result.stderr)
        self.assertEqual(output.read_bytes(), b"preserve")

    def reject_table(self, reason):
        self.header.write_bytes(b"preserve")
        (self.cwd / "input.json").write_text(json.dumps(self.table))
        self.reject(self.run_script("table.py", "input.json"), reason, self.header)

    def test_approved_variants(self):
        for name, points in [("probe-interactive.json", 100), ("Mac-01/edited.json", 125)]:
            result = self.run_script("table.py", RESEARCH / name)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(f"#define POINTS {points}\n", self.header.read_text())

    def test_boundaries(self):
        for points, xy in [(1, ["2.5", "8"]), (999, [13.5, 21.5])]:
            self.table["elements"][-1].update(score=points, position=xy)
            (self.cwd / "input.json").write_text(json.dumps(self.table))
            result = self.run_script("table.py", "input.json")
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_layout(self):
        self.table["elements"][0]["position"][0] = True
        self.reject_table("layout")
        self.table["elements"][0]["position"][0] = 3
        self.reject_table("layout")
        self.table["elements"].pop()
        self.reject_table("layout")
        self.table = {}
        self.reject_table("elements")

    def test_scores(self):
        for value in (0, -1, 1000, True, False, 99.5, "100", None, float("inf")):
            with self.subTest(score=value):
                self.table["elements"][-1]["score"] = value
                self.reject_table("score")

    def test_positions(self):
        for xy in (None, "88", [], [8], [8, 16, 0], [None, 9], [True, 9],
                   ["NaN", 9], [8, float("inf")], [float("-inf"), 9], [8, "bad"],
                   [2.49, 8], [13.51, 8], [8, 7.99], [8, 21.51]):
            with self.subTest(position=xy):
                self.table["elements"][-1]["position"] = xy
                self.reject_table("position")

    def test_bootloader(self):
        self.rom.write_bytes(b"preserve")
        self.boot.write_bytes(bytes(4096))
        self.game.write_bytes(b"sample")
        self.reject(self.run_script("package.py"), "digest", self.rom)

    def test_payload_limit(self):
        self.rom.write_bytes(b"preserve")
        self.boot.write_bytes((N64 / "ipl3.bin").read_bytes())
        for size in (1048576, 1048577):
            self.game.write_bytes(bytes(size))
            self.reject(self.run_script("package.py"), "payload", self.rom)
        self.game.write_bytes(bytes(1048575))
        result = self.run_script("package.py")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.rom.stat().st_size, 2097152)


if __name__ == "__main__":
    unittest.main()
