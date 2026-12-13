#!/bin/bash
# Shared fzf key binds sourced by the other scripts.
# Dependencies: nvim (Ctrl-O), subl (Ctrl-E), doublecmd (Ctrl-T).

export BIND_NVIM="--bind 'ctrl-o:execute(nvim {+})+abort'"
export BIND_SUBL="--bind 'ctrl-e:execute(subl -a {+})+abort'"
export BIND_DCMD="--bind 'ctrl-t:execute(doublecmd {+} &)+abort'"