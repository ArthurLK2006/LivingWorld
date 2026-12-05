#!/usr/bin/env python3
"""Para onde vai o dinheiro: relê os CSVs já gravados em `saida/` (nenhuma rodada nova da Godot).

Uso: python3 circulacao.py   (de qualquer pasta)
Cenários: R0 = economia de hoje; ABFG = com as quatro regras; s1 = sem o jogador (60 dias);
n6 = com o jogador de teste comprando 6 metais por dia (30 dias). Semente 1.
Colunas lidas: `h_rodando` = horas de produção somadas dos 14 locais (336 horas-local por dia);
`saldos_mercados`, `soma_locais`, `dinheiro_npc`; `folha_locais` + `folha_postos` = salários;
`moedas_npc_buy` = quanto os NPCs gastaram comprando; `stub` = comida provisória gratuita.
"""
import csv
import os

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saida")
CENARIOS = ["alt_R0_s1", "alt_ABFG_s1", "alt_R0_n6", "alt_ABFG_n6"]
HORAS_LOCAL_DIA = 14 * 24


def num(texto):
    try:
        return float(texto)
    except (TypeError, ValueError):
        return 0.0


def main():
    for nome in CENARIOS:
        with open(os.path.join(SAIDA, nome + ".csv"), newline="") as arquivo:
            dias = {int(linha["dia"]): linha for linha in csv.DictReader(arquivo)}
        ultimo = max(dias)

        def mercados(d):
            return sum(num(v) for v in dias[d]["saldos_mercados"].split("/"))

        def estoque_stub_c(d):
            for parte in dias[d]["stub"].split("|"):
                if parte.startswith("C="):
                    return num(parte[2:].split("/")[0])
            return 0.0

        print(f"== {nome} ({ultimo} dias)")
        for d in sorted({1, 10, 30, ultimo}):
            x = dias[d]
            print(f"  fim do dia {d}: mercados={mercados(d):.0f} locais={num(x['soma_locais']):.0f} "
                  f"npcs={num(x['dinheiro_npc']):.0f} mortos={x['mortos']} stub_C={estoque_stub_c(d):.0f}")
        for a, z in ((1, 10), (11, 30), (31, ultimo)):
            if a > ultimo:
                continue
            trecho = [dias[d] for d in range(a, z + 1)]
            n = len(trecho)

            def soma(coluna):
                return sum(num(x[coluna]) for x in trecho)

            print(f"  dias {a}-{z}: produção={100 * soma('h_rodando') / (HORAS_LOCAL_DIA * n):.1f}% das horas; "
                  f"salários/dia={(soma('folha_locais') + soma('folha_postos')) / n:.0f}; "
                  f"compras dos NPCs/dia={soma('moedas_npc_buy') / n:.0f}")
        jogador = os.path.join(SAIDA, nome + "_jogador.csv")
        if os.path.exists(jogador):
            with open(jogador, newline="") as arquivo:
                linhas = list(csv.DictReader(arquivo))
            parada = next((x["parada"] for x in linhas if x["parada"]), "")
            print(f"  jogador: espadas={linhas[-1]['espadas_total']} pagou pelo metal={sum(num(x['pago']) for x in linhas):.0f} "
                  f"primeira parada={parada}")


if __name__ == "__main__":
    main()
