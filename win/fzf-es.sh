#!/bin/bash
# Everything-backed file finder: live es.exe search in fzf, Everything auto-started minimized.

set -euo pipefail
THIS_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_DIR="$(cd "$THIS_SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/fzf_bind.sh"
source "$SCRIPT_DIR/fzf_paths.sh"
source "$SCRIPT_DIR/fzf_exclude.sh"
MAX_RESULTS=5000
IPC_WAIT_SECONDS=60
win2posix() {
	sed -E 's#^([A-Za-z]):#/\L\1\E#; s#\\#/#g'
}
# Hide hidden/system items and apply shared exclusions on every search.
ES_GUI_FILTER=("!attrib:h" "!attrib:s" "${FZF_ES_EXCLUDES[@]}")

# --list: print matches; called by fzf reload on every keystroke.
if [[ "${1:-}" == "--list" ]]; then
	shift
	[[ $# -eq 0 ]] && exit 0
	args=()
	[[ -n "${ES_PATH:-}" ]] && args+=(-path "$ES_PATH")
	es.exe -n "$MAX_RESULTS" "${args[@]}" "$@" "${ES_GUI_FILTER[@]}" 2>/dev/null | win2posix || true
	exit 0
fi

FLAG="--multi --layout=reverse --border none --preview-border none --no-scrollbar --no-separator --inline-info --ansi"
BIND_NAVIGATE="--bind 'alt-p:preview-page-up,alt-n:preview-page-down'"
BIND_SELECT="--bind 'tab:select+down,btab:deselect+down,ctrl-a:select-all,ctrl-d:deselect-all'"
BIND_ENTER="--bind 'enter:execute(bash \"${SCRIPT_DIR}/fzf_open.sh\" {+} </dev/tty)+abort'"
BIND_RELOAD="--bind 'change:reload(bash \"${THIS_SCRIPT_DIR}/fzf-es.sh\" --list {q})'"
BIND_TOGGLE_PREVIEW="--bind 'ctrl-\\:change-preview-window(up,60%,border-bottom,+{2}+3/3,~2|right,60%,wrap,~2)'"
PREVIEW="--preview 'bash ${SCRIPT_DIR}/fzf_preview.sh {}'"
PREVIEW_WINDOW="--preview-window 'right,60%,wrap,~2'"

# Start Everything hidden (no GUI window) if its IPC is not answering.
ensure_everything() {
	if es.exe -timeout 500 -get-everything-version >/dev/null 2>&1; then
		return 0
	fi
	# Assume scoop install; no PATH probing (keeps startup fast).
	local ev="${SCOOP:-$HOME/scoop}"
	ev="${ev//\\//}/apps/everything/current/Everything.exe"
	if [[ ! -f "$ev" ]]; then
		echo "Error: everything.exe not found: $ev (set SCOOP if your scoop root differs)" >&2
		return 1
	fi
	"$ev" -minimized >/dev/null 2>&1 &
	local i
	for ((i = 0; i < IPC_WAIT_SECONDS; i++)); do
		if es.exe -timeout 1000 -get-everything-version >/dev/null 2>&1; then
			return 0
		fi
		sleep 1
	done
	echo "Error: Everything did not respond within ${IPC_WAIT_SECONDS}s" >&2
	return 1
}

main() {
	if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
		show_usage
		exit 0
	fi
	local target_dir
	target_dir=$(get_target_dir "${1:-}" "") || exit 1
	ensure_everything
	if [[ -n "$target_dir" ]]; then
		ES_PATH="$(cygpath -w "$target_dir" 2>/dev/null || echo "$target_dir")"
		export ES_PATH
	fi
	local initial
	if [[ -n "${ES_PATH:-}" ]]; then
		initial="$(es.exe -n 300 -sort date-modified-descending -path "$ES_PATH" "${ES_GUI_FILTER[@]}" 2>/dev/null | win2posix || true)"
	else
		initial="$(es.exe -n 300 -sort date-modified-descending "${ES_GUI_FILTER[@]}" 2>/dev/null | win2posix || true)"
	fi
	FZF_CMD="fzf $FLAG $BIND_NAVIGATE $BIND_SELECT $BIND_ENTER $BIND_NVIM $BIND_SUBL $BIND_DOUBLECMD $BIND_RELOAD $BIND_TOGGLE_PREVIEW $PREVIEW $PREVIEW_WINDOW"
	if [[ -n "$initial" ]]; then
		printf '%s\n' "$initial" | eval "$FZF_CMD"
	else
		eval "$FZF_CMD < /dev/null"
	fi
}
main "$@"
