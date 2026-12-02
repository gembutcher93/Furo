#!/bin/sh
# Confronto per un luogo: screenshot della web app e di Godot nello stesso punto, poi affiancati in docs/parita/<luogo>.png
# Uso: sh tools/parita/confronta.sh <luogo> '<json per web.mjs>' '<argomenti per DebugShot>'
L=$1; J=$2; A=$3
mkdir -p tools/shots docs/parita
node tools/parita/web.mjs tools/shots/web-$L.png "$J" > /dev/null
eval "C:/Godot/Godot.exe --path . --resolution 2400x1080 -- --shot=C:/Progetti/furo-godot/tools/shots/godot-$L.png --touch $A" 2>&1 | grep DebugShot
python tools/parita/affianca.py tools/shots/web-$L.png tools/shots/godot-$L.png docs/parita/$L.png "$L"
