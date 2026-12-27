#!/bin/sh
# controllo veloce degli script: errori con file e riga (sh tools/controlla.sh [script]); niente output = tutto a posto
# senza argomenti: la catena dei moduli più gli script caricati a parte (Citta3D, personaggi, HUD…).
# Gli script fuori dalla catena vedono come errore gli autoload (G, Furo): quelli si saltano.
cd "$(dirname "$0")/.."
if [ -n "$1" ]; then L="$1"; else L="$(ls scripts/g/*.gd scripts/*.gd | sed 's|^|res://|')"; fi
# 0.13.6: sei insieme (uno alla volta ci metteva più di un minuto)
echo "$L" | tr ' ' '\n' | xargs -P 6 -I{} sh -c 'C:/Godot/Godot.exe --headless --path . --check-only --script "$1" 2>&1 | grep -E "SCRIPT ERROR|at: GDScript" | awk "/Identifier not found: (G|Furo)\$/ {salta=1; next} /at: GDScript/ && salta {salta=0; next} {salta=0; print}" | head -20' _ {}
