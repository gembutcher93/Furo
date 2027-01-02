#!/bin/sh
# foto del torneo (0.16.0): sh tools/foto160.sh nome [RIS=450x1000] argomenti… → tools/shots/s160/nome.png
#   argomenti di torneo_prova (gzb_torneo): --arena=0..2 --salta=S --chip=scatto,ogu,nuraghe --arma2=g_mitra --vicini=N --usa=0 --schermo=fuori|fine|iscrizione
cd "$(dirname "$0")/.."; mkdir -p tools/shots/s160; N=$1; shift
timeout 110 C:/Godot/Godot.exe --path . --resolution ${RIS:-1920x864} -- --shot=C:/Progetti/furo-godot/tools/shots/s160/$N.png --at=30330,25262 --citta3d=1 --touch --vista=${V:-1} --wait=${W:-330} --fai=torneo "$@" 2>&1 | grep -a "SCRIPT ERROR\|at: .*res:\|Parse\|PICCO" | sort | uniq -c | head -${N_ERR:-8}
