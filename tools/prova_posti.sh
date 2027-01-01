#!/bin/sh
# Posti e corsie preparati al caricamento = quelli calcolati come prima? (8 fette insieme, circa mezzo minuto) Dice solo uguali o diversi.
cd "$(dirname "$0")/.."
seq 0 7 | xargs -P 8 -I{} sh -c 'timeout 110 C:/Godot/Godot.exe --headless --path . --script res://tools/prova_posti.gd -- {} 8 2>&1 | grep -aE "^POSTI|posti e corsie|SCRIPT ERROR"'
