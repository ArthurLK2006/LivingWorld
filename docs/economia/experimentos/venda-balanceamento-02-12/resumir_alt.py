#!/usr/bin/env python3
"""E4b: tabelas em markdown a partir dos CSV de `saida/<rotulo>_<tipo>.csv` (feitos por `converter_alt.py`; rotulo = `alt_<config>_<cenario>`).
Uso: resumir_alt.py <saida> <secao> <rotulo> [<rotulo> ...]   secoes: fase1 (S1 a S4), efeitos, demanda (S5), pulso (S6), conserv (S7), igual (compara 2 rotulos, arquivo a arquivo)
Convenções: dia k = 24 h depois da hora 24(k-1); estoque/preço/saldo = FIM do dia; horas/folha/ordens = acumulado do dia; `dinheiro` é acumulado desde o início."""
import csv
import json
import os
import sys
from collections import defaultdict
from pathlib import Path

SAIDA = Path(sys.argv[1])
SECAO = sys.argv[2]
LABELS = sys.argv[3:]
DATA = Path(os.environ.get("WORKTREE", ".")) / "data/economy"   # WORKTREE: a copia descartavel do jogo (ou a raiz do repositorio)
BASE = {g["id"]: g["base_value"] for g in json.loads((DATA / "goods.json").read_text(encoding="utf-8"))}
INITIAL_SITE = 200
INITIAL_SITES_TOTAL = 14 * INITIAL_SITE
INITIAL_MARKET = 3000
SMELTER = "c_work_02"


def rows(label, kind):
    path = SAIDA / f"{label}_{kind}.csv"
    if not path.exists():
        return []
    with path.open(encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def sites(label):
    table = defaultdict(dict)
    for r in rows(label, "sitio"):
        table[r["local"]][int(r["dia"])] = r
    return table


def markets(label):
    table = defaultdict(dict)
    for r in rows(label, "mercado"):
        table[int(r["dia"])][(r["povoado"], r["bem"])] = r
    return table


def cash_markets(label):
    out = {}
    for r in rows(label, "caixa"):
        out[int(r["dia"])] = [int(x) for x in r["saldos_mercados"].split("|")]
    return out


def last_day(label):
    return max(int(r["dia"]) for r in rows(label, "sitio"))


def prices_ok(label, day, mk=None):
    mk = mk or markets(label)
    bad = []
    for (settlement, good), r in sorted(mk[day].items()):
        ratio = int(r["ask"]) / BASE[good]
        if not (0.7 <= ratio <= 1.5):
            bad.append(f"{settlement}:{good}={ratio:.2f}")
    return bad


def fase1(label):
    st, last = sites(label), last_day(label)
    ok, nofunds, idle_last, cash_end, drop = 0, 0, 0, 0, []
    for local, days in sorted(st.items()):
        end = days[last]
        cash = int(end["saldo"])
        cash_end += cash
        before = days.get(last - 10)
        stable = before is not None and cash >= int(before["saldo"])
        ok += 1 if (cash >= 100 or stable) else 0
        if not (cash >= 100 or stable):
            drop.append(f"{local}={cash}")
        nofunds += 1 if int(end["h_NO_FUNDS"]) > 0 else 0
        idle_last += 1 if sum(int(days[d]["h_rodando"]) for d in range(last - 9, last + 1)) == 0 else 0
    cash_m = cash_markets(label)[last]
    mk = markets(label)
    bad = prices_ok(label, last, mk)
    total = len(mk[last])
    s1 = ok >= 12 and nofunds == 0
    s2 = cash_end >= 0.7 * INITIAL_SITES_TOTAL
    s3 = all(c >= 500 for c in cash_m)
    s4 = not bad
    strict = sum(1 for local, days in st.items() if int(days[last]["saldo"]) >= 100)
    return f"| {label} | {ok}/14 [caixa>=100: {strict}] ({'OK' if s1 else 'NAO'}; NO_FUNDS no dia {last}: {nofunds}; parados 10 d: {idle_last}) | {cash_end} = {100 * cash_end / INITIAL_SITES_TOTAL:.0f}% de 2800 ({'OK' if s2 else 'NAO'}) | {'/'.join(map(str, cash_m))} ({'OK' if s3 else 'NAO'}) | {total - len(bad)}/{total} ({'OK' if s4 else 'NAO'}) |"


def efeitos(label):
    st, last = sites(label), last_day(label)
    npc = {int(r["dia"]): r for r in rows(label, "npc")}
    sal = {int(r["dia"]): int(r["movido_acum"]) for r in rows(label, "dinheiro") if r["motivo"] == "salary"}
    wages_sites = sum(int(r["folha_moedas"]) for days in st.values() for r in days.values())
    wages_total = sal.get(last, 0)
    run = sum(int(r["h_rodando"]) for days in st.values() for r in days.values())
    cm = cash_markets(label)
    pick = [d for d in (10, 30, 60) if d <= last]
    mk_txt = "; ".join(f"d{d}: " + "/".join(map(str, cm[d])) for d in pick)
    npc_txt = " ".join(f"d{d}={int(npc[d]['dinheiro_total'])}" for d in [0] + pick)
    tot = {k: sum(int(r.get(k, 0)) for days in st.values() for r in days.values()) for k in ("h_rodando", "h_NO_MARGIN", "h_OUTPUT_FULL", "h_NO_FUNDS", "h_NO_INPUT", "h_NO_WORKER")}
    hours = 14 * 24 * last
    mix = " / ".join(f"{100 * tot[k] / hours:.0f}" for k in ("h_rodando", "h_NO_MARGIN", "h_OUTPUT_FULL", "h_NO_FUNDS", "h_NO_INPUT", "h_NO_WORKER"))
    return f"| {label} | {npc_txt} | {wages_sites / last:.0f} | {(wages_total - wages_sites) / last:.0f} | {npc[last]['mortos']} | {mk_txt} | {mix} |"


def per_site_hours(label):
    st, last = sites(label), last_day(label)
    parts = []
    for local, days in sorted(st.items()):
        parts.append(f"{local}={sum(int(r['h_rodando']) for r in days.values()) / (24 * last) * 100:.0f}%")
    return " ".join(parts)


def demanda(label, window=30):
    pl = [r for r in rows(label, "jogador") if int(r["dia"]) <= window]
    bought = sum(int(r["comprados"]) for r in pl)
    paid = sum(int(r["pago"]) for r in pl)
    worst = max((int(r["ask_max"]) for r in pl), default=0)
    stops = sorted({r["parada"] for r in pl if r["parada"]})
    st, mk = sites(label), markets(label)
    smelt = st[SMELTER]
    run = sum(int(smelt[d]["h_rodando"]) for d in range(1, window + 1))
    nof = sum(int(smelt[d]["h_NO_FUNDS"]) for d in range(1, window + 1))
    cash_s = int(smelt[window]["saldo"])
    metal = {s: int(mk[window][(s, "metal")]["estoque"]) for s in "ABC"}
    metal_target = {s: int(mk[window][(s, "metal")]["alvo"]) for s in "ABC"}
    min_total = min(sum(int(mk[d][(s, "metal")]["estoque"]) for s in "ABC") for d in range(1, window + 1))
    min_ask = max(min(int(mk[d][(s, "metal")]["ask"]) for s in "ABC") for d in range(1, window + 1))
    ore = int(mk[window][("C", "ore")]["estoque"])
    wood = int(mk[window][("C", "wood")]["estoque"])
    ore_t, wood_t = int(mk[window][("C", "ore")]["alvo"]), int(mk[window][("C", "wood")]["alvo"])
    topped = pl[-1]["capital_teste"] if pl else "0"
    return (bought, paid, worst, stops, run, nof, cash_s, metal, metal_target, min_total, min_ask, ore, ore_t, wood, wood_t, topped)


def demanda_row(label, n):
    bought, paid, worst, stops, run, nof, cash_s, metal, metal_target, min_total, min_ask, ore, ore_t, wood, wood_t, topped = demanda(label)
    mean = paid / bought / BASE["metal"] if bought else 0
    sustained = bought >= 0.95 * n * 30 and worst / BASE["metal"] <= 1.5 and min_total > 0 and "SEM_ESTOQUE" not in stops
    return f"| {label} | {n} | {bought}/{n * 30} | {mean:.2f}x (pior ask {worst / BASE['metal']:.2f}x) | {run} h rodando, {nof} h NO_FUNDS, caixa d30 {cash_s} | A/B/C = {metal['A']}/{metal['B']}/{metal['C']} (alvo {metal_target['A']}/{metal_target['B']}/{metal_target['C']}); mín. total {min_total} | minério C {ore}/{ore_t}; lenha C {wood}/{wood_t} | {','.join(stops) or '-'} | {'SIM' if sustained else 'NAO'} | {topped} |"


def pulso(label, stop_day=30, limit=15):
    st, mk, cm = sites(label), markets(label), cash_markets(label)
    last = last_day(label)
    first_price = first_idle = first_cash = both = None
    for d in range(stop_day + 1, last + 1):
        price_ok = not prices_ok(label, d, mk)
        idle = sum(int(st[s][d]["h_rodando"]) for s in st) == 0
        cash_ok = all(int(st[s][d]["saldo"]) >= 100 for s in st)
        first_price = d if first_price is None and price_ok else first_price
        first_idle = d if first_idle is None and idle else first_idle
        first_cash = d if first_cash is None and cash_ok else first_cash
        if both is None and price_ok and cash_ok and idle:
            both = d
    run_after = {d: sum(int(st[s][d]["h_rodando"]) for s in st) for d in (stop_day + 1, stop_day + 5, stop_day + 15, last)}
    cash_after = {d: sum(int(st[s][d]["saldo"]) for s in st) for d in (stop_day, stop_day + 15, last)}
    return f"| {label} | preços 0,7-1,5x: dia {first_price} | locais parados: dia {first_idle} | todos com caixa >= 100: dia {first_cash} | os três: dia {both} ({'em até ' + str(limit) + ' dias: ' + ('SIM' if both is not None and both - stop_day <= limit else 'NAO')}) | h em marcha/dia (d{stop_day + 1},+5,+15,fim): {'/'.join(str(v) for v in run_after.values())} | caixa dos locais (d{stop_day}, +15, fim): {'/'.join(str(v) for v in cash_after.values())} |"


def conserv(label):
    fim = rows(label, "fim")
    fim_txt = f"dinheiro_ok={fim[0].get('dinheiro_ok')} bens_ok={fim[0].get('bens_ok')}" if fim else "SEM fim (rodada incompleta)"
    caixa = rows(label, "caixa")
    days_ok = sum(1 for r in caixa if r["conservado"] == "1")
    sw = sum(1 for r in rows(label, "sitio"))
    return f"| {label} | {fim_txt} | conservação do dinheiro em {days_ok}/{len(caixa)} dias | {sw} linhas local-dia |"


def igual(a, b):
    diff = []
    for path in sorted(SAIDA.glob(f"{a}_*.csv")):
        other = SAIDA / path.name.replace(a, b, 1)
        if not other.exists() or path.read_bytes() != other.read_bytes():
            if path.name.endswith("_inicio.csv"):
                continue
            diff.append(path.name)
    return f"{a} x {b}: " + ("IDENTICOS (todos os CSV, menos `inicio` que traz o rotulo)" if not diff else "DIFERENTES: " + ", ".join(diff))


if SECAO == "fase1":
    print("| rodada | S1 solvência (>=12 locais com caixa >=100 ou sem queda em 10 d, nenhum em NO_FUNDS) | S2 capital dos locais (>=70% de 2800) | S3 caixa A/B/C (>=500) | S4 preços (ask 0,7-1,5x do base, 30 pares) |\n|---|---|---|---|---|")
    for label in LABELS:
        print(fase1(label))
elif SECAO == "efeitos":
    print("| rodada | dinheiro dos NPCs (dia 0, 10, 30, 60) | folha dos locais por dia | folha dos postos por dia | mortos | caixa dos mercados A/B/C | % das horas dos 14 locais: marcha / sem margem (A) / cheio / sem caixa / sem insumo / sem equipe |\n|---|---|---|---|---|---|---|")
    for label in LABELS:
        print(efeitos(label))
    print()
    for label in LABELS:
        print(f"- {label}: horas em marcha por local: {per_site_hours(label)}")
elif SECAO == "demanda":
    print("| rodada | N/dia | entregue em 30 d | preço médio / 16 | fundição c_work_02 | metal no dia 30 (A/B/C) | minério e lenha em C no dia 30 (estoque/alvo) | paradas | sustentou? | capital de teste |\n|---|---|---|---|---|---|---|---|---|---|")
    for label in LABELS:
        n = int(label.rsplit("_n", 1)[1].split("_")[0]) if "_n" in label else 0
        print(demanda_row(label, n))
elif SECAO == "pulso":
    print("| rodada | preços | locais parados | caixa | os três | horas | caixa dos locais |\n|---|---|---|---|---|---|---|")
    for label in LABELS:
        print(pulso(label))
elif SECAO == "conserv":
    print("| rodada | fim | dias | linhas |\n|---|---|---|---|")
    for label in LABELS:
        print(conserv(label))
elif SECAO == "igual":
    print(igual(LABELS[0], LABELS[1]))
