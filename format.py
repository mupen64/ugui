#!/usr/bin/env python3

# Needs LuaLS
# arch: sudo pacman -S lua-language-server

import json
import os
import queue
import shutil
import subprocess
import sys
import threading
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"
TIMEOUT_SECONDS = 30


class LanguageServer:
    def __init__(self, executable: str) -> None:
        self.process = subprocess.Popen(
            [executable],
            cwd=ROOT,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=None,
        )
        self.messages: queue.Queue[dict[str, Any] | Exception] = queue.Queue()
        self.reader = threading.Thread(target=self._read_messages, daemon=True)
        self.reader.start()
        self.next_id = 1

    def send(self, message: dict[str, Any]) -> None:
        assert self.process.stdin is not None
        body = json.dumps(message, separators=(",", ":")).encode("utf-8")
        self.process.stdin.write(
            f"Content-Length: {len(body)}\r\n\r\n".encode("ascii") + body
        )
        self.process.stdin.flush()

    def receive(self) -> dict[str, Any]:
        try:
            message = self.messages.get(timeout=TIMEOUT_SECONDS)
        except queue.Empty as error:
            raise TimeoutError("Timed out waiting for Lua Language Server") from error
        if isinstance(message, Exception):
            raise message
        return message

    def _read_messages(self) -> None:
        assert self.process.stdout is not None
        try:
            while True:
                headers: dict[str, str] = {}
                while True:
                    line = self.process.stdout.readline()
                    if not line:
                        raise RuntimeError("Lua Language Server exited unexpectedly")
                    if line in (b"\r\n", b"\n"):
                        break
                    name, separator, value = line.decode("ascii").partition(":")
                    if separator:
                        headers[name.lower()] = value.strip()

                content_length = headers.get("content-length")
                if content_length is None:
                    raise RuntimeError(
                        "Lua Language Server sent a message without Content-Length"
                    )
                body = self.process.stdout.read(int(content_length))
                if len(body) != int(content_length):
                    raise RuntimeError("Lua Language Server sent an incomplete message")
                self.messages.put(json.loads(body))
        except (OSError, RuntimeError, TypeError, UnicodeError, ValueError) as error:
            self.messages.put(error)

    def request(self, method: str, params: dict[str, Any]) -> Any:
        request_id = self.next_id
        self.next_id += 1
        self.send(
            {"jsonrpc": "2.0", "id": request_id, "method": method, "params": params}
        )

        while True:
            message = self.receive()
            if message.get("id") == request_id and "method" not in message:
                if "error" in message:
                    raise RuntimeError(
                        f"Lua Language Server {method} failed: {message['error']}"
                    )
                return message.get("result")
            self._answer_server_request(message)

    def notify(self, method: str, params: dict[str, Any] | None = None) -> None:
        message: dict[str, Any] = {"jsonrpc": "2.0", "method": method}
        if params is not None:
            message["params"] = params
        self.send(message)

    def _answer_server_request(self, message: dict[str, Any]) -> None:
        if "id" not in message or "method" not in message:
            return
        method = message["method"]
        if method == "workspace/configuration":
            items = message.get("params", {}).get("items", [])
            result = [None] * len(items)
        else:
            result = None
        self.send({"jsonrpc": "2.0", "id": message["id"], "result": result})

    def start(self) -> None:
        root_uri = ROOT.as_uri()
        self.request(
            "initialize",
            {
                "processId": os.getpid(),
                "rootUri": root_uri,
                "rootPath": str(ROOT),
                "workspaceFolders": [{"uri": root_uri, "name": ROOT.name}],
                "capabilities": {},
            },
        )
        self.notify("initialized", {})

    def stop(self) -> None:
        try:
            self.request("shutdown", {})
            self.notify("exit")
            self.process.wait(timeout=5)
        except (OSError, RuntimeError, TimeoutError, subprocess.TimeoutExpired):
            self.process.terminate()
            try:
                self.process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        finally:
            if self.process.stdin:
                self.process.stdin.close()
            if self.process.stdout:
                self.process.stdout.close()


def position_to_offset(text: str, position: dict) -> int:
    line_number = position["line"]
    character = position["character"]
    lines = text.splitlines(keepends=True)
    if line_number >= len(lines):
        return len(text)

    offset = sum(len(line) for line in lines[:line_number])
    line = lines[line_number]
    consumed_units = 0
    for index, char in enumerate(line):
        if consumed_units >= character:
            return offset + index
        consumed_units += len(char.encode("utf-16-le")) // 2
    return offset + len(line)


def apply_edits(text: str, edits: list[dict[str, Any]]) -> str:
    offsets = [
        (
            position_to_offset(text, edit["range"]["start"]),
            position_to_offset(text, edit["range"]["end"]),
            edit["newText"],
        )
        for edit in edits
    ]
    for start, end, replacement in sorted(offsets, reverse=True):
        text = text[:start] + replacement + text[end:]
    return text


def format_sources(server: LanguageServer) -> int:
    files = sorted(path for path in SRC.rglob("*.lua") if path != SRC / "api.lua")
    for version, path in enumerate(files, start=1):
        uri = path.as_uri()
        original = path.read_bytes().decode("utf-8")
        server.notify(
            "textDocument/didOpen",
            {
                "textDocument": {
                    "uri": uri,
                    "languageId": "lua",
                    "version": version,
                    "text": original,
                }
            },
        )
        edits = server.request(
            "textDocument/formatting",
            {
                "textDocument": {"uri": uri},
                "options": {"tabSize": 4, "insertSpaces": True},
            },
        )
        if edits is None:
            edits = []
        elif not isinstance(edits, list):
            raise TypeError(
                f"Lua Language Server returned invalid edits for {path}: {edits!r}"
            )
        if edits:
            formatted = apply_edits(original, edits)
            path.write_bytes(formatted.encode("utf-8"))
            print(f"Formatted {path.relative_to(ROOT)}")
        else:
            print(f"Unchanged {path.relative_to(ROOT)}")
    return len(files)


def main() -> int:
    executable = shutil.which("lua-language-server")
    if executable is None:
        print(
            "Error: lua-language-server was not found on PATH. Install LuaLS to format src/.",
            file=sys.stderr,
        )
        return 1
    if not SRC.is_dir():
        print(f"Error: source directory not found: {SRC}", file=sys.stderr)
        return 1

    server = LanguageServer(executable)
    try:
        server.start()
        count = format_sources(server)
    except (OSError, RuntimeError, TimeoutError, TypeError, UnicodeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    finally:
        server.stop()

    print(f"Formatted {count} Lua file(s) under src/ (excluding src/api.lua).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
