#!/usr/bin/env bash
# Spustí všechny testy, každý soubor ve vlastním procesu, nejvýš 4 najednou.
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/c/Users/OpiKula/Godot/Godot_v4.8-stable_win64_console.exe}"
"$G" --headless --path . --import > /dev/null 2>&1
out=$(mktemp -d)
ls testy/test_*.gd | grep -v test_case.gd | sed 's#.*/test_##' \
	| G="$G" OUT="$out" xargs -P 4 -I{} sh -c \
	'"$G" --headless --path . -s testy/run.gd -- {} > "$OUT/{}.log" 2>&1; echo $? > "$OUT/{}.code"'
status=0
for c in "$out"/*.code; do
	log="${c%.code}.log"
	if [ "$(cat "$c")" = 0 ]; then
		echo "OK   $(basename "${c%.code}"): $(tail -1 "$log")"
	else
		status=1
		echo "FAIL $(basename "${c%.code}")"
		grep -vE '^PASS' "$log" | head -40
	fi
done
rm -rf "$out"
exit $status
