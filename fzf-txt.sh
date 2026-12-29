#!/bin/bash
# Front-end for lib/fzf_txt.py format plugins.

set -euo pipefail

export PYTHONUTF8=1
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY="$SCRIPT_DIR/lib/fzf_txt.py"
if command -v python >/dev/null 2>&1; then
	PY_RUNNER=(python "$PY")
else
	PY_RUNNER=(uv run --script "$PY")
fi

DIR_BOOKMARKS="${USERHOME}/Share/files/bookmarks"
DIR_CHEATSHEETS="${USERHOME}/Share/files/cheatsheets"
DIR_COMMANDS="${USERHOME}/Share/files/commands"
DIR_SHORTCUTS="${USERHOME}/Share/files/shortcuts"
DIR_ALIASES="${USERHOME}/Share/dotfiles/aliases"

ARGS=(--multi --exclude '_cache' --exclude '_temp')

# Empty = system default browser; args allowed, forward slashes for Windows paths.
SEARCH_BROWSER="${SEARCH_BROWSER:-}"
export SEARCH_BROWSER

usage() {
	printf 'Usage: %s {aliases|bookmarks|bookmarks-search|cheatsheets|commands|commands-run|shortcuts} [args...]\n' "${0##*/}"
}

case "${1:-}" in
aliases)
	fmt=aliases
	dir="$DIR_ALIASES"
	;;
bookmarks)
	fmt=bookmarks
	dir="$DIR_BOOKMARKS"
	ARGS+=(--exclude 'fzf-txt/')
	;;
bookmarks-search)
	fmt=bookmarks-search
	dir="$DIR_BOOKMARKS/fzf-txt"
	;;
cheatsheets)
	fmt=cheatsheets
	dir="$DIR_CHEATSHEETS"
	;;
commands)
	fmt=commands
	dir="$DIR_COMMANDS"
	ARGS+=(--exclude 'fzf-txt/')
	;;
commands-run)
	fmt=commands-run
	dir="$DIR_COMMANDS/fzf-txt"
	;;
shortcuts)
	fmt=shortcuts
	dir="$DIR_SHORTCUTS"
	;;
-h | --help | --list-formats) exec "${PY_RUNNER[@]}" "$@" ;;
"")
	usage >&2; exit 2
	;;
*)
	printf 'Unknown category: %s\n' "$1" >&2
	usage >&2; exit 2
	;;
esac
shift

inject_dir=1
for arg in "$@"; do
	case "$arg" in
	-f | --file | -d | --directory | -f=* | --file=* | -d=* | --directory=*)
		inject_dir=0; break
		;;
	esac
done

if ((inject_dir)); then
	exec "${PY_RUNNER[@]}" "$fmt" -d "$dir" "${ARGS[@]}" "$@"
else
	exec "${PY_RUNNER[@]}" "$fmt" "${ARGS[@]}" "$@"
fi
