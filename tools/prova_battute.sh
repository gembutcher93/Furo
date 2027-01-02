#!/bin/sh
# 0.15.1: trenta battute di caccia simulate in sei pezzi insieme: sh tools/prova_battute.sh → medie
cd "$(dirname "$0")/.."; mkdir -p tools/shots
C:/Godot/Godot.exe --headless --path . --check-only --script res://scripts/g/gz_fine.gd 2>&1 | grep -A1 "SCRIPT ERROR" && exit 1
seq 0 5 | xargs -P 6 -I{} sh -c 'timeout 170 C:/Godot/Godot.exe --headless --path . --script res://tools/prova_150.gd -- battute:{} > tools/shots/batt-{}.txt 2>&1'
grep -ah "BATT\|SCRIPT ERROR\|at: .*gd:" tools/shots/batt-?.txt | sort | uniq -c | sort -k3n | cut -c9-330 | head -${N:-40} > tools/shots/batt.txt; grep "SCRIPT" tools/shots/batt.txt
python - <<'P'
import re,glob
R=[l for f in glob.glob('tools/shots/batt-?.txt') for l in open(f,encoding='utf8',errors='ignore') if l.startswith('BATT') and 'peggiore' in l]
n=lambda k,l: int(re.search(k+r' (\d+)',l)[1]); m=lambda v: sum(v)/max(1,len(v))
for t in ['0.02','0.05','0.09']: print('tiro',t,'paga media %.0f'%m([n('paga',l) for l in R if 'tiro '+t in l and 'gira' in l and 'richiami 2' not in l]))
print('paga media di tutte %.0f'%m([n('paga',l) for l in R if 'richiami 2' not in l]), 'fermati per tiri verso i compagni', sum('richiami 2' in l for l in R), 'durata media %.0f s'%m([float(re.search(r': (\d+) s,',l)[1]) for l in R if 'richiami 2' not in l]))
print(len(R),'battute; passaggi',min(n('passaggi',l) for l in R),max(n('passaggi',l) for l in R),'; chi sta fermo ne vede %.0f%%'%(100*m([n('vicino',l)/n('passaggi',l) for l in R if 'fermo:' in l])),'; animali bloccati',sum(n('fermi',l) for l in R),'; compagni nei varchi',sum(n('varchi',l) for l in R))
P
