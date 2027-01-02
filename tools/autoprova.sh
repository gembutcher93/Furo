#!/bin/sh
# Prova automatica intera divisa in finestre piccole che girano insieme (4 alla volta, circa 3 minuti): sh tools/autoprova.sh [parti…]
# Alla fine stampa solo i problemi. Codice 0 = tutto a posto.
cd "$(dirname "$0")/.."; mkdir -p tools/shots; rm -f tools/shots/ap-*.txt
[ $# = 0 ] && set -- Palazzi Ospedale Salto Quote Muri Strade Punti Oggetti Modifiche Cellulare Arresto Risse Porte:1/4 Porte:2/4 Porte:3/4 Porte:4/4
C:/Godot/Godot.exe --headless --path . --script res://tools/compila.gd 2>&1 | grep -a "ROTTO\|SCRIPT ERROR\|at: .*gd:" | head -8 | grep . && exit 1  # prima di aprire le finestre
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'f=tools/shots/ap-$(echo "$1" | tr ":/" "--").txt; timeout 400 C:/Godot/Godot.exe --path . --resolution 480x216 -- --shot=C:/Progetti/furo-godot/tools/shots/ap.png --citta3d=1 --wait=99999 --autoprova=$1 > "$f" 2>&1' _ {} 2>/dev/null
M=0
for p in "$@"; do f=tools/shots/ap-$(echo "$p" | tr ":/" "--").txt
  r=$(grep -a "problemi finora" "$f" | tail -1); echo "${r:-AUTOPROVA $p: NON FINITA (vedi $f)}"
  echo "$r" | grep -q ", 0 problemi" || { M=1; grep -a -A40 "^PROBLEMI\|Problemi" "$f" | head -40; }
  grep -a "SCRIPT ERROR" "$f" | sort | uniq -c | head -5; done
exit $M
