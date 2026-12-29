#!/bin/bash

set -euo pipefail

[[ $# -eq 0 ]] && exit 0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

clipboard_stdin() {
	if command -v python &>/dev/null; then
		python "$SCRIPT_DIR/lib/clipboard.py"
	elif command -v clip.exe &>/dev/null; then
		clip.exe
	elif command -v xclip &>/dev/null; then
		xclip -selection clipboard
	elif command -v xsel &>/dev/null; then
		xsel --clipboard --input
	else
		cat
	fi
}

files=("$@")
copy_only=0

if [[ "${files[0]}" == "--ripgrep" ]]; then
	copy_only=1
	lines=()
	for match in "${files[@]:1}"; do
		rest="${match#*:}"
		rest="${rest#*:}"
		lines+=("${rest#*:}")
	done
	files=("${lines[@]}")
fi

if ((copy_only)) || [[ ${#files[@]} -gt 1 ]]; then
	((${#files[@]})) || exit 0
	printf '%s\n' "${files[@]}" | clipboard_stdin
	exit 0
fi

file="${files[0]}"

# nohup + redirect all stdio, so fzf's execute() does not wait on the child.
detach() {
	nohup "$@" </dev/null >/dev/null 2>&1 &
	disown
}

if [[ -d "$file" ]]; then
	detach doublecmd "$file"
	exit 0
fi

ext="${file##*.}"
ext=".${ext}"

clip_to_clipboard() {
	printf '%s' "$1" | clipboard_stdin
}

case "${ext,,}" in
.png | .jpg | .jpeg | .bmp | .tiff | .tif | .webp | .ico)
	# open_file "$file"
	clip_to_clipboard "$file"
	;;
.svg | .avif)
	detach imageglass "$file"
	;;
.mp4 | .mkv | .webm | .avi | .gif)
	detach mpvc video "$file"
	;;
.mp3 | .ogg | .wav | .flac | .m4a | .m4b)
	detach mpvc music "$file"
	;;
.pdf | .epub)
	detach sioyek --new-window "$file"
	;;
.md)
	glow "$file"
	;;
.csv | .tsv)
	tw "$file"
	;;
.html)
	# links.cmd rewrites relative paths
	if command -v links.cmd &>/dev/null; then
		detach links.cmd "$file"
	else
		detach links "$file"
	fi
	;;
.log)
	tspin "$file"
	;;
*)
	clip_to_clipboard "$file"
	;;
esac

exit 0
