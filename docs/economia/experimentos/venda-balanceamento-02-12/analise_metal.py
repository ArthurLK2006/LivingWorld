# Experimento E3 (02/12/2026): a conta da progressão a partir dos .csv de `saida/` (só biblioteca padrão).
# Uso: python3 -I analise_metal.py <pasta-saida> [<prefixo-do-cenario> ...]     (sem prefixo: todos os cenários `extrair*`)
# Para cada cenário `extrair*` imprime: espadas feitas no total, quantas até o preço médio do dia passar de +20% do preço do dia 0, o primeiro dia sem estoque, o capital de teste, o metal fundido no total e o estado final do fundidor.
import csv
import glob
import os
import sys

LIMIT = 1.2


def read(path):
    with open(path, encoding="utf-8") as handle:
        rows = list(csv.reader(handle))
    return rows[0], rows[1:]


def column(header, rows, name):
    index = header.index(name)
    return [row[index] for row in rows]


def analyse(folder, scenario):
    header, rows = read(os.path.join(folder, "metal_%s_jogador.csv" % scenario))
    day = [int(v) for v in column(header, rows, "dia")]
    bought = [int(v) for v in column(header, rows, "comprados")]
    mean = [float(v) for v in column(header, rows, "preco_medio")]
    swords = [int(v) for v in column(header, rows, "espadas_total")]
    capital = int(column(header, rows, "capital_de_teste")[-1])
    base = mean[0] if mean and mean[0] > 0 else 17.0
    first_over = next((d for d, b, m in zip(day, bought, mean) if b > 0 and m > base * LIMIT), None)
    swords_in_band = swords[day.index(first_over) - 1] if first_over not in (None, 0) else (swords[-1] if first_over is None else 0)
    per_day = max(bought) if bought else 0
    stock_out = next((d for d, b in zip(day, bought) if b < per_day), None)
    ph, prod = read(os.path.join(folder, "metal_%s_producao.csv" % scenario))
    made = sum(int(v) for v in column(ph, prod, "metal_produzido"))
    fh, fund = read(os.path.join(folder, "metal_%s_fundidor.csv" % scenario))
    last = fund[-1]
    state = "saldo=%s motivo=%s" % (last[fh.index("saldo_local")], last[fh.index("motivo")] or "-")
    return "%-18s espadas=%3d  na faixa +20%%=%3d  1o dia acima=%-4s 1o dia sem estoque cheio=%-4s capital_de_teste=%5d  metal_fundido=%3d  fundidor_no_fim: %s" % (scenario, swords[-1], swords_in_band, first_over, stock_out, capital, made, state)


def main():
    folder = sys.argv[1]
    prefixes = sys.argv[2:] or ["extrair"]
    names = sorted(os.path.basename(p)[len("metal_"):-len("_jogador.csv")] for p in glob.glob(os.path.join(folder, "metal_*_jogador.csv")))
    for name in names:
        if any(name.startswith(prefix) for prefix in prefixes):
            print(analyse(folder, name))


main()
