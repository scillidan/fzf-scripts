#!/bin/bash
# Wrapper around the existing rga-fzf binary
# Authors: Kimi-K3.2-Flash🧙, scillidan🤡
# Usage: bash fzf-rga.sh [--search [text]] [--path <dir>]... [--include <glob>]... [--exclude <glob>]...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/fzf_bind.sh"
source "$SCRIPT_DIR/fzf_paths.sh"

# rga's poppler adapter runs `pdftotext - -` (unsupported by Xpdf in /ucrt64/bin).
if command -v pdftotext &>/dev/null && [[ "$(pdftotext -v 2>&1 || true)" == *xpdfreader* ]]; then
	poppler_bin="$HOME/Scoop/apps/poppler/current/bin"
	[[ -x "$poppler_bin/pdftotext.exe" ]] && export PATH="$poppler_bin:$PATH"
fi

# --- Binds (defined at top; invoked via internal --act-* flags from fzf) ---
# rga-fzf lists files (--files-with-matches); {} / {+} are file paths and {q} is the query.

detach() {
	nohup "$@" </dev/null >/dev/null 2>&1 &
	disown
}
win_path() { cygpath -w "$1" 2>/dev/null || printf '%s\n' "$1"; }

# Print the first match's PDF page (1 for non-paged text); empty if no match.
match_page() {
	local query="$1" file="$2" text
	[[ -n "$query" ]] || return 0
	text="$(rga --max-count 1 --no-line-number --no-heading --color=never \
		-- "$query" "$file" 2>/dev/null | head -n1 || true)"
	text="${text%$'\r'}"
	if [[ "$text" =~ ^Page\ ([0-9]+): ]]; then
		printf '%s\n' "${BASH_REMATCH[1]}"
	elif [[ -n "$text" ]]; then
		printf '1\n'
	fi
	return 0
}

act_copy() {
	local f out=()
	for f in "$@"; do out+=("$(win_path "$f")"); done
	((${#out[@]})) || return 0
	local text
	text="$(printf '%s\n' "${out[@]}")"
	if command -v python &>/dev/null; then
		printf '%s' "$text" | python "$SCRIPT_DIR/lib/clipboard.py"
	elif command -v clip.exe &>/dev/null; then
		printf '%s' "$text" | clip.exe
	elif command -v xclip &>/dev/null; then
		printf '%s' "$text" | xclip -selection clipboard
	elif command -v xsel &>/dev/null; then
		printf '%s' "$text" | xsel --clipboard --input
	else
		printf '%s\n' "$text"
	fi
}

act_sioyek() {
	local query="${1:-}" file page
	shift || true
	for file in "$@"; do
		page="$(match_page "$query" "$file")"
		if [[ -n "$page" ]]; then
			# Sioyek 2.0.0 exits when passed --focus-text; page navigation works.
			detach sioyek --new-window --page "$page" "$(win_path "$file")"
		else
			detach sioyek --new-window "$(win_path "$file")"
		fi
	done
}

act_pdfcraft() {
	local query="${1:-}" file page bin
	shift || true
	if command -v pdfcraft &>/dev/null; then
		bin=pdfcraft
	elif [[ -x "$HOME/Scoop/apps/pdfcraft/current/pdfcraft.exe" ]]; then
		bin="$HOME/Scoop/apps/pdfcraft/current/pdfcraft.exe"
	else
		return 1
	fi
	for file in "$@"; do
		page="$(match_page "$query" "$file")"
		detach "$bin" --page "${page:-1}" "$(win_path "$file")"
	done
}

act_doublecmd() {
	local file
	for file in "$@"; do
		detach doublecmd "$(win_path "$file")"
	done
}

case "${1:-}" in
--act-copy)
	shift
	act_copy "$@"
	exit 0
	;;
--act-sioyek)
	shift
	act_sioyek "$@"
	exit 0
	;;
--act-pdfcraft)
	shift
	act_pdfcraft "$@"
	exit 0
	;;
--act-doublecmd)
	shift
	act_doublecmd "$@"
	exit 0
	;;
esac

show_help() {
	cat <<EOF
Usage: bash fzf-rga.sh [options]

Wrapper around the existing rga-fzf binary (file list + rga match preview).

Options:
  --search [text]    Initial search query; bare --search starts with an empty query.
  --path <dir>       Search root, directory or file (repeatable). Default: cwd.
  --include <glob>   Only search files matching this glob (repeatable), e.g. '*.pdf'.
  --exclude <glob>   Skip files matching this glob (repeatable), e.g. '*.doc'.
                     Globs are matched case-insensitively. Quote them to prevent
                     your shell from expanding them before this script sees them.
  -h, --help         Show this help.

Keys:
  Enter   Copy selected file path(s) to clipboard and exit
  Alt-o   Open selected file(s) in Sioyek at the first match page
  Alt-p   Open selected file(s) in PdfCraft at the match page
  Ctrl-g  Reveal selected file(s) in Double Commander
  Type    Run rga query across the selected --path directories
EOF
}

query=""
paths=()
globs=()
while [[ $# -gt 0 ]]; do
	case "$1" in
	-h | --help)
		show_help
		exit 0
		;;
	--path)
		[[ $# -ge 2 ]] || {
			echo "Missing value for --path" >&2; exit 2
		}
		paths+=("$2")
		shift 2
		;;
	--path=*)
		paths+=("${1#*=}")
		shift
		;;
	--include | --exclude)
		[[ $# -ge 2 ]] || {
			echo "Missing value for $1" >&2; exit 2
		}
		if [[ "$1" == "--exclude" ]]; then globs+=(-g "!${2#!}"); else globs+=(-g "$2"); fi
		shift 2
		;;
	--include=*)
		globs+=(-g "${1#*=}")
		shift
		;;
	--exclude=*)
		val="${1#*=}"
		globs+=(-g "!${val#!}")
		shift
		;;
	--search)
		if [[ $# -ge 2 && "$2" != --* ]]; then
			query="$2"
			shift 2
		else
			shift
		fi
		;;
	--search=*)
		query="${1#*=}"
		shift
		;;
	*)
		echo "Unknown argument: $1" >&2
		exit 2
		;;
	esac
done

REAL_FZF="$(command -v fzf.exe 2>/dev/null || command -v fzf 2>/dev/null || true)"
[[ -n "$REAL_FZF" ]] || {
	echo "Error: fzf not found in PATH" >&2; exit 1
}

path_args=()
for p in "${paths[@]}"; do
	dir="$(expand_path "$p" envsubst)"
	if [[ ! -e "$dir" ]]; then
		echo "Error: Path does not exist: $dir" >&2
		exit 1
	fi
	path_args+=("$dir")
done

shim_dir="$(mktemp -d)"
trap 'rm -rf "$shim_dir"' EXIT

# Write paths into a script file (%q escapes stay in the file body and never pass
# through argv, where MSYS2 path conversion would turn `\ ` into `/ `).
{
	printf '#!/bin/bash\n'
	printf 'rga --files-with-matches --rga-cache-max-blob-len=10M --glob-case-insensitive'
	for g in "${globs[@]}"; do
		printf ' %q' "$g"
	done
	# shellcheck disable=SC2016 # "$1" is literal text in the generated script
	printf ' -- "$1"'
	for p in "${path_args[@]}"; do
		printf ' %q' "$p"
	done
	printf '\n'
} >"$shim_dir/search.sh"
chmod +x "$shim_dir/search.sh"

# Bash fzf shim: drops rga-fzf's hardcoded preview/reload/ctrl-m args and rebuilds them.
cat >"$shim_dir/fzf" <<'EOF'
#!/bin/bash
set -euo pipefail
export SHELL="$(command -v bash)"
args=()
rga_bin=""
skip_next=0
for a in "$@"; do
	if ((skip_next)); then
		skip_next=0
		continue
	fi
	case "$a" in
	--query) skip_next=1 ;;
	--preview=*)
		rga_bin="${a#--preview=}"
		rga_bin="${rga_bin%% --pretty*}"
		;;
	--bind=change:reload:*|--bind=ctrl-m:*) ;; # replaced below
	*) args+=("$a") ;;
	esac
done
rga_bin="${rga_bin//\\//}"
# Keep rga path and preview args inside a script file too (same reason as search.sh).
cat >"$WRAP_SHIM_DIR/preview.sh" <<PREVIEW_EOF
#!/bin/bash
"$rga_bin" --pretty --context 5 "\$1" --rga-fzf-path="_\$2"
PREVIEW_EOF
chmod +x "$WRAP_SHIM_DIR/preview.sh"

export FZF_DEFAULT_COMMAND="bash \"$WRAP_SEARCH_SH\" $WRAP_QQUERY_ESCAPED"

exec "$WRAP_REAL_FZF" "${args[@]}" \
	--query "$WRAP_QUERY" \
	"--preview=bash \"$WRAP_SHIM_DIR/preview.sh\" {q} {}" \
	"--bind=change:reload:bash \"$WRAP_SEARCH_SH\" {q}" \
	"--bind=ctrl-m:execute-silent(bash \"$WRAP_SCRIPT\" --act-copy {+})+abort" \
	"--bind=alt-o:execute-silent(bash \"$WRAP_SCRIPT\" --act-sioyek {q} {+})" \
	"--bind=alt-p:execute-silent(bash \"$WRAP_SCRIPT\" --act-pdfcraft {q} {+})" \
	"--bind=ctrl-g:execute-silent(bash \"$WRAP_SCRIPT\" --act-doublecmd {+})"
EOF
chmod +x "$shim_dir/fzf"

export WRAP_REAL_FZF="$REAL_FZF"
export WRAP_QUERY="$query"
printf -v WRAP_QQUERY_ESCAPED '%q' "$query"
export WRAP_QQUERY_ESCAPED
export WRAP_SEARCH_SH="$shim_dir/search.sh"
export WRAP_SHIM_DIR="$shim_dir"
export WRAP_SCRIPT="$SCRIPT_DIR/fzf-rga.sh"

if command -v cygpath &>/dev/null && grep -qiE 'mingw|msys|cygwin' <<<"$(uname -a)"; then
	# Native rga-fzf.exe calls Command::new("fzf") which only resolves fzf.exe on Windows.
	cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/rga-fzf-wrapper"
	mkdir -p "$cache_dir"
	# Bump the version if the forwarder source changes (the cache is reused).
	fwd_exe="$cache_dir/fzf-v1.exe"
	if [[ ! -x "$fwd_exe" ]]; then
		FWD_EXE_OUT="$(cygpath -w "$fwd_exe")"
		export FWD_EXE_OUT
		cat >"$shim_dir/fwd.ps1" <<'PS1'
$ErrorActionPreference = 'Stop'
$src = @'
using System;
using System.Diagnostics;
using System.Text;
using System.Threading.Tasks;
public static class FzfFwd {
    public static int Main(string[] args) {
        string script = Environment.GetEnvironmentVariable("RGA_FZF_WRAP_SH");
        string bash = Environment.GetEnvironmentVariable("RGA_FZF_WRAP_BASH");
        var sb = new StringBuilder();
        sb.Append("--noprofile --norc \"").Append(script).Append("\"");
        foreach (string a in args) {
            sb.Append(" \"");
            for (int i = 0; i < a.Length; i++) {
                char c = a[i];
                if (c == '"') sb.Append("\\\"");
                else if (c == '\\') {
                    int n = 0;
                    while (i < a.Length && a[i] == '\\') { n++; i++; }
                    i--;
                    bool beforeQuote = (i + 1 < a.Length && a[i + 1] == '"');
                    for (int k = 0; k < (beforeQuote ? n * 2 : n); k++) sb.Append("\\");
                }
                else sb.Append(c);
            }
            sb.Append("\"");
        }
        var psi = new ProcessStartInfo(bash, sb.ToString()) {
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        };
        var p = Process.Start(psi);
        var tout = p.StandardOutput.ReadToEndAsync();
        var terr = p.StandardError.ReadToEndAsync();
        p.WaitForExit();
        Task.WaitAll(tout, terr);
        byte[] ob = Encoding.UTF8.GetBytes(tout.Result);
        byte[] eb = Encoding.UTF8.GetBytes(terr.Result);
        var so = Console.OpenStandardOutput();
        var se = Console.OpenStandardError();
        so.Write(ob, 0, ob.Length);
        so.Flush();
        se.Write(eb, 0, eb.Length);
        se.Flush();
        return p.ExitCode;
    }
}
'@
Add-Type -OutputType ConsoleApplication -OutputAssembly $env:FWD_EXE_OUT -TypeDefinition $src
PS1
		powershell.exe -NoProfile -File "$(cygpath -w "$shim_dir/fwd.ps1")" >/dev/null
	fi
	# ln -s in MSYS creates text links by default; use a real copy for CreateProcess.
	cp -f "$fwd_exe" "$shim_dir/fzf.exe"
	RGA_FZF_WRAP_SH="$(cygpath -m "$shim_dir/fzf")"
	export RGA_FZF_WRAP_SH
	RGA_FZF_WRAP_BASH="$(cygpath -w "$(command -v bash)")"
	export RGA_FZF_WRAP_BASH
fi
export PATH="$shim_dir:$PATH"

# rga-fzf prints `Error: fzf output not two line` when fzf aborts without selection; hide it.
err_file="$shim_dir/err.log"
rga-fzf >/dev/null 2>"$err_file" || true
if [[ -s "$err_file" ]]; then
	grep -v -E '^Error: fzf output not two line$|^Stack backtrace:$|^ +[0-9]+: ' "$err_file" >&2 || true
fi
exit 0
