#!/usr/bin/env bash
# Odehraje přes síť celou partii jednoho telefonu proti botovi, bez oken.
# Použití: bash testy/partie_sam.sh [port] [rychlost] [strop v sekundách] [mapa]
G="${GODOT:-$HOME/Godot/Godot_v4.8-stable_win64_console.exe}"
port="${1:-47930}"
speed="${2:-8}"
limit="${3:-150}"
map="${4:-}"
out="$(mktemp -d)"
run() { timeout "$limit" "$G" --headless --path . -s testy/play.gd -- --bot --do-konce --port="$port" --rychlost="$speed" "$@" </dev/null 2>&1; }
run --ovladac --profil="sam$port" --adresa=127.0.0.1 > "$out/a.txt" &
run --sam --mapa="$map" > "$out/pc.txt"
wait
grep -h -E "^kolo|KONEC PARTIE|proti botovi" "$out/pc.txt" | tail -4
grep -H -E -A3 "SCRIPT ERROR" "$out"/{pc,a}.txt | head -30
echo "výpisy: $out"
grep -q "KONEC PARTIE" "$out/pc.txt" && ! grep -q "SCRIPT ERROR" "$out"/{pc,a}.txt
