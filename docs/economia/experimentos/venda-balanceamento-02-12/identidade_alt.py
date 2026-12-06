#!/usr/bin/env python3
"""E4b: prova que SEM flags o comportamento é o do main: compara a rodada `alt_R0_<cenario>` com a do E4a (`sist_base_<cenario>`, mesmo harness base, 90 dias) nos dias <= N.
Uso: identidade_alt.py <saida> <rotulo-alt> <rotulo-e4a> <dias>"""
import csv
import sys
from pathlib import Path

saida, alt, e4a, days = Path(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
bad = 0
for kind in ("sitio", "mercado", "npc", "caixa", "comercio", "falha", "bens", "dinheiro", "posto"):
    a = list(csv.reader((saida / f"{e4a}_{kind}.csv").open(encoding="utf-8")))
    b = list(csv.reader((saida / f"{alt}_{kind}.csv").open(encoding="utf-8")))
    n = len(a[0])
    ra = [r[:n] for r in a[1:] if int(r[0]) <= days]
    rb = [r[:n] for r in b[1:] if int(r[0]) <= days]
    same = ra == rb
    bad += 0 if same else 1
    print(f"{kind}: {len(ra)} x {len(rb)} linhas ate o dia {days}: {'IGUAIS' if same else 'DIVERGEM'}")
print("TOTAL:", "IDENTICO ao E4a (main)" if bad == 0 else f"{bad} tabelas divergem")
