#!/bin/bash

set -euo pipefail

[[ $# -eq 0 ]] && exit 0

files=("$@")

if [[ ${#files[@]} -gt 1 ]]; then
	if command -v clip.exe &>/dev/null; then
		printf '%s\n' "${files[@]}" | clip.exe
	elif command -v xclip &>/dev/null; then
		printf '%s\n' "${files[@]}" | xclip -selection clipboard
	elif command -v xsel &>/dev/null; then
		printf '%s\n' "${files[@]}" | xsel --clipboard --input
	else
		printf '%s\n' "${files[@]}"
	fi
	exit 0
fi

file="${files[0]}"

# Fully detach: nohup + redirect all stdio, so fzf's execute() doesn't wait on
# the child and the terminal isn't held open after fzf aborts.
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
	local content="$1"
	if command -v clip.exe &>/dev/null; then
		echo -n "$content" | clip.exe
	elif command -v xclip &>/dev/null; then
		echo -n "$content" | xclip -selection clipboard
	elif command -v xsel &>/dev/null; then
		echo -n "$content" | xsel --clipboard --input
	else
		echo "$content"
	fi
}

open_file() {
	if command -v start &>/dev/null; then
		start "" "$@"
	elif command -v xdg-open &>/dev/null; then
		xdg-open "$@"
	elif command -v open &>/dev/null; then
		open "$@"
	fi
}

case "${ext,,}" in
.png | .jpg | .jpeg | .bmp | .tiff | .tif | .webp | .ico)
	# open_file "$file"
	clip_to_clipboard "$file"
	;;
.svg | .avif)
	detach qview "$file"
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
	detach glow "$file"
	;;
.csv | .tsv)
	detach tw "$file"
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
	detach tspin "$file"
	;;
*)
	clip_to_clipboard "$file"
	;;
esac

exit 0
