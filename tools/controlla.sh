#!/bin/sh
# controllo veloce degli script: errori con file e riga (sh tools/controlla.sh [script])
cd "$(dirname "$0")/.."
S=${1:-res://scripts/g/gz_fine.gd}
C:/Godot/Godot.exe --headless --path . --check-only --script "$S" 2>&1 | grep -E "ERROR|error|at: " | grep -v "^$" | head -20
