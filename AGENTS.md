# AGENTS.md

- Write code, comments, and docs in English. Keep comments minimal: only explain non-obvious constraints (why), not what the code already shows.
- All `*.sh` scripts are Bash and must run on Linux and Windows Git Bash (`bash script.sh <args>`). Avoid GNU-only or cmd-only flags; verify with `bash -n` and ShellCheck if installed.
- Source `fzf_bind.sh` in fzf scripts so `SHELL` points to bash on Git Bash (otherwise fzf `execute`/`reload` binds run under `cmd.exe`).
- Quote paths. Prefer argument arrays over `eval`; when embedding dynamic args in fzf `reload(...)` strings, escape each argument with `printf '%q'` and re-quote search globs only once (`fzf_exclude.sh` already `%q`-escapes `FZF_RG_EXCLUDES`).
- Keep file paths POSIX inside scripts; convert with `cygpath -w` (falling back to the input path) only when calling native Windows GUI apps. `pdfcraft` is often only at `~/Scoop/apps/pdfcraft/current/pdfcraft.exe`, not in PATH.
- rga's PDF adapter runs `pdftotext - -`, which Xpdf's `pdftotext` (e.g. `/ucrt64/bin`) does not support; ensure poppler's `pdftotext` precedes it in `PATH`. PDFs are assumed to have a text layer; do not add OCR handling.
- The native `rga-fzf` binary ignores all flags except its first non-`-` token (initial query) and spawns sibling `rga`/`rga-fzf-open` plus `fzf` from PATH. Wrap it by prepending a temp `fzf` shim dir to `PATH` (Linux: bash script; Windows: cached `fzf.exe` console forwarder compiled once via `powershell.exe` `Add-Type -OutputType ConsoleApplication` and copied, never `ln -s`). Pass `cygpath -m` paths to `--norc` MSYS bash.
- MSYS2 argument conversion rewrites backslashes to `/` in argv passed to native exes (turning `%q`'s `dir\ one` into `dir/ one`). Put `%q`-escaped path lists inside a generated shell script file rather than passing them through argv.
- Detach GUI apps from fzf binds (`nohup ... </dev/null >/dev/null 2>&1 & disown`) with stdio redirected so fzf does not block.
- Reuse `fzf_paths.sh` (`expand_path`) and `fzf_exclude.sh` instead of duplicating `--path` expansion or exclude-glob logic. Update `README.md` when adding a script.
