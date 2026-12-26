#!/bin/bash
# Open nvim/subl at a source line. Args: <nvim|subl> <path> [line]
# Sublime also accepts rg rows: subl --ripgrep <path:line:column:text>...

set -euo pipefail
mode="${1:-}" path="${2:-}" line="${3:-1}"
[[ -n "$path" ]] || exit 0
[[ "$line" =~ ^[0-9]+$ ]] || line=1

detach() {
	nohup "$@" </dev/null >/dev/null 2>&1 &
	disown
}
win_path() { cygpath -w "$path" 2>/dev/null || printf '%s\n' "$path"; }

if [[ "$mode" == "subl" && "$path" == "--ripgrep" ]]; then
	shift 2
	targets=()
	for match in "$@"; do
		IFS=: read -r path line _ <<<"$match"
		[[ "$line" =~ ^[0-9]+$ ]] || line=1
		targets+=("$(win_path):${line}")
	done
	((${#targets[@]})) && detach subl -a "${targets[@]}"
	exit 0
fi

case "$mode" in
nvim) editor=(nvim) ;;
subl)
	target="$(win_path):${line}"
	detach subl -a "$target"
	exit 0
	;;
*) exit 1 ;;
esac

# TERMINAL_CMD comes from lib/fzf_txt.py; empty = exec in this terminal
# (only valid where fzf's stdio is a real tty).
template="${TERMINAL_CMD-}"
if [[ -z "$template" ]]; then
	exec "${editor[@]}" +"$line" "$(win_path)"
fi
printf -v qeditor '%q ' "${editor[@]}"
printf -v qpath '%q' "$(win_path)"
printf -v qposix '%q' "$(cygpath -u "$path" 2>/dev/null || printf '%s' "$path")"
cmd="${template//\{editor\}/$qeditor}"
cmd="${cmd//\{line\}/$line}"
cmd="${cmd//\{path\}/$qpath}"
cmd="${cmd//\{posix_path\}/$qposix}"
detach bash -c "$cmd"
