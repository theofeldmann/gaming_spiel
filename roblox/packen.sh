#!/bin/sh
# Prueft alles und baut das Paket: ./packen.sh ZIELORDNER MODELLE.glb
set -e
cd "$(dirname "$0")"; export PATH="$PATH:$HOME/.cargo/bin"
lune run tests/texte; lune run tests/speicher; lune run tests/logik | tail -1; lune run tests/probe | tail -1
mkdir -p "$1"; rojo build default.project.json -o "$1/StealTheEarth.rbxl"; cp "$2" "$1/StealTheEarth-Modelle.glb"; sed 's/$/\r/' ANLEITUNG.txt > "$1/ANLEITUNG.txt"
