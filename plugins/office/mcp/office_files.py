#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# ///
"""Stdio wrapper for office-mcp-server: cleans its tool list.

Some tools declare a top-level oneOf in their input schema. With it, Qwen and GLM models
(Skynet, 2026-12-08) call the tool with no arguments. The server still validates every call.
The Azure price tools are hidden: office work does not use them.
Usage: office_files.py [path to office-mcp-server]
"""
import json
import subprocess
import sys
import threading


def clean(line: bytes) -> bytes:
    try:
        msg = json.loads(line)
        tools = msg["result"]["tools"]
    except (ValueError, KeyError, TypeError):
        return line
    msg["result"]["tools"] = [t for t in tools if not t["name"].startswith("azure_")]
    for tool in msg["result"]["tools"]:
        for key in ("oneOf", "anyOf", "allOf"):
            tool.get("inputSchema", {}).pop(key, None)
    return json.dumps(msg).encode() + b"\n"


def forward(source, sink) -> None:
    for line in iter(source.readline, b""):
        sink.write(line)
        sink.flush()
    sink.close()


def main() -> int:
    server = sys.argv[1] if len(sys.argv) > 1 else "office-mcp-server"
    proc = subprocess.Popen([server], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    threading.Thread(target=forward, args=(sys.stdin.buffer, proc.stdin), daemon=True).start()
    for line in iter(proc.stdout.readline, b""):
        sys.stdout.buffer.write(clean(line))
        sys.stdout.buffer.flush()
    return proc.wait()


if __name__ == "__main__":
    sys.exit(main())
