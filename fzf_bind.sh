#!/bin/bash

export BIND_NVIM="--bind 'ctrl-e:execute(nvim {+})+abort'"
export BIND_SUBL="--bind 'alt-e:execute(subl -a {+})+abort'"

_BIND_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BIND_DCMD="--bind 'ctrl-t:execute-silent(bash \"${_BIND_DIR}/fzf_dcmd.sh\" {+})+abort'"