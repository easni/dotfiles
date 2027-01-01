"""Luci's line-delimited JSON adapter for the Owly 0.5 CLI."""
import json
import os
from pathlib import Path
import re
import selectors
import signal
import subprocess
import sys
from time import monotonic

NAME = "arch-btw"
DOWNLOADS = Path.home() / "Downloads"
WINDOW = 600
PROMPT = b"accept? [y/N] "
QUOTED = r'"(?:[^"\\]|\\.)*"'
PEER = re.compile(rf'(\S+) +({QUOTED}) \((\[.+\]:\d+)\)')
REQUEST = re.compile(rf'({QUOTED}) \(({QUOTED})\) wants to send:')


def unquote(value):
    # Owly uses Rust debug strings, including \u{...} and \0.
    def escape(match):
        token = match[1]
        if token.startswith("u{"):
            return chr(int(token[2:-1], 16))
        return {"n": "\n", "r": "\r", "t": "\t", "0": "\0"}.get(token, token)
    return re.sub(r'\\(u\{[0-9a-f]{1,6}\}|.)', escape, value[1:-1])


def emit(event, **fields):
    print(json.dumps(dict(event=event, **fields)), flush=True)


class Bridge:
    def __init__(self):
        self.poll = selectors.DefaultSelector()
        self.children = {}
        self.buffers = {}
        self.last = {}
        self.ready = False
        self.local_address = ""
        self.mode = "off"
        self.expiry = None
        self.listening = False
        self.browsing = False
        self.peers = {}
        self.seen = set()
        self.request_id = 0
        self.deadline = None
        self.offer = []
        self.recipient = ""
        self.original_picker = False

    def start(self, key, *args):
        proc = subprocess.Popen(
            ["owly", *args], stdin=subprocess.PIPE if key == "receive" else subprocess.DEVNULL,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, bufsize=0,
        )
        self.children[key] = proc
        self.last[key] = ""
        for stream in (proc.stdout, proc.stderr):
            self.buffers[stream] = b""
            self.poll.register(stream, selectors.EVENT_READ, key)

    def stop(self, key):
        proc = self.children.pop(key, None)
        if not proc:
            return
        if proc.poll() is None:
            # radio up handles TERM by releasing its lease and restoring Wi-Fi.
            proc.terminate()
            try:
                proc.wait(timeout=5 if key == "radio" else 1)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        for stream in (proc.stdout, proc.stderr):
            if stream in self.buffers:
                self.poll.unregister(stream)
                del self.buffers[stream]
            stream.close()
        if proc.stdin:
            proc.stdin.close()

    def sync(self):
        if self.mode == "off" and not self.browsing and "send" not in self.children:
            self.stop("radio")
            self.ready = False
            return
        if "radio" not in self.children:
            self.start("radio", "radio", "up")
            self.startup = monotonic() + 25
        if not self.ready:
            return
        if self.mode != "off" and "receive" not in self.children:
            DOWNLOADS.mkdir(exist_ok=True)
            self.start("receive", "receive", "--name", NAME, "--dir", str(DOWNLOADS))
            self.startup = monotonic() + 10
        if self.browsing and "browse" not in self.children and "send" not in self.children:
            self.seen.clear()
            self.start("browse", "browse", "--name", NAME, "--seconds", "6")
            emit("scanning")

    def window(self, mode, error=""):
        self.mode = mode
        if mode == "off":
            self.clear_request()
            self.stop("receive")
            self.listening = False
            self.offer = []
        if mode == "off" or self.listening:
            self.expiry = monotonic() + WINDOW if mode == "10m" else None
            emit("window", mode=mode, error=error)

    def scan(self, active):
        self.browsing = active
        if not active:
            self.original_picker = False
            self.stop("browse")
            self.peers.clear()
            emit("peers", peers=[])

    def command(self, data):
        op = data["op"]
        if op == "window":
            self.window(data["mode"])
        elif op == "browse":
            self.scan(data["active"])
        elif op == "answer":
            if (self.deadline and monotonic() < self.deadline and data["id"] == self.request_id):
                self.children["receive"].stdin.write(b"y\n" if data["accept"] else b"n\n")
                self.clear_request()
        elif op == "send":
            peer = self.peers.get(data["address"])
            if not peer or not data["paths"] or peer["id"] != data["id"]:
                emit("sent", ok=False, message="Device no longer available")
                return
            self.stop("browse")
            self.recipient = peer["name"] or peer["id"]
            self.original_picker = True
            try:
                self.start("send", "send", "--name", NAME, "--to", peer["id"], "--", *data["paths"])
            except OSError as exc:
                emit("sent", ok=False, message=str(exc))

    def clear_request(self):
        if self.deadline:
            self.deadline = None
            emit("request", request=None)

    def receiver(self, line):
        if not self.listening and line.startswith("receiving as "):
            self.listening = True
            self.window(self.mode)
        elif match := REQUEST.fullmatch(line):
            self.offer = [unquote(match[1]) or "Nearby device"]
        elif line.startswith("  ") and self.offer:
            if item := re.match(QUOTED, line[2:]):
                self.offer.append(unquote(item[0]))
        elif line == PROMPT.decode() and len(self.offer) > 1:
            self.request_id += 1
            # Leave margin before the CLI's 15s timeout. Never queue a late answer.
            self.deadline = monotonic() + 14
            emit("request", request=dict(id=self.request_id, sender=self.offer[0],
                                         items=self.offer[1:]))
            self.offer = []
        elif line in ("timed out", "the request was withdrawn") or line.startswith("transfer failed:"):
            self.clear_request()
            emit("result", message=line, link="")

    def output(self, key, stderr, line):
        if not line:
            return
        self.last[key] = line[:300]
        if key == "radio" and stderr and (up := re.match(r"awdl0 is up: (\S+)%awdl0 ", line)):
            self.local_address = up[1]
            self.ready = True
        elif key == "receive":
            if stderr:
                self.receiver(line)
            else:
                link = unquote(line) if re.fullmatch(QUOTED, line) else ""
                emit("result", message="Received link" if link else "Received " + Path(line).name,
                     link=link)
                if self.mode == "once":
                    self.window("off")
        elif key == "browse" and not stderr:
            match = PEER.fullmatch(line)
            if not match:
                return
            instance, name, address = match.groups()
            if re.split(r"[%\]]", address[1:], maxsplit=1)[0] == self.local_address:
                return
            self.seen.add(address)
            peer = dict(id=instance, name=unquote(name), address=address)
            if self.peers.get(address) != peer:
                self.peers[address] = peer
                emit("peers", peers=list(self.peers.values()))
        elif key == "send" and stderr:
            if progress := re.search(r'(\d+) / (\d+) bytes$', line):
                emit("progress", done=int(progress[1]), total=int(progress[2]))

    def finished(self, key):
        code = self.children[key].wait()
        self.stop(key)
        reason = self.last[key] or f"Owly {key} stopped ({code})"
        if key == "radio":
            self.fail(reason)
        elif key == "receive":
            self.window("off", reason)
        elif key == "browse":
            if code:
                self.scan(False)
                emit("discoveryError", message=reason)
            else:
                self.peers = {k: v for k, v in self.peers.items() if k in self.seen}
                emit("peers", peers=list(self.peers.values()))
        elif key == "send":
            # A new drop may already be waiting behind a background transfer.
            if code == 0 and self.original_picker:
                self.scan(False)
            emit("sent", ok=code == 0, message="Sent to " + self.recipient if code == 0 else reason)

    def read(self, stream, key):
        if stream not in self.buffers:
            return
        chunk = os.read(stream.fileno(), 65536)
        if key == "input" and not chunk:
            raise SystemExit
        buf = self.buffers[stream] + chunk
        # The approval prompt has no newline. Progress updates use carriage returns.
        if not chunk or (key == "receive" and stream is self.children[key].stderr
                         and buf.endswith(PROMPT)):
            buf += b"\n"
        lines = re.split(b"[\r\n]", buf)
        self.buffers[stream] = lines.pop()
        for raw in lines:
            if stream not in self.buffers:
                return
            if key == "input":
                self.command(json.loads(raw))
            else:
                self.output(key, stream is self.children[key].stderr, raw.decode(errors="replace"))
        if not chunk and stream in self.buffers:
            self.poll.unregister(stream)
            del self.buffers[stream]
            proc = self.children[key]
            if proc.stdout not in self.buffers and proc.stderr not in self.buffers:
                self.finished(key)

    def fail(self, reason):
        if "send" in self.children:
            self.stop("send")
            emit("sent", ok=False, message=reason)
        if self.browsing:
            self.scan(False)
            emit("discoveryError", message=reason)
        self.window("off", reason)
        self.stop("radio")
        self.ready = False

    def run(self):
        self.poll.register(sys.stdin, selectors.EVENT_READ, "input")
        self.buffers[sys.stdin] = b""
        try:
            while True:
                try:
                    for event, _ in self.poll.select(0.25 if self.children else None):
                        self.read(event.fileobj, event.data)
                    now = monotonic()
                    if self.deadline and now >= self.deadline:
                        self.clear_request()
                    if self.expiry and now >= self.expiry:
                        self.window("off")
                    self.sync()
                    if (self.children and (not self.ready or (self.mode != "off" and not self.listening))
                            and now >= self.startup):
                        self.fail("Owly startup timed out")
                except BrokenPipeError:
                    # The shell or the receiver closed its input.
                    raise SystemExit
                except OSError as exc:
                    self.fail(str(exc))
        finally:
            for key in ("browse", "send", "receive", "radio"):
                self.stop(key)
            self.poll.close()


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())
    Bridge().run()
