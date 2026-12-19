#!/usr/bin/env bash
set -euo pipefail

find_sumatra() {
	if command -v SumatraPDF.exe >/dev/null 2>&1; then
		command -v SumatraPDF.exe
		return 0
	fi

	local candidate
	for candidate in \
		"/mnt/c/Program Files/SumatraPDF/SumatraPDF.exe" \
		"/mnt/c/Program Files (x86)/SumatraPDF/SumatraPDF.exe" \
		/mnt/c/Users/*/AppData/Local/SumatraPDF/SumatraPDF.exe; do
		if [[ -x "$candidate" ]]; then
			printf '%s\n' "$candidate"
			return 0
		fi
	done

	return 1
}

sumatra="$(find_sumatra)" || {
	printf 'SumatraPDF.exe not found in PATH or standard Windows install locations\n' >&2
	exit 1
}

args=()
for arg in "$@"; do
	if [[ "$arg" == /* || -e "$arg" ]]; then
		args+=("$(wslpath -m "$arg")")
	else
		args+=("$arg")
	fi
done

exec "$sumatra" -reuse-instance "${args[@]}"
