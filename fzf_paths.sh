#!/bin/bash
# Path helpers for --path / FZF_PATH. Sourced, not executed.

# expand_path <dir> [envsubst]: ~ and backslashes; envsubst also expands $NAME.
# Kept off for ES_PATH, which es.exe matches literally.

expand_path() {
	local path="$1" expand="${2:-}"
	path="${path/#~/${HOME}}"
	path="${path//\\//}"
	if [[ -n "$expand" ]]; then
		printf '%s\n' "$path" | envsubst
	else
		printf '%s\n' "$path"
	fi
}

# get_target_dir <dir> [default] [envsubst]: expanded dir, or <default> if empty.
get_target_dir() {
	local raw_dir="${1:-}" default="${2:-}" expand="${3:-}"
	if [[ -z "$raw_dir" ]]; then
		printf '%s\n' "$default"
		return 0
	fi
	local dir
	dir=$(expand_path "$raw_dir" "$expand")
	if [[ -d "$dir" ]]; then
		printf '%s\n' "$dir"
	else
		echo "Error: Directory does not exist: $dir" >&2
		return 1
	fi
}
