#!/bin/sh
# 0.14.2: la Prova prestazioni intera senza finestra (niente GPU: dice la CPU e gli scatti), in 6 pezzi insieme, circa un minuto.
#   sh tools/prova_scatti.sh [nome]   rapporti in tools/shots/h-<nome>-*.txt
cd "$(dirname "$0")/.."; N=${1:-ora}; mkdir -p tools/shots; rm -f tools/shots/h-$N-*.txt
seq 0 5 | xargs -P 6 -I{} sh -c "timeout 115 C:/Godot/Godot.exe --headless --path . -- --shot=C:/Progetti/furo-godot/tools/shots/h.png --prova --parte={}/6 --citta3d=1 --qualita=1 --wait=99999 > tools/shots/h-$N-{}.txt 2>&1"
cat tools/shots/h-$N-*.txt | tr -d '\r' | grep -aE "^(Inclinata|Piazza|Cantaro|San Seb|In auto|Rissa|Dentro)|^  (CPU|sezioni)| ms · |^Oltre|SCRIPT ERROR|^   at: .*gd" | cut -c1-${L:-260}
