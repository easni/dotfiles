"""Run on macOS: python3 -m unittest discover -s sketchybar/tests -v.

Exercise the real Bash updater with isolated AeroSpace/SketchyBar fixtures.
No running apps or windows are changed.
"""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest


CONFIG = Path(__file__).resolve().parents[1] / ".config" / "sketchybar"
UPDATER = CONFIG / "plugins" / "icon_refresh.sh"
MOCK = r'''
import json, os, pathlib, sys, time
root = pathlib.Path(os.environ["FIXTURE_DIR"])
args = sys.argv[1:]
tool = pathlib.Path(sys.argv[0]).name
with (root / "calls").open("a") as stream:
    stream.write(json.dumps([tool, *args]) + "\n")
if tool == "aerospace":
    if (root / "fail_query").exists():
        sys.exit(1)
    if args[0] == "list-windows":
        snapshot = (root / "windows").read_text()
        gate = root / "block_query"
        if gate.exists():
            (root / "query_started").touch()
            deadline = time.monotonic() + 5
            while gate.exists() and time.monotonic() < deadline:
                time.sleep(0.01)
        print(snapshot, end="")
    elif args[0] == "list-workspaces":
        print((root / "focused").read_text(), end="")
    else:
        sys.exit(2)
else:
    if (root / "fail_update").exists():
        sys.exit(1)
    state_file = root / "bar"
    state = json.loads(state_file.read_text()) if state_file.exists() else {}
    i = 0
    while i < len(args):
        if args[i] == "--set":
            name = args[i + 1]
            state.setdefault(name, {})
            i += 2
            while i < len(args) and not args[i].startswith("--"):
                key, value = args[i].split("=", 1)
                state[name][key] = value
                i += 1
        else:
            i += 1
    state_file.write_text(json.dumps(state))
'''


@unittest.skipUnless(Path("/usr/bin/lockf").exists(), "requires macOS lockf")
class WorkspaceTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="sketchybar tests ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        for name in ("aerospace", "sketchybar"):
            tool = bin_dir / name
            tool.write_text(f"#!{sys.executable}\n" + MOCK)
            tool.chmod(0o755)
        self.env = os.environ | {
            "PATH": f"{bin_dir}:/usr/bin:/bin",
            "CONFIG_DIR": str(CONFIG),
            "TMPDIR": str(self.root),
            "FIXTURE_DIR": str(self.root),
            "NAME": "icon_refresher",
        }
        self.cache = self.root / f"sketchybar-workspaces-{os.getuid()}"
        self.set_windows("1|Safari\n2|Ghostty\n")
        self.set_focus("2")

    def set_windows(self, value):
        (self.root / "windows").write_text(value)

    def set_focus(self, value):
        (self.root / "focused").write_text(value + "\n")

    def run_update(self, sender="aerospace_focus_change", succeeds=True, **extra):
        result = subprocess.run(
            ["/bin/bash", str(UPDATER)],
            env=self.env | {"SENDER": sender} | extra,
            capture_output=True, text=True, timeout=10,
        )
        if succeeds:
            self.assertEqual(result.returncode, 0, result.stderr)
        else:
            self.assertNotEqual(result.returncode, 0)
        return result

    def bar(self):
        return json.loads((self.root / "bar").read_text())

    def calls(self, tool):
        return [entry for line in (self.root / "calls").read_text().splitlines()
                if (entry := json.loads(line))[0] == tool]

    def test_last_background_window_close_clears_icon(self):
        self.run_update("forced")
        self.assertEqual(self.bar()["space.1"]["label"], "  :safari:")
        self.set_windows("2|Ghostty\n")
        self.run_update("space_windows_change")
        self.assertEqual(self.bar()["space.1"]["label"], "")
        self.assertEqual(self.bar()["space.2"]["icon.color"], "0xffcba6f7")

    def test_empty_window_list_clears_all_icons(self):
        self.run_update()
        self.set_windows("")
        self.run_update("space_windows_change")
        self.assertTrue(all(item["label"] == "" for item in self.bar().values()))

    def test_move_updates_source_destination_and_current_focus(self):
        self.run_update()
        self.set_windows("3|Safari\n2|Ghostty\n")
        self.set_focus("3")
        self.run_update("aerospace_workspace_change", FOCUSED_WORKSPACE="1", PREV_WORKSPACE="4")
        self.assertEqual(self.bar()["space.1"]["label"], "")
        self.assertEqual(self.bar()["space.3"]["label"], "  :safari:")
        self.assertEqual(self.bar()["space.3"]["icon.color"], "0xffcba6f7")
        self.assertEqual(self.bar()["space.2"]["icon.color"], "0xffffffff")

    def test_reload_and_wake_repopulate_bar_despite_cache(self):
        self.run_update()
        for event in ("forced", "system_woke"):
            (self.root / "bar").write_text("{}")
            self.run_update(event)
            self.assertEqual(len(self.bar()), 6)
            self.assertEqual(self.bar()["space.2"]["icon.color"], "0xffcba6f7")

    def test_unchanged_or_reordered_windows_do_not_redraw(self):
        self.set_windows("1|Safari\n1|Ghostty\n")
        self.run_update()
        self.set_windows("1|Ghostty\n1|Safari\n")
        self.run_update()
        self.assertEqual(len(self.calls("sketchybar")), 1)

    def test_query_failure_preserves_bar_and_recovers_on_next_event(self):
        self.run_update()
        before = self.bar()
        self.set_windows("")
        (self.root / "fail_query").touch()
        self.run_update(succeeds=False)
        self.assertEqual(self.bar(), before)
        (self.root / "fail_query").unlink()
        self.run_update()
        self.assertEqual(self.bar()["space.1"]["label"], "")

    def test_failed_bar_update_is_not_cached(self):
        self.run_update()
        self.set_windows("")
        (self.root / "fail_update").touch()
        self.run_update(succeeds=False)
        (self.root / "fail_update").unlink()
        self.run_update()
        self.assertEqual(self.bar()["space.1"]["label"], "")

    def test_event_during_query_is_not_lost_and_worker_exits(self):
        gate = self.root / "block_query"
        gate.touch()
        first = subprocess.Popen(
            ["/bin/bash", str(UPDATER)],
            env=self.env | {"SENDER": "aerospace_focus_change"},
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        waiting = []
        try:
            deadline = time.monotonic() + 5
            while not (self.root / "query_started").exists():
                self.assertLess(time.monotonic(), deadline)
                time.sleep(0.01)
            self.set_windows("")
            self.set_focus("4")
            # These queue up while the first refresh is still reading old data.
            for _ in range(5):
                waiting.append(subprocess.Popen(
                    ["/bin/bash", str(UPDATER)],
                    env=self.env | {"SENDER": "space_windows_change"},
                    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                ))
            while len(list((self.cache / "pending").iterdir())) < 6:
                self.assertLess(time.monotonic(), deadline)
                time.sleep(0.01)
            gate.unlink()
            _, stderr = first.communicate(timeout=10)
            self.assertEqual(first.returncode, 0, stderr)
            for process in waiting:
                _, stderr = process.communicate(timeout=10)
                self.assertEqual(process.returncode, 0, stderr)
            self.assertEqual(self.bar()["space.1"]["label"], "")
            self.assertEqual(self.bar()["space.4"]["icon.color"], "0xffcba6f7")
            queries = [call for call in self.calls("aerospace") if call[1] == "list-windows"]
            self.assertEqual(len(queries), 2)
            self.assertEqual(list((self.cache / "pending").iterdir()), [])
        finally:
            gate.unlink(missing_ok=True)
            for process in [first, *waiting]:
                if process.poll() is None:
                    process.kill()
                process.communicate()

    def test_dead_worker_lock_recovers(self):
        self.cache.mkdir()
        # A leftover lock file must not prevent subsequent updates.
        subprocess.run(["/usr/bin/lockf", "-k", str(self.cache / "lock"),
                        "/usr/bin/true"], check=True)
        self.run_update()
        self.assertEqual(self.bar()["space.1"]["label"], "  :safari:")

    def test_config_subscribes_to_window_events_without_workspace_timers(self):
        result = subprocess.run(["/bin/bash", str(CONFIG / "sketchybarrc")],
                                env=self.env, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls("sketchybar")
        refresher = next(call for call in calls if "icon_refresher" in call)
        for event in ("space_windows_change", "front_app_switched", "system_woke",
                      "aerospace_focus_change", "aerospace_workspace_change"):
            self.assertIn(event, refresher)
        self.assertIn("update_freq=0", refresher)
        self.assertEqual(calls[-1], ["sketchybar", "--update"])


if __name__ == "__main__":
    unittest.main()
