#!/usr/bin/env bash
# Odehraje přes síť celou partii robotů bez oken: Herna a dva Ovladače.
# Použití: bash testy/partie.sh [port] [rychlost] [strop v sekundách] [mapa]
# Port i uložená hra jsou oddělené od skutečné hry.
G="${GODOT:-$HOME/Godot/Godot_v4.8-stable_win64_console.exe}"
port="${1:-47900}"
speed="${2:-8}"
limit="${3:-150}"
map="${4:-}"
out="$(mktemp -d)"
run() { timeout "$limit" "$G" --headless --path . -s testy/play.gd -- --bot --do-konce --port="$port" --rychlost="$speed" "$@" </dev/null 2>&1; }
run --ovladac --profil="a$port" --adresa=127.0.0.1 > "$out/a.txt" &
run --ovladac --profil="b$port" --adresa=127.0.0.1 > "$out/b.txt" &
run --mapa="$map" > "$out/pc.txt"
wait
grep -h -E "^kolo|KONEC PARTIE" "$out/pc.txt" | tail -3
grep -H -E -A3 "SCRIPT ERROR" "$out"/{pc,a,b}.txt | head -30
echo "výpisy: $out"
grep -q "KONEC PARTIE" "$out/pc.txt" && ! grep -q "SCRIPT ERROR" "$out"/{pc,a,b}.txt
