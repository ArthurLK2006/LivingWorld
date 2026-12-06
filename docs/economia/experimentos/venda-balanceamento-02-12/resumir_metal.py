# Experimento E3 (02/12/2026): lê os logs do GUT (linhas `CSV,<tipo>,<cenario>,...`) e escreve um .csv por cenário (e um por tipo de linha). Só biblioteca padrão.
# Uso: python3 -I resumir_metal.py <pasta-dos-logs-do-GUT> <pasta-de-saida> [--resumo]
#   Saída: <pasta-de-saida>/metal_<cenario>.csv (a tabela por dia: estoques, preços, produção e fundidor) e metal_<cenario>_<tipo>.csv (as linhas brutas de cada tipo).
#   Com --resumo imprime as linhas-chave (dias 0, 1, 2, 3, 5, 10, 20, 30, 40, 50, 60) de cada cenário.
import csv
import glob
import os
import re
import sys

ANSI = re.compile(r"\x1b\[[0-9;]*m")
HEADERS = {
    "inicio": ["minuto_inicial", "dinheiro_jogador", "saldo_A", "saldo_B", "saldo_C"],
    "mercado": ["dia", "mercado", "bem", "saldo_mercado", "estoque", "alvo", "preco", "ask", "bid", "em_falta"],
    "producao": ["dia", "metal_produzido", "execucoes_smelt_metal", "minerio_consumido_mundo", "madeira_consumida_mundo", "metal_consumido_forja_ferramenta", "execucoes_forja_ferramenta", "ferramenta_produzida_mundo", "metal_forjado_jogador", "minerio_produzido_mundo", "madeira_produzida_mundo"],
    "fundidor": ["dia", "saldo_local", "em_marcha", "motivo", "eficiencia_bp", "progresso_bp", "trabalhadores", "dinheiro_dos_trabalhadores", "minerio_no_local", "madeira_no_local", "metal_no_local", "ferramenta_no_local", "tabua_no_local", "tecido_no_local", "saldo_mercado_C"],
    "transicao": ["hora", "local", "receita", "em_marcha", "motivo", "equipe", "eficiencia_bp", "saldo_local"],
    "hora": ["hora", "metal_produzido_total", "metal_consumido_total", "metal_forjado_total", "estoque_metal_A", "ask_metal_A", "estoque_metal_B", "ask_metal_B", "estoque_metal_C", "ask_metal_C", "estoque_minerio_C", "ask_minerio_C", "estoque_madeira_C", "ask_madeira_C", "saldo_local", "em_marcha", "motivo", "eficiencia_bp", "progresso_bp", "trabalhadores", "dinheiro_trabalhadores", "minerio_local", "madeira_local", "metal_local", "ferramenta_local", "tabua_local", "tecido_local"],
    "caravana": ["hora", "caravanas_na_estrada", "detalhes"],
    "chegada": ["hora", "detalhes"],
    "compra": ["n", "minuto", "estoque_antes", "preco", "ask", "cotacao_total", "total_pago", "ok", "codigo", "dinheiro_depois", "peso", "capacidade"],
    "esvaziou": ["hora", "comprados", "estoque_depois", "motivo_parada", "capital_de_teste", "dinheiro_antes", "dinheiro_depois", "metal_com_o_jogador", "minutos_gastos", "viagens_a_oficina", "espadas_forjadas"],
    "viagem": ["viagem", "minuto", "comprados", "espadas", "metal_com_o_jogador", "capital_de_teste"],
    "forja_falha": ["minuto", "codigo", "metal_com_o_jogador"],
    "fim": ["dias", "capital_de_teste", "metal_com_o_jogador"],
}
# Cabeçalhos alternativos por (tipo, número de campos): a primeira versão do esvaziamento (A e B, sem forja) tinha 9 campos em `esvaziou`.
HEADERS_BY_WIDTH = {
    ("esvaziou", 9): ["comprados", "estoque_depois", "motivo_parada", "capital_de_teste", "dinheiro_antes", "dinheiro_depois", "metal_com_o_jogador", "minutos_gastos", "peso_na_parada"],
    ("compra", 5): ["dia", "n_no_dia", "mercado", "ask", "pago"],
}
HEADERS["jogador"] = ["dia", "comprados", "pago_total", "preco_medio", "ask_mais_alto", "espadas_no_dia", "espadas_total", "motivo_parada", "metal_com_o_jogador", "capital_de_teste"]
# Tipos cujo último campo é texto livre com vírgulas: quantos campos separar (depois do cenário).
FREE_TEXT = {"caravana": 3, "chegada": 2}
GOODS = ["metal", "ore", "wood"]
MARKETS = ["A", "B", "C"]
KEY_DAYS = [-1, 0, 1, 2, 3, 5, 10, 20, 30, 40, 50, 60]


def num(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return value


def load(logs_dir):
    tables = {}
    for path in sorted(glob.glob(os.path.join(logs_dir, "run_*.log"))):
        in_file = {}
        with open(path, encoding="utf-8", errors="replace") as handle:
            for raw in handle:
                line = ANSI.sub("", raw).strip()
                if not line.startswith("CSV,"):
                    continue
                kind_scenario = line.split(",", 3)
                if len(kind_scenario) < 4:
                    continue
                kind, scenario, rest = kind_scenario[1], kind_scenario[2], kind_scenario[3]
                fields = rest.split(",", FREE_TEXT[kind] - 1) if kind in FREE_TEXT else rest.split(",")
                in_file.setdefault(scenario, {}).setdefault(kind, []).append(fields)
        # O ÚLTIMO log (ordem do nome) que traz um cenário vence: refazer um cenário em outro log substitui o antigo.
        for scenario, kinds in in_file.items():
            tables[scenario] = kinds
    return tables


def write_raw(out_dir, scenario, kind, rows):
    width = max(len(r) for r in rows)
    header = HEADERS_BY_WIDTH.get((kind, width)) or HEADERS.get(kind)
    with open(os.path.join(out_dir, "metal_%s_%s.csv" % (scenario, kind)), "w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        if header:
            writer.writerow(header[: max(len(r) for r in rows)])
        for row in rows:
            writer.writerow(row)


def merged(tables):
    """A linha por dia: o estado dos 3 mercados no começo do dia d e a produção e o fundidor do dia d (o fundidor lido no fim do dia)."""
    days = {}
    for row in tables.get("mercado", []):
        day = int(row[0])
        days.setdefault(day, {})[(row[1], row[2])] = row
    production = {int(r[0]): r for r in tables.get("producao", [])}
    smelter = {int(r[0]): r for r in tables.get("fundidor", [])}
    header = ["dia"]
    for good in GOODS:
        header += ["estoque_%s_%s" % (good, m) for m in MARKETS]
    header += ["preco_metal_%s" % m for m in MARKETS] + ["ask_metal_%s" % m for m in MARKETS] + ["bid_metal_%s" % m for m in MARKETS] + ["saldo_mercado_%s" % m for m in MARKETS]
    header += ["ask_minerio_C", "ask_madeira_C"]
    header += HEADERS["producao"][1:] + ["saldo_local_fim", "em_marcha_fim", "motivo_fim", "minerio_local_fim", "madeira_local_fim", "metal_local_fim", "dinheiro_trabalhadores_fim"]
    rows = []
    for day in sorted(days):
        cells = days[day]
        row = [day]
        for good in GOODS:
            row += [cells.get((m, good), [None] * 10)[4] for m in MARKETS]
        row += [cells.get((m, "metal"), [None] * 10)[6] for m in MARKETS]
        row += [cells.get((m, "metal"), [None] * 10)[7] for m in MARKETS]
        row += [cells.get((m, "metal"), [None] * 10)[8] for m in MARKETS]
        row += [cells.get((m, "metal"), [None] * 10)[3] for m in MARKETS]
        row += [cells.get(("C", "ore"), [None] * 10)[7], cells.get(("C", "wood"), [None] * 10)[7]]
        p = production.get(day)
        row += p[1:] if p else [""] * (len(HEADERS["producao"]) - 1)
        f = smelter.get(day)
        row += [f[1], f[2], f[3], f[8], f[9], f[10], f[7]] if f else [""] * 7
        rows.append(row)
    return header, rows


def main():
    logs_dir, out_dir = sys.argv[1], sys.argv[2]
    show = "--resumo" in sys.argv
    os.makedirs(out_dir, exist_ok=True)
    tables = load(logs_dir)
    for scenario in sorted(tables):
        for kind, rows in tables[scenario].items():
            write_raw(out_dir, scenario, kind, rows)
        header, rows = merged(tables[scenario])
        with open(os.path.join(out_dir, "metal_%s.csv" % scenario), "w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(header)
            writer.writerows(rows)
        if show:
            print("== %s ==" % scenario)
            index = {name: i for i, name in enumerate(header)}
            wanted = ["dia", "estoque_metal_A", "estoque_metal_B", "estoque_metal_C", "ask_metal_A", "ask_metal_B", "ask_metal_C", "estoque_ore_C", "estoque_wood_C", "metal_produzido", "execucoes_smelt_metal", "execucoes_forja_ferramenta", "saldo_local_fim", "motivo_fim", "minerio_local_fim", "madeira_local_fim"]
            print(",".join(wanted))
            for row in rows:
                if int(row[0]) in KEY_DAYS:
                    print(",".join(str(row[index[name]]) for name in wanted))
    print("escrito em", out_dir)


main()
