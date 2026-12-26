#!/bin/sh
# Rifà i dati pronti del gioco (data/pronti: mappa letta, mappe dipinte, menu 3D) se dati o codice sono cambiati (0.13.3).
# Lo lancia da solo tools/esporta.sh. Serve lo schermo: le mappe le dipinge la scheda video.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-C:/Godot/Godot.exe}
ORA=$(cat data/data.json data/correzioni.json data/oggetti.json data/derivati.json data/quote.bin data/ombre.rilievo scripts/Pronti.gd scripts/Menu3D.gd scripts/g/*.gd 2>/dev/null | md5sum | cut -d' ' -f1)
[ "$ORA" = "$(cat data/pronti/fatto.txt 2>/dev/null)" ] && exit 0
rm -f data/pronti/*
timeout 120 "$GODOT" --path . --resolution 960x432 -- --prepara --log=C:/Progetti/furo-godot/tools/shots/prepara.txt --menu --citta3d=1 --wait=99999 2>&1 | grep -E "SCRIPT ERROR|Pronti:" | head -5 || true
for f in mappa mappetta menu paese; do [ -s "data/pronti/$f.bin" ] || { echo "prepara: manca $f"; exit 1; }; done
echo "$ORA" > data/pronti/fatto.txt
ls -l data/pronti | awk '{print $5, $9}'
