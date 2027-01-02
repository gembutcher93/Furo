#!/bin/sh
# 0.17.0: 200 set squadra contro squadra, 180 col giocatore finto, regole, interruzioni, giro completo: sh tools/prova_170.sh [solo cpu|io|resto]
cd "$(dirname "$0")/.."; P() { timeout 170 C:/Godot/Godot.exe --headless --path . --script res://tools/prova_170.gd -- "$@" 2>&1 | grep -a "P170\|SCRIPT ERROR\|at: .*res:" | sort | uniq -c | sed "s/^ *1 //"; }
case ${1:-tutto} in tutto|cpu) for l in 0 1 2; do for k in 1 2 3; do P set:$([ $l$k = 23 ] && echo 24 || echo 22):$l:cpu:$k & done; done; wait ;; esac
case ${1:-tutto} in tutto|io) for l in 0 1 2; do for k in 1 2 3; do P set:20:$l:io:$k & done; done; wait ;; esac
case ${1:-tutto} in tutto|resto) P regole & P modo & P giro & ;; esac
wait
