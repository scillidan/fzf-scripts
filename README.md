# fzf-scripts

## Scripts and dependencies

| Command | Required | Optional / per file type |
| :- | :- | :- |
| `fzf-files.sh` | fzf, rg, envsubst (gettext) | preview/open helpers below; nvim, subl, doublecmd for Ctrl-O/E/G |
| `fzf-ripgrep.sh` | fzf, rg, bat, envsubst (gettext) | subl (Alt-U), nvim (Ctrl-O), doublecmd (Ctrl-G) |
| `fzf-txt.sh` | fzf, python (or uv) | format definitions in `lib/formats/*.json`; my data trees in `~/Share/files`; Ctrl-E/Ctrl-T/Ctrl-G open the source file/folder; copy uses `lib/clipboard.py` (shared by `fzf_open.sh`, `fzf-rga.sh`, `fzf-opencode.sh`) |
| `fzf-sdcv.sh` | fzf, sdcv, jq | iconv on Windows (GBK to UTF-8) |
| `fzf-tldr.sh` | fzf, tldr | |
| `fzf-rga.sh` | fzf, rga-fzf, rga, poppler pdftotext, envsubst; PowerShell on Windows (builds a cached `fzf.exe` shim once) | sioyek (Alt-O), pdfcraft (Alt-P), doublecmd (Ctrl-G); Enter copies selected file paths. Wraps `rga-fzf` with `--search`, repeatable multi `--path`, `--include`/`--exclude` globs |
| `fzf-opencode.sh` | OpenCode V2, fzf, jq | clip.exe, xclip, or xsel for clipboard; `--session\|--project` modes |
| `win/fzf-es.sh` | es.exe, Everything, fzf, git bash | preview/open helpers below |

## Common keys

`fzf-files.sh`: Enter opens (or copies multiple paths). `fzf-ripgrep.sh`: Enter copies the selected source lines; Alt-U opens all selected matches at their lines in Sublime. `fzf-opencode.sh`: Enter copies the session ID or project path; Alt-Enter resumes the session or continues the project. Tab selects, Ctrl-A/Ctrl-D select or deselect all, Ctrl-\ toggles the preview, Alt-P/Alt-N page the preview. `fzf-files.sh --help` prints its full list.

## Shared exclusions

`fzf-files.sh`, `fzf-ripgrep.sh` and `win/fzf-es.sh` read [`fzf_exclude.conf`](data/fzf_exclude.conf). Use one pattern per line: directories end in `/`, file patterns use `*` or `?`, and lines starting with `#` are comments. Patterns match at any depth.
