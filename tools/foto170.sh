#!/bin/sh
# foto della pallavolo (0.17.0): [RIS=450x1000] sh tools/foto170.sh nome [argomenti: --turno=0..2|-1|-2 --ferma=ricevi|alza|schiaccia|mura|tuffo|punto --schermo=…] → tools/shots/s170/nome.png
cd "$(dirname "$0")/.."; mkdir -p tools/shots/s170; n=$1; shift
timeout 110 C:/Godot/Godot.exe --path . --resolution ${RIS:-1920x864} -- --shot=C:/Progetti/furo-godot/tools/shots/s170/$n.png --at=31126,25530 --citta3d=1 --touch --wait=${W:-260} ${FAI:---fai=pallavolo} "$@" > tools/shots/s170/$n.log 2>&1
grep -a "SCRIPT ERROR\|at: .*res:\|ERROR" tools/shots/s170/$n.log | sort | uniq -c | head -8
