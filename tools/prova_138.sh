#!/bin/sh
# prove della 0.13.8 senza finestra, tutte insieme (circa mezzo minuto)
cd "$(dirname "$0")/.."; mkdir -p tools/shots; T="muri:0/8 muri:1/8 muri:2/8 muri:3/8 muri:4/8 muri:5/8 muri:6/8 muri:7/8 naturale piano codice"
[ $# = 0 ] || T="$*"
for t in $T; do timeout 110 C:/Godot/Godot.exe --headless --path . --quit-after 2 --script res://tools/prova_138.gd -- "$t" > "tools/shots/138-$(echo $t | tr ':/' '__').txt" 2>&1 & done; wait
e=0; for t in $T; do f="tools/shots/138-$(echo $t | tr ':/' '__').txt"; grep -aE "^  |PROVA138|SCRIPT ERROR|Parse Error|IMPRONTA" "$f" | cut -c1-300; grep -aq "PROVA138.*OK" "$f" || e=1; done
case "$T" in *codice*)
	cp data/correzioni.json tools/shots/copia138.json; FURO_DATI=tools/shots/copia138.json python tools/prendi_codice.py tools/shots/codice138.txt --scrivi --senza-prova | tail -8 || e=1
	A=$(grep -a IMPRONTA tools/shots/138-codice.txt | cut -d' ' -f2); B=$(C:/Godot/Godot.exe --headless --path . --quit-after 2 --script res://tools/impronta_terreno.gd -- C:/Progetti/furo-godot/tools/shots/copia138.json 2>/dev/null | grep -a IMPRONTA | cut -d' ' -f2)
	[ -n "$A" ] && [ "$A" = "$B" ] && echo "  ok codice esportato e importato: terreno identico" || { echo "  NO codice: $A / $B"; e=1; };; esac
exit $e
