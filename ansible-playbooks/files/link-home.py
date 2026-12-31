#!/usr/bin/env python3
"""Check all sources before adopting any user configuration."""

from __future__ import annotations

import argparse
import sys
import tempfile
from pathlib import Path

SHARED = (
    ".zshrc", ".zsh_aliases", ".zsh_exports", ".zsh_plugins.txt",
    ".gitignore_global", ".nanorc", ".tmux.conf", ".tmux/custom_modules",
    ".config/btop", ".config/gh/config.yml", ".config/htop",
    ".config/mc/ini", ".config/mc/panels.ini", ".config/glow",
    ".config/yazi/yazi.toml", ".config/yazi/package.toml", ".config/yazi/plugins",
    ".config/ccstatusline",
)
DESKTOP = (".config/quickshell", ".config/hypr", ".config/gtk-3.0/settings.ini")


def plan(args: argparse.Namespace) -> dict[Path, Path]:
    """Return only missing or conflicting links after validating every path."""
    names = list(SHARED)
    if args.gui:
        names.append(".config/ghostty/config")
    if args.desktop:
        names.extend(DESKTOP)
    if args.nvidia:
        names.append(".config/pip")
    git_config = args.home / ".gitconfig"
    if args.personal_git:
        names.append(".gitconfig")
    elif git_config.is_symlink() and git_config.resolve() == (args.source / ".gitconfig").resolve():
        raise ValueError("Replace the previous personal .gitconfig link with a local config first")
    links = {
        args.home / name: args.source / name[1:] if name.startswith(".config/") else args.source / name
        for name in names
    }
    links[args.home / ".zsh_utils_git-worktree"] = args.source / "utils/git-worktree.zsh"
    if args.legacy:
        links[args.legacy] = args.source.parent

    pending = {}
    for dest, source in links.items():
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
    for option in ("gui", "desktop", "nvidia", "personal-git", "backup", "check"):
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
