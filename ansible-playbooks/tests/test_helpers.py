"""Regression fixtures use only disposable files."""

import json
import subprocess
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / "home"


class HelperTests(unittest.TestCase):
    def setUp(self) -> None:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.home = Path(directory.name)

    def run_helper(self, script: str, *args: Path | str, success: bool = True) -> str:
        result = subprocess.run(
            [sys.executable, ROOT / "files" / script, *args],
            text=True, capture_output=True, check=False,
        )
        self.assertEqual(result.returncode == 0, success, result.stderr)
        return result.stdout.strip()

    def test_codex_round_trip(self) -> None:
        target = self.home / "config.toml"
        original = '''# keep this comment
developer_instructions = """
model = untouched text
"""
features.memories = false
[projects."/sample"]
trust_level = "trusted"
'''
        target.write_text(original)
        target.chmod(0o600)
        self.assertEqual(self.run_helper("codex/merge-config.py", target), "changed")
        data = tomllib.loads(target.read_text())
        self.assertTrue(data["features"]["memories"])
        self.assertIn("model", data)
        self.assertIn("# keep this comment", target.read_text())
        self.assertEqual(data["developer_instructions"], "model = untouched text\n")
        self.assertEqual(data["projects"]["/sample"]["trust_level"], "trusted")
        self.assertEqual(target.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.run_helper("codex/merge-config.py", target), "ok")

    def test_codex_refuses_invalid_or_incompatible_input(self) -> None:
        target = self.home / "config.toml"
        for text in ("[broken", "features = 4", "model = 1\nmodel = 2"):
            target.write_text(text)
            self.run_helper("codex/merge-config.py", target, success=False)
            self.assertEqual(target.read_text(), text)

    def link_args(self, **links: str) -> tuple[str | Path, ...]:
        return ("link-home.py", self.home, SOURCE, "--links", json.dumps({".zshrc": ".zshrc", **links}))

    def test_preflight_backup_and_second_run(self) -> None:
        local = self.home / ".config/hypr"
        local.mkdir(parents=True)
        (local / "monitor").write_text("local")
        args = self.link_args(**{".config/hypr": "config/hypr", ".config/pip": "config/pip"})
        self.run_helper(*args, success=False)
        self.assertFalse((self.home / ".zshrc").exists())
        self.run_helper(*args, "--backup", "--check")
        self.assertEqual((local / "monitor").read_text(), "local")
        self.run_helper(*args, "--backup")
        backup, = local.parent.glob(".dotfiles-backup-*/hypr/monitor")
        self.assertEqual(backup.read_text(), "local")
        self.assertTrue(local.is_symlink())
        self.assertTrue((self.home / ".config/pip").is_symlink())
        self.assertEqual(self.run_helper(*args), "")

    def test_unsafe_mappings_change_nothing(self) -> None:
        for mapping in ({"../outside": ".zshrc"}, {"local": "../other"},
                        {".config": "config", ".config/htop": "config/htop"}):
            self.run_helper(*self.link_args(**mapping), "--backup", success=False)
            self.assertEqual(list(self.home.iterdir()), [])

    def test_blocked_parent_stops_before_any_links_or_backups(self) -> None:
        blocked = self.home / ".config/gh"
        blocked.parent.mkdir()
        blocked.write_text("local")
        args = self.link_args(**{".config/gh/nested/config.yml": "config/gh/config.yml"})
        self.run_helper(*args, success=False)
        first = self.home / ".zshrc"
        self.assertFalse(first.is_symlink())
        first.write_text("original")
        self.run_helper(*args, "--backup", success=False)
        self.assertEqual(first.read_text(), "original")
        self.assertEqual(blocked.read_text(), "local")
        self.assertFalse(list(self.home.glob(".dotfiles-backup-*")))
        blocked.unlink()
        blocked.symlink_to(self.home / "missing")
        self.run_helper(*args, "--backup", success=False)
        self.assertFalse(first.is_symlink())

    def test_legacy_checkout_is_never_replaced(self) -> None:
        checkout = self.home / "repo/dotfiles"
        checkout.mkdir(parents=True)
        self.run_helper(*self.link_args(), "--backup", "--legacy", checkout, success=False)
        self.assertFalse(checkout.is_symlink())
        self.assertFalse((self.home / ".zshrc").exists())

    def test_previous_personal_identity_blocks_work_adoption(self) -> None:
        git = self.home / ".gitconfig"
        git.symlink_to(SOURCE / ".gitconfig")
        self.run_helper(*self.link_args(), "--forbidden", '{".gitconfig": ".gitconfig"}', "--backup", success=False)
        self.assertTrue(git.is_symlink())
        self.assertFalse((self.home / ".zshrc").exists())

    def test_missing_source_changes_nothing(self) -> None:
        self.run_helper(*self.link_args(missing="missing"), "--backup", success=False)
        self.assertEqual(list(self.home.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
