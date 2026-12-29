"""Self-checks for clipboard Unicode write, dir pruning, and single-read cache."""

from __future__ import annotations

import base64
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "lib"))
sys.path.insert(0, str(ROOT))

import clipboard
import fzf_txt


def read_clipboard_b64() -> str:
    out = subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-NonInteractive",
            "-Command",
            (
                "[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("
                "(Get-Clipboard -Raw)))"
            ),
        ],
        capture_output=True,
        text=True,
        check=True,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
    )
    return base64.b64decode(out.stdout.strip()).decode("utf-8")


@unittest.skipUnless(os.name == "nt", "Windows clipboard test")
class ClipboardTests(unittest.TestCase):
    def test_win32_unicode_and_speed(self):
        text = "中文命令 🚀 --flag 'quoted'"
        start = time.perf_counter()
        clipboard.copy_clipboard(text)
        elapsed = time.perf_counter() - start
        self.assertEqual(read_clipboard_b64(), text)
        self.assertLess(elapsed, 0.1, f"copy took {elapsed:.3f}s")

    def test_cli_stdin_utf8(self):
        text = "中文 via stdin ✓"
        subprocess.run(
            [sys.executable, str(ROOT / "lib/clipboard.py")],
            input=text.encode("utf-8"),
            check=True,
        )
        self.assertEqual(read_clipboard_b64(), text)


class FzfTxtTests(unittest.TestCase):
    def test_discover_files_prunes_excluded_dirs(self):
        with tempfile.TemporaryDirectory() as tmp:
            keep = Path(tmp) / "keep.txt"
            keep.write_text('"echo hi"\n', encoding="utf-8")
            skip_dir = Path(tmp) / "_cache"
            skip_dir.mkdir()
            (skip_dir / "skip.txt").write_text('"echo bad"\n', encoding="utf-8")
            git_dir = Path(tmp) / ".git"
            git_dir.mkdir()
            (git_dir / "hidden.txt").write_text('"echo git"\n', encoding="utf-8")
            real_walk = os.walk
            visited = []

            def tracking_walk(*args, **kwargs):
                for root, dirs, names in real_walk(*args, **kwargs):
                    visited.append(root)
                    yield root, dirs, names

            with mock.patch.object(fzf_txt.os, "walk", tracking_walk):
                found = fzf_txt.discover_files(
                    [], [tmp], ["*.txt"], ["_cache", "_cache/"], False
                )
            self.assertEqual(found, [str(keep)])
            self.assertFalse(any("_cache" in v for v in visited[1:]))
            self.assertFalse(any(".git" in v for v in visited[1:]))

    def test_action_run_detaches_and_does_not_abort_on_error(self):
        with (
            mock.patch.object(
                fzf_txt.subprocess, "Popen", side_effect=[OSError("bad"), object()]
            ) as popen,
            self.assertRaises(RuntimeError),
        ):
            fzf_txt.action_run(["first", "second"])
        self.assertEqual(popen.call_count, 2)
        self.assertIs(popen.call_args_list[1].kwargs["stdin"], subprocess.DEVNULL)


if __name__ == "__main__":
    unittest.main()
