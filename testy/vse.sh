#!/usr/bin/env bash
# Spustí všechny testy, každý soubor ve vlastním procesu, nejvýš JOBS naráz (výchozí 8).
# Soubory, které procházejí všechny minihry, běží po dílech (--dil dělí minihry), ostatní pomalé
# po částech (--cast dělí testy). Pomalé jdou první, ať na ně na konci nikdo nečeká.
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/c/Users/OpiKula/Godot/Godot_v4.8-stable_win64_console.exe}"
"$G" --headless --path . --import > /dev/null 2>&1
out=$(mktemp -d)
PARTS=4
SLOW="estate.gd ohnostroj.gd kocour.gd rozvoz.gd voziky.gd cesta_domu.gd stehovani.gd zachod.gd"
{
for name in $SLOW; do
	for i in $(seq 0 $((PARTS - 1))); do echo "$name --cast=$i/$PARTS"; done
done
for f in testy/test_*.gd; do
	name=${f#testy/test_}
	case " $SLOW " in *" $name "*) continue ;; esac
	case "$name" in
		case.gd) ;;
		fuzz.gd|registry.gd|scena.gd|boti.gd) for i in $(seq 0 $((PARTS - 1))); do echo "$name --dil=$i/$PARTS"; done ;;
		*) echo "$name" ;;
	esac
done
} | G="$G" OUT="$out" xargs -P "${JOBS:-8}" -I{} sh -c \
	'n=$(echo "{}" | tr " /" "__"); s=$(date +%s); "$G" --headless --path . -s testy/run.gd -- {} > "$OUT/$n.log" 2>&1; echo $? > "$OUT/$n.code"; echo $(($(date +%s) - s)) > "$OUT/$n.time"'
status=0
for c in "$out"/*.code; do
	log="${c%.code}.log"
	if [ "$(cat "$c")" = 0 ]; then
		echo "OK   $(basename "${c%.code}"): $(grep -E 'testů, ' "$log" | tail -1), $(cat "${c%.code}.time") s"
	else
		status=1
		echo "FAIL $(basename "${c%.code}")"
		grep -vE '^PASS' "$log" | head -40
	fi
done
rm -rf "$out"
exit $status
