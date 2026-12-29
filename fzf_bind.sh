#!/bin/bash
# Shared bind definitions. Sourced, not executed.

_BIND_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Git Bash does not export SHELL; without it fzf uses `cmd /s/c` on Windows.
if [[ -z "${SHELL:-}" ]]; then
	SHELL="$(command -v bash)"
fi
export SHELL

export BIND_NVIM="--bind 'alt-v:execute(nvim {+})+abort'"
export BIND_SUBL="--bind 'alt-u:execute(subl -a {+})+abort'"
export BIND_DOUBLECMD="--bind 'ctrl-g:execute-silent(bash \"${_BIND_DIR}/fzf_doublecmd.sh\" {+})+abort'"
