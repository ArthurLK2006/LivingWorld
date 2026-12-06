#!/usr/bin/env python3
"""E4b (copia do resumir_sist.py do E4a, com a saida `<rotulo>_<tipo>.csv`; rotulo `alt_<config>_<cenario>`): lê o log de uma rodada (`run_<rotulo>.log`) e escreve, em <saida>, `sist_<rotulo>_<tipo>.csv` (um por tipo de linha, com cabeçalho) e `sist_<rotulo>.csv` (o resumo por dia).
Uso: resumir_sist.py <pasta-de-logs> <pasta-saida> <rotulo> [<rotulo> ...]
"""
import csv
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ANSI = re.compile(r"\x1b\[[0-9;]*m")
HEAD = {
    "inicio": "minuto_inicial,semente,jogador_por_dia,dias,flags,jogador_de,jogador_ate",
    "sitio": "dia,local,receita,povoado,trabalhadores,desejados,saldo,dinheiro_trabalhadores,eficiencia_bp,h_rodando,h_NO_WORKER,h_NO_INPUT,h_NO_FUNDS,h_OUTPUT_FULL,h_folha_paga,folha_moedas,estoque_local,h_NO_MARGIN",
    "posto": "dia,posto_id,povoado,h_folha_paga,folha_moedas",
    "mercado": "dia,povoado,bem,saldo_mercado,estoque,alvo,teto,preco,ask,bid,escassez",
    "npc": "dia,vivos,mortos,dinheiro_total,min,mediana,max,com_zero,com_menos_10,comida_stub,mortes_acum",
    "caixa": "dia,saldos_mercados,soma_mercados,soma_locais,soma_npc,outros,soma_total,criado,destruido,conservado",
    "bens": "dia,bem,criado_acum,destruido_acum",
    "dinheiro": "dia,motivo,movido_acum,criado_acum,destruido_acum",
    "comercio": "dia,ator,povoado,bem,lado,ordens,qtd,total",
    "falha": "dia,ator,povoado,bem,lado,codigo,ordens",
    "chegada": "hora,props",
    "morte": "hora,props",
    "jogador": "dia,comprados,pago,preco_medio,ask_max,espadas_dia,espadas_total,parada,metal_mochila,capital_teste",
    "fim": "dias,capital_teste,espadas,dinheiro_ok,bens_ok",
}


def parse(log):
    rows = defaultdict(list)
    scenario = None
    for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
        line = ANSI.sub("", line).strip()
        if not line.startswith("CSV,"):
            continue
        parts = line.split(",", 3)
        kind, scenario = parts[1], parts[2]
        rest = parts[3] if len(parts) > 3 else ""
        if kind in ("chegada", "morte"):
            hour, _, props = rest.partition(",")
            rows[kind].append([hour, props])
        else:
            rows[kind].append(next(csv.reader([rest])))
    return scenario, rows


def write(path, header, rows):
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        if header:
            writer.writerow(header.split(","))
        writer.writerows(rows)


def daily(rows):
    """O resumo por dia: NPCs, caixa, locais (horas por motivo e folha) e ordens dos locais."""
    out = {}
    for r in rows["npc"]:
        out[int(r[0])] = {"vivos": r[1], "mortos": r[2], "dinheiro_npc": r[3], "mediana_npc": r[5], "npc_zero": r[7], "npc_menos10": r[8], "stub": r[9]}
    for r in rows["caixa"]:
        d = out[int(r[0])]
        d.update({"saldos_mercados": r[1].replace("|", "/"), "soma_mercados": r[2], "soma_locais": r[3], "outros": r[5], "criado": r[7], "destruido": r[8], "conservado": r[9]})
    for r in rows["sitio"]:
        d = out[int(r[0])]
        for key, index in (("h_rodando", 9), ("h_NO_WORKER", 10), ("h_NO_INPUT", 11), ("h_NO_FUNDS", 12), ("h_OUTPUT_FULL", 13), ("folha_locais", 15)):
            d[key] = d.get(key, 0) + int(r[index])
    # O `WagesPaid` dos postos não traz a lista dos pagos: as moedas são horas pagas x equipe x salário de `service_posts.json` (equipe cheia).
    posts = json.loads((Path(__file__).resolve().parents[4] / "data" / "economy" / "service_posts.json").read_text(encoding="utf-8"))
    ids = sorted({int(r[1]) for r in rows["posto"]})
    cost = {pid: posts[i]["workers_wanted"] * posts[i]["wage_per_hour"] for i, pid in enumerate(ids)}
    for r in rows["posto"]:
        d = out[int(r[0])]
        d["folha_postos"] = d.get("folha_postos", 0) + int(r[3]) * cost[int(r[1])]
    for r in rows["comercio"]:
        d = out[int(r[0])]
        key = "moedas_" + ("npc" if r[1] == "npc" else "mercante" if r[1] == "merchant" else "jogador" if r[1] == "player" else "locais") + "_" + r[4]
        d[key] = d.get(key, 0) + int(r[7])
    return out


def main():
    logs, saida = Path(sys.argv[1]), Path(sys.argv[2])
    saida.mkdir(parents=True, exist_ok=True)
    for label in sys.argv[3:]:
        scenario, rows = parse(logs / f"run_{label}.log")
        if scenario is None:
            print(label, ": sem linhas CSV")
            continue
        for kind, items in rows.items():
            write(saida / f"{label}_{kind}.csv", HEAD.get(kind, ""), items)
        summary = daily(rows)
        columns = sorted({key for d in summary.values() for key in d})
        with (saida / f"{label}.csv").open("w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(["dia"] + columns)
            for day in sorted(summary):
                writer.writerow([day] + [summary[day].get(c, "") for c in columns])
        print(label, ": dias", max(summary) if summary else 0, "| tipos", {k: len(v) for k, v in rows.items()})


main()
