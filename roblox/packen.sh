#!/bin/sh
# Prueft alles und baut das Paket: ./packen.sh ZIELORDNER   (Modelle stecken in modelle.rbxm und modelle2.rbxm)
set -e
cd "$(dirname "$0")"; export PATH="$PATH:$HOME/.cargo/bin"
T=$(mktemp -d)   # alle Pruefungen gleichzeitig
for t in texte speicher logik probe live "live server"; do (lune run tests/$t > "$T/$t" 2>&1 || touch "$T/schlecht") & done; wait
for t in texte speicher logik probe live "live server"; do echo "$t: $(tail -1 "$T/$t")"; done
if [ -e "$T/schlecht" ]; then grep -h "FEHLER\|ABSTURZ\|WARNUNG" "$T"/*; exit 1; fi
mkdir -p "$1"; rojo build default.project.json -o "$1/StealTheEarth.rbxl"; sed 's/$/\r/' ANLEITUNG.txt > "$1/ANLEITUNG.txt"
