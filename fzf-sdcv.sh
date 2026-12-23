#!/bin/bash
# Interactive StarDict lookup: sdcv + jq in fzf, dictionary names refresh on type.
# Dependencies: fzf, sdcv, jq, awk.
# Based on https://github.com/Dushistov/sdcv#integration-with-fzf

# Launched without `bash` in front (clink/cmd, SendTo .sh), .bashrc cannot take
# the options out of "$@"; split them here instead (FZF_PATH/FZF_SEARCH are set
# by .bashrc when it saw --search/--path).

set -euo pipefail

if [[ -z "${STARDICT_DATA_DIR:-}" && -d "$HOME/.local/share/stardict" ]]; then
	export STARDICT_DATA_DIR="$HOME/.local/share/stardict"
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# Remember the pre-reload dictionary so load can fall back to * if it disappears.
selection_file=$(mktemp)
trap 'rm -f "$selection_file"' EXIT

search="${FZF_SEARCH:-}"
while [[ $# -gt 0 ]]; do
	case "$1" in
	--search)
		# A bare --search ("start with typing") is allowed; a following option is not its value.
		if [[ $# -ge 2 && "$2" != --* ]]; then
			search="$2"
			shift 2
		else
			shift
		fi
		;;
	--search=*)
		search="${1#*=}"
		shift
		;;
	*)
		echo "Unknown argument: $1" >&2
		exit 2
		;;
	esac
done

# Force UTF-8 before sdcv renders text; iconv cannot undo GBK fallback escapes.
SDCV_PREVIEW='if [[ -z {q} || -z {} ]]; then :; elif [[ {} == "*" ]]; then sdcv -0 -1 {q} -n; else sdcv -0 -1 {q} -n -u {}; fi'
SDCV_PREVIEW+=" | awk -f '$script_dir/lib/fzf-sdcv.awk'"

true | fzf \
	--border=none \
	--preview-border=none \
	--no-scrollbar \
	--layout=reverse \
	--disabled \
	--track \
	--id-nth 1.. \
	--with-shell "bash -c" \
	--query "$search" \
	--bind "start:refresh-preview" \
	--bind "load:transform:if [[ {} != \"\$(cat '$selection_file')\" ]]; then printf first; fi" \
	--bind "change:reload-sync:printf '%s' {} > '$selection_file'; printf '*\n'; sdcv -0 -1 {q} -n --json | jq [.[].dict] -r | jq unique[] -r" \
	--preview "$SDCV_PREVIEW" \
	--preview-window=down:80%:wrap,~2 \
	>/dev/null
