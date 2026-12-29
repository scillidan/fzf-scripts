#!/bin/bash
# Authors: Kimi-K3.2-Flash🧙, scillidan🤡
# Usage: bash fzf-opencode.sh --session|--project

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/fzf_bind.sh"

for cmd in opencode fzf jq; do
	command -v "$cmd" >/dev/null 2>&1 || {
		printf 'Missing command: %s\n' "$cmd" >&2
		exit 1
	}
done

FZF_FLAGS=(
	--layout=reverse --border none --no-scrollbar --no-separator --inline-info --ansi
	--delimiter=$'\t' '--with-nth=1,2' --expect=alt-enter
)

copy() {
	if command -v python &>/dev/null; then
		printf '%s' "$1" | python "$SCRIPT_DIR/lib/clipboard.py"
	elif command -v clip.exe &>/dev/null; then
		printf '%s' "$1" | clip.exe
	elif command -v xclip &>/dev/null; then
		printf '%s' "$1" | xclip -selection clipboard
	elif command -v xsel &>/dev/null; then
		printf '%s' "$1" | xsel --clipboard --input
	else
		printf '%s\n' "$1"
	fi
}

list_sessions() {
	local cursor='' page
	while :; do
		local -a args=(session.list --param limit=100)
		[[ -z $cursor ]] || args+=(--param "cursor=$cursor")
		page=$(opencode api "${args[@]}")
		jq -r '.data[] | select(.parentID == null or .parentID == "") |
			[.id, .title // "Untitled session", .location.directory // ""] | @tsv' <<<"$page"
		cursor=$(jq -r '.cursor.next // empty' <<<"$page")
		[[ -n $cursor ]] || break
	done
}

case ${1:-} in
--session)
	result=$(list_sessions | fzf "${FZF_FLAGS[@]}" --prompt='Session> ' \
		--header='Enter: copy session ID | Alt-Enter: resume session') || exit 0
	key=${result%%$'\n'*}
	selected=${result#*$'\n'}
	[[ -n $selected ]] || exit 0
	IFS=$'\t' read -r id _ directory <<<"$selected"
	if [[ $key != alt-enter ]]; then
		copy "$id"
	elif [[ -n $directory ]]; then
		opencode -s "$id" "$directory"
	else
		opencode -s "$id"
	fi
	;;
--project)
	result=$(opencode api project.list |
		jq -r '.[] | select(.canonical and .canonical != "/") | [.id, .canonical] | @tsv' |
		fzf "${FZF_FLAGS[@]}" --prompt='Project> ' \
			--header='Enter: copy project path | Alt-Enter: continue project') || exit 0
	key=${result%%$'\n'*}
	selected=${result#*$'\n'}
	[[ -n $selected ]] || exit 0
	IFS=$'\t' read -r _ directory <<<"$selected"
	if [[ $key == alt-enter ]]; then
		opencode --continue "$directory"
	else
		copy "$directory"
	fi
	;;
*)
	printf 'Usage: bash %s --session|--project\n' "${0##*/}" >&2
	exit 1
	;;
esac
