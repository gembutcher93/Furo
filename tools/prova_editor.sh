#!/bin/sh
# prova dello strumento Terrazze (0.13.6) come col dito: sh tools/prova_editor.sh [gruppi di strumenti…]; una finestra per gruppo, tutte insieme
# RIS=450x1000 = verticale; S=nome per i file di testo, TIENI=1 se ne gira già un'altra
cd "$(dirname "$0")/.."; [ $# = 0 ] && set -- altezze,modifica varco,togli piano,strada scala
C:/Godot/Godot.exe --headless --path . --check-only --script res://scripts/DebugShot.gd 2>&1 | grep -A1 "Parse Error" && exit 1
[ -n "$TIENI" ] || rm -f "$APPDATA/Godot/app_userdata/Furo/prova-editor-correzioni.json"  # il file delle prove, non quello di Gem
for g in "$@"; do timeout ${T:-75} C:/Godot/Godot.exe --path . --resolution ${RIS:-1200x540} -- --shot=C:/Progetti/furo-godot/tools/shots/ed.png --citta3d=1 --touch --wait=99999 --at=${AT:-30305,25262} --editor=terrazze --ed-terr=$g > "tools/shots/ed$S-$g.txt" 2>&1 & done; wait
for g in "$@"; do echo "== $g"; grep -aE "SCRIPT ERROR|at: .*res:|EDTERR" "tools/shots/ed$S-$g.txt" | head -${N:-20}; done
