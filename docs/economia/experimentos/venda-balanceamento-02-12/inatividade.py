#!/usr/bin/env python3 -I
"""Mede, nas saidas do E4b (semente 1, 60 dias, sem jogador), quanto cada empresa fica parada,
a renda paga aos NPCs e o funcionamento dos mercados. So le CSV; nao roda o jogo."""
import csv, sys, collections

BASE = sys.argv[1]
RUNS = ['alt_R0_s1', 'alt_ABG_s1', 'alt_ABFG_s1']

def load(name):
    with open(f'{BASE}/{name}.csv', newline='') as f:
        return list(csv.DictReader(f))

def num(v):
    return int(float(v)) if v not in ('', None) else 0

def streaks(flags):
    best = cur = 0
    for f in flags:
        cur = cur + 1 if f else 0
        best = max(best, cur)
    tail = 0
    for f in reversed(flags):
        if not f:
            break
        tail += 1
    return best, tail

for run in RUNS:
    sites = load(run + '_sitio')
    by = collections.defaultdict(list)
    for r in sites:
        if num(r['dia']) >= 1:
            by[r['local']].append(r)
    print(f'===== {run}: {len(by)} locais, dias 1..{max(num(r["dia"]) for r in sites)}')
    print('local        receita        rodando%  dias_parado  maior_seq  parado_no_fim  retomadas  motivo_principal   folha_total saldo_fim')
    tot_hours = tot_possible = tot_wage = 0
    for loc, rows in sorted(by.items()):
        rows.sort(key=lambda r: num(r['dia']))
        run_h = [num(r['h_rodando']) for r in rows]
        stopped = [h == 0 for h in run_h]
        best, tail = streaks(stopped)
        restarts = sum(1 for a, b in zip(stopped, stopped[1:]) if a and not b)
        reasons = collections.Counter()
        for r in rows:
            for k in ('h_NO_WORKER', 'h_NO_INPUT', 'h_NO_FUNDS', 'h_OUTPUT_FULL', 'h_NO_MARGIN'):
                reasons[k[2:]] += num(r.get(k, 0))
        main = max(reasons, key=reasons.get) if any(reasons.values()) else '-'
        wage = sum(num(r['folha_moedas']) for r in rows)
        possible = 24 * len(rows)
        tot_hours += sum(run_h); tot_possible += possible; tot_wage += wage
        print(f'{loc:12s} {rows[0]["receita"]:14s} {100*sum(run_h)/possible:7.1f}%  {sum(stopped):11d}  {best:9d}  {tail:13d}  {restarts:9d}  {main:16s} {wage:11d} {num(rows[-1]["saldo"]):9d}')
    print(f'TOTAL horas rodando: {100*tot_hours/tot_possible:.1f}% das horas-local; folha dos locais: {tot_wage}')
    day = load(run)
    d1 = [r for r in day if num(r['dia']) >= 1]
    last = d1[-1]
    f_loc = sum(num(r['folha_locais']) for r in d1)
    f_post = sum(num(r['folha_postos']) for r in d1)
    ult10 = d1[-10:]
    print(f'NPC: folha locais={f_loc} postos={f_post} total={f_loc+f_post} | ultimos 10 dias locais={sum(num(r["folha_locais"]) for r in ult10)} postos={sum(num(r["folha_postos"]) for r in ult10)}')
    print(f'     dinheiro_npc fim={last["dinheiro_npc"]} mediana={last["mediana_npc"]} npc<10={last["npc_menos10"]} zero={last["npc_zero"]} mortos={last["mortos"]} vivos={last["vivos"]}')
    gasto = lambda k: sum(num(r.get(k, 0)) for r in d1)
    print(f'     compras nos mercados: NPC={gasto("moedas_npc_buy")} mercador={gasto("moedas_mercante_buy")}')
    print(f'     mercados soma ini={d1[0]["soma_mercados"]} fim={last["soma_mercados"]} (saldos {last["saldos_mercados"]}) | soma_locais fim={last["soma_locais"]} conservado={last["conservado"]}')
    mk = load(run + '_mercado')
    lastday = max(num(r['dia']) for r in mk)
    fin = [r for r in mk if num(r['dia']) > lastday - 10]
    zero = sum(1 for r in fin if num(r['estoque']) == 0)
    full = sum(1 for r in fin if num(r['estoque']) >= num(r['teto']))
    goods = collections.defaultdict(list)
    for r in fin:
        goods[(r['povoado'], r['bem'])].append(num(r['estoque']))
    esgot = sorted(f'{p}:{g}' for (p, g), v in goods.items() if max(v) == 0)
    print(f'Mercados, ultimos 10 dias: {zero}/{len(fin)} (povoado,bem,dia) sem estoque, {full} no teto; sempre vazios: {len(esgot)} -> {", ".join(esgot)[:300]}')
