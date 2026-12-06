#!/usr/bin/env python3
"""EXPERIMENTO consumo (06/12/2026): tabela comparativa (média entre sementes) por variante, a partir dos CSV de `rodar_consumo.sh` (ou dos de 05/12, em ../comida-05-12/diag).

Uso: python3 -I resumir_consumo.py [pasta] [--janela 10] [--ordem V3,J1,J2]
"Janela" = os últimos N dias, para as médias por dia (dias 51 a 60 numa execução de 60 dias). Só a biblioteca padrão.
"""
import argparse
import csv
import pathlib
import re
from collections import defaultdict

NAME = re.compile(r"^(?P<v>.+)_s(?P<s>\d+)$")
RECIPE = {"grow_grain": "grão", "cut_wood": "madeira", "mine_ore": "minério", "shear_wool": "lã", "mill_flour": "farinha", "bake_bread": "pão",
          "saw_plank": "tábua", "smelt_metal": "metal", "forge_tool": "ferramenta", "weave_fabric": "tecido"}
GOODS = ("wood", "fabric", "tool")
REASONS = ("no_funds", "no_stock", "no_room", "quote_refused", "short", "trade_failed", "destroy_failed")
MERCHANT_START = 300  # saldo inicial do tipo `merchant` (data/economy/owner_kinds.json), para achar quantos comerciantes há


def load(path):
    data, end = defaultdict(dict), {}
    with path.open(newline="") as handle:
        for row in csv.DictReader(handle):
            if row["metric"] == "end":
                end[row["key"]] = row["value"]
            elif row["metric"] != "meta":
                try:
                    data[(row["metric"], row["key"])][int(row["day"])] = int(row["value"])
                except ValueError:
                    pass
    return data, end


def site_name(label):
    settlement, place, recipe = label.split(":")
    return "%s.%s %s" % (settlement, place.split("_")[-1], RECIPE.get(recipe, recipe))


THRESHOLD = 0.5  # um local "produz" se faz pelo menos isto de lote por dia na média da janela (tira os lotes ocasionais)


def summarize(data, window):
    days = max(data[("pop", "alive")])
    last = range(max(1, days - window + 1), days + 1)

    def at(metric, key, day):
        return data.get((metric, key), {}).get(day, 0)

    def mean(metric, key):
        return sum(at(metric, key, d) for d in last) / len(last)

    def keys(metric):
        return [k for m, k in data if m == metric]

    sites = {k: mean("batches", k) for k in keys("batches")}
    flows = {k: mean("flow_coins", k) for k in keys("flow_coins")}
    income = sum(v for k, v in flows.items() if k.split(":")[0].endswith(">npc") and not k.startswith("npc>"))
    spend = sum(v for k, v in flows.items() if k.startswith("npc>") and not k.split(":")[0].endswith(">npc"))
    merchants = at("coins", "merchant", 0) // MERCHANT_START
    residents = mean("pop", "residents") if ("pop", "residents") in data else at("pop", "alive", days) - merchants
    j_coins = sum(mean("j", "coins|" + g) for g in GOODS)
    out = {
        "lotes/dia": sum(sites.values()),
        "locais que produzem (>= %.1f lote/dia)" % THRESHOLD: sum(1 for v in sites.values() if v >= THRESHOLD),
        "refeições pagas/dia": mean("meals", "paid_inventory") + mean("meals", "paid_now"),
        "refeições grátis/dia": sum(mean("meals", "free_" + r) for r in ("could_pay", "no_money", "no_stock", "other")),
        "caixa dos mercados dia %d" % days: sum(at("market_coins", t, days) for t in "ABC"),
        "moedas dos moradores dia %d" % days: at("coins", "npc", days),
        "moedas dos locais dia %d" % days: at("coins", "site", days),
        "vivos dia %d" % days: at("pop", "alive", days),
        "mortos dia %d" % days: at("pop", "dead", days),
        "moeda: soma de todos os saldos, dia 0": at("conservation", "total", 0),
        "moeda: soma de todos os saldos, dia %d" % days: at("conservation", "total", days),
        "moeda: criada / destruída (acumulado)": "%d / %d" % (at("conservation", "created", days), at("conservation", "destroyed", days)),
        "moeda: |não explicado| máx. no dia": max((abs(v) for v in data[("conservation", "unexplained")].values()), default=0),
        "moeda e bens conferem em todo dia (1 = sim)": min(min(data[("conservation", "money_ok")].values()), min(data[("conservation", "goods_ok")].values())),
        "moradores (contas npc)": residents,
        "renda dos moradores/dia (todo o grupo)": income,
        "gasto dos moradores/dia (todo o grupo)": spend,
        "  dos quais em bens de consumo J": j_coins,
        "renda por morador/dia": income / residents if residents else 0,
        "gasto por morador/dia": spend / residents if residents else 0,
        "  J por morador/dia": j_coins / residents if residents else 0,
        "J: pedidos/dia": sum(mean("j", "orders|" + g) for g in GOODS),
    }
    for good in GOODS:
        out["J: %s unidades/dia" % good] = mean("j", "units|" + good)
    for reason in REASONS:
        out["J: recusado por %s (un./dia)" % reason] = sum(mean("j", "%s|%s" % (reason, g)) for g in GOODS)
    return out, {k: v for k, v in sites.items()}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", nargs="?", default=str(pathlib.Path(__file__).resolve().parent / "saida"))
    parser.add_argument("--janela", type=int, default=10)
    parser.add_argument("--ordem", default="")
    args = parser.parse_args()
    folder = pathlib.Path(args.folder)
    groups, site_groups, hashes = defaultdict(list), defaultdict(list), {}
    for path in sorted(folder.glob("*.csv")):
        match = NAME.match(path.stem)
        if not match:
            continue
        data, end = load(path)
        values, sites = summarize(data, args.janela)
        groups[match["v"]].append(values)
        site_groups[match["v"]].append(sites)
        hashes[path.stem] = end.get("state_hash", "?")
    if not groups:
        print("nenhum CSV em %s" % folder)
        return
    order = [v for v in args.ordem.split(",") if v in groups] or sorted(groups)
    metrics = list(groups[order[0]][0])
    print("### Médias entre sementes (n = nº de sementes); janela = últimos %d dias\n" % args.janela)
    print("| métrica | " + " | ".join("%s (n=%d)" % (v, len(groups[v])) for v in order) + " |")
    print("|---|" + "---|" * len(order))
    for metric in metrics:
        cells = []
        for variant in order:
            values = [run[metric] for run in groups[variant]]
            if isinstance(values[0], str):
                cells.append(values[0] if len(set(values)) == 1 else "variam")
                continue
            mean = sum(values) / len(values)
            cells.append("%d" % mean if mean == int(mean) else "%.1f" % mean if abs(mean) >= 10 else "%.2f" % mean)
        print("| %s | %s |" % (metric, " | ".join(cells)))
    print("\n### Lotes por dia por local (média entre sementes; só locais que produziram em alguma semente da variante)\n")
    labels = sorted({k for v in order for run in site_groups[v] for k, x in run.items() if x > 0})
    print("| local | " + " | ".join(order) + " |")
    print("|---|" + "---|" * len(order))
    for label in labels:
        row = [sum(run.get(label, 0) for run in site_groups[v]) / len(site_groups[v]) for v in order]
        print("| %s | %s |" % (site_name(label), " | ".join("%.1f" % x if x else "0" for x in row)))
    print("\nstate_hash por execução (16 primeiros caracteres):")
    for name, value in sorted(hashes.items()):
        print("  %s %s" % (name, value[:16]))


if __name__ == "__main__":
    main()
