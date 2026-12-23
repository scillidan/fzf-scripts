#!/bin/bash
# Translate fzf_exclude.conf for ripgrep and Everything. Sourced, not executed.

_FZF_EXCLUDE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FZF_RG_EXCLUDES=""
FZF_ES_EXCLUDES=()

while IFS= read -r pattern || [[ -n "$pattern" ]]; do
	[[ -z "$pattern" || "$pattern" == \#* ]] && continue
	if [[ "$pattern" == */ ]]; then
		dir="${pattern%/}"
		glob="!**/$dir/**"
		# es.exe's positional parser mangles argv quotes; use unquoted terms and ? for spaces.
		es_dir="${dir// /?}"
		# Everything needs separate terms for the folder itself and its contents.
		FZF_ES_EXCLUDES+=("!folder:wfn:$es_dir" "!\\$es_dir\\")
	else
		glob="!$pattern"
		FZF_ES_EXCLUDES+=("!$pattern")
	fi
	printf -v quoted '%q' "$glob"
	FZF_RG_EXCLUDES+="--glob $quoted "
done <"$_FZF_EXCLUDE_DIR/data/fzf_exclude.conf"
