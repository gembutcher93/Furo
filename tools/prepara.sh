#!/bin/sh
# Rifà i dati pronti del gioco (data/pronti: mappa letta, mappe dipinte, menu 3D) se dati o codice sono cambiati (0.13.3).
# Lo lancia da solo tools/esporta.sh. Serve lo schermo: le mappe le dipinge la scheda video.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-C:/Godot/Godot.exe}
# 0.13.5: quote delle strade, piazze e muraglioni (data/terrazze.bin e .json, su git).
# 0.13.6: NON si rifanno più da sole: le modifiche fatte con l'editor stanno sopra a questo file, e rifarlo sposterebbe i posti già
# sistemati. Solo a mano e sapendolo: TERRAZZE=1 sh tools/prepara.sh
TERR=$(cat data/data.json data/correzioni.json data/oggetti.json data/derivati.json data/quote.bin data/terrazze-regole.json tools/terrazze.py | tr -d '\r' | md5sum | cut -d' ' -f1)
if [ -n "$TERRAZZE" ] || [ ! -s data/terrazze.bin ]; then
  echo "prepara: rifaccio le terrazze"; mkdir -p tools/shots; rm -f tools/shots/terreno.json
  timeout 120 "$GODOT" --path . --resolution 960x432 -- --shot=C:/Progetti/furo-godot/tools/shots/terreno.png --citta3d=1 --esporta-terreno=C:/Progetti/furo-godot/tools/shots/terreno.json --wait=99999 2>&1 | grep -E "SCRIPT ERROR|ESPORTA" | head -5 || true
  [ -s tools/shots/terreno.json ] || { echo "prepara: il gioco non ha esportato il terreno"; exit 1; }
  PYTHONIOENCODING=utf-8 python tools/terrazze.py tools/shots/terreno.json || { echo "prepara: terrazze non riuscite (servono Python, numpy e scipy)"; exit 1; }
  echo "$TERR" > data/terrazze.md5
fi
ORA=$(cat data/data.json data/correzioni.json data/oggetti.json data/derivati.json data/quote.bin data/ombre.rilievo data/terrazze.bin scripts/Pronti.gd scripts/Terrazze3D.gd scripts/Menu3D.gd scripts/g/*.gd 2>/dev/null | md5sum | cut -d' ' -f1)
[ "$ORA" = "$(cat data/pronti/fatto.txt 2>/dev/null)" ] && exit 0
rm -f data/pronti/*
timeout 400 "$GODOT" --path . --resolution 960x432 -- --prepara --log=C:/Progetti/furo-godot/tools/shots/prepara.txt --menu --citta3d=1 --wait=99999 2>&1 | grep -E "SCRIPT ERROR|Pronti:" | head -5 || true
for f in mappa mappetta menu paese posti arene; do [ -s "data/pronti/$f.bin" ] || { echo "prepara: manca $f"; exit 1; }; done
echo "$ORA" > data/pronti/fatto.txt
ls -l data/pronti | awk '{print $5, $9}'
