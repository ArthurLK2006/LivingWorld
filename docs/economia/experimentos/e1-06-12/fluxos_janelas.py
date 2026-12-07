"""E1 (06/12): onde o dinheiro fica preso. Mapa de fluxos de moeda por janela de 30 dias, por par de donos, a partir do CSV longo da bancada
(`day,metric,key,value`; `flow_coins` = moeda movida no dia por `origem>destino:motivo`; `coins` = saldo de cada classe de dono no fim do dia).
Somente leitura; só biblioteca padrão; reaproveita o leitor e as constantes de `../regua-06-12/regua.py`. Uso:

    python3 -I fluxos_janelas.py PASTA RODADA [RODADA ...]     # um bloco por rodada e, no fim, o resumo entre as rodadas

Cada bloco traz: o saldo de cada classe em dias de amostra; por janela (dias 1-30, 31-60, 61-90) a circulação média, a variação do saldo de
cada classe e o RESÍDUO da identidade (variação = entradas - saídas; o aceite do E1 é |resíduo| <= 2); o fluxo LÍQUIDO entre cada par de
classes (o que vai de X a Y menos o que volta de Y a X) e os marcos (caixa de mercado abaixo de 600; locais acima de 25% do dinheiro).
Os limiares 600 e 25% são os da régua (PROPOSTA); aqui só servem para dizer em que dia cada rodada os cruza."""
import importlib.util
import os
import sys
from collections import defaultdict

sys.dont_write_bytecode = True
_regua_py = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "regua-06-12", "regua.py")
if not os.path.exists(_regua_py):
    sys.exit(f"regua.py não encontrado em {_regua_py}: a régua (docs/economia/experimentos/regua-06-12) precisa estar no mesmo checkout.")
_spec = importlib.util.spec_from_file_location("regua", _regua_py)
regua = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(regua)

CLASSES = regua.CLASSES
NOME = {"npc": "moradores", "site": "locais", "market": "mercados", "merchant": "comerciantes"}
AMOSTRAS = [0, 10, 20, 30, 45, 60, 75, 90]
JANELAS = [(1, 30), (31, 60), (61, 90)]


def par_de(chave):
    """`origem>destino:motivo` -> (origem, destino)."""
    origem, destino = chave.split(":")[0].split(">")
    return origem, destino


def somar(fluxos, a, b):
    """Soma de cada fluxo entre os dias a e b: {chave: moedas}."""
    return {chave: sum(int(por_dia.get(d, 0)) for d in range(a, b + 1)) for chave, por_dia in fluxos.items()}


def entradas_saidas(soma):
    entradas, saidas = defaultdict(int), defaultdict(int)
    for chave, total in soma.items():
        origem, destino = par_de(chave)
        saidas[origem] += total
        entradas[destino] += total
    return entradas, saidas


def primeiro_dia(condicao, de, ate):
    return next((d for d in range(de, ate + 1) if condicao(d)), None)


def analisar_rodada(dados):
    ultimo = max(regua.serie(dados, "pop", "alive"))
    saldo = lambda c, d: int(regua.serie(dados, "coins", c)[d])
    fluxos = {chave: por_dia for (metrica, chave), por_dia in dados.items() if metrica == "flow_coins"}
    por_dia_total = {d: sum(int(p.get(d, 0)) for p in fluxos.values()) for d in range(1, ultimo + 1)}
    r = {"ultimo": ultimo, "saldo": {d: {c: saldo(c, d) for c in CLASSES} for d in AMOSTRAS if d <= ultimo}}

    def circulacao(a, b):
        return 100.0 * sum(por_dia_total[d] for d in range(a, b + 1)) / (b - a + 1) / regua.DINHEIRO_TOTAL

    r["circulacao_amostra"] = {d: circulacao(max(1, d - 9), d) for d in AMOSTRAS if 1 <= d <= ultimo}
    r["janelas"] = []
    for a, b in JANELAS:
        if b > ultimo:
            continue
        entradas, saidas = entradas_saidas(somar(fluxos, a, b))
        variacao = {c: saldo(c, b) - saldo(c, a - 1) for c in CLASSES}
        residuo = {c: variacao[c] - (entradas[c] - saidas[c]) for c in CLASSES}
        r["janelas"].append({"a": a, "b": b, "circulacao": circulacao(a, b), "variacao": variacao, "residuo": residuo})
    pares = defaultdict(int)
    for chave, total in somar(fluxos, 1, ultimo).items():
        pares[par_de(chave)] += total
    liquidos = []
    for x in CLASSES:
        for y in CLASSES:
            if x < y:
                liquido = pares[(x, y)] - pares[(y, x)]
                if liquido != 0:
                    liquidos.append((x, y, liquido) if liquido > 0 else (y, x, -liquido))
    r["liquidos"] = sorted(liquidos, key=lambda t: -t[2])
    r["mercado_abaixo_600"] = {m: primeiro_dia(lambda d: int(regua.serie(dados, "market_coins", m)[d]) < regua.MERCADO_MINIMO, regua.MERCADO_DIA_INICIAL, ultimo) for m in "ABC"}
    r["locais_acima_25"] = primeiro_dia(lambda d: 100.0 * saldo("site", d) / regua.DINHEIRO_TOTAL > regua.LOCAIS_MAXIMO_PCT, 0, ultimo)
    r["locais_pct_fim"] = 100.0 * saldo("site", ultimo) / regua.DINHEIRO_TOTAL
    r["maior_residuo"] = max((abs(v) for j in r["janelas"] for v in j["residuo"].values()), default=0)
    return r


def imprimir_bloco(nome, r):
    print(f"== {nome} ({r['ultimo']} dias) ==")
    print("Saldo por classe no fim do dia (moedas) e circulação média dos 10 dias até a amostra (% do dinheiro total por dia):")
    print("  dia " + "".join(f"{NOME[c]:>14}" for c in CLASSES) + "  locais%  circulação%")
    for d, por_classe in r["saldo"].items():
        circ = r["circulacao_amostra"].get(d)
        print(f"  {d:3d} " + "".join(f"{por_classe[c]:>14d}" for c in CLASSES) + f"  {100.0 * por_classe['site'] / regua.DINHEIRO_TOTAL:6.1f}  " + (f"{circ:10.1f}" if circ is not None else "         -"))
    print("Por janela: circulação média; variação do saldo de moradores/locais/mercados/comerciantes; resíduo da identidade (aceite <= 2):")
    for j in r["janelas"]:
        print(f"  dias {j['a']:2d}-{j['b']:2d}: circulação {j['circulacao']:5.1f}%/dia; variação " + "/".join(f"{j['variacao'][c]:+d}" for c in CLASSES) + "; resíduo " + "/".join(f"{j['residuo'][c]:+d}" for c in CLASSES))
    print("Fluxo líquido entre classes (X -> Y = o que vai de X a Y menos o que volta), maiores primeiro:")
    print("  " + "; ".join(f"{NOME[x]} -> {NOME[y]} {n}" for x, y, n in r["liquidos"]))
    marcos = ", ".join(f"{m} dia {d}" if d is not None else f"{m} nunca" for m, d in r["mercado_abaixo_600"].items())
    acima = f"dia {r['locais_acima_25']}" if r["locais_acima_25"] is not None else "nunca"
    print(f"Marcos: caixa abaixo de {regua.MERCADO_MINIMO} pela 1ª vez (a partir do dia {regua.MERCADO_DIA_INICIAL}): {marcos}; locais acima de {regua.LOCAIS_MAXIMO_PCT:.0f}% do dinheiro: {acima}.\n")


def imprimir_resumo(resultados):
    print("== Resumo entre as rodadas ==")
    print("rodada        |  saldo no último dia (moradores/locais/mercados/comerciantes)  | locais% | circulação %/dia por janela (1-30 / 31-60 / 61-90) | maior |resíduo|")
    for nome, r in resultados.items():
        fim = r["saldo"][max(r["saldo"])]
        circ = " / ".join(f"{j['circulacao']:5.1f}" for j in r["janelas"])
        print(f"{nome:13s} | " + "/".join(f"{fim[c]:6d}" for c in CLASSES) + f" | {r['locais_pct_fim']:6.1f}% | {circ} | {r['maior_residuo']}")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    pasta, nomes = sys.argv[1], sys.argv[2:]
    resultados = {}
    for n in nomes:
        dados, _ = regua.carregar(f"{pasta}/{n}.csv")
        resultados[n.replace("_p0_", " ").replace("_k0", "")] = analisar_rodada(dados)
    for n, r in resultados.items():
        imprimir_bloco(n, r)
    if len(resultados) > 1:
        imprimir_resumo(resultados)
