#!/usr/bin/env python3
"""Manage the optional local dashboard; never read source log or credential contents."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile


HERE = Path(__file__).resolve().parent


def source_mounts(home):
    sources = [
        (home / ".claude/projects", "/home/agent/.claude/projects", "Claude Code"),
        (home / ".codex/sessions", "/home/agent/.codex/sessions", "Codex"),
        (home / ".codex/archived_sessions", "/home/agent/.codex/archived_sessions", "Codex archives"),
        (home / ".codex/session_index.jsonl", "/home/agent/.codex/session_index.jsonl", "Codex titles"),
        (home / ".copilot/session-state", "/home/agent/.copilot/session-state", "Copilot CLI"),
        (home / ".local/share/opencode", "/home/agent/.local/share/opencode", "OpenCode"),
        (home / ".opencode", "/home/agent/.opencode", "OpenCode legacy"),
        # Only the conversation stores; the roots also hold logs, config and caches.
        (home / ".gemini/antigravity/conversations", "/home/agent/.gemini/antigravity/conversations", "Antigravity App"),
        (home / ".gemini/antigravity-ide/conversations", "/home/agent/.gemini/antigravity-ide/conversations", "Antigravity IDE"),
        (home / ".gemini/antigravity-cli/conversations", "/home/agent/.gemini/antigravity-cli/conversations", "Antigravity CLI"),
    ]
    mounts = []
    for source, target, label in sources:
        if not source.exists():
            print(f"Source absent (skipped): {label}")
            continue
        # OpenCode and Antigravity need directory mounts so WAL/SHM replacements stay visible.
        # Do not mount a legacy config directory that contains no usage database.
        if label.startswith("OpenCode") and not (source / "opencode.db").is_file():
            print(f"Database absent (skipped): {label}")
            continue
        mounts.append({"type": "bind", "source": str(source), "target": target,
                       "read_only": True, "bind": {"create_host_path": False}})
        if label.startswith("OpenCode") and (source / "auth.json").exists():
            mounts.append({"type": "bind", "source": str(HERE / "empty.json"),
                           "target": target + "/auth.json", "read_only": True,
                           "bind": {"create_host_path": False}})
        print(f"Read-only source: {label}")
    return mounts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["check", "up", "stop", "down", "status"])
    parser.add_argument("--home", type=Path, default=Path.home(), help="source home (also supports isolated fixtures)")
    args = parser.parse_args()
    home = args.home.expanduser().resolve()
    for name in ("Dockerfile", "compose.yaml", "container_main.py", "empty.json"):
        if not (HERE / name).is_file():
            parser.error(f"Missing dashboard definition: {name}")
    if os.getuid() == 0:
        parser.error("Run as your workstation user, not root.")
    mounts = source_mounts(home)
    if args.action == "check":
        print("Static preflight only; no Docker calls or source contents read.")
        return
    override = {"services": {"dashboard": {"build": {"args": {
        "APP_UID": str(os.getuid()), "APP_GID": str(os.getgid())}}, "volumes": mounts}}}
    # Private temporary config holds only paths. Never render resolved configuration.
    with tempfile.TemporaryDirectory(prefix="agent-telemetry-compose-") as temp:
        config = Path(temp) / "sources.json"
        config.write_text(json.dumps(override))
        config.chmod(0o600)
        cmd = ["docker", "--context", "orbstack", "compose", "--env-file", "/dev/null",
               "-p", "agent-telemetry", "-f", str(HERE / "compose.yaml"), "-f", str(config)]
        cmd += {"up": ["up", "-d", "--build"], "stop": ["stop"],
                "down": ["down", "--remove-orphans"], "status": ["ps"]}[args.action]
        subprocess.run(cmd, check=True)


if __name__ == "__main__":
    main()
