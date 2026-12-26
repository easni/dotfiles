#!/usr/bin/python3
"""Owly 0.5 CLI fixture. No D-Bus, network or hardware access."""
import os
from pathlib import Path
import signal
import sys
import time

work = Path(os.environ["LUCI_TEST_WORK"])
radio = work / "radio"
with (work / "calls").open("a") as log:
    print(*sys.argv[1:], file=log)


def err(line):
    print(line, file=sys.stderr, flush=True)


def stop(*_):
    radio.unlink()
    sys.exit(0)


op, *args = sys.argv[1:]
if op == "radio":
    assert args == ["up"]
    if (work / "fail-radio").exists():
        err("owly: radio busy")
        sys.exit(3)
    signal.signal(signal.SIGTERM, stop)
    radio.touch(exist_ok=False)
    time.sleep(0.12)
    err("awdl0 is up: fe80::9%awdl0 (aa:bb:cc:dd:ee:ff). Ctrl-C takes it down.")
    signal.pause()
else:
    assert radio.exists()
    assert args[:2] == ["--name", "arch-btw"]
    args = args[2:]
    if op == "receive":
        assert args == ["--dir", str(Path.home() / "Downloads")]
        err('receiving as "arch-btw" (abc) on [fe80::1]:8771, flags 0x89')
        time.sleep(0.35)
        for name in ("First", "Second"):
            err(f'"{name}" ("iPhone") wants to send:')
            err('  "A file.pdf" public.pdf 20 bytes')
            sys.stderr.write("accept? ")
            sys.stderr.flush()
            time.sleep(0.02)
            sys.stderr.write("[y/N] ")
            sys.stderr.flush()
            if (work / "timeout").exists():
                if name == "First":
                    time.sleep(0.1)
                    err("\ntimed out")
                    continue
                assert sys.stdin.readline() == "y\n"
                print('"https://example.org/"', flush=True)
                break
            if sys.stdin.readline() == "y\n":
                print(Path.home() / "Downloads/A file.pdf", flush=True)
                break
        signal.pause()
    elif op == "browse":
        assert args == ["--seconds", "6"]
        print('self           "arch-btw" ([fe80::9%3]:8771)', flush=True)
        print('abc123         "Test Mac" ([fe80::1%3]:8770)', flush=True)
        print('def456         "Test Mac" ([fe80::2%3]:8770)', flush=True)
        time.sleep(1)
    elif op == "send":
        assert args == ["--to", "abc123", "--", "/tmp/First file.txt", "/tmp/100% #2.pdf"]
        sys.stderr.write("\r10 / 20 bytes\r")
        sys.stderr.flush()
        time.sleep(0.6)
        assert radio.exists()
        if (work / "decline").exists():
            print("declined")
            sys.exit(1)
        print("delivered")
    else:
        raise AssertionError(op)
