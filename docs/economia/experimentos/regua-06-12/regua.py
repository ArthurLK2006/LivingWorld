"""Régua da economia sustentável: calcula os itens mensuráveis a partir do CSV longo da bancada de 05/12
(`day,metric,key,value`; ramo `exp-comida-nao-integrar`, `tests/manual/medir_comida.gd`).

Somente leitura: nada do jogo é alterado e nada é simulado. Uso:

    python3 -I regua.py PASTA RODADA [RODADA ...]        # matriz de veredito (RODADA = nome do CSV sem ".csv")
    python3 -I regua.py --fluxos PASTA RODADA            # mapa de fluxos de moeda por par de donos + identidade por classe
    python3 -I regua.py --autoteste                      # controle do instrumento: 1 mundo artificial que passa e 12 defeitos que reprovam

Um nome terminado em `_rep` é a repetição da rodada de mesmo prefixo (só confere o determinismo).
O `--autoteste` não lê arquivo nenhum e sai com código 0 só se o instrumento acertar todas as verificações. O mundo artificial dele
existe apenas para provar que a régua sabe ler "passou": não é solução, não é referência de calibragem e nunca vai para o jogo.
As rodadas preservadas saem do ramo remoto, por exemplo:
    git show origin/exp-comida-nao-integrar:docs/economia/experimentos/comida-05-12/saida/V3_p0_s1_k0.csv > PASTA/V3_p0_s1_k0.csv

Os limiares abaixo são PROPOSTA (docs/economia/REGUA_ECONOMIA_SUSTENTAVEL_06-12.md); Arthur valida. Quando o medidor oficial
(`tools/measure_economy`) ganhar as colunas novas, um leitor do CSV dele entra no lugar de `carregar`."""
import copy
import csv
import sys
from collections import defaultdict

# --- Limiares [PROPOSTA] --------------------------------------------------------------------------------------------
DINHEIRO_TOTAL = 21520              # conservado: criado só em `game_start`
CAPITAL_INICIAL_LOCAIS = 2800       # 14 locais x 200
CAIXA_INICIAL_COMERCIANTES = 1800   # 6 comerciantes x 300
MERCADO_MINIMO = 600                # item 2: 20% do caixa inicial (3.000), do dia 10 em diante
MERCADO_DIA_INICIAL = 10
PARADA_MAXIMA_DIAS = 7              # item 5 (P29b, proposta de 04/12)
POSTOS_SEM_FUNDO_MAXIMO_PCT = 5.0   # item 3: horas-posto sem pagamento
FUNDICAO_DIAS_MINIMO_PCT = 50.0     # item 6: dias com lote de metal
CIRCULACAO_MINIMA_PCT = 10.0        # item 7: a calibrar no E1
DERIVA_MAXIMA = 0.05                # item 8: variação de uma classe em 30 dias, fração do dinheiro total
LOCAIS_MAXIMO_PCT = 25.0            # item 8: a calibrar no E1
REFEICOES_PAGAS_MINIMO_PCT = 90.0   # item 9: só vale sem o FoodStub
JANELA = 30                         # dias finais usados nos itens 3, 6, 7, 8 e 9
HORAS_POSTO_DIA = 144               # 6 postos x 24 h
CLASSES = ["npc", "site", "market", "merchant"]


def carregar(caminho):
    dados = defaultdict(dict)  # (metrica, chave) -> {dia: valor}
    meta = {}
    with open(caminho, newline="") as f:
        leitor = csv.reader(f)
        next(leitor)
        for linha in leitor:
            if len(linha) < 4:
                continue
            dia, metrica, chave, valor = linha[:4]
            if metrica in ("meta", "end"):
                meta[(metrica, chave)] = valor
                continue
            try:
                v = int(valor)
            except ValueError:
                v = valor
            dados[(metrica, chave)][int(dia)] = v
    return dados, meta


def serie(dados, metrica, chave):
    return dados.get((metrica, chave), {})


def maior_sequencia_zero(valores_por_dia, primeiro, ultimo):
    maior = 0
    atual = 0
    for d in range(primeiro, ultimo + 1):
        if int(valores_por_dia.get(d, 0)) == 0:
            atual += 1
            maior = max(maior, atual)
        else:
            atual = 0
    return maior


def analisar(caminho):
    dados, meta = carregar(caminho)
    return analisar_dados(dados, meta)


def analisar_dados(dados, meta):
    ultimo = max(serie(dados, "pop", "alive"))
    primeiro_janela = ultimo - JANELA + 1
    r = {}
    r["vivos"] = serie(dados, "pop", "alive")[ultimo]
    r["mortos"] = serie(dados, "pop", "dead")[ultimo]
    r["conservacao"] = all(
        serie(dados, "conservation", "money_ok").get(d, 0) == 1
        and serie(dados, "conservation", "goods_ok").get(d, 0) == 1
        and serie(dados, "conservation", "unexplained").get(d, 0) == 0
        for d in range(0, ultimo + 1)
    )
    r["hash"] = meta.get(("end", "state_hash"), "?")[:12]

    # Item 2: caixa de cada mercado (nível a partir do dia 10 e inclinação dos últimos 30 dias)
    r["mercado_min"], r["mercado_fim"], r["mercado_inclinacao"] = {}, {}, {}
    for m in "ABC":
        s = serie(dados, "market_coins", m)
        r["mercado_min"][m] = min(s[d] for d in range(MERCADO_DIA_INICIAL, ultimo + 1))
        r["mercado_fim"][m] = s[ultimo]
        r["mercado_inclinacao"][m] = (s[ultimo] - s[ultimo - JANELA]) / float(JANELA)
    r["item2_ok"] = all(r["mercado_min"][m] >= MERCADO_MINIMO and r["mercado_inclinacao"][m] >= 0 for m in "ABC")

    # Item 5: locais parados mais de 7 dias seguidos (a partir do dia 1)
    locais = sorted(k for (m, k) in dados if m == "batches")
    dias_com_lote = 0
    parados = 0
    for k in locais:
        s = serie(dados, "batches", k)
        if maior_sequencia_zero(s, 1, ultimo) > PARADA_MAXIMA_DIAS:
            parados += 1
        dias_com_lote += sum(1 for d in range(1, ultimo + 1) if int(s.get(d, 0)) > 0)
    r["locais_total"] = len(locais)
    r["locais_parados"] = parados
    r["locais_dias_com_lote_pct"] = 100.0 * dias_com_lote / (len(locais) * ultimo)

    # Item 6: fundição com pelo menos 1 lote em cada dia da janela
    fundicoes = [k for k in locais if k.endswith("smelt_metal")]
    dias_fundicao = sum(1 for k in fundicoes for d in range(primeiro_janela, ultimo + 1) if int(serie(dados, "batches", k).get(d, 0)) > 0)
    r["fundicao_dias_pct"] = 100.0 * dias_fundicao / JANELA

    # Item 7: circulação = soma dos fluxos de moeda do dia (salários e trocas) / dinheiro total, média da janela
    chaves_fluxo = [k for (m, k) in dados if m == "flow_coins"]

    def circulacao(d0, d1):
        total = sum(int(serie(dados, "flow_coins", k).get(d, 0)) for d in range(d0, d1 + 1) for k in chaves_fluxo)
        return 100.0 * total / (d1 - d0 + 1) / DINHEIRO_TOTAL

    r["circulacao_inicio"] = circulacao(1, 10)
    r["circulacao_fim"] = circulacao(primeiro_janela, ultimo)

    def media(metrica, chave, d0, d1):
        s = serie(dados, metrica, chave)
        return sum(int(s.get(d, 0)) for d in range(d0, d1 + 1)) / float(d1 - d0 + 1)

    # Item 9: refeições pagas na janela
    tipos = ["paid_now", "paid_inventory", "free_no_money", "free_could_pay", "free_no_stock", "free_other", "buy_failed"]
    por_tipo = {t: media("meals", t, primeiro_janela, ultimo) for t in tipos}
    soma = sum(por_tipo.values())
    r["refeicoes_pagas_pct"] = 100.0 * (por_tipo["paid_now"] + por_tipo["paid_inventory"]) / soma if soma else 0.0

    # Item 8: dinheiro por classe de dono, deriva em 30 dias e parte dos locais
    r["dinheiro"] = {c: serie(dados, "coins", c)[ultimo] for c in CLASSES}
    r["locais_pct_do_mundo"] = 100.0 * r["dinheiro"]["site"] / DINHEIRO_TOTAL
    deriva = {c: (serie(dados, "coins", c)[ultimo] - serie(dados, "coins", c)[ultimo - JANELA]) / DINHEIRO_TOTAL for c in CLASSES}
    r["deriva_max_pct"] = 100.0 * max(abs(v) for v in deriva.values())
    r["deriva_ok"] = all(abs(v) <= DERIVA_MAXIMA for v in deriva.values())

    # Item 3: horas-posto sem fundo (média da janela, % das 144 horas-posto do dia)
    r["postos_sem_fundo_pct"] = 100.0 * media("stopped_hours", "post:NO_FUNDS", primeiro_janela, ultimo) / HORAS_POSTO_DIA

    # Item 4: variação do caixa dos comerciantes (parte pode ser mercadoria ainda não vendida)
    r["comerciantes_delta"] = r["dinheiro"]["merchant"] - CAIXA_INICIAL_COMERCIANTES
    return r


def veredito(r):
    """Itens mensuráveis com as rodadas preservadas (o item 10, do jogador, exige o jogador-robô)."""
    return [
        ("1 Integridade (conservação, 0 mortes)", r["conservacao"] and r["mortos"] == 0),
        ("2 Mercados (>= 600 do dia 10, inclinação >= 0)", r["item2_ok"]),
        ("3 Postos pagos (>= 95% das horas)", r["postos_sem_fundo_pct"] <= POSTOS_SEM_FUNDO_MAXIMO_PCT),
        ("4 Comerciantes (caixa não cai)", r["comerciantes_delta"] >= 0),
        ("5 Locais (nenhum parado > 7 dias)", r["locais_parados"] == 0),
        ("6 Fundição (lote em >= 50% dos dias)", r["fundicao_dias_pct"] >= FUNDICAO_DIAS_MINIMO_PCT),
        ("7 Circulação (>= 10%/dia, últimos 30 dias)", r["circulacao_fim"] >= CIRCULACAO_MINIMA_PCT),
        ("8 Dinheiro parado (deriva <= 5%, locais <= 25%)", r["deriva_ok"] and r["locais_pct_do_mundo"] <= LOCAIS_MAXIMO_PCT),
        ("9 Refeições pagas (>= 90%)", r["refeicoes_pagas_pct"] >= REFEICOES_PAGAS_MINIMO_PCT),
    ]


def linha_de_medidas(r):
    mercados = lambda chave: "/".join(str(r[chave][m]) for m in "ABC")
    inclinacao = "/".join(f"{r['mercado_inclinacao'][m]:+.0f}" for m in "ABC")
    return (f"mercado A/B/C mínimo {mercados('mercado_min')}, fim {mercados('mercado_fim')}, inclinação/dia {inclinacao}; "
            f"locais parados {r['locais_parados']}/{r['locais_total']} (lote em {r['locais_dias_com_lote_pct']:.0f}% dos dias-local); "
            f"circulação {r['circulacao_inicio']:.1f}% -> {r['circulacao_fim']:.1f}%; fundição {r['fundicao_dias_pct']:.0f}%; "
            f"refeições pagas {r['refeicoes_pagas_pct']:.0f}%; postos sem fundo {r['postos_sem_fundo_pct']:.0f}%; "
            f"comerciantes {r['comerciantes_delta']:+d}; locais {r['locais_pct_do_mundo']:.0f}% do dinheiro; deriva máx. {r['deriva_max_pct']:.1f}%; "
            f"moradores {r['dinheiro']['npc']}")


def imprimir_matriz(pasta, nomes):
    resultados = {n: analisar(f"{pasta}/{n}.csv") for n in nomes}
    ordem = [n for n in nomes if not n.endswith("_rep")]
    rotulo = lambda n: n.replace("_p0_", " ").replace("_k0", "")
    print(("Item da régua".ljust(50) + "".join(rotulo(n).ljust(10) for n in ordem)).rstrip())
    itens = [v[0] for v in veredito(resultados[ordem[0]])]
    for i, item in enumerate(itens):
        print((item.ljust(50) + "".join(("ok" if veredito(resultados[n])[i][1] else "FALHA").ljust(10) for n in ordem)).rstrip())
    print(("Reprovados".ljust(50) + "".join(str(sum(1 for _, ok in veredito(resultados[n]) if not ok)).ljust(10) for n in ordem)).rstrip())
    print("\nMedidas por rodada:")
    for n in ordem:
        print(f"  {n}: {linha_de_medidas(resultados[n])}")
    h0 = resultados.get("V0_p0_s1_k0", {}).get("hash")
    hr = resultados.get("V0_p0_s1_k0_rep", {}).get("hash")
    if h0 and hr:
        print(f"\nDeterminismo V0 s1: original {h0} / repetição {hr} -> {'idêntico' if h0 == hr else 'DIFERENTE'}")


def somar_fluxos(dados):
    """Soma, em todos os dias, de cada fluxo de moeda (chave `origem>destino:motivo`)."""
    soma = defaultdict(int)
    for (metrica, chave), por_dia in dados.items():
        if metrica == "flow_coins":
            soma[chave] = sum(int(v) for v in por_dia.values())
    return soma


def identidade_por_classe(dados, soma, ultimo):
    """Por classe de dono: (entradas, saídas, variação do saldo, resíduo), com resíduo = variação - (entradas - saídas)."""
    por_classe = {}
    for c in CLASSES:
        entradas = sum(v for k, v in soma.items() if k.split(">")[1].split(":")[0] == c)
        saidas = sum(v for k, v in soma.items() if k.split(">")[0] == c)
        variacao = serie(dados, "coins", c)[ultimo] - serie(dados, "coins", c)[0]
        por_classe[c] = (entradas, saidas, variacao, variacao - (entradas - saidas))
    return por_classe


def imprimir_fluxos(pasta, nome):
    """Mapa de fluxos de moeda (soma em todos os dias) e identidade por classe: variação do saldo = entradas - saídas."""
    dados, _ = carregar(f"{pasta}/{nome}.csv")
    ultimo = max(serie(dados, "pop", "alive"))
    soma = somar_fluxos(dados)
    print(f"Fluxos de moeda de {nome}, dias 1 a {ultimo} (origem>destino:motivo):")
    for chave in sorted(soma):
        print(f"  {chave:28s} {soma[chave]:>8d}")
    print("\nIdentidade por classe (saldo no fim - saldo no início = entradas - saídas):")
    for c, (entradas, saidas, variacao, residuo) in identidade_por_classe(dados, soma, ultimo).items():
        print(f"  {c:9s} entradas {entradas:>7d}  saídas {saidas:>7d}  entradas-saídas {entradas - saidas:>+7d}  variação do saldo {variacao:>+7d}  resíduo {residuo:>+d}")


# --- Controle do instrumento: um mundo artificial que passa e defeitos que reprovam ------------------------------------------
# Tudo desta seção é ARTIFICIAL. Serve só para provar que a régua sabe ler "passou" e que cada item reprova pelo motivo certo.
# Nunca é solução, nem referência de calibragem, nem vai para o jogo. Os números foram escolhidos à mão.

LOCAIS_SINTETICOS = [
    "A:a_work_01:grow_grain", "A:a_work_02:grow_grain", "A:a_work_03:cut_wood", "A:a_work_04:mill_flour", "A:a_work_05:saw_plank",
    "B:b_work_01:grow_grain", "B:b_work_02:grow_grain", "B:b_work_03:cut_wood", "B:b_work_04:bake_bread", "B:b_work_05:weave_fabric",
    "B:b_work_06:shear_wool", "C:c_work_01:mine_ore", "C:c_work_02:smelt_metal", "C:c_work_03:forge_tool",
]
CAIXA_SINTETICO = {"npc": 7920, "site": 2800, "market": 9000, "merchant": 1800}  # soma 21.520, como no início do jogo
# Moeda por dia em ciclo fechado: cada classe paga exatamente o que recebe (3.480 por dia = 16,2% do dinheiro total).
FLUXOS_SINTETICOS = {
    "npc>market:trade": 1120, "market>npc:salary": 720, "market>site:trade": 700, "site>market:trade": 300,
    "site>npc:salary": 400, "market>merchant:trade": 120, "merchant>market:trade": 120,
}
REFEICOES_SINTETICAS = {"paid_now": 250, "paid_inventory": 150, "free_no_money": 0, "free_could_pay": 0, "free_no_stock": 0,
                        "free_other": 0, "buy_failed": 0}


def mundo_sintetico(dias=90):
    """Mundo artificial e estacionário (controle positivo): devolve (dados, meta) no formato de `carregar`."""
    dados = defaultdict(dict)

    def fixar(metrica, chave, valor, primeiro_dia=0):
        for d in range(primeiro_dia, dias + 1):
            dados[(metrica, chave)][d] = valor(d) if callable(valor) else valor

    fixar("pop", "alive", 138)
    fixar("pop", "dead", 0)
    fixar("conservation", "money_ok", 1)
    fixar("conservation", "goods_ok", 1)
    fixar("conservation", "unexplained", 0)
    for classe, caixa in CAIXA_SINTETICO.items():
        fixar("coins", classe, caixa)
    for m in "ABC":
        fixar("market_coins", m, 3000)
    for i, local in enumerate(LOCAIS_SINTETICOS):
        fixar("batches", local, lambda d, i=i: 1 if (d + i) % 7 < 5 else 0, 1)  # 5 dias de lote e 2 de folga, em semanas defasadas
    for chave, moeda in FLUXOS_SINTETICOS.items():
        fixar("flow_coins", chave, moeda, 1)
    for tipo, quantas in REFEICOES_SINTETICAS.items():
        fixar("meals", tipo, quantas, 1)
    fixar("stopped_hours", "post:NO_FUNDS", 4, 1)  # 4 de 144 horas-posto por dia (2,8%), dentro do limite de 5%
    return dados, {("end", "state_hash"): "sintetico"}


# Cada defeito mexe só nas séries que o seu item lê (não são mundos consistentes); o dia 90 é o último e a janela vai de 61 a 90.
def _conservacao_quebrada(dados):
    dados[("conservation", "money_ok")][45] = 0


def _morador_morto(dados):
    dados[("pop", "alive")][90] = 137
    dados[("pop", "dead")][90] = 1


def _mercado_zerado(dados):  # B fica com 500 do dia 40 em diante e o resto vai para A: o total dos mercados não muda
    for d in range(40, 91):
        dados[("market_coins", "B")][d] = 500
        dados[("market_coins", "A")][d] = 5500


def _mercado_em_queda(dados):  # C perde 10 por dia nos últimos 30 dias (segue bem acima de 600) e A recebe
    for d in range(61, 91):
        dados[("market_coins", "C")][d] = 3000 - 10 * (d - 60)
        dados[("market_coins", "A")][d] = 3000 + 10 * (d - 60)


def _postos_sem_fundo(dados):  # 40 de 144 horas-posto por dia (28%) nos últimos 30 dias
    for d in range(61, 91):
        dados[("stopped_hours", "post:NO_FUNDS")][d] = 40


def _comerciantes_perdem(dados):  # 300 saem do caixa deles para os moradores no dia 30; a deriva da janela continua 0
    for d in range(30, 91):
        dados[("coins", "merchant")][d] = 1500
        dados[("coins", "npc")][d] = 8220


def _local_parado(dados):  # um local fica 11 dias sem lote (o limite é 7)
    for d in range(20, 31):
        dados[("batches", "A:a_work_03:cut_wood")][d] = 0


def _fundicao_rara(dados):  # a fundição trabalha 1 dia em 3 na janela: nunca para mais de 2 dias seguidos, mas fica em 33% (< 50%)
    for d in range(61, 91):
        dados[("batches", "C:c_work_02:smelt_metal")][d] = 1 if d % 3 == 0 else 0


def _circulacao_baixa(dados):  # nos últimos 30 dias circula um quinto: 3.480 por dia viram 696 (3,2%)
    for (metrica, _), por_dia in dados.items():
        if metrica == "flow_coins":
            for d in range(61, 91):
                por_dia[d] = por_dia[d] // 5


def _locais_empocam(dados):  # 3.200 passam dos moradores aos locais no dia 20 e ficam lá: 27,9% do mundo, deriva da janela 0
    for d in range(20, 91):
        dados[("coins", "site")][d] = 6000
        dados[("coins", "npc")][d] = 4720


def _deriva_na_janela(dados):  # nos últimos 30 dias 1.500 (7,0%) saem dos moradores para o mercado A; os locais seguem em 13%
    for d in range(61, 91):
        dados[("coins", "npc")][d] = 7920 - 50 * (d - 60)
        dados[("coins", "market")][d] = 9000 + 50 * (d - 60)
        dados[("market_coins", "A")][d] = 3000 + 50 * (d - 60)


def _refeicoes_gratis(dados):  # nos últimos 30 dias 100 refeições por dia saem de graça havendo dinheiro para pagar (pagas: 80%)
    for d in range(61, 91):
        dados[("meals", "free_could_pay")][d] = 100


# (descrição, item que deve reprovar, função que insere o defeito)
MUTACOES = [
    ("1a conservação quebrada num dia", 1, _conservacao_quebrada),
    ("1b um morador morto", 1, _morador_morto),
    ("2a mercado B com 500 do dia 40 em diante", 2, _mercado_zerado),
    ("2b mercado C perdendo 10 por dia no fim", 2, _mercado_em_queda),
    ("3 postos sem fundo em 28% das horas", 3, _postos_sem_fundo),
    ("4 comerciantes perdem 300", 4, _comerciantes_perdem),
    ("5 um local 11 dias parado", 5, _local_parado),
    ("6 fundição com lote em 33% dos dias", 6, _fundicao_rara),
    ("7 circulação de 3,2% ao dia no fim", 7, _circulacao_baixa),
    ("8a locais com 28% do dinheiro", 8, _locais_empocam),
    ("8b classe derivando 7% em 30 dias", 8, _deriva_na_janela),
    ("9 refeições pagas em 80%", 9, _refeicoes_gratis),
]


def autoteste():
    """Controle do instrumento. Positivo: o mundo artificial deve passar nos 9 itens e fechar a identidade de fluxos. Negativos: cada
    defeito inserido deve reprovar o seu item e só ele. Imprime a tabela e devolve True se todas as verificações acertaram."""
    dados, meta = mundo_sintetico()
    ultimo = max(serie(dados, "pop", "alive"))
    r = analisar_dados(dados, meta)
    itens = veredito(r)
    residuos = [res for (_, _, _, res) in identidade_por_classe(dados, somar_fluxos(dados), ultimo).values()]
    linhas = [
        ("controle positivo: itens que leem ok", "9 de 9", f"{sum(1 for _, ok in itens if ok)} de {len(itens)}", all(ok for _, ok in itens)),
        ("controle positivo: resíduo dos fluxos por classe", "0/0/0/0", "/".join(str(x) for x in residuos), all(x == 0 for x in residuos)),
    ]
    for descricao, item, inserir in MUTACOES:
        mundo = copy.deepcopy(dados)
        inserir(mundo)
        reprovados = [i + 1 for i, (_, ok) in enumerate(veredito(analisar_dados(mundo, meta))) if not ok]
        linhas.append((f"defeito {descricao}", f"reprova só o {item}", "reprova " + (",".join(map(str, reprovados)) or "nenhum"),
                       reprovados == [item]))
    print("Controle do instrumento (mundo ARTIFICIAL: não é solução, nem calibragem, nem vai para o jogo)")
    print(f"  medidas do controle positivo: {linha_de_medidas(r)}\n")
    print("Verificação".ljust(52) + "esperado".ljust(22) + "obtido".ljust(22) + "resultado")
    for descricao, esperado, obtido, certo in linhas:
        print(descricao.ljust(52) + esperado.ljust(22) + obtido.ljust(22) + ("certo" if certo else "ERRADO"))
    erros = sum(1 for linha in linhas if not linha[3])
    print(f"\n{len(linhas) - erros} de {len(linhas)} verificações certas" + (f"; {erros} ERRADAS: não confie na régua até corrigir" if erros else ""))
    return erros == 0


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["--autoteste"]:
        sys.exit(0 if autoteste() else 1)
    elif len(args) >= 3 and args[0] == "--fluxos":
        imprimir_fluxos(args[1], args[2])
    elif len(args) >= 2:
        imprimir_matriz(args[0], args[1:])
    else:
        print(__doc__)
        sys.exit(2)
