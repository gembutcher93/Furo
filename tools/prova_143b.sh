#!/bin/sh
# 0.14.3, senza finestra: bozze da parte e piani sulle piazze, insieme (meno di un minuto)
cd "$(dirname "$0")/.."; mkdir -p tools/shots
T="bozze piani:0 piani:1 piani:2 piani:3 avvisi"; for t in $T; do timeout 110 C:/Godot/Godot.exe --headless --path . --script res://tools/prova_143b.gd -- $t > tools/shots/b_$(echo $t | tr : _).txt 2>&1 & done; wait
grep -ahE "P143|SCRIPT ERROR|Parse Error|gd:[0-9]" tools/shots/b_bozze.txt tools/shots/b_piani_?.txt tools/shots/b_avvisi.txt; ! grep -aqE "P143.*ERRORE|SCRIPT ERROR" tools/shots/b_bozze.txt tools/shots/b_piani_?.txt tools/shots/b_avvisi.txt
