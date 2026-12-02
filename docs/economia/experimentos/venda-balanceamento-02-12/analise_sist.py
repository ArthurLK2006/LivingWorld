#!/usr/bin/env python3
"""E4a: leituras dos .csv do experimento sistêmico (só stdlib). Uso: analise_sist.py <saida> <worktree> <secao> <rotulo> [<rotulo> ...]
Seções: teoria (margem por receita), demanda (quem consome cada bem), solvencia (classe por local e cenário), mercado (saturação e piso), caixa (dinheiro ao longo do tempo), falhas (ordens recusadas), efeitos (NPC e mercados)."""
import csv
import json
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path

SAIDA = Path(sys.argv[1])
WT = Path(sys.argv[2])
SECAO = sys.argv[3]
LABELS = sys.argv[4:]
DATA = WT / "data" / "economy"
SITES = ["a_work_01", "a_work_02", "a_work_03", "a_work_04", "a_work_05", "b_work_01", "b_work_02", "b_work_03", "b_work_04", "b_work_05", "b_work_06", "c_work_01", "c_work_02", "c_work_03"]


def load(label, kind):
    path = SAIDA / f"sist_{label}_{kind}.csv"
    if not path.exists():
        return []
    with path.open(newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def jload(name):
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def ceil_div(a, b):
    return -(-a // b)


PRICE = jload("price_params")[0]
SPREAD = PRICE["spread_bp"]


def margin(p):
    return ceil_div(p * SPREAD, 20000)


def ask(p):
    return p + margin(p)


def bid(p):
    return max(1, p - margin(p))


def recipes():
    out = {}
    for r in jload("recipes"):
        out[r["id"]] = {"wage": r["wage_per_hour"], "per_batch": r["workers_per_batch"], "in": {}, "out": {}, "sites": [], "upkeep": []}
    for r in jload("recipe_inputs"):
        out[r["recipe_id"]]["in"][r["good_id"]] = r["quantity"]
    for r in jload("recipe_outputs"):
        out[r["recipe_id"]]["out"][r["good_id"]] = r["quantity"]
    for r in jload("production_sites"):
        out[r["recipe_id"]]["sites"].append((r["place_id"], r["settlement_id"][-1].upper(), r["workers_wanted"]))
    for r in jload("site_upkeep"):
        out[r["recipe_id"]]["upkeep"].append((r["good_id"], r["quantity"], r["period_days"]))
    return out


def posts_cost():
    """Moedas por hora de cada posto de serviço (equipe desejada x salário por hora, `service_posts.json`), por ID crescente: o evento `WagesPaid` dos postos NÃO leva a lista dos pagos, então a folha em moedas sai daqui (supõe a equipe cheia)."""
    rows = jload("service_posts")
    ids = sorted({int(r["posto_id"]) for label in LABELS for r in load(label, "posto")})
    return {pid: rows[i]["workers_wanted"] * rows[i]["wage_per_hour"] for i, pid in enumerate(ids)}


POSTS = posts_cost() if SECAO in ("fluxo", "efeitos") else {}


def teoria():
    base = {g["id"]: g["base_value"] for g in jload("goods")}
    rec = recipes()
    realized = defaultdict(lambda: [0, 0])
    for r in load(LABELS[0], "comercio"):
        if int(r["dia"]) >= 1:
            key = (r["ator"], r["bem"], r["lado"])
            realized[key][0] += int(r["qtd"])
            realized[key][1] += int(r["total"])
    print("receita | sitio(trab.) | base: recebe-insumo-folha(min/todos)-manut = margem | piso(0,5x) | teto(3x) | medido(preço realizado)")
    for rid, d in rec.items():
        for place, tag, wanted in d["sites"]:
            def money(prices_in, prices_out, workers):
                rev = sum(q * prices_out(g) for g, q in d["out"].items())
                cost = sum(q * prices_in(g) for g, q in d["in"].items())
                upk = sum(q * prices_in(g) / per / 24 for g, q, per in d["upkeep"])
                return rev, cost, d["wage"] * workers, upk
            rev, cost, wage_min, upk = money(lambda g: ask(base[g]), lambda g: bid(base[g]), d["per_batch"])
            _, _, wage_all, _ = money(lambda g: 0, lambda g: 0, wanted)
            floor = lambda g: max(1, base[g] * 5000 // 10000)
            rev_f, cost_f, _, _ = money(lambda g: ask(floor(g)), lambda g: bid(floor(g)), 0)
            ceiling = lambda g: base[g] * 30000 // 10000
            rev_c, cost_c, _, _ = money(lambda g: ask(ceiling(g)), lambda g: bid(ceiling(g)), 0)
            med_rev = sum(q * (realized[(place, g, "sell")][1] / realized[(place, g, "sell")][0] if realized[(place, g, "sell")][0] else 0) for g, q in d["out"].items())
            med_cost = sum(q * (realized[(place, g, "buy")][1] / realized[(place, g, "buy")][0] if realized[(place, g, "buy")][0] else 0) for g, q in d["in"].items())
            print(f"{rid:12s} | {place}({wanted:2d}) {tag} | {rev}-{cost}-{wage_min}/{wage_all}-{upk:.1f} = {rev - cost - wage_min - upk:+.1f} / {rev - cost - wage_all - upk:+.1f} | {rev_f - cost_f - wage_all - upk:+.1f} | {rev_c - cost_c - wage_all - upk:+.1f} | {med_rev:.1f}-{med_cost:.1f}-{wage_all} = {med_rev - med_cost - wage_all:+.1f}")


def windows(last):
    return [(1, 5), (6, 20), (max(21, last - 29), last)]


def demanda():
    """Unidades por dia que cada classe de comprador/vendedor move de cada bem, em três janelas (início, meio, últimos 30 dias)."""
    rec = recipes()
    inputs_of = {place: set(d["in"]) for d in rec.values() for place, _, _ in d["sites"]}
    rows = load(LABELS[0], "comercio")
    last = max(int(r["dia"]) for r in rows)
    for lo, hi in windows(last):
        tot = defaultdict(lambda: defaultdict(lambda: [0, 0]))
        for r in rows:
            d = int(r["dia"])
            if not lo <= d <= hi:
                continue
            ator, bem, lado = r["ator"], r["bem"], r["lado"]
            if ator in inputs_of:
                cls = ("local-insumo" if bem in inputs_of[ator] else "local-manut") if lado == "buy" else "local-venda"
            else:
                cls = ator + "-" + lado
            tot[bem][cls][0] += int(r["qtd"])
            tot[bem][cls][1] += int(r["total"])
        n = hi - lo + 1
        print(f"{LABELS[0]} dias {lo}-{hi}: unidades/dia (moedas/dia) por bem e classe")
        for bem in ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]:
            print(f"  {bem:7s}" + "; ".join(f"{k}={v[0] / n:.1f}({v[1] / n:.0f})" for k, v in sorted(tot[bem].items())))
    cap = {bem: sum(d["out"][bem] * 24 for d in rec.values() for _ in d["sites"] if bem in d["out"]) for bem in ["grain", "flour", "bread", "wood", "plank", "ore", "metal", "tool", "wool", "fabric"]}
    print("capacidade teórica de produção por dia (24 lotes por local): " + ", ".join(f"{k}={v}" for k, v in cap.items()))


def classe(rows, lo, hi):
    span = [r for r in rows if lo <= int(r["dia"]) <= hi]
    if not span:
        return "?", 0.0
    total = 24 * len(span)
    hours = {k: sum(int(r[k]) for r in span) / total for k in ("h_rodando", "h_NO_WORKER", "h_NO_INPUT", "h_NO_FUNDS", "h_OUTPUT_FULL")}
    flow = (int(span[-1]["saldo"]) - int(rows[lo - 1]["saldo"])) / len(span) if lo >= 1 else 0
    if hours["h_rodando"] >= 0.25:
        return ("S" if flow >= -0.5 else "D"), hours["h_rodando"]
    for key, letter in (("h_NO_FUNDS", "Q"), ("h_OUTPUT_FULL", "O"), ("h_NO_INPUT", "I"), ("h_NO_WORKER", "W")):
        if hours[key] >= 0.5:
            return letter, hours["h_rodando"]
    return "M", hours["h_rodando"]


def solvencia():
    print("célula = %em marcha nos dias 1-10 / 11-30 / últimos 30 + classe do fim (S=em marcha sem perder caixa, D=em marcha perdendo caixa, Q=quebrado NO_FUNDS, O=ocioso sem comprador OUTPUT_FULL, I=sem insumo, W=sem trabalhador, M=misto) + 1o dia parado 12h+ (letra do motivo)")
    print("local             | " + " | ".join(f"{label[:15]:15s}" for label in LABELS))
    data = {label: defaultdict(list) for label in LABELS}
    last = {}
    for label in LABELS:
        for r in load(label, "sitio"):
            data[label][r["local"]].append(r)
        last[label] = max((int(r["dia"]) for rows in data[label].values() for r in rows), default=0)
    for site in SITES:
        cells = []
        for label in LABELS:
            rows = data[label][site]
            if not rows:
                cells.append("-")
                continue
            n = last[label]
            parts = []
            for lo, hi in ((1, 10), (11, 30), (max(1, n - 29), n)):
                _, run = classe(rows, lo, min(hi, n))
                parts.append(f"{run * 100:.0f}")
            letter, _ = classe(rows, max(1, n - 29), n)
            first = next(((int(r["dia"]), "Q" if int(r["h_NO_FUNDS"]) >= 12 else "O" if int(r["h_OUTPUT_FULL"]) >= 12 else "I" if int(r["h_NO_INPUT"]) >= 12 else "W") for r in rows if int(r["dia"]) > 0 and max(int(r["h_NO_FUNDS"]), int(r["h_OUTPUT_FULL"]), int(r["h_NO_INPUT"]), int(r["h_NO_WORKER"])) >= 12), None)
            cells.append("/".join(parts) + f" {letter} " + (f"{first[1]}{first[0]}" if first else "-"))
        recipe = data[LABELS[0]][site][0]["receita"] if data[LABELS[0]][site] else "?"
        print(f"{site} {recipe[:8]:8s}| " + " | ".join(f"{c:15s}" for c in cells))


def fluxo():
    """O dinheiro por dia entre as classes (baseline): o que os locais vendem e compram, a folha dos locais e dos postos, o que os NPCs e os mercantes pagam e recebem."""
    for label in LABELS:
        com = load(label, "comercio")
        site = load(label, "sitio")
        post = load(label, "posto")
        last = max(int(r["dia"]) for r in com)
        print(f"== {label}: moedas por dia (média) em janelas: locais vendem | locais compram insumo+manut | folha locais | folha postos | NPC compra comida | mercantes compram | mercantes vendem")
        for lo, hi in windows(last):
            n = hi - lo + 1
            sell = sum(int(r["total"]) for r in com if lo <= int(r["dia"]) <= hi and r["ator"] in SITES and r["lado"] == "sell")
            buy = sum(int(r["total"]) for r in com if lo <= int(r["dia"]) <= hi and r["ator"] in SITES and r["lado"] == "buy")
            npc = sum(int(r["total"]) for r in com if lo <= int(r["dia"]) <= hi and r["ator"] == "npc" and r["lado"] == "buy")
            mb = sum(int(r["total"]) for r in com if lo <= int(r["dia"]) <= hi and r["ator"] == "merchant" and r["lado"] == "buy")
            ms = sum(int(r["total"]) for r in com if lo <= int(r["dia"]) <= hi and r["ator"] == "merchant" and r["lado"] == "sell")
            wl = sum(int(r["folha_moedas"]) for r in site if lo <= int(r["dia"]) <= hi)
            wp = sum(int(r["h_folha_paga"]) * POSTS[int(r["posto_id"])] for r in post if lo <= int(r["dia"]) <= hi)
            print(f"  dias {lo:2d}-{hi:2d}: {sell / n:6.0f} | {buy / n:6.0f} | {wl / n:6.0f} | {wp / n:5.0f} | {npc / n:6.0f} | {mb / n:5.0f} | {ms / n:5.0f}")
        npcs = {int(r["dia"]): r for r in load(label, "npc")}
        stub = ", ".join(f"d{d}:{npcs[d]['comida_stub']}" for d in (0, 10, 30, last) if d in npcs)
        print(f"  FoodStub (estoque/teto): {stub}")


def mercado():
    for label in LABELS:
        rows = load(label, "mercado")
        by = defaultdict(list)
        for r in rows:
            by[(r["povoado"], r["bem"])].append(r)
        print(f"== {label}: por mercado e bem: dias com estoque no teto, dias com preço no piso (<= 0,5 x base arredondado), estoque min/med/max, preço medio, ask/bid médios")
        base = {g["id"]: g["base_value"] for g in jload("goods")}
        for (tag, bem), rs in sorted(by.items()):
            rs = [r for r in rs if int(r["dia"]) >= 1]
            cap_days = sum(1 for r in rs if int(r["estoque"]) >= int(r["teto"]))
            floor = max(1, base[bem] * 5000 // 10000)
            floor_days = sum(1 for r in rs if int(r["preco"]) <= floor)
            stocks = [int(r["estoque"]) for r in rs]
            print(f"{tag} {bem:6s} teto {cap_days:3d}d piso {floor_days:3d}d | estoque {min(stocks):5d}/{int(st.mean(stocks)):5d}/{max(stocks):5d} (alvo {rs[0]['alvo']}, teto {rs[0]['teto']}) | preço {st.mean(int(r['preco']) for r in rs):.1f} ask {st.mean(int(r['ask']) for r in rs):.1f} bid {st.mean(int(r['bid']) for r in rs):.1f}")


def caixa():
    pick = [0, 1, 2, 3, 5, 7, 10, 15, 20, 30, 45, 60, 75, 90]
    for label in LABELS:
        caixa_rows = {int(r["ddia"] if "dday" in r else r["dia"]): r for r in load(label, "caixa")}
        npc = {int(r["dia"]): r for r in load(label, "npc")}
        print(f"== {label}: dia | mercados A/B/C | soma locais | soma NPC | NPC vivos/mortos | NPC <10 moedas | conservado")
        for d in pick:
            if d in caixa_rows:
                c, n = caixa_rows[d], npc[d]
                print(f"{d:3d} | {c['saldos_mercados']:>16s} | {c['soma_locais']:>5s} | {c['soma_npc']:>6s} | {n['vivos']}/{n['mortos']} | {n['com_menos_10']} | {c['conservado']}")
        din = load(label, "dinheiro")
        bydia = defaultdict(dict)
        for r in din:
            bydia[int(r["dia"])][r["motivo"]] = (int(r["movido_acum"]), int(r["criado_acum"]), int(r["destruido_acum"]))
        last = max(bydia)
        mid = min(30, last - 1)
        print(f"  dinheiro movido por motivo, média por dia entre os dias {mid} e {last}: " + "; ".join(f"{k}={(bydia[last][k][0] - bydia[mid].get(k, (0, 0, 0))[0]) / (last - mid):.0f}" for k in sorted(bydia[last])))


def falhas():
    for label in LABELS:
        tot = defaultdict(int)
        for r in load(label, "falha"):
            ator = r["ator"] if r["ator"] in SITES else r["ator"]
            tot[(ator, r["codigo"], r["lado"], r["bem"])] += int(r["ordens"])
        print(f"== {label}: ordens recusadas (ator, código, lado, bem) -> total; maiores 14")
        for key, v in sorted(tot.items(), key=lambda kv: -kv[1])[:14]:
            print(f"{key[0]:10s} {key[1]:28s} {key[2]:4s} {key[3]:7s} {v}")


def efeitos():
    for label in LABELS:
        npc = load(label, "npc")
        mort = load(label, "morte")
        print(f"== {label}: mortes {len(mort)}; primeiras: " + " | ".join(f"h{m['hora']} {m['props'][:90]}" for m in mort[:3]))
        folha = defaultdict(int)
        for r in load(label, "sitio"):
            folha[r["local"]] += int(r["folha_moedas"])
        posts = sum(int(r["h_folha_paga"]) * POSTS[int(r["posto_id"])] for r in load(label, "posto"))
        print(f"  folha total paga pelos locais {sum(folha.values())} e pelos postos (mercados) {posts}; por local: " + ", ".join(f"{k[:1]}{k[-2:]}={v}" for k, v in sorted(folha.items())))


def comparar():
    """Uma linha por cenário: dia em que o caixa de cada mercado cai abaixo de 50, horas em marcha (todos os locais), classes finais, dinheiro dos NPCs, mortes e capital de teste do jogador."""
    print("cenário        | caixa<50 (dia) A/B/C | h em marcha d1-10 / d11-30 / últimos 30 (soma dos 14 locais) | classes no fim (S D Q O I W M) | NPC dinheiro d0 -> fim | mortes | capital de teste")
    for label in LABELS:
        caixa = load(label, "caixa")
        first = []
        for i in range(3):
            day = next((int(r["dia"]) for r in caixa if int(r["dia"]) > 0 and int(r["saldos_mercados"].split("|")[i]) < 50), None)
            first.append(str(day) if day is not None else "-")
        sites = load(label, "sitio")
        n = max(int(r["dia"]) for r in sites)
        run = lambda lo, hi: sum(int(r["h_rodando"]) for r in sites if lo <= int(r["dia"]) <= min(hi, n))
        counts = defaultdict(int)
        by = defaultdict(list)
        for r in sites:
            by[r["local"]].append(r)
        for rows in by.values():
            counts[classe(rows, max(1, n - 29), n)[0]] += 1
        npc = {int(r["dia"]): r for r in load(label, "npc")}
        fim = load(label, "fim")
        capital = fim[0]["capital_teste"] if fim else "?"
        print(f"{label:14s} | {'/'.join(first):12s} | {run(1, 10):4d} / {run(11, 30):4d} / {run(max(1, n - 29), n):4d} | " + " ".join(str(counts.get(k, 0)) for k in "SDQOIWM") + f" | {npc[0]['dinheiro_total']} -> {npc[n]['dinheiro_total']} | {npc[n]['mortos']} | {capital}")


{"comparar": comparar, "teoria": teoria, "demanda": demanda, "solvencia": solvencia, "mercado": mercado, "caixa": caixa, "falhas": falhas, "efeitos": efeitos, "fluxo": fluxo}[SECAO]()
