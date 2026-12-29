"""Clipboard write helper: fast native Unicode on Windows, stdin CLI for bash."""

from __future__ import annotations

import base64
import os
import shutil
import subprocess
import sys
import time


def _win32_clipboard(text: str) -> None:
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.windll.user32
    kernel32 = ctypes.windll.kernel32
    # Explicit signatures prevent 64-bit HGLOBAL truncation.
    kernel32.GlobalAlloc.restype = wintypes.HANDLE
    kernel32.GlobalAlloc.argtypes = (wintypes.UINT, ctypes.c_size_t)
    kernel32.GlobalLock.restype = ctypes.c_void_p
    kernel32.GlobalLock.argtypes = (wintypes.HANDLE,)
    kernel32.GlobalUnlock.argtypes = (wintypes.HANDLE,)
    kernel32.GlobalFree.argtypes = (wintypes.HANDLE,)
    user32.OpenClipboard.argtypes = (wintypes.HWND,)
    user32.SetClipboardData.restype = wintypes.HANDLE
    user32.SetClipboardData.argtypes = (wintypes.UINT, wintypes.HANDLE)

    data = text.encode("utf-16-le") + b"\x00\x00"
    for _ in range(10):
        if user32.OpenClipboard(None):
            break
        time.sleep(0.01)
    else:
        raise RuntimeError("OpenClipboard failed")

    try:
        if not user32.EmptyClipboard():
            raise RuntimeError("EmptyClipboard failed")
        handle = kernel32.GlobalAlloc(0x0002, len(data))  # GMEM_MOVEABLE
        if not handle:
            raise RuntimeError("GlobalAlloc failed")
        ptr = kernel32.GlobalLock(handle)
        if not ptr:
            kernel32.GlobalFree(handle)
            raise RuntimeError("GlobalLock failed")
        ctypes.memmove(ptr, data, len(data))
        kernel32.GlobalUnlock(handle)
        if not user32.SetClipboardData(13, handle):  # CF_UNICODETEXT
            kernel32.GlobalFree(handle)
            raise RuntimeError("SetClipboardData failed")
    finally:
        user32.CloseClipboard()


def _powershell_clipboard(text: str, executable: str) -> bool:
    payload = base64.b64encode(text.encode("utf-8")).decode("ascii")
    script = (
        "$t=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('"
        + payload
        + "'));"
        "Set-Clipboard -Value $t"
    )
    options: dict = {
        "stdout": subprocess.DEVNULL,
        "stderr": subprocess.DEVNULL,
    }
    if os.name == "nt":
        options["creationflags"] = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    try:
        subprocess.run(
            [executable, "-NoProfile", "-NonInteractive", "-Command", script],
            check=True,
            **options,
        )
        return True
    except (OSError, subprocess.CalledProcessError):
        return False


def copy_clipboard(text: str) -> None:
    if os.name == "nt":
        try:
            _win32_clipboard(text)
            return
        except (OSError, RuntimeError):
            if _powershell_clipboard(text, "powershell"):
                return
    elif shutil.which("powershell.exe") and _powershell_clipboard(
        text, "powershell.exe"
    ):
        return

    candidates: list[list[str]] = []
    if os.name == "nt":
        candidates.append(["clip"])
    else:
        if sys.platform == "darwin":
            candidates.append(["pbcopy"])
        if os.environ.get("WAYLAND_DISPLAY"):
            candidates.append(["wl-copy"])
        candidates.extend(
            [["xclip", "-selection", "clipboard"], ["xsel", "--clipboard", "--input"]]
        )
        if shutil.which("clip.exe"):
            candidates.append(["clip.exe"])
    for command in candidates:
        if not shutil.which(command[0]):
            continue
        try:
            # clip.exe on Windows expects ANSI/OEM bytes rather than UTF-8.
            if os.name == "nt" and command[0] == "clip":
                data: bytes | str = text.encode("mbcs", errors="replace")
            else:
                data = text
            subprocess.run(
                command,
                input=data,
                check=True,
                text=isinstance(data, str),
                encoding="utf-8" if isinstance(data, str) else None,
                errors="replace" if isinstance(data, str) else None,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return
        except (OSError, subprocess.CalledProcessError):
            pass
    raise RuntimeError("No clipboard tool found")


if __name__ == "__main__":
    raw = sys.stdin.buffer.read()
    copy_clipboard(raw.decode("utf-8", errors="replace"))
