# Experimento E2 (02/12/2026): lê os logs do GUT (linhas `CSV,<tipo>,<cenario>,...`) e escreve um .csv por cenário (e um por tipo de linha). Só biblioteca padrão.
# Uso: python3 -I resumir_renda.py <pasta-dos-logs-do-GUT> <pasta-de-saida> [--resumo]
#   <pasta-dos-logs-do-GUT>: os run_<teste>.log gravados por rodar_renda.sh. Saída: <pasta-de-saida>/renda_<cenario>.csv (a tabela principal: `dia` nas coletas, `mercado` na
#   circulação e na cotação) e renda_<cenario>_<tipo>.csv (sessões, vendas, recusas...). Com --resumo imprime as tabelas-resumo; escreve renda_tabela_minuto_real.csv.
import csv
import glob
import json
import os
import re
import sys

ANSI = re.compile(r"\x1b\[[0-9;]*m")
SECONDS_PER_MINUTE = 1.25
SESSION_MINUTES = {"wood": 10, "ore": 15}
YIELD_UNITS = {"wood": 3, "ore": 2}
TIER_BP = {0: 10000, 25: 15000, 60: 20000}
HEADERS = {
    "mercado": ["dia", "mercado", "bem", "saldo_mercado", "estoque", "alvo", "preco", "ask", "bid", "em_falta"],
    "quadro": ["dia", "mercado", "ok", "linhas", "limite_aceitos", "contratos_no_mundo"],
    "contrato": ["dia", "mercado", "id", "tipo", "estado", "meu", "recompensa", "prazo", "bem", "qtd", "lugar", "minutos"],
    "ledger": ["dia", "motivo", "movido", "criado", "destruido"],
    "fluxo": ["dia", "de_tipo", "para_tipo", "motivo", "mercado_de", "mercado_para", "lancamentos", "valor"],
    "cot": ["dia", "mercado", "bem", "n", "ok", "codigo", "total"],
    "custo": ["dia", "mercado", "bem", "qtd", "ok", "codigo", "total"],
    "final": ["mercado", "bem", "ok", "codigo", "moedas", "saldo_mercado_depois"],
    "recusa": ["dia", "minuto", "mercado", "bem", "codigo", "carregando"],
    "venda": ["dia", "minuto", "mercado", "bem", "moedas", "saldo_mercado_depois", "estoque_mercado_depois", "alvo"],
    "ponto": ["dia", "minuto", "estoque_ponto", "momento"],
    "falha": ["dia", "minuto", "minuto_do_dia", "codigo", "estoque_ponto", "carregando"],
    "sessao": ["dia", "minuto_inicio", "minuto_do_dia", "bem", "poi", "nivel_antes", "pontos_antes", "patamar", "minutos", "segundos_reais", "rendimento", "estoque_antes", "estoque_depois", "carregando", "peso", "ferramentas"],
    "dia": ["dia", "bem", "patamar_fim", "sessoes", "coletado", "vendido", "moedas", "minutos_ativos", "segundos_reais", "moedas_por_min_real", "carregando_fim", "estoque_ponto_fim", "saldo_A", "saldo_B", "saldo_C", "dinheiro_jogador", "nivel_fim", "pontos_fim"],
    "fim": ["bem", "nivel_pedido", "custo_ferramenta", "moedas_total", "minutos_ativos", "segundos_reais", "moedas_por_min_real", "dinheiro_final", "carregando_final", "capital_de_teste"],
    "progressao": ["bem", "dificuldade", "nivel_alvo", "sessoes", "minutos_jogo", "minutos_reais"],
}
INICIO = {
    "circulacao": ["minuto_inicial", "dinheiro_jogador", "saldo_A", "saldo_B", "saldo_C", "codigo_aceitar_contrato_inexistente"],
    "cotacao": ["minuto_inicial", "minuto_apos_a_carga", "custo_ferramenta", "madeira", "minerio", "dinheiro_jogador"],
    "coleta": ["bem", "poi", "nivel_pedido", "nivel_real", "patamar", "usos_de_teste", "custo_ferramenta", "dinheiro_antes", "dinheiro_depois_da_ferramenta", "rendimento_pleno", "minuto_inicial", "dist_A_m", "dist_B_m", "dist_C_m"],
}


def family(scenario):
    return "coleta" if scenario.startswith("coleta") else scenario


def main_type(scenario):
    if scenario.startswith("coleta"):
        return "dia"
    return "progressao" if scenario == "progressao" else "mercado"


def load(logs_dir):
    tables = {}
    for path in sorted(glob.glob(os.path.join(logs_dir, "run_*.log"))):
        with open(path, encoding="utf-8", errors="replace") as handle:
            for raw in handle:
                line = ANSI.sub("", raw).strip()
                if not line.startswith("CSV,"):
                    continue
                parts = line.split(",")
                kind, scenario, fields = parts[1], parts[2], parts[3:]
                header = INICIO[family(scenario)] if kind == "inicio" else HEADERS[kind]
                if len(fields) != len(header):
                    raise SystemExit("%s: %s/%s tem %d campos, esperava %d: %s" % (path, scenario, kind, len(fields), len(header), line))
                tables.setdefault((scenario, kind), (header, []))[1].append(fields)
    return tables


def write_all(tables, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for (scenario, kind), (header, rows) in sorted(tables.items()):
        name = "renda_%s.csv" % scenario if kind == main_type(scenario) else "renda_%s_%s.csv" % (scenario, kind)
        with open(os.path.join(out_dir, name), "w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(header)
            writer.writerows(rows)


def rows_of(tables, scenario, kind):
    header, rows = tables.get((scenario, kind), ([], []))
    return [dict(zip(header, row)) for row in rows]


def units_per_real_minute(good, level):
    tier = max(k for k in TIER_BP if k <= level)
    units = max(1, YIELD_UNITS[good] * TIER_BP[tier] // 10000)
    return units, units / (SESSION_MINUTES[good] * SECONDS_PER_MINUTE / 60.0)


def build_rate_table(tables, out_dir):
    """A conta do tempo: por (bem, patamar, mercado, dia): a cotação de 1 unidade da sonda (sem o jogador vender), o teto em moedas por minuto real de coleta e o que o laço realizou no dia."""
    quotes = {}
    for row in rows_of(tables, "cotacao", "cot"):
        if row["n"] == "1":
            quotes[(row["bem"], row["mercado"], int(row["dia"]))] = (int(row["total"]), row["codigo"])
    out = [["fonte", "bem", "patamar_nivel", "dia", "mercado", "rendimento_por_sessao", "unid_por_min_real", "preco_1a_unidade", "codigo_1a_unidade", "teto_moedas_por_min_real", "realizado_moedas_por_min_real_no_dia"]]
    for good in ("wood", "ore"):
        for level in (0, 25, 60):
            scenario = "coleta_%s_n%d" % (good, level)
            realized = {int(r["dia"]): r["moedas_por_min_real"] for r in rows_of(tables, scenario, "dia")}
            per_session, per_minute = units_per_real_minute(good, level)
            for day in range(0, 11):
                for market in "ABC":
                    price, code = quotes.get((good, market, day), ("", ""))
                    ceiling = round(price * per_minute, 1) if price != "" and code == "" else 0.0
                    out.append(["coleta", good, level, day, market, per_session, round(per_minute, 2), price, code, ceiling, realized.get(day, "")])
    out.append(["contrato", "-", "-", "0-10", "A/B/C", "-", "-", 0, "QUADRO_VAZIO", 0.0, 0.0])
    with open(os.path.join(out_dir, "renda_tabela_minuto_real.csv"), "w", newline="", encoding="utf-8") as handle:
        csv.writer(handle).writerows(out)


def show(tables):
    for scenario in sorted({s for (s, _k) in tables if s.startswith("coleta")}):
        print("\n== %s: por dia (sessões, coletado, vendido, moedas, min ativos, moedas/min real, na mochila, estoque do ponto, saldos A/B/C, nível)" % scenario)
        for r in rows_of(tables, scenario, "dia"):
            print("  d%-2s %-12s ses=%-3s col=%-3s ven=%-3s moe=%-4s min=%-4s m/min=%-5s carr=%-3s pt=%-3s A=%-5s B=%-5s C=%-5s niv=%s" % (r["dia"], r["patamar_fim"], r["sessoes"], r["coletado"], r["vendido"], r["moedas"], r["minutos_ativos"], r["moedas_por_min_real"], r["carregando_fim"], r["estoque_ponto_fim"], r["saldo_A"], r["saldo_B"], r["saldo_C"], r["nivel_fim"]))
        for r in rows_of(tables, scenario, "fim"):
            print("  FIM:", r)
        refusals = {}
        for r in rows_of(tables, scenario, "recusa"):
            refusals.setdefault((r["mercado"], r["codigo"]), []).append(int(r["dia"]))
        print("  recusas (mercado, código): primeiro dia / dias:", {k: (min(v), sorted(set(v))[:12]) for k, v in sorted(refusals.items())})
    print("\n== cotação (sonda): total da venda de N unidades, por dia e mercado (0 = recusa)")
    for good in ("wood", "ore"):
        for day in (0, 1, 3, 5, 10):
            cells = []
            for market in "ABC":
                ladder = [r for r in rows_of(tables, "cotacao", "cot") if r["bem"] == good and r["mercado"] == market and r["dia"] == str(day)]
                accepted = [r for r in ladder if r["ok"] == "1"]
                code = next((r["codigo"] for r in ladder if r["ok"] == "0"), "-")
                cells.append("%s: ok até N=%d total=%s [%s]" % (market, len(accepted), accepted[-1]["total"] if accepted else 0, code))
            print("  %-4s d%-2d  %s" % (good, day, " | ".join(cells)))


def show_extra(tables):
    print("\n== absorção do jogador por mercado em 10 dias (unidades/moedas) e unidades vendidas por dia")
    for scenario in sorted({s for (s, _k) in tables if s.startswith("coleta")}):
        by_market, per_day = {}, {}
        for r in rows_of(tables, scenario, "venda"):
            cell = by_market.setdefault(r["mercado"], [0, 0])
            cell[0] += 1
            cell[1] += int(r["moedas"])
            per_day[int(r["dia"])] = per_day.get(int(r["dia"]), 0) + 1
        print("  %-16s %s | unid/dia %s" % (scenario, {k: "%du/%dm" % tuple(v) for k, v in sorted(by_market.items())}, [per_day.get(d, 0) for d in range(10)]))
    print("\n== tentativa REAL de vender 1 unidade no fim do dia 10 (sonda): mercado, bem, ok, código, moedas, saldo do mercado")
    for r in rows_of(tables, "cotacao", "final"):
        print("  ", r["mercado"], r["bem"], r["ok"], r["codigo"] or "-", r["moedas"], r["saldo_mercado_depois"])
    print("\n== CONTA dos modelos dormentes (contract_templates.initial.json; NÃO é o jogo real): recompensa = ceil(qtd x valor-base x (10000+margem)/10000); custo = cotação de COMPRA medida")
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "data", "economy")
    with open(os.path.join(root, "goods.json"), encoding="utf-8") as handle:
        base = {g["id"]: g["base_value"] for g in json.load(handle)}
    with open(os.path.join(root, "contract_templates.initial.json"), encoding="utf-8") as handle:
        templates = json.load(handle)
    costs = rows_of(tables, "circulacao", "custo")
    for t in templates:
        reward = -(-(t["quantity"] * base[t["good_id"]] * (10000 + t["reward_margin_bp"])) // 10000)
        for day in ("0", "5"):
            cells = {r["mercado"]: int(r["total"]) for r in costs if r["dia"] == day and r["bem"] == t["good_id"] and r["ok"] == "1"}
            best = min(cells.values()) if cells else None
            print("  %-15s %2d x %-6s recompensa=%-3d dia %s: custo A/B/C=%s melhor=%s lucro=%s" % (t["id"], t["quantity"], t["good_id"], reward, day, [cells.get(k, "-") for k in "ABC"], best, (reward - best) if best is not None else "-"))


if __name__ == "__main__":
    tables = load(sys.argv[1])
    write_all(tables, sys.argv[2])
    build_rate_table(tables, sys.argv[2])
    if "--resumo" in sys.argv:
        show(tables)
        show_extra(tables)
