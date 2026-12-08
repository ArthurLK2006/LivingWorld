"""O que o jogador vive em 40 dias (20 horas reais): tempo por atividade, ações, dinheiro e habilidade. Só leitura.

Uso: python3 -I -B experiencia.py PASTA [PASTA ...]   (CSVs BRACO_estrategia_sN_k0_d40.csv da matriz e dos testes curtos)
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analisar_e45 as base  # noqa: E402  (mesma pasta; reaproveita o leitor dos CSVs)

BRACOS = [("coletor", ["V0", "J"]), ("ferreiro", ["V0", "J", "JAGS", "P22"]), ("mercador", ["V0", "F"])]
ROTULO = {"V0": "hoje", "F": "reserva", "J": "lenha", "JAGS": "lenha + fundição", "P22": "lenha + fundição + P22"}


def faixa(valores, formato="{:.0f}"):
    if not valores:
        return "—"
    a, b = formato.format(min(valores)), formato.format(max(valores))
    return a if a == b else f"{a} a {b}"


def ultimo(dados, chave, dias):
    serie = dados.get(("player", chave), {})
    return int(serie.get(dias, 0))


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
            corridas.setdefault((m["estrategia"], m["braco"]), {})[int(m["semente"])] = dados
    linhas = [
        ("horas andando", lambda d: base.horas_reais(ultimo(d, "min_andar", 40)), "{:.1f}"),
        ("horas coletando", lambda d: base.horas_reais(ultimo(d, "min_coletar", 40)), "{:.1f}"),
        ("horas fabricando", lambda d: base.horas_reais(ultimo(d, "min_fabricar", 40)), "{:.1f}"),
        ("horas negociando", lambda d: base.horas_reais(ultimo(d, "min_negociar", 40)), "{:.1f}"),
        ("horas esperando", lambda d: base.horas_reais(ultimo(d, "min_esperar", 40)), "{:.1f}"),
        ("coletas feitas", lambda d: ultimo(d, "coletas", 40), "{:.0f}"),
        ("peças fabricadas", lambda d: ultimo(d, "fabricadas", 40), "{:.0f}"),
        ("vendas de mercadoria", lambda d: ultimo(d, "venda_ok", 40), "{:.0f}"),
        ("viagens de comércio", lambda d: ultimo(d, "viagens", 40), "{:.0f}"),
        ("recebeu por recursos", lambda d: ultimo(d, "renda_recursos", 40), "{:.0f}"),
        ("recebeu por peças", lambda d: ultimo(d, "renda_pecas", 40), "{:.0f}"),
        ("recebeu por comércio", lambda d: ultimo(d, "renda_comercio", 40), "{:.0f}"),
        ("encomendas entregues", lambda d: ultimo(d, "encomendas", 40), "{:.0f}"),
        ("recebeu por encomendas", lambda d: ultimo(d, "renda_encomendas", 40), "{:.0f}"),
        ("gastou em metal", lambda d: ultimo(d, "gasto_metal", 40), "{:.0f}"),
        ("gastou em ferramenta", lambda d: ultimo(d, "gasto_tool", 40), "{:.0f}"),
        ("gastou em mercadoria (comércio)", lambda d: ultimo(d, "gasto_comercio", 40), "{:.0f}"),
        ("dinheiro no fim (começa com 100)", lambda d: ultimo(d, "funds", 40), "{:.0f}"),
        ("nível de coleta no fim", lambda d: ultimo(d, "coleta_nivel", 40), "{:.0f}"),
        ("nível de forja no fim", lambda d: ultimo(d, "forja_nivel", 40), "{:.0f}"),
    ]
    for estrategia, bracos in BRACOS:
        presentes = [b for b in bracos if (estrategia, b) in corridas]
        if not presentes:
            continue
        print(f"\n## {estrategia}")
        print("| medida | " + " | ".join(f"{ROTULO.get(b, b)} ({len(corridas[(estrategia, b)])})" for b in presentes) + " |")
        print("|" + "---|" * (len(presentes) + 1))
        for rotulo, medida, formato in linhas:
            if estrategia == "mercador" and rotulo in ("gastou em metal", "gastou em ferramenta"):
                continue  # para o mercador já entram em "gastou em mercadoria (comércio)"
            celulas = [faixa([medida(d) for d in corridas[(estrategia, b)].values()], formato) for b in presentes]
            if all(c == "0" or c == "0.0" for c in celulas):
                continue
            print(f"| {rotulo} | " + " | ".join(celulas) + " |")
    # Até a forja 20: o total vem do minuto exato do marco; o resto é o acumulado no fim daquele dia de jogo.
    ate = [(b, [d for d in corridas[("ferreiro", b)].values() if d.get(("marco", "forja20"))]) for b in ("JAGS", "P22") if ("ferreiro", b) in corridas]
    ate = [(b, g) for b, g in ate if g]
    if ate:
        def minuto(d):
            return next(iter(d[("marco", "forja20")].values()))

        def no_fim(d, chave):
            return ultimo(d, chave, (minuto(d) + 1439) // 1440)

        ativos = ("min_andar", "min_coletar", "min_fabricar", "min_negociar")
        medidas = [
            ("horas até chegar (total)", lambda d: base.horas_reais(minuto(d)), "{:.1f}"),
            ("horas ativas até o fim desse dia", lambda d: base.horas_reais(sum(no_fim(d, k) for k in ativos)), "{:.1f}"),
            ("  das quais andando", lambda d: base.horas_reais(no_fim(d, "min_andar")), "{:.1f}"),
            ("horas esperando até o fim desse dia", lambda d: base.horas_reais(no_fim(d, "min_esperar")), "{:.1f}"),
            ("coletas até o fim desse dia", lambda d: no_fim(d, "coletas"), "{:.0f}"),
            ("moedas no fim desse dia", lambda d: no_fim(d, "funds"), "{:.0f}"),
        ]
        print("\n## ferreiro: até a forja 20 (58 espadas pela fórmula do jogo)")
        print("| medida | " + " | ".join(f"{ROTULO.get(b, b)} ({len(g)})" for b, g in ate) + " |")
        print("|" + "---|" * (len(ate) + 1))
        for rotulo, medida, formato in medidas:
            print(f"| {rotulo} | " + " | ".join(faixa([medida(d) for d in g], formato) for _, g in ate) + " |")
    print("\nEntre parênteses: número de sementes. Habilidades: nada se desbloqueia antes do Profissional (coleta e forja).")


if __name__ == "__main__":
    main(sys.argv[1:] or ["."])
