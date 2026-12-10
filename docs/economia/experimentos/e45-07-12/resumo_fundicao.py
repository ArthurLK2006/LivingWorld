"""E4: uma linha por braço (faixa das sementes) com o que importa para o metal. Uso: python3 -I -B resumo_fundicao.py PASTA [...]"""
import csv, glob, os, re, sys
from collections import defaultdict

NOME = re.compile(r"^(?P<braco>[A-Z0-9]+)_ferreiro_s(?P<s>\d+)_k0_d40\.csv$")
ORDEM = ["V0", "M1", "M2", "M3", "M4", "M5", "F", "FJ", "B0FJH", "M5FJH", "AGS", "FJAGS", "AG", "FAG", "FJAG"]


def ler(c):
    d = defaultdict(dict); fim = {}; marcos = {}
    for r in csv.reader(open(c)):
        if len(r) < 4 or r[0] == "day" or r[1] == "meta":
            continue
        if r[1] == "end":
            fim[r[2]] = r[3]; continue
        try:
            d[(r[1], r[2])][int(r[0])] = int(r[3])
        except ValueError:
            pass
        if r[1] == "marco":
            marcos[r[2]] = int(r[3]) * 1.25 / 3600
    return d, fim, marcos


def faixa(v, f="{:.0f}"):
    if not v:
        return "-"
    a, b = f.format(min(v)), f.format(max(v))
    return a if a == b else f"{a} a {b}"


grupos = defaultdict(list)
for pasta in sys.argv[1:]:
    for c in sorted(glob.glob(os.path.join(pasta, "*.csv"))):
        m = NOME.match(os.path.basename(c))
        if not m:
            continue
        d, fim, marcos = ler(c)
        if "state_hash" not in fim:
            continue
        lotes = lambda filtro: sum(v for (met, k), s in d.items() if met == "batches" and filtro(k) for v in s.values())
        fund = {dia: sum(v for (met, k), s in d.items() if met == "batches" and k.endswith("smelt_metal") for x, v in s.items() if x == dia) for dia in range(1, 41)}
        com = [dia for dia, v in fund.items() if v > 0]
        p = lambda k: d.get(("player", k), {}).get(40, 0)
        grupos[m["braco"]].append({
            "fund": sum(fund.values()), "ultimo": max(com) if com else 0,
            "outros": lotes(lambda k: not k.endswith("smelt_metal")),
            "folha": sum(d.get(("flow_coins", "site>npc:salary"), {}).values()),
            "sem_metal": p("passos_sem_metal_no_mundo"), "metal_comprado": p("comprado_metal"),
            "metal_fim": sum(d.get(("market_stock", f"{x}:metal"), {}).get(40, 0) for x in "ABC"),
            "forja": p("forja_nivel"), "pecas": p("fabricadas"),
            "h20": marcos.get("forja20"),
        })
cab = ["braço", "sementes", "lotes da fundição", "último dia com lote", "lotes dos outros locais", "salário pago pelos locais", "metal comprado", "vezes sem metal à venda", "metal no fim", "forja no dia 40", "peças", "horas até forja 20 (sementes)"]
print("| " + " | ".join(cab) + " |"); print("|" + "---|" * len(cab))
for b in sorted(grupos, key=lambda x: ORDEM.index(x) if x in ORDEM else 99):
    g = grupos[b]
    h = [r["h20"] for r in g if r["h20"] is not None]
    cols = [b, str(len(g)), faixa([r["fund"] for r in g]), faixa([r["ultimo"] for r in g]), faixa([r["outros"] for r in g]), faixa([r["folha"] for r in g]),
            faixa([r["metal_comprado"] for r in g]), faixa([r["sem_metal"] for r in g]), faixa([r["metal_fim"] for r in g]), faixa([r["forja"] for r in g]), faixa([r["pecas"] for r in g]), f"{faixa(h, '{:.1f}')} ({len(h)})"]
    print("| " + " | ".join(cols) + " |")
