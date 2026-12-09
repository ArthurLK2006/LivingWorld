"""O que acontece a cada 10 dias: caixa dos mercados, metal feito, peças, salário de posto e refeições. Só leitura.

Uso: python3 -I -B por_dezena.py PASTA [PASTA ...]   (CSVs BRACO_estrategia_sN_k0_d40.csv da matriz e dos testes curtos)
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analisar_e45 as base  # noqa: E402  (mesma pasta; reaproveita o leitor dos CSVs)

DEZENAS = [(1, 10), (11, 20), (21, 30), (31, 40)]
GRUPOS = [("coletor", ["V0", "J", "FJ"]), ("ferreiro", ["V0", "J", "AGS", "JAS", "JGS", "JAGS", "FJAGS", "P22"]), ("mercador", ["V0", "F"])]


def faixa(valores, formato="{:.0f}"):
    if not valores:
        return "-"
    a, b = formato.format(min(valores)), formato.format(max(valores))
    return a if a == b else f"{a} a {b}"


def somas(dados, metrica, filtro):
    return [sum(v for (m, k), serie in dados.items() if m == metrica and filtro(k) for d, v in serie.items() if a <= d <= b) for a, b in DEZENAS]


def no_dia(dados, metrica, filtro, dia):
    return sum(serie.get(dia, 0) for (m, k), serie in dados.items() if m == metrica and filtro(k))


def resumo(dados):
    metal = somas(dados, "produced", lambda k: k.endswith("smelt_metal:metal"))
    posto = somas(dados, "flow_coins", lambda k: k == "market>npc:salary")
    pecas = dados.get(("player", "fabricadas"), {})
    refeicoes = {k: somas(dados, "meals", lambda x, k=k: x == k)[3] for (m, k) in dados if m == "meals"}
    total_refeicoes = sum(v for k, v in refeicoes.items() if k.startswith(("free", "paid")))
    moedas = {k: serie.get(40, 0) for (m, k), serie in dados.items() if m == "coins" and k != "flow"}
    sem_caixa = somas(dados, "diag_hours", lambda k: k.endswith("smelt_metal|a_block:MARKET_NO_FUNDS"))
    return {
        "caixa": [no_dia(dados, "market_coins", lambda k: True, d) for d in (1, 10, 20, 30, 40)],
        "metal": metal,
        "travada": sem_caixa,
        "pecas": [pecas.get(b, 0) - pecas.get(a - 1, 0) for a, b in DEZENAS],
        "posto": posto,
        "posto_total": [sum(posto)],
        "moradores_pct": [100.0 * moedas.get("npc", 0) / max(1, sum(moedas.values()))],
        "gratis_com_dinheiro_pct": [100.0 * refeicoes.get("free_could_pay", 0) / max(1, total_refeicoes)],
    }


def main(pastas):
    corridas = {}
    for pasta in pastas:
        for nome in sorted(os.listdir(pasta)):
            m = base.NOME.match(nome)
            if not m or m["choque"] != "0" or m["dias"] != "40":
                continue
            dados, fim = base.carregar(os.path.join(pasta, nome))
            if "state_hash" not in fim:
                continue
            corridas.setdefault((m["estrategia"], m["braco"]), {})[int(m["semente"])] = resumo(dados)
    linhas = [
        ("caixa dos mercados nos dias 1/10/20/30/40", "caixa"),
        ("metal produzido por dezena", "metal"),
        ("horas da fundição travada por mercado sem dinheiro, por dezena", "travada"),
        ("peças fabricadas por dezena", "pecas"),
        ("salário de posto por dezena", "posto"),
        ("salário de posto em 40 dias", "posto_total"),
        ("% das moedas com os moradores no dia 40", "moradores_pct"),
        ("% de refeições grátis de quem tinha dinheiro, dias 31-40", "gratis_com_dinheiro_pct"),
    ]
    for estrategia, bracos in GRUPOS:
        for braco in bracos:
            grupo = corridas.get((estrategia, braco))
            if not grupo:
                continue
            print(f"\n## {estrategia} / {braco} ({len(grupo)} semente(s))")
            for rotulo, chave in linhas:
                colunas = len(next(iter(grupo.values()))[chave])
                print(f"- {rotulo}: " + " | ".join(faixa([r[chave][i] for r in grupo.values()]) for i in range(colunas)))


if __name__ == "__main__":
    main(sys.argv[1:] or ["."])
