#!/bin/sh
# 0.15.1: la mira nelle tre viste, cinque posti e due orientamenti (circa un minuto, 5 finestre insieme): sh tools/prova_mira.sh
cd "$(dirname "$0")/.."; mkdir -p tools/shots
for r in 480x216 225x500; do for p in 0 1 2 3 4; do echo "$r $p"; done; done | xargs -P 5 -L 1 sh -c 'timeout 80 C:/Godot/Godot.exe --path . --resolution $0 -- --shot=C:/Progetti/furo-godot/tools/shots/pm.png --citta3d=1 --wait=99999 --prova-mira=$1 > tools/shots/pm-$0-$1.txt 2>&1'
grep -ahE "MIRA|SCRIPT ERROR|at: .*DebugShot" tools/shots/pm-*.txt | sort | uniq -c | cut -c1-230 | head -${N:-50}
