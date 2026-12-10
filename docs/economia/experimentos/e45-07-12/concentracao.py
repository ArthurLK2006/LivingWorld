"""Moeda por categoria (dias 0, 30, 60, 90) nos CSVs preservados do E1/E2/E2b/E2c. Só leitura; só biblioteca padrão."""

import csv
import glob
import os
import sys

# Pasta com os CSVs preservados das rodadas E1/E2 (não vão para o repositório): informe em LW_TRAB.
BASE = os.environ.get("LW_TRAB", ".")
FONTES = {
    "V0": f"{BASE}/e1/saida/V0_p0_s*_k0.csv",
    "V3": f"{BASE}/e1/saida/V3_p0_s*_k0.csv",
    "E0K": f"{BASE}/e2/juntos/E0K_p0_s*_k0.csv",
    "E0F": f"{BASE}/e2/juntos/E0F_p0_s*_k0.csv",
    "E3N": f"{BASE}/e2/juntos/E3N_p0_s*_k0.csv",
    "E3K": f"{BASE}/e2/juntos/E3K_p0_s*_k0.csv",
    "E3L": f"{BASE}/e2l/saida/E3L_p0_s*_k0.csv",
    "V3K": f"{BASE}/e2c/saida/V3K_p0_s*_k0.csv",
}
CATS = ["npc", "merchant", "site", "market"]
DIAS = [0, 30, 60, 90]


def ler(caminho):
    moeda = {}
    estado = ""
    with open(caminho, newline="") as f:
        for linha in csv.reader(f):
            if len(linha) < 4:
                continue
            dia, metrica, chave, valor = linha[:4]
            if metrica == "coins":
                moeda.setdefault(int(dia), {})[chave] = int(valor)
            elif metrica == "end" and chave == "state_hash":
                estado = valor
    return moeda, estado


def faixa(valores):
    a, b = min(valores), max(valores)
    return f"{a}" if a == b else f"{a} a {b}"


def faixa_pct(valores, total):
    a, b = 100.0 * min(valores) / total, 100.0 * max(valores) / total
    return f"{a:.1f}%" if round(a, 1) == round(b, 1) else f"{a:.1f}% a {b:.1f}%"


def main():
    for nome, padrao in FONTES.items():
        arquivos = sorted(glob.glob(padrao))
        rodadas = [ler(a) for a in arquivos]
        print(f"== {nome}: {len(arquivos)} sementes")
        for dia in DIAS:
            totais = [sum(r[0][dia].values()) for r in rodadas if dia in r[0]]
            if not totais:
                continue
            total = totais[0]
            assert all(t == total for t in totais), (nome, dia, totais)
            partes = []
            for c in CATS:
                v = [r[0][dia].get(c, 0) for r in rodadas]
                partes.append(f"{c} {faixa(v)} ({faixa_pct(v, total)})")
            outros = [sum(v for k, v in r[0][dia].items() if k not in CATS) for r in rodadas]
            gente = [r[0][dia].get("npc", 0) + r[0][dia].get("merchant", 0) for r in rodadas]
            print(f"  dia {dia:2d} total {total}: " + "; ".join(partes) + f"; outros {faixa(outros)}; pessoas(npc+merchant) {faixa_pct(gente, total)}")


if __name__ == "__main__":
    main()
