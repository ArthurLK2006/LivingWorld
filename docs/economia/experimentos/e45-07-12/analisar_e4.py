"""E4 (07/12): por que a fundição para e quanto metal chega ao jogador, a partir dos CSVs do jogador roteirizado. Só leitura.

Uso: python3 -I -B analisar_e4.py PASTA [PASTA ...]     (CSVs BRACO_estrategia_sN_kC_dD.csv)
As causas por hora e as contas (`diag_hours`, `diag_margin`, `diag_site`, `diag_trade`) vêm do diagnóstico por local da bancada:
receita/insumos em moedas por hora com equipe; folha, manutenção e ganho em milésimos de moeda.
"""
import csv
import glob
import os
import re
import sys
from collections import defaultdict

NOME = re.compile(r"^(?P<braco>[A-Z0-9]+)_(?P<estrategia>[a-z]+)_s(?P<semente>\d+)_k(?P<choque>[01])_d(?P<dias>\d+)\.csv$")
FUNDICAO = "C:c_work_02:smelt_metal"
JANELAS = [(1, 3), (4, 10), (11, 20), (21, 90)]


def carregar(caminho):
    dados = defaultdict(dict)
    with open(caminho, newline="") as f:
        for linha in csv.reader(f):
            if len(linha) < 4 or linha[0] == "day":
                continue
            dia, metrica, chave, valor = linha[:4]
            try:
                valor = int(valor)
            except ValueError:
                pass
            dados[(metrica, chave)][int(dia)] = valor
    return dados


def soma(dados, metrica, chave, a, b):
    s = dados.get((metrica, chave), {})
    return sum(int(s.get(d, 0)) for d in range(a, b + 1))


def resumo(caminho, dias):
    d = carregar(caminho)
    if ("end", "state_hash") not in d:
        return None
    r = {}
    r["lotes"] = [soma(d, "batches", FUNDICAO, a, min(b, dias)) for a, b in JANELAS if a <= dias]
    causas = defaultdict(lambda: [0] * len(JANELAS))
    for (metrica, chave), s in d.items():
        if metrica == "diag_hours" and chave.startswith(FUNDICAO + "|"):
            causa = chave.split("|", 1)[1]
            for i, (a, b) in enumerate(JANELAS):
                causas[causa][i] += sum(int(v) for dia, v in s.items() if a <= dia <= min(b, dias))
    r["causas"] = causas
    horas = soma(d, "diag_margin", FUNDICAO + "|n", 1, dias) or 1
    r["conta"] = {k: soma(d, "diag_margin", f"{FUNDICAO}|{k}", 1, dias) / horas / (1000.0 if k in ("wages", "upkeep", "gain") else 1.0) for k in ("revenue", "inputs", "gain", "wages", "upkeep")}
    r["caixa"] = [d.get(("diag_site", FUNDICAO + "|balance"), {}).get(x, "-") for x in (1, 3, 10, 20, dias)]
    r["metal"] = [sum(int(d.get(("market_stock", f"{m}:metal"), {}).get(x, 0)) for m in "ABC") for x in (1, 3, 10, 20, dias)]
    r["metal_comprado_jogador"] = d.get(("player", "comprado_metal"), {}).get(dias, 0)
    r["sem_metal"] = d.get(("player", "passos_sem_metal_no_mundo"), {}).get(dias, 0)
    r["forja"] = [d.get(("player", "forja_nivel"), {}).get(x, "-") for x in (10, 20, dias)]
    quem = defaultdict(int)
    for (metrica, chave), s in d.items():
        if metrica == "diag_trade":
            partes = chave.split(":")
            if len(partes) == 4 and partes[1] == "metal":
                quem[f"{partes[3]} {'comprou' if partes[2] == 'buy' else 'vendeu'}"] += sum(int(v) for dia, v in s.items() if dia <= dias)
    r["quem"] = dict(sorted(quem.items()))
    return r


def main(pastas):
    grupos = defaultdict(dict)
    for pasta in pastas:
        for caminho in sorted(glob.glob(os.path.join(pasta, "*.csv"))):
            m = NOME.match(os.path.basename(caminho))
            if m:
                r = resumo(caminho, int(m["dias"]))
                if r:
                    grupos[(m["estrategia"], int(m["choque"]), int(m["dias"]), m["braco"])][int(m["semente"])] = r
    for (estrategia, choque, dias, braco), sementes in sorted(grupos.items()):
        print(f"\n=== {braco} | {estrategia} | choque {choque} | {dias} dias ===")
        for s, r in sorted(sementes.items()):
            print(f" s{s}: lotes por janela {r['lotes']}; caixa do local nos dias 1/3/10/20/fim {r['caixa']}")
            print(f"     conta por hora com equipe: receita {r['conta']['revenue']:.1f} - insumos {r['conta']['inputs']:.1f} = ganho {r['conta']['gain']:.1f}; folha {r['conta']['wages']:.1f}; manutenção {r['conta']['upkeep']:.2f}")
            causas = sorted(r["causas"].items(), key=lambda kv: -sum(kv[1]))
            print("     horas por causa (dias 1-3 / 4-10 / 11-20 / 21-fim): " + "; ".join(f"{c} {'/'.join(str(x) for x in v)}" for c, v in causas[:6]))
            print(f"     metal nos mercados 1/3/10/20/fim {r['metal']}; jogador comprou {r['metal_comprado_jogador']} e ficou sem metal à venda {r['sem_metal']} vezes; forja 10/20/fim {r['forja']}")
            print(f"     metal por dono (unidades): {r['quem']}")


if __name__ == "__main__":
    main(sys.argv[1:])
