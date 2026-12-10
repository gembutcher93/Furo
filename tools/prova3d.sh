#!/bin/sh
# Confronti della città 3D (G0.8): stessa zona in 2D, 3D di giorno e 3D al tramonto, in orizzontale e in verticale.
# sh tools/prova3d.sh [luogo]  →  docs/prova3d/<luogo>-orizzontale.png e <luogo>-verticale.png
cd "$(dirname "$0")/.."
S=tools/shots/prova3d; mkdir -p $S docs/prova3d
foto() {  # luogo at risoluzione verso città3d
	C:/Godot/Godot.exe --path . --resolution $3 -- --shot=C:/Progetti/furo-godot/$S/$1-$4-$5.png --at=$2 --wait=200 $([ "$5" != 0 ] && echo --citta3d=$5) 2>&1 | grep "DebugShot: C"
}
for L in piazza:30328,25240 cantareddu:30412,25372; do
	N=${L%%:*}; A=${L#*:}
	[ -n "$1" ] && [ "$1" != "$N" ] && continue
	for V in orizzontale:1920x864 verticale:450x1000; do
		O=${V%%:*}; R=${V#*:}
		for K in 0 1 2; do foto $N $A $R $O $K; done
		python tools/prova3d_unisci.py $S/$N-$O docs/prova3d/$N-$O.png
	done
done
