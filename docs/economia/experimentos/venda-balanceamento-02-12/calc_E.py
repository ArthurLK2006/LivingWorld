#!/usr/bin/env python3
"""E4b, flag E (SÓ DADOS): margem estrutural por receita nos preços BASE, com a equipe MÍNIMA (workers_per_batch x wage_per_hour) e a manutenção por hora, e a MENOR mudança que a leva a >= +10% do custo dos insumos.
Uso: calc_E.py <data/economy> <saida.json> <relatorio.md> [naive|curva]   (não altera nada em <data/economy>; só lê)
Modo `naive` (padrão, o que o pedido descreve: "no preço base"): exige a conta (n). Modo `curva` (mais robusto): exige as duas.
Margem de UMA hora com eficiência cheia = saídas ao BID - insumos ao ASK - folha da equipe mínima - manutenção/hora (cada regra: quantidade x ASK / (prazo em dias x 24)).
Duas contas: (n) NAIVE = preço de tabela = valor base; (c) CURVA = a cotação real do lote (o preço anda pela curva do estoque, com o estoque no alvo), em cada povoado que tem a receita. A mudança tem de passar nas duas."""
import json
import sys
from pathlib import Path

SPREAD_BP = 1000
MIN_BP, MAX_BP = 5000, 30000


def cdiv(a, b):
    return -(-a // b)


def edge(p):
    return cdiv(p * SPREAD_BP, 20000)


def ask(p):
    return p + edge(p)


def bid(p):
    return max(1, p - edge(p))


def factor(target, stock):
    return min(max(10000 * target // max(stock, 1), MIN_BP), MAX_BP)


def price_at(price, base, target, ref, stock):
    floor_p = max(1, base * MIN_BP // 10000)
    ceil_p = max(floor_p, base * MAX_BP // 10000)
    raw = max(1, price * factor(target, stock) // factor(target, ref))
    return min(max(raw, floor_p), ceil_p)


def load(folder, name):
    return json.loads((folder / (name + ".json")).read_text(encoding="utf-8"))


def margins(rec, wpb, wage, outs, ins, ups, base, targets):
    """Devolve (naive, [curva por povoado], custo_insumos_naive, custo_insumos_curva_max)."""
    upkeep = sum(u["quantity"] * ask(base[u["good_id"]]) / (u["period_days"] * 24) for u in ups)
    cost_n = sum(q * ask(base[g]) for g, q in ins.items())
    rev_n = sum(q * bid(base[g]) for g, q in outs.items())
    naive = rev_n - cost_n - wpb * wage - upkeep
    curves = []
    for settlement, t in targets.items():
        rev = 0
        for g, q in outs.items():
            rev += sum(bid(price_at(base[g], base[g], t[g], t[g], t[g] + i)) for i in range(1, q + 1))
        cost = 0
        for g, q in ins.items():
            cost += sum(ask(price_at(base[g], base[g], t[g], t[g], t[g] - i)) for i in range(q))
        up = sum(u["quantity"] * ask(price_at(base[u["good_id"]], base[u["good_id"]], t[u["good_id"]], t[u["good_id"]], t[u["good_id"]] - 1)) / (u["period_days"] * 24) for u in ups)
        curves.append((settlement, rev - cost - wpb * wage - up, cost))
    return naive, curves, cost_n


MODE = sys.argv[4] if len(sys.argv) > 4 else "naive"


def main():
    folder = Path(sys.argv[1])
    goods = {g["id"]: g["base_value"] for g in load(folder, "goods")}
    recipes = {r["id"]: r for r in load(folder, "recipes")}
    ins, outs, ups = {}, {}, {}
    for r in load(folder, "recipe_inputs"):
        ins.setdefault(r["recipe_id"], {})[r["good_id"]] = r["quantity"]
    for r in load(folder, "recipe_outputs"):
        outs.setdefault(r["recipe_id"], {})[r["good_id"]] = r["quantity"]
    for r in load(folder, "site_upkeep"):
        ups.setdefault(r["recipe_id"], []).append(r)
    targets = {}
    for t in load(folder, "market_targets"):
        targets.setdefault(t["settlement_id"], {})[t["good_id"]] = t["target_stock"]
    sites = {}
    for s in load(folder, "production_sites"):
        sites.setdefault(s["recipe_id"], set()).add(s["settlement_id"])
    lines = ["# Flag E: margem estrutural por receita no preço base (equipe mínima; ASK nos insumos, BID nas saídas, manutenção/hora)", "",
             "| receita | equipe x salário | saída | insumos (ask) | margem naive | margem na curva (pior povoado) | exigido (10% insumos) | passa |", "|---|---|---|---|---|---|---|---|"]
    changes = {"recipes": {}, "recipe_outputs": {}}
    outputs_id = {r["recipe_id"]: r["id"] for r in load(folder, "recipe_outputs")}
    detail = []
    for rid, rec in recipes.items():
        wpb, wage = rec["workers_per_batch"], rec["wage_per_hour"]
        tg = {s: targets[s] for s in sites.get(rid, [])}
        naive, curves, cost_n = margins(rid, wpb, wage, outs[rid], ins.get(rid, {}), ups.get(rid, []), goods, tg)
        need = 0.10 * cost_n
        worst = min(c[1] for c in curves) if curves else naive
        need_c = 0.10 * max((c[2] for c in curves), default=cost_n)
        ok = naive >= need and (MODE == "naive" or worst >= need_c)
        lines.append("| %s | %d x %d | %s | %d | %+.2f | %+.2f | %.2f | %s |" % (rid, wpb, wage, ",".join("%s:%d" % kv for kv in outs[rid].items()), cost_n, naive, worst, max(need, need_c), "sim" if ok else "NAO"))
        if ok:
            continue
        # candidatos de UMA mudança, do menor para o maior relativo
        cands = []
        good, qty = next(iter(outs[rid].items()))
        for nq in range(qty + 1, qty + 9):
            cands.append(("quantidade de saída (%s)" % good, qty, nq, (nq - qty) / qty, ("out", nq)))
        for nw in range(wpb - 1, 0, -1):
            cands.append(("workers_per_batch", wpb, nw, (wpb - nw) / wpb, ("wpb", nw)))
        for nwg in range(wage - 1, 0, -1):
            cands.append(("wage_per_hour", wage, nwg, (wage - nwg) / wage, ("wage", nwg)))
        passing = []
        for name, old, new, rel, key in cands:
            o2 = dict(outs[rid])
            w2, g2 = wpb, wage
            if key[0] == "out":
                o2[good] = key[1]
            elif key[0] == "wpb":
                w2 = key[1]
            else:
                g2 = key[1]
            n2, c2, cost2 = margins(rid, w2, g2, o2, ins.get(rid, {}), ups.get(rid, []), goods, tg)
            w_c = min(c[1] for c in c2) if c2 else n2
            if n2 >= 0.10 * cost2 and (MODE == "naive" or w_c >= 0.10 * max((c[2] for c in c2), default=cost2)):
                passing.append((rel, name, old, new, n2, w_c, key))
        passing.sort(key=lambda x: (x[0], x[1]))
        detail.append((rid, passing))
        if passing:
            rel, name, old, new, n2, w_c, key = passing[0]
            if key[0] == "out":
                changes["recipe_outputs"][outputs_id[rid]] = key[1]
            elif key[0] == "wpb":
                changes["recipes"].setdefault(rid, {})["workers_per_batch"] = key[1]
            else:
                changes["recipes"].setdefault(rid, {})["wage_per_hour"] = key[1]
    lines += ["", "## Menor mudança (uma por receita) que leva a margem a >= +10% do custo dos insumos, nas duas contas", ""]
    for rid, passing in detail:
        lines.append("- %s: %s" % (rid, "; ".join("%s %d -> %d (%.0f%%, margem naive %+.2f, curva %+.2f)" % (n, o, nw, 100 * r, m1, m2) for r, n, o, nw, m1, m2, k in passing[:4]) if passing else "NENHUMA mudança de um parâmetro basta"))
    Path(sys.argv[2]).write_text(json.dumps(changes, indent=1, ensure_ascii=False), encoding="utf-8")
    text = "\n".join(lines)
    Path(sys.argv[3]).write_text(text + "\n", encoding="utf-8")
    print(text)


main()
