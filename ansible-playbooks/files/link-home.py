#!/usr/bin/env python3
"""Check all sources before adopting any user configuration."""

from __future__ import annotations

import argparse
import json
import sys
import tempfile
from pathlib import Path


def relative_path(name: str) -> Path:
    path = Path(name)
    if path.is_absolute() or not path.parts or ".." in path.parts:
        raise ValueError(f"Expected a relative path without traversal: {name}")
    return path


def plan(args: argparse.Namespace) -> dict[Path, Path]:
    """Validate the complete Ansible mapping before adopting any paths."""
    for name, target in args.forbidden.items():
        dest = args.home / relative_path(name)
        if dest.is_symlink() and dest.resolve() == (args.source / relative_path(target)).resolve():
            raise ValueError(f"Replace the previous shared link with a local config first: {dest}")
    links = {
        args.home / relative_path(name): args.source / relative_path(target)
        for name, target in args.links.items()
    }
    if args.legacy:
        links[args.legacy] = args.source.parent

    pending = {}
    for dest, source in links.items():
        if any(parent in links for parent in dest.parents):
            raise ValueError(f"Overlapping link destinations: {dest}")
        for directory in dest.parents:
            if directory == args.home:
                break
            if (directory.exists() or directory.is_symlink()) and not directory.is_dir():
                raise ValueError(f"Destination parent is not a directory: {directory}")
        resolved = source.resolve(strict=True)
        parent = dest.parent.resolve()
        if args.home.resolve() not in (parent, *parent.parents):
            raise ValueError(f"Destination parent resolves outside the user home: {dest}")
        if dest.is_symlink() and dest.resolve() == resolved:
            continue
        if parent / dest.name in (resolved, *resolved.parents):
            raise ValueError(f"Destination contains its own source: {dest}")
        if dest.exists() or dest.is_symlink():
            if not args.backup or dest == args.legacy:
                raise ValueError(f"Move aside conflicting path before rerunning: {dest}")
        pending[dest] = source
    return pending


def install(dest: Path, source: Path, allow_backup: bool) -> None:
    """Preserve conflicts on the same filesystem and restore on link failure."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    backup = None
    if dest.exists() or dest.is_symlink():
        if not allow_backup:
            raise FileExistsError(dest)
        directory = Path(tempfile.mkdtemp(prefix=".dotfiles-backup-", dir=dest.parent))
        backup = directory / dest.name
        dest.rename(backup)
        sys.stdout.write(f"Saved {backup}\n")
    try:
        dest.symlink_to(source)
    except OSError:
        if backup and not dest.exists() and not dest.is_symlink():
            backup.rename(dest)
        raise


def main() -> int:
    """Build the profile's link plan and optionally apply it."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("home", type=Path)
    parser.add_argument("source", type=Path)
    parser.add_argument("--legacy", type=Path)
    parser.add_argument("--links", type=json.loads, required=True)
    parser.add_argument("--forbidden", type=json.loads, default={})
    for option in ("backup", "check"):
        parser.add_argument("--" + option, action="store_true")
    args = parser.parse_args()
    try:
        links = plan(args)
        for dest, source in links.items():
            sys.stdout.write(f"Link {dest}\n")
            if not args.check:
                install(dest, source, args.backup and dest != args.legacy)
    except (OSError, ValueError, RuntimeError) as error:
        sys.stderr.write(f"{error}\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
