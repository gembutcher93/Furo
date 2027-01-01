#!/bin/sh
# foto della 0.14.4 dalle stesse angolazioni di quelle vere (tools/foto144.txt): sh tools/foto144.sh ["1 5 7"] [altri argomenti] → tools/shots/s144/N.png
cd "$(dirname "$0")/.."; mkdir -p tools/shots/s144; F=tools/shots/s144/occhi$$.txt; : > $F
for n in ${1:-1 2 3 4 5 6 7 8}; do grep "^$n " tools/foto144.txt >> $F; done; A=$(head -1 $F | cut -d' ' -f2 | cut -d, -f1,2); [ $# -gt 0 ] && shift
timeout 110 C:/Godot/Godot.exe --path . --resolution ${RIS:-960x720} -- --shot=C:/Progetti/furo-godot/tools/shots/s144/x$$.png --at=$A --citta3d=1 --senza-hud --wait=${W:-60} --occhi=C:/Progetti/furo-godot/$F "$@" 2>&1 | grep -a "DUOMO\|SCRIPT ERROR\|at: .*res:\|Parse" | sort | uniq -c | head -8
