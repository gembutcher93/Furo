#!/bin/sh
# Misure sul PC (0.13.3): sh tools/misura.sh [release|debug] [altri argomenti di DebugShot]
# Sei tappe da 4 s ("Prova prestazioni" breve) a 1920x864, qualità media, giorno. La release passa da un pacchetto (build/pc/furo.pck)
# aperto col motore release: NOPACK=1 riusa l'ultimo. Una misura alla volta e nessun altro gioco aperto.
cd "$(dirname "$0")/.."
T=${1:-release}; [ $# -gt 0 ] && shift
ARG="--shot=$(pwd -W)/tools/shots/misura.png --prova=${PROVA:-breve} --citta3d=1 --qualita=1 --wait=100000 $*"
if [ "$T" = release ]; then
  mkdir -p build/pc
  [ -f build/pc/furo.exe ] || cp "$APPDATA"/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe build/pc/furo.exe
  [ -n "$NOPACK" ] || C:/Godot/Godot.exe --headless --path . --export-pack "Prova PC" build/pc/furo.pck 2>&1 | grep -E "^ERROR|SCRIPT ERROR"
  timeout 75 build/pc/furo.exe --resolution 1920x864 -- $ARG
else
  timeout 75 C:/Godot/Godot.exe --path . --resolution 1920x864 -- $ARG
fi 2>&1 | tr -d '\r' | sed -n '/^FURO /,/^limite/p;/SCRIPT ERROR/,+3p'
