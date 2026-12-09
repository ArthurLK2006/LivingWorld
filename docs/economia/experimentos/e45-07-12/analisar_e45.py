"""E4/E5 e reserva (07/12): resumo das rodadas com o jogador roteirizado (bancada). Só leitura; só biblioteca padrão.

Uso: python3 -I -B analisar_e45.py PASTA [PASTA_SEM_JOGADOR ...]
Cada CSV chama-se BRACO_estrategia_sSEMENTE_kCHOQUE_dDIAS.csv (formato `day,metric,key,value`).
"""

import csv
import glob
import os
import re
import sys
from collections import defaultdict

SEG_POR_MINUTO = 1.25
NOME = re.compile(r"^(?P<braco>[A-Z0-9]+)_(?P<estrategia>[a-z]+)_s(?P<semente>\d+)_k(?P<choque>[01])_d(?P<dias>\d+)\.csv$")
ORDEM = ["V0", "F", "J", "JAGS", "FJ", "FKJ", "AG", "FAG", "FJAG", "AGS", "FJAGS", "V3K"]
ROTULO = {"V0": "hoje", "J": "lenha, sem reserva", "JAGS": "lenha + regras na fundição, sem reserva", "F": "reserva", "FJ": "reserva + lenha", "FKJ": "reserva + horas + lenha",
          "AG": "fundição guarda capital", "FAG": "reserva + fundição", "FJAG": "reserva + lenha + fundição", "V3K": "V3 + K1 (pacote)", "AGS": "regras só na fundição", "FJAGS": "reserva + lenha + regras na fundição"}


def carregar(caminho):
    dados = defaultdict(dict)
    fim = {}
    with open(caminho, newline="") as f:
        leitor = csv.reader(f)
        for linha in leitor:
            if len(linha) < 4 or linha[0] == "day":
                continue
            dia, metrica, chave, valor = linha[:4]
            if metrica == "end":
                fim[chave] = valor
                continue
            try:
                v = int(valor)
            except ValueError:
                v = valor
            dados[(metrica, chave)][int(dia)] = v
    return dados, fim


def serie(dados, metrica, chave):
    return dados.get((metrica, chave), {})


def em(dados, metrica, chave, dia, padrao=0):
    return serie(dados, metrica, chave).get(dia, padrao)


def soma(dados, metrica, chave, d0, d1):
    s = serie(dados, metrica, chave)
    return sum(int(s.get(d, 0)) for d in range(d0, d1 + 1))


def horas_reais(minutos):
    return minutos * SEG_POR_MINUTO / 3600.0


def medidas(dados, dias):
    r = {}
    for m in "ABC":
        s = serie(dados, "market_coins", m)
        r[f"caixa_min_{m}"] = min(s.get(d, 0) for d in range(1, dias + 1))
        r[f"dias_baixo_{m}"] = 100.0 * sum(1 for d in range(1, dias + 1) if s.get(d, 0) < 100) / dias
    janelas = [(1, 10), (11, 20), (21, 40)] if dias <= 40 else [(1, 30), (31, 60), (61, 90)]
    for i, (a, b) in enumerate(janelas, 1):
        if b <= dias:
            r[f"salario_postos_{i}"] = soma(dados, "flow_coins", "market>npc:salary", a, b) / (b - a + 1)
            r[f"horas_posto_sem_fundo_{i}"] = soma(dados, "stopped_hours", "post:NO_FUNDS", a, b) / (b - a + 1)
    fundicao = [k for (m, k) in dados if m == "batches" and k.endswith("smelt_metal")]
    r["fundicao_lotes"] = sum(soma(dados, "batches", k, 1, dias) for k in fundicao)
    r["fundicao_lotes_depois10"] = sum(soma(dados, "batches", k, 11, dias) for k in fundicao)
    r["metal_mercados"] = {d: sum(em(dados, "market_stock", f"{m}:metal", d) for m in "ABC") for d in (10, 20, dias)}
    r["pao_fim"] = sum(em(dados, "market_stock", f"{m}:bread", dias) for m in "ABC")
    r["moradores_fim"] = em(dados, "coins", "npc", dias)
    r["mortos"] = em(dados, "pop", "dead", dias)
    r["comerciantes_moedas"] = em(dados, "comerciantes", "moedas", dias, em(dados, "coins", "merchant", dias))
    r["comerciantes_mercadoria"] = em(dados, "comerciantes", "comercializavel", dias, None)
    r["comerciantes_negocios_fim"] = sum(
        soma(dados, "flow_count", k, max(1, dias - 9), dias)
        for (met, k) in list(dados) if met == "flow_count" and ("merchant>" in k or ">merchant" in k))
    marcos = {k: v for (met, k), s in dados.items() if met == "marco" for v in [s.get(dias, 0)]}
    r["marcos_h"] = {k: horas_reais(v) for k, v in marcos.items()}
    p = {k: s for (met, k), s in dados.items() if met == "player"}
    ultimo = lambda k, d=dias: p.get(k, {}).get(d, 0)
    r["jogador"] = bool(p)
    if p:
        for chave in ["funds", "patrimonio", "forja_nivel", "coleta_nivel"]:
            r[chave] = {d: ultimo(chave, d) for d in (5, 10, 20, dias)}
        for chave in ["fabricadas", "coletas", "comprado_metal", "pecas_vendidas", "renda_pecas", "renda_recursos", "gasto_metal", "peca_tentativas",
                      "encomendas", "min_andar", "min_esperar", "min_coletar", "min_fabricar", "min_negociar", "passos_sem_metal_no_mundo"]:
            r[chave] = ultimo(chave)
        r["recusa_peca_sem_caixa"] = sum(ultimo(k) for k in p if k.startswith("peca_recusada_ECON_MARKET_NO_FUNDS"))
        r["peca_pulada_sem_caixa"] = sum(ultimo(k) for k in p if k.startswith("mercado_sem_caixa_para_peca"))
        r["sem_comprador_teto"] = sum(ultimo(k) for k in p if k.startswith("sem_comprador_") and k.endswith("_teto"))
        r["sem_comprador_caixa"] = sum(ultimo(k) for k in p if k.startswith("sem_comprador_") and k.endswith("_caixa"))
        r["arbitragem_max"] = max(p.get("arbitragem_lucro", {0: 0}).values())
        # último dia em que o jogador ainda vendeu um recurso e uma peça (cumulativos)
        for chave in ["renda_recursos", "renda_pecas", "fabricadas"]:
            s = p.get(chave, {})
            dias_com = [d for d in range(1, dias + 1) if s.get(d, 0) > s.get(d - 1, 0)]
            r[f"ultimo_dia_{chave}"] = max(dias_com) if dias_com else 0
    return r


def faixa(valores, fmt="{:.0f}"):
    if not valores:
        return "-"
    a, b = min(valores), max(valores)
    return fmt.format(a) if fmt.format(a) == fmt.format(b) else f"{fmt.format(a)} a {fmt.format(b)}"


def agrupar(pastas):
    grupos = defaultdict(list)
    for pasta in pastas:
        for caminho in sorted(glob.glob(os.path.join(pasta, "*.csv"))):
            m = NOME.match(os.path.basename(caminho))
            if not m:
                continue
            dados, fim = carregar(caminho)
            if "state_hash" not in fim:
                print(f"AVISO: {caminho} incompleto", file=sys.stderr)
                continue
            dias = int(m["dias"])
            r = medidas(dados, dias)
            r["hash"] = fim["state_hash"][:12]
            r["semente"] = int(m["semente"])
            grupos[(m["estrategia"], int(m["choque"]), dias, m["braco"])].append(r)
    return grupos


def linha(rotulo, rs, campo, fmt="{:.0f}", sub=None):
    vals = [r[campo] if sub is None else r[campo].get(sub) for r in rs]
    vals = [v for v in vals if v is not None]
    return faixa(vals, fmt)


def imprimir(grupos):
    chaves = sorted(grupos, key=lambda k: (k[0], k[1], k[2], ORDEM.index(k[3]) if k[3] in ORDEM else 99))
    for estrategia, choque, dias in sorted({(k[0], k[1], k[2]) for k in chaves}):
        bracos = [b for b in ORDEM if (estrategia, choque, dias, b) in grupos]
        print(f"\n=== estratégia {estrategia} | choque {choque} | {dias} dias (faixa das sementes) ===")
        campos = []
        if estrategia != "nenhum":
            campos += [
                ("forja: nível dia 5 / 10 / 20 / fim", lambda rs: " / ".join(linha("", rs, "forja_nivel", sub=d) for d in (5, 10, 20, dias))),
                ("coleta: nível dia 10 / 20 / fim", lambda rs: " / ".join(linha("", rs, "coleta_nivel", sub=d) for d in (10, 20, dias))),
                ("horas reais até forja 20 (nº sementes)", lambda rs: faixa([r["marcos_h"]["forja20"] for r in rs if "forja20" in r["marcos_h"]], "{:.1f}") + f" ({sum('forja20' in r['marcos_h'] for r in rs)})"),
                ("horas reais até forja 25 (nº sementes)", lambda rs: faixa([r["marcos_h"]["forja25"] for r in rs if "forja25" in r["marcos_h"]], "{:.1f}") + f" ({sum('forja25' in r['marcos_h'] for r in rs)})"),
                ("horas reais até coleta 20 (nº sementes)", lambda rs: faixa([r["marcos_h"]["coleta20"] for r in rs if "coleta20" in r["marcos_h"]], "{:.1f}") + f" ({sum('coleta20' in r['marcos_h'] for r in rs)})"),
                ("peças fabricadas / vendidas", lambda rs: linha("", rs, "fabricadas") + " / " + linha("", rs, "pecas_vendidas")),
                ("último dia fabricando", lambda rs: linha("", rs, "ultimo_dia_fabricadas")),
                ("metal comprado", lambda rs: linha("", rs, "comprado_metal")),
                ("coletas", lambda rs: linha("", rs, "coletas")),
                ("renda: peças / recursos", lambda rs: linha("", rs, "renda_pecas") + " / " + linha("", rs, "renda_recursos")),
                ("último dia com renda de recursos", lambda rs: linha("", rs, "ultimo_dia_renda_recursos")),
                ("dinheiro do jogador dia 5 / 10 / 20 / fim", lambda rs: " / ".join(linha("", rs, "funds", sub=d) for d in (5, 10, 20, dias))),
                ("peça recusada ou mercado pulado por falta de caixa", lambda rs: linha("", rs, "recusa_peca_sem_caixa") + " / " + linha("", rs, "peca_pulada_sem_caixa")),
                ("sem comprador de recurso: teto / caixa", lambda rs: linha("", rs, "sem_comprador_teto") + " / " + linha("", rs, "sem_comprador_caixa")),
                ("tempo %: andar / esperar", lambda rs: faixa([100.0 * r["min_andar"] / (dias * 1440) for r in rs]) + " / " + faixa([100.0 * r["min_esperar"] / (dias * 1440) for r in rs])),
                ("teto teórico de 1 viagem (preço da 1ª unidade)", lambda rs: linha("", rs, "arbitragem_max")),
            ]
        campos += [
            ("metal nos mercados dia 10 / 20 / fim", lambda rs: " / ".join(faixa([r["metal_mercados"][d] for r in rs]) for d in (10, 20, dias))),
            ("fundição: lotes (todos / depois do dia 10)", lambda rs: linha("", rs, "fundicao_lotes") + " / " + linha("", rs, "fundicao_lotes_depois10")),
            ("caixa mínimo A / B / C", lambda rs: " / ".join(linha("", rs, f"caixa_min_{m}") for m in "ABC")),
            ("dias com mercado < 100 A / B / C (%)", lambda rs: " / ".join(linha("", rs, f"dias_baixo_{m}") for m in "ABC")),
            ("salário dos postos por dia (3 janelas)", lambda rs: " / ".join(linha("", rs, f"salario_postos_{i}") for i in (1, 2, 3) if f"salario_postos_{i}" in rs[0])),
            ("pão nos mercados no fim", lambda rs: linha("", rs, "pao_fim")),
            ("moedas dos moradores no fim", lambda rs: linha("", rs, "moradores_fim")),
            ("comerciantes: moedas / mercadoria vendável", lambda rs: linha("", rs, "comerciantes_moedas") + " / " + linha("", rs, "comerciantes_mercadoria")),
            ("comerciantes: negócios nos últimos 10 dias", lambda rs: linha("", rs, "comerciantes_negocios_fim")),
            ("mortos", lambda rs: linha("", rs, "mortos")),
        ]
        largura = 52
        print(" " * largura + " | ".join(f"{ROTULO.get(b, b)} [{b}]" for b in bracos))
        for rotulo, fn in campos:
            print(f"{rotulo:{largura}s}" + " | ".join(fn(grupos[(estrategia, choque, dias, b)]) for b in bracos))
        print("hashes: " + "; ".join(f"{b} " + "/".join(r["hash"] for r in grupos[(estrategia, choque, dias, b)]) for b in bracos))


if __name__ == "__main__":
    imprimir(agrupar(sys.argv[1:]))
