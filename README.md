# fzf-scripts

Interactive pickers built on fzf: files, ripgrep hits, a StarDict lookup, tldr
pages, and the bookmarks/cheatsheets/commands/shortcuts trees.

Naming: runnable commands use `-` (`fzf-files.sh`); helpers sourced or invoked by
them use `_` (`fzf_bind.sh`, `fzf_open.sh`, `fzf_preview.sh`, `lib/fzf_txt.py`).

## Install

Clone, put the directory on PATH, and write your own aliases:

```sh
git clone https://github.com/scillidan/fzf-scripts.git
export PATH="$HOME/Share/projs/fzf-scripts:$PATH"

alias fg='fzf-ripgrep.sh --search'
alias fgf='fzf-ripgrep.sh "$USERHOME/Share/files" --search'
alias ff='fzf-files.sh --search'
alias fbkm='fzf-txt.sh bookmarks --search'
alias fsdcv='fzf-sdcv.sh --search'
alias ftldr='fzf-tldr.sh --search'
```

Every script resolves its helpers relative to its own path, so it works from any
working directory, also when launched without `bash` in front (clink, SendTo).
`win/` holds Windows-only extras.

## Scripts and dependencies

| Command | Required | Optional / per file type |
| --- | --- | --- |
| `fzf-files.sh` | fzf, rg, envsubst (gettext) | preview/open helpers below; nvim, subl, doublecmd for Ctrl-O/E/T |
| `fzf-ripgrep.sh` | fzf, rg, bat, envsubst (gettext) | subl (Enter), nvim (Ctrl-O), doublecmd (Ctrl-T) |
| `fzf-txt.sh` | fzf, uv | format definitions in `lib/formats/*.json`; data trees in `~/Share/files` |
| `fzf-sdcv.sh` | fzf, sdcv, jq | iconv on Windows (GBK to UTF-8) |
| `fzf-tldr.sh` | fzf, tldr | |
| `win/es-files.sh` | es.exe, Everything, fzf, git bash | preview/open helpers below |

`fzf-files.sh` and `win/es-files.sh` share `fzf_bind.sh`, `fzf_preview.sh`, and
`fzf_open.sh`:

- `fzf_preview.sh`: chafa is the renderer; bat, ffmpeg, mediainfo, pdftoppm
  (poppler), epub-thumbnailer, glow, xan, tspin, and links are used per file type.
- `fzf_open.sh`: qview, mpvc, sioyek, glow, tw, links, tspin, doublecmd;
  clipboard via clip.exe, xclip, or xsel; opener via start, xdg-open, or open.
- `fzf_bind.sh`: nvim (Ctrl-O), subl (Ctrl-E), doublecmd (Ctrl-T).

## Common keys

Enter opens (or copies multiple paths), Tab selects, Ctrl-A/Ctrl-D select or
deselect all, Ctrl-\ toggles the preview, Alt-P/Alt-N page the preview.
`fzf-files.sh --help` prints its full list.

## License

MIT
