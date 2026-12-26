"""Exercise the actual bridge over pipes, with a private fake Owly executable."""
import json
import os
from pathlib import Path
import select
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

TESTS = Path(__file__).resolve().parent
SCRIPTS = TESTS.parent / "scripts"


class BridgeTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name)
        self.radio = self.work / "radio"
        cli = self.work / "owly"
        shutil.copyfile(TESTS / "fake_owly.py", cli)
        cli.chmod(0o755)
        # Keep even fallback PATH lookups inside the test directory.
        env = dict(PATH=temp.name, HOME=temp.name, LUCI_TEST_WORK=temp.name)
        self.bridge = subprocess.Popen(
            [sys.executable, "-B", "-c",
             "import owly_bridge as b; b.WINDOW = 1; b.Bridge().run()"],
            cwd=SCRIPTS, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, bufsize=0)
        self.addCleanup(self.shutdown)

    def shutdown(self):
        self.bridge.stdin.close()
        self.assertEqual(self.bridge.wait(7), 0)
        self.bridge.stdout.close()
        self.assertFalse(self.radio.exists())

    def command(self, op, **args):
        self.bridge.stdin.write((json.dumps(dict(op=op, **args)) + "\n").encode())

    def event(self, event, **fields):
        end = time.monotonic() + 4
        while select.select([self.bridge.stdout], [], [], max(0, end - time.monotonic()))[0]:
            msg = json.loads(self.bridge.stdout.readline())
            if msg["event"] == event and fields.items() <= msg.items():
                return msg
        self.fail(f"Missing {event} {fields}")

    def test_overlap(self):
        self.command("window", mode="once")
        self.event("window", mode="once")
        self.command("browse", active=True)
        peer = self.event("peers")["peers"][0]
        self.command("send", id=peer["id"], address=peer["address"], paths=["/tmp/First file.txt", "/tmp/100% #2.pdf"])
        self.event("progress", done=10)
        self.command("browse", active=False)
        self.command("window", mode="off")
        self.event("window", mode="off")
        self.event("sent", ok=True)
        self.assertEqual((self.work / "calls").read_text().count("radio up"), 1)

    def test_declined_transfer_resumes_discovery(self):
        (self.work / "decline").touch()
        self.command("browse", active=True)
        peer = self.event("peers")["peers"][0]
        self.assertEqual(peer["id"], "abc123")
        self.command("send", id=peer["id"], address=peer["address"],
                     paths=["/tmp/First file.txt", "/tmp/100% #2.pdf"])
        self.event("sent", ok=False, message="declined")
        self.event("scanning")
        self.assertTrue(self.radio.exists())

    def test_window_expires_while_browsing(self):
        self.command("browse", active=True)
        self.event("scanning")
        self.command("window", mode="10m")
        self.event("window", mode="10m")
        self.event("request")
        self.event("request", request=None)
        self.event("window", mode="off")
        self.assertTrue(self.radio.exists())
        # Closing stdin while browsing must release the remaining lease.

    def test_failed_start_and_retry(self):
        marker = self.work / "fail-radio"
        marker.touch()
        self.command("browse", active=True)
        self.event("discoveryError", message="owly: radio busy")
        marker.unlink()
        self.command("browse", active=True)
        self.event("scanning")
        self.command("browse", active=False)
        self.event("peers", peers=[])

    def test_timeout_stale_answer_and_link(self):
        (self.work / "timeout").touch()
        self.command("window", mode="once")
        first = self.event("request")["request"]
        self.event("request", request=None)
        second = self.event("request")["request"]
        self.command("answer", id=first["id"], accept=False)
        self.command("answer", id=second["id"], accept=True)
        self.event("result", link="https://example.org/")
        self.event("window", mode="off")


if __name__ == "__main__":
    unittest.main()
