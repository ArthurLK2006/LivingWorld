"""E0 (06/12): compara o medidor OFICIAL no `main` (`tools/measure_economy --days 60 --seed 1`) com a rodada preservada de 05/12 da
bancada (V0, semente 1; `tests/manual/medir_comida.gd` no ramo `exp-comida-nao-integrar`). Somente leitura; só biblioteca padrão. Uso:

    python3 -I comparar_e0.py CSV_BANCADA CSV_OFICIAL

O CSV oficial traz, antes do cabeçalho, a linha de versão do Godot e uma linha em branco: o leitor pula até a linha que começa por `day,`.
No medidor oficial os 6 comerciantes (NPCs) estão dentro de `money_npc_alive`; na bancada eles têm classe própria (`coins/merchant`),
então a comparação dos moradores soma as duas classes da bancada. Compara só o que os dois medidores têm: dinheiro por classe de dono, o
livro-razão acumulado por motivo (oficial `led_trade` e `led_salary`; bancada, a soma dos fluxos `...:trade` e `...:salary`), locais e postos."""
import csv
import sys
from collections import defaultdict

LIMITE_ACEITE_PCT = 5.0  # delegação, passo 2 da seção 12: reproduzir a seção 2 com diferença <= 5%


def carregar_bancada(caminho):
    """CSV longo `day,metric,key,value` -> {(metrica, chave): {dia: valor inteiro}} (linhas `meta` e `end` não entram)."""
    dados = defaultdict(dict)
    with open(caminho, newline="") as f:
        leitor = csv.reader(f)
        next(leitor)
        for linha in leitor:
            if len(linha) >= 4 and linha[1] not in ("meta", "end"):
                dados[(linha[1], linha[2])][int(linha[0])] = int(linha[3]) if linha[3].lstrip("-").isdigit() else linha[3]
    return dados


def carregar_oficial(caminho):
    """Saída do `tools/measure_economy`: lista de dicionários coluna -> texto, um por dia, a partir do cabeçalho `day,...`."""
    with open(caminho, newline="") as f:
        linhas = list(csv.reader(f))
    inicio = next(i for i, l in enumerate(linhas) if l and l[0] == "day")
    cabecalho = linhas[inicio]
    return [dict(zip(cabecalho, l)) for l in linhas[inicio + 1:] if len(l) == len(cabecalho) and l[0].isdigit()], cabecalho


def pct(a, b):
    return 100.0 * (a - b) / b if b else float("nan")


def main(caminho_bancada, caminho_oficial):
    dados = carregar_bancada(caminho_bancada)
    oficial, cabecalho = carregar_oficial(caminho_oficial)
    por_dia = {int(r["day"]): r for r in oficial}
    ultimo = max(por_dia)

    def banc(metrica, chave, d):
        return int(dados.get((metrica, chave), {}).get(d, 0))

    def moradores_e_comerciantes(d):
        return banc("coins", "npc", d) + banc("coins", "merchant", d)

    print(f"Oficial: {len(oficial)} linhas (dias 0 a {ultimo}); {len(cabecalho)} colunas")
    comparacoes = [
        ("dinheiro dos locais (money_site x coins/site)", lambda d: (int(por_dia[d]["money_site"]), banc("coins", "site", d))),
        ("caixa dos mercados, soma (money_market x coins/market)", lambda d: (int(por_dia[d]["money_market"]), banc("coins", "market", d))),
        ("moradores + comerciantes (money_npc_alive x coins/npc + coins/merchant)", lambda d: (int(por_dia[d]["money_npc_alive"]), moradores_e_comerciantes(d))),
    ]
    print(f"\nComparação dia a dia (todos os dias de 0 a {ultimo}): oficial no main contra a bancada de 05/12 (V0, semente 1)")
    pior_geral = 0
    for nome, f in comparacoes:
        pares = [f(d) for d in range(0, ultimo + 1)]
        pior = max(abs(o - b) for o, b in pares)
        pior_geral = max(pior_geral, pior)
        print(f"  {nome}: iguais em {sum(1 for o, b in pares if o == b)} de {len(pares)} dias; maior diferença absoluta {pior} moedas")

    print("\ndia | moradores+comerciantes: oficial / bancada | locais: oficial / bancada | mercados (soma): oficial / bancada | locais rodando | postos rodando")
    for d in range(0, ultimo + 1, 10):
        r = por_dia[d]
        mercados = sum(banc("market_coins", m, d) for m in "ABC")
        print(f"{d:3d} | {int(r['money_npc_alive']):6d} / {moradores_e_comerciantes(d):6d} | {int(r['money_site']):5d} / {banc('coins', 'site', d):5d} | "
              f"{int(r['money_market']):5d} / {mercados:5d} | {r['sites_running']:>2}/{r['sites']} | {r['posts_running']:>2}/{r['posts']}")

    fim = por_dia[ultimo]
    fluxo = {"trade": 0, "salary": 0}
    for (metrica, chave), por in dados.items():
        if metrica == "flow_coins":
            fluxo[chave.split(":")[1]] += sum(int(v) for v in por.values())
    print(f"\nLivro-razão acumulado até o dia {ultimo} (oficial led_* x soma dos fluxos da bancada por motivo):")
    for motivo in ("trade", "salary"):
        o = int(fim["led_" + motivo])
        print(f"  {motivo}: oficial {o}, bancada {fluxo[motivo]}, diferença {o - fluxo[motivo]:+d}")

    print(f"\nConferências de aceite (diferença <= {LIMITE_ACEITE_PCT:.0f}%):")
    ok_mercados = abs(pct(int(por_dia[10]["money_market"]), sum(banc("market_coins", m, 10) for m in "ABC"))) <= LIMITE_ACEITE_PCT
    ok_moradores = abs(pct(int(fim["money_npc_alive"]), moradores_e_comerciantes(ultimo))) <= LIMITE_ACEITE_PCT
    print(f"  caixa dos mercados no dia 10 (soma) dentro do limite: {ok_mercados}")
    print(f"  dinheiro dos moradores no dia {ultimo} dentro do limite (comerciantes somados dos dois lados): {ok_moradores}")
    print(f"  locais rodando no dia {ultimo}: {fim['sites_running']} de {fim['sites']} (esperado 0); postos rodando: {fim['posts_running']} de {fim['posts']}")
    print(f"  conservação em todos os dias: money_ok={all(r['money_ok'] == '1' for r in oficial)}, goods_ok={all(r['goods_ok'] == '1' for r in oficial)}, "
          f"problems=0: {all(r['problems'] == '0' for r in oficial)}, total={sorted(set(r['money_total'] for r in oficial))}, "
          f"mortos no fim={fim['dead']}, vivos={fim['alive']}")
    print(f"  maior diferença absoluta em qualquer classe e dia: {pior_geral} moedas")
    return ok_mercados and ok_moradores and pior_geral == 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    sys.exit(0 if main(sys.argv[1], sys.argv[2]) else 1)
