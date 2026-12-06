#!/usr/bin/env python3
"""EXPERIMENTO comida (05/12/2026): tabela comparativa (média entre sementes) por variante, jogador e choque.

Uso: python3 resumir.py [pasta_com_os_csv] [--janela 10]
"Janela" = os últimos N dias, para as médias por dia; os totais são da execução inteira.
"""
import argparse
import csv
import pathlib
import re
from collections import defaultdict

NAME = re.compile(r"^(V\d)_p(\d)_s(\d+)_k(\d)$")


def load(path):
    """{(metric, key): {day: valor}} e o texto de cada linha `end`."""
    data, end = defaultdict(dict), defaultdict(list)
    with path.open(newline="") as handle:
        for row in csv.DictReader(handle):
            if row["metric"] == "end":
                end[row["key"]].append(row["value"])
            elif row["metric"] != "meta":
                try:
                    data[(row["metric"], row["key"])][int(row["day"])] = int(row["value"])
                except ValueError:
                    pass
    return data, end


def summarize(data, window):
    days = max(data[("pop", "alive")])
    last = range(max(1, days - window + 1), days + 1)
    run = range(1, days + 1)

    def at(metric, key, day=days):
        return data.get((metric, key), {}).get(day, 0)

    def total(metric, key):
        return sum(at(metric, key, d) for d in run)

    def per_day(metric, key):
        return sum(at(metric, key, d) for d in last) / len(last)

    def keys(metric):
        return [k for m, k in data if m == metric]

    def market_cash(day):
        return sum(at("market_coins", k, day) for k in keys("market_coins"))

    initial = market_cash(0)
    low = next((d for d in run if market_cash(d) < initial * 0.10), None)
    coins_total = at("conservation", "total")
    paid = total("meals", "paid_inventory") + total("meals", "paid_now")
    free = {r: total("meals", "free_" + r) for r in ("could_pay", "no_money", "no_stock", "other")}
    meals = paid + sum(free.values())
    food = sum(at("market_stock", k) for k in keys("market_stock") if k.split(":")[1] in ("bread", "grain"))
    return {
        "caixa_mercados_fim": market_cash(days),
        "1o_dia_caixa_abaixo_10% (dias+1 = nunca)": low if low is not None else days + 1,
        "moedas_npc_%": 100.0 * at("coins", "npc") / coins_total if coins_total else 0,
        "moedas_comerciantes_%": 100.0 * at("coins", "merchant") / coins_total if coins_total else 0,
        "moedas_locais_%": 100.0 * at("coins", "site") / coins_total if coins_total else 0,
        "moedas_total": coins_total,
        "refeicoes": meals,
        "pagas_%": 100.0 * paid / meals if meals else 0,
        "pagas_com_grao": total("meal_good", "grain"),
        "gratis_podia_pagar": free["could_pay"],
        "gratis_sem_saldo": free["no_money"],
        "gratis_sem_estoque": free["no_stock"],
        "gratis_outro": free["other"],
        "compra_npc_un/dia": per_day("npc_food_buy", "units"),
        "compra_npc_moedas/dia": per_day("npc_food_buy", "coins"),
        "compra_npc_moedas_total": total("npc_food_buy", "coins"),
        "lotes/dia": sum(per_day("batches", k) for k in keys("batches")),
        "lotes_total": sum(total("batches", k) for k in keys("batches")),
        "locais_sem_rodar/dia": per_day("workplaces", "sites_idle_day"),
        "postos_sem_rodar/dia": per_day("workplaces", "posts_idle_day"),
        "locais_com_folha_fim": at("workplaces", "sites_can_pay_hour"),
        "comida_mercados_fim": food,
        "vivos": at("pop", "alive"),
        "mortos": at("pop", "dead"),
        "jogador_pecas": total("player", "crafts"),
        "jogador_dias_sem_metal_a_venda": total("player", "stopped_NO_STOCK"),
        "nao_explicado_max": max((abs(v) for v in data[("conservation", "unexplained")].values()), default=0),
        "conservacao_ok": min(min(data[("conservation", "money_ok")].values()), min(data[("conservation", "goods_ok")].values())),
        "dias": days,
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", nargs="?", default=str(pathlib.Path(__file__).resolve().parent / "saida"))
    parser.add_argument("--janela", type=int, default=10)
    args = parser.parse_args()
    folder = pathlib.Path(args.folder)
    groups, hashes = defaultdict(list), {}
    for path in sorted(folder.glob("*.csv")):
        match = NAME.match(path.stem)
        if not match:
            continue
        variant, player, seed, shock = match.groups()
        data, end = load(path)
        groups[(player, shock, variant)].append(summarize(data, args.janela))
        hashes[path.stem] = end["state_hash"][0]
    if not groups:
        print("nenhum CSV em %s" % folder)
        return
    metrics = list(next(iter(groups.values()))[0])
    for scenario in sorted({(p, k) for p, k, _ in groups}):
        variants = sorted(v for p, k, v in groups if (p, k) == scenario)
        print("\n### jogador=%s choque=%s (média entre sementes; janela = últimos %d dias)\n" % (scenario[0], scenario[1], args.janela))
        print("| métrica | " + " | ".join("%s (n=%d)" % (v, len(groups[scenario + (v,)])) for v in variants) + " |")
        print("|---|" + "---|" * len(variants))
        for metric in metrics:
            cells = []
            for variant in variants:
                values = [run[metric] for run in groups[scenario + (variant,)]]
                mean = sum(values) / len(values)
                cells.append("%d" % mean if mean == int(mean) else "%.1f" % mean)
            print("| %s | %s |" % (metric, " | ".join(cells)))
    first, again = folder / "V0_p0_s1_k0.csv", folder / "V0_p0_s1_k0_rep.csv"
    if first.exists() and again.exists():
        print("\nDeterminismo (V0 p0 s1 k0 repetida): %s" % ("CSV idênticos" if first.read_bytes() == again.read_bytes() else "DIFERENTES"))
    print("\nstate_hash por execução:")
    for name, value in sorted(hashes.items()):
        print("  %s %s" % (name, value[:16]))


if __name__ == "__main__":
    main()
