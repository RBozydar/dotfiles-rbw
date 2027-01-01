#!/usr/bin/env python3

# /// script
# requires-python = ">=3.11"
# dependencies = ["tomlkit==0.13.3"]
# ///

from __future__ import annotations

import os
import stat
import sys
import tempfile
import tomllib
from pathlib import Path

import tomlkit


TOP_LEVEL_SETTINGS = {
    "model": "gpt-5.5",
    "model_reasoning_effort": "high",
    "approvals_reviewer": "auto_review",
    "sandbox_mode": "workspace-write",
    "personality": "pragmatic",
}

SECTION_SETTINGS = {
    "features": {"memories": True, "chronicle": True},
    "desktop": {"selected-avatar-id": "custom:tabbyneko"},
    "sandbox_workspace_write": {"network_access": True},
    "memories": {"generate_memories": True, "use_memories": True},
}


def merge(original: str) -> str:
    """Edit only managed keys and reject any unrelated semantic changes."""
    expected = tomllib.loads(original)
    document = tomlkit.parse(original)
    expected.update(TOP_LEVEL_SETTINGS)
    document.update(TOP_LEVEL_SETTINGS)
    for section, settings in SECTION_SETTINGS.items():
        if section not in document:
            document[section] = tomlkit.table()
        if not isinstance(expected.setdefault(section, {}), dict):
            raise ValueError(f"Expected a table for {section}")
        expected[section].update(settings)
        document[section].update(settings)

    candidate = tomlkit.dumps(document)
    if tomllib.loads(candidate) != expected:
        raise ValueError("Refusing to overwrite unrelated Codex settings")
    return candidate


def write_atomic(path: Path, content: str, mode: int | None) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)

    tmp_path: Path | None = None
    try:
        with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent, delete=False) as tmp:
            tmp.write(content)
            tmp_path = Path(tmp.name)

        os.chmod(tmp_path, mode if mode is not None else 0o600)
        os.replace(tmp_path, path)
        tmp_path = None
    finally:
        if tmp_path is not None and tmp_path.exists():
            try:
                tmp_path.unlink()
            except OSError:
                pass


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: merge-config.py /path/to/config.toml", file=sys.stderr)
        return 2

    target = Path(sys.argv[1]).expanduser()
    existing_mode: int | None = None

    if target.exists():
        existing_mode = stat.S_IMODE(target.stat().st_mode)
        original = target.read_text(encoding="utf-8")
    else:
        original = ""

    try:
        updated = merge(original)
    except (ValueError, tomlkit.exceptions.TOMLKitError):
        sys.stderr.write("Unable to safely merge Codex TOML. Original file preserved.\n")
        return 1

    if updated == original:
        print("ok")
        return 0

    write_atomic(target, updated, existing_mode)
    print("changed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
