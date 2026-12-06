#!/bin/sh
# Rifà tutti i confronti di docs/parita/ (web app a sinistra, Godot a destra). Uso: sh tools/parita/tutti.sh [luogo]
# VERT=1 sh tools/parita/tutti.sh: gli stessi con il telefono in verticale (<luogo>-verticale.png)
C="sh tools/parita/confronta.sh"
f() { if [ -z "$1" ] || [ "$1" = "$2" ]; then shift; $C "$@"; fi; }
f "$1" piazza-garibaldi '{"at":[30342,25262]}' '--at=30342,25262 --wait=240'
f "$1" campagna-tula '{"at":[29258,14485]}' '--at=29258,14485 --wait=240'
f "$1" incrocio-traffico '{"at":[30400.5,25292],"attesa":4000}' '--at=30400.5,25292 --wait=240'
f "$1" panda-in-movimento '{"at":[27766,22791],"ang":0,"auto":true,"vel":25,"joy":[1,0],"attesa":1500}' '--at=27766,22791 --ang=0 --fai=guida --vel=25 --joy=1,0 --wait=90'
f "$1" ospedale-sbarra '{"at":[30481,25760],"attesa":2500}' '--at=30481,25760 --wait=150'
f "$1" ospedale-dentro '{"js":"enterInterior(H0,{x:OSP_DOOR.x,y:OSP_DOOR.y+30});cam.x=INT.w/2;","attesa":3000}' '--fai=ospedale --wait=180'
f "$1" studio-dentro '{"js":"enterInterior(STUDIO_INT,{x:STUDIO.x,y:STUDIO.y});cam.x=INT.w/2;","attesa":3000}' '--fai=studio --wait=180'
f "$1" dialogo-ritratti '{"at":[30481,25750],"attesa":2500,"js":"say([[\"rai\",\"Ciao {nome}! Qui alla sbarra si passa solo col sorriso.\",\"ride\"],[\"gem\",\"Andiamo, che è tardi.\"]])"}' '--at=30481,25750 --fai=dialogo --wait=150'
f "$1" menu '{"js":"showMenu()","attesa":3000}' '--menu --wait=200'

