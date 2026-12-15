#!/bin/bash
# Ctrl-T: open the highlighted row's source folder in Double Commander.

set -euo pipefail
[[ $# -eq 0 ]] && exit 0

detach() {
	nohup "$@" </dev/null >/dev/null 2>&1 &
	disown
}
win_path() { cygpath -w "$1" 2>/dev/null || printf '%s\n' "$1"; }

mode="${1:-}"
[[ "$mode" == "--dir" ]] && shift

for f in "$@"; do
	if [[ "$f" == *$'\t'* ]]; then
		IFS=$'\t' read -r _ _ f _ <<<"$f"
	fi
	if [[ "$mode" == "--dir" ]]; then
		d="$(dirname "$f")"
		[[ -d "$d" ]] && detach doublecmd "$(win_path "$d")"
	else
		detach doublecmd "$(win_path "$f")"
	fi
done
