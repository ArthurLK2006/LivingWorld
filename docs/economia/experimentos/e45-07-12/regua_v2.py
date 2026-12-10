"""Régua evoluída da economia (aprovada por Arthur em 07/12/2026, com os ajustes dele). Lê os CSVs longos da bancada
(`day,metric,key,value`) e responde, por rodada, os critérios obrigatórios e os diagnósticos. Os 9 itens antigos
continuam calculados, para comparação histórica, pela régua de 06/12 (`../regua-06-12/regua.py`).

Somente leitura: nada é simulado nem alterado. Uso:

    python3 -I -B regua_v2.py PASTA [PASTA2 ...]    # todos os CSVs das pastas, por braço, estratégia e choque
    python3 -I -B regua_v2.py --autoteste           # controle do instrumento: um mundo artificial e seus defeitos

Nomes aceitos: `BRACO_p0_sN_kC.csv` (bancada sem jogador) e `BRACO_ESTRATEGIA_sN_kC_dD.csv` (bancada com o jogador
roteirizado; `nenhum` = sem jogador). Sufixo `_rep` = repetição, só para conferir determinismo.
Variáveis opcionais: REGUA_DIR (pasta da régua antiga) e DADOS_DIR (`data/economy` com os alvos e as receitas).

TODOS os limites abaixo são HIPÓTESE. Não se ajusta limite para um arranjo passar; mudar um limite é decisão registrada.
Esta régua é diagnóstico: não bloqueia PR nem versão.

Histórico (07/12/2026; as mudanças foram feitas DEPOIS de ver parte dos dados, por isso ficam registradas):
- O4 deixou de exigir lote novo de bem que nunca faltou (regra de Arthur: parado sem demanda não é problema).
- Depois de revisão independente: O1 reprova problemas do mundo e da bancada; O4 não aceita viver de estoque que sobrou;
  O5 passou a contar DIAS com venda travada por caixa (antes contava mercado pulado como venda travada: único ponto que
  afrouxa) e vira "n/m" sem jogador, com pouca amostra ou quando o jogador parou de vender; O7 não aceita troca simbólica
  como operar; O8 exige lote na maioria dos dias de falta; refeição grátis sem dado é "n/m" e conta a rodada inteira.
Limites conhecidos: O7 soma os 6 comerciantes (não vê quebra individual) e obrigações = 0 (o jogo não tem dívida);
O8 não mede se o volume produzido basta.
"""
import copy
import json
import os
import re
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
REGUA_DIR = Path(os.environ.get("REGUA_DIR") or AQUI.parent / "regua-06-12")
DADOS_DIR = Path(os.environ.get("DADOS_DIR") or (AQUI.parents[3] / "data" / "economy"))
sys.path.insert(0, str(REGUA_DIR))
import regua  # noqa: E402  (a régua de 06/12, para os itens antigos e a leitura do CSV)

# --- Limites [HIPÓTESE] -----------------------------------------------------------------------------------------------
FRACAO_DO_ALVO = 0.5            # "precisa" = estoque somado dos 3 mercados abaixo de 50% do alvo
RECUPERA_PRAZO = 30             # O4: dias depois do choque em que o estoque atingido já precisa estar de volta
SUSTENTA_JANELA_MIN = 10        # O4: dias além do prazo para poder dizer "sustentável"
SUSTENTA_PCT = 90.0             # O4: % dos dias da janela acima da fração do alvo
QUEDA_QUE_PEDE_PRODUCAO = 0.1   # O4: estoque que cai mais que 10% do alvo na janela só se sustenta com produção
LOTE_PCT_DOS_DIAS = 50.0        # O4 e O8: produzir é ter lote em pelo menos metade dos dias em questão
PARCIAL_MINIMO = 0.25           # O4: abaixo da fração mas com 25% do alvo e subindo = parcial
VENDAS_TRAVADAS_MAX_PCT = 10.0  # O5: % dos dias com venda em que alguma venda travou por falta de caixa
AMOSTRA_MINIMA_DE_DIAS = 10     # O5: dias com venda (ou tentativa travada) para poder julgar
SEM_VENDA_MAXIMO = 10           # O5: sem venda nem tentativa nos últimos dias = não medido
TROCA_MINIMA = 0.1              # O7: troca na janela que conta como operar (10% do capital)
CAPITAL_COMERCIANTES = 1800     # 6 x 300
COMERCIANTE_SOLVENTE = 0.5      # O7: (moedas + mercadoria comercializável - obrigações) >= 50% do capital
COMERCIANTE_CAIXA_OPERAR = 0.25 # O7: sem nenhuma troca na janela, ainda precisa de 25% do capital em moedas
PRODUCAO_PARADA_MAX = 7         # O8: trecho de falta mais longo que isto precisa de produção
JANELA = 30
PROFISSIONAL_HORAS = (6, 10)    # meta de experiência, HIPÓTESE de Arthur: não reprova
SEGUNDOS_POR_MINUTO_DE_JOGO = 1.25
CHOCADOS = ["bread", "grain", "wood", "ore"]
CODIGOS_DE_CAIXA = ["ECON_MARKET_NO_FUNDS", "ECON_INSUFFICIENT_FUNDS"]
NOME = re.compile(r"^(?P<braco>[A-Za-z0-9]+)_(?P<estrategia>p0|ferreiro|coletor|mercador|nenhum)_s(?P<semente>\d+)_k(?P<choque>\d)(?:_d(?P<dias>\d+))?(?P<rep>_rep)?$")
CRITERIOS = ["O1 integridade", "O4 recupera", "O5 mercado", "O7 comerciantes", "O8 produção volta"]


def carregar_catalogo(pasta=DADOS_DIR):
    """Alvos de estoque (somados os 3 mercados) e a receita que produz cada bem, lidos dos dados do jogo."""
    alvos, receita = {}, {}
    for linha in json.loads((pasta / "market_targets.json").read_text(encoding="utf-8")):
        alvos[linha["good_id"]] = alvos.get(linha["good_id"], 0) + int(linha["target_stock"])
    for linha in json.loads((pasta / "recipe_outputs.json").read_text(encoding="utf-8")):
        receita[linha["good_id"]] = linha["recipe_id"]
    return alvos, receita


def val(d, metrica, chave, dia):
    return int(d.get((metrica, chave), {}).get(dia, 0))


def ultimo_dia(d):
    return max(d[("pop", "alive")])


def estoque_total(d, bem, dia):
    return sum(val(d, "market_stock", f"{x}:{bem}", dia) for x in "ABC")


def lotes_por_dia(d):
    """receita -> {dia: lotes de todos os locais dela}."""
    total = {}
    for (metrica, chave), serie in d.items():
        if metrica != "batches":
            continue
        destino = total.setdefault(chave.split(":")[-1], {})
        for dia, v in serie.items():
            destino[dia] = destino.get(dia, 0) + int(v)
    return total


def jogador(d, chave, dia):
    return val(d, "player", chave, dia)


def o1(d, meta):
    ultimo = ultimo_dia(d)
    inteiro = all(val(d, "conservation", "money_ok", x) == 1 and val(d, "conservation", "goods_ok", x) == 1 and val(d, "conservation", "unexplained", x) == 0 for x in range(0, ultimo + 1))
    mortos = val(d, "pop", "dead", ultimo)
    registrados = [meta.get(("end", chave)) for chave in ("world_problems", "harness_problems")]
    problemas = [int(v) for v in registrados if v is not None]
    if not inteiro or mortos or any(problemas):
        return ("FALHA", f"mortos {mortos}; conservação {'ok' if inteiro else 'quebrada'}; problemas do mundo/bancada {'/'.join(str(v) for v in registrados)}")
    if len(problemas) < 2:
        return ("n/m", "a rodada não registra os problemas do mundo")
    return ("ok", "")


def o4(d, dia_do_choque, alvos, receita):
    """Recuperação de cada bem atingido: não / tardio / parcial / sustentável. Sustentável não vive de estoque que sobrou."""
    ultimo = ultimo_dia(d)
    prazo = dia_do_choque + RECUPERA_PRAZO
    if ultimo < prazo:
        return ("n/m", f"rodada acaba no dia {ultimo}; o prazo é o dia {prazo}")
    lotes = lotes_por_dia(d)
    estados = {}
    for bem in CHOCADOS:
        minimo = FRACAO_DO_ALVO * alvos[bem]
        if estoque_total(d, bem, prazo) < minimo:
            fim = estoque_total(d, bem, ultimo)
            fundo = min(estoque_total(d, bem, x) for x in range(dia_do_choque, ultimo + 1))
            if fim >= minimo:
                estados[bem] = "tardio"
            else:
                estados[bem] = "parcial" if fim >= PARCIAL_MINIMO * alvos[bem] and fim > fundo else "não"
            continue
        janela = range(prazo, ultimo + 1)
        if len(janela) <= SUSTENTA_JANELA_MIN:
            estados[bem] = "parcial"
            continue
        acima = 100.0 * sum(1 for x in janela if estoque_total(d, bem, x) >= minimo) / len(janela)
        com_lote = 100.0 * sum(1 for x in janela if lotes.get(receita.get(bem, ""), {}).get(x, 0) > 0) / len(janela)
        caiu = estoque_total(d, bem, prazo) - estoque_total(d, bem, ultimo) > QUEDA_QUE_PEDE_PRODUCAO * alvos[bem]
        # Só exige lote de quem chegou a faltar ou está gastando o estoque: parado sem demanda não é problema.
        faltou = any(estoque_total(d, bem, x) < minimo for x in range(dia_do_choque, ultimo + 1))
        produziu = any(lotes.get(receita.get(bem, ""), {}).get(x, 0) > 0 for x in range(dia_do_choque + 1, ultimo + 1))
        se_sustenta = (produziu or not faltou) and (not caiu or com_lote >= LOTE_PCT_DOS_DIAS)
        estados[bem] = "sustentável" if acima >= SUSTENTA_PCT and estoque_total(d, bem, ultimo) >= minimo and se_sustenta else "parcial"
    texto = ", ".join(f"{bem} {estados[bem]} ({100.0 * estoque_total(d, bem, prazo) / alvos[bem]:.0f}% no dia {prazo})" for bem in CHOCADOS)
    if all(e == "sustentável" for e in estados.values()):
        return ("ok", texto)
    if all(e in ("sustentável", "parcial") for e in estados.values()):
        return ("parcial", texto)
    return ("FALHA", texto)


def dias_de_venda(d):
    """(dias com venda ou tentativa travada por caixa, dias com tentativa travada por caixa). Contadores do jogador são acumulados."""
    ultimo = ultimo_dia(d)
    chaves = [k for (m, k) in d if m == "player"]
    venda = [k for k in chaves if k in ("venda_ok", "pecas_vendidas")]
    travada = [k for k in chaves if (k.startswith("sem_comprador_") and k.endswith("_caixa"))
               or any(k == f"{tipo}_recusada_{codigo}" for tipo in ("peca", "venda") for codigo in CODIGOS_DE_CAIXA)]
    pulados = [f"mercado_sem_caixa_para_peca_{x}" for x in "ABC"]
    ativos, travados = [], []
    for dia in range(1, ultimo + 1):
        novo = lambda k: jogador(d, k, dia) - jogador(d, k, dia - 1)
        vendeu = any(novo(k) > 0 for k in venda)
        # mercado pulado só é venda travada se NENHUM dos três pagava e nenhuma peça saiu no dia
        sem_lugar = all(novo(k) > 0 for k in pulados) and novo("pecas_vendidas") <= 0
        travou = any(novo(k) > 0 for k in travada) or sem_lugar
        if vendeu or travou:
            ativos.append(dia)
        if travou:
            travados.append(dia)
    return ativos, travados


def o5(d, com_jogador, dia_do_choque):
    """Transações efetivas do jogador: em quantos dias com venda alguma travou por falta de caixa. Sem jogador não há o que medir."""
    ultimo = ultimo_dia(d)
    if not com_jogador:
        minimos = "/".join(str(min(val(d, "market_coins", x, dia) for dia in range(1, ultimo + 1))) for x in "ABC")
        return ("n/m", f"sem jogador não há transação para julgar; caixa mínimo A/B/C {minimos}")
    if not any(m == "player" for (m, _) in d):
        return ("n/m", "a rodada não tem os contadores do jogador")
    ativos, travados = dias_de_venda(d)
    if not ativos:
        return ("n/m", "o jogador não vendeu nem teve venda travada por caixa")
    pct = 100.0 * len(travados) / len(ativos)
    texto = f"{pct:.0f}% dos dias com venda travados por caixa ({len(travados)} de {len(ativos)}); última venda ou tentativa no dia {ativos[-1]}"
    if pct > VENDAS_TRAVADAS_MAX_PCT and len(ativos) >= AMOSTRA_MINIMA_DE_DIAS:
        return ("FALHA", texto)
    if len(ativos) < AMOSTRA_MINIMA_DE_DIAS or ultimo - ativos[-1] > SEM_VENDA_MAXIMO:
        return ("n/m", "amostra insuficiente: " + texto)
    return ("ok", texto)


def trocas_dos_comerciantes(d):
    ultimo = ultimo_dia(d)
    inicio = max(1, ultimo - JANELA + 1)
    return sum(int(s.get(dia, 0)) for (m, k), s in d.items() if m == "flow_coins" and "merchant" in k and k.endswith(":trade") for dia in range(inicio, ultimo + 1))


def o7(d):
    """Solvência (moedas + mercadoria comercializável - obrigações) e capacidade de operar (troca na janela ou caixa). Hoje o comerciante não tem dívida nem folha: obrigações = 0."""
    ultimo = ultimo_dia(d)
    if ("comerciantes", "moedas") not in d:
        return ("n/m", "a rodada não mede a mercadoria dos comerciantes")
    moedas = val(d, "comerciantes", "moedas", ultimo)
    mercadoria = val(d, "comerciantes", "comercializavel", ultimo)
    trocado = trocas_dos_comerciantes(d)
    solvente = moedas + mercadoria >= COMERCIANTE_SOLVENTE * CAPITAL_COMERCIANTES
    opera = trocado >= TROCA_MINIMA * CAPITAL_COMERCIANTES or moedas >= COMERCIANTE_CAIXA_OPERAR * CAPITAL_COMERCIANTES
    texto = f"moedas {moedas} + comercializável {mercadoria}; trocas na janela {trocado}; critério antigo (moedas >= {CAPITAL_COMERCIANTES}): {'sim' if moedas >= CAPITAL_COMERCIANTES else 'não'}"
    return ("ok" if solvente and opera else "FALHA", texto)


def o8(d, alvos, receita):
    """Produção que não volta quando é preciso: trecho de falta (estoque abaixo da fração do alvo) mais longo que o limite sem lote na maioria dos dias. Parado com estoque suficiente não conta."""
    ultimo = ultimo_dia(d)
    lotes = lotes_por_dia(d)
    falhas = []
    for bem, nome_receita in sorted(receita.items()):
        if bem not in alvos:
            continue
        trecho = []
        pior = None
        for dia in range(1, ultimo + 2):
            if dia <= ultimo and estoque_total(d, bem, dia) < FRACAO_DO_ALVO * alvos[bem]:
                trecho.append(dia)
                continue
            if len(trecho) > PRODUCAO_PARADA_MAX:
                com_lote = 100.0 * sum(1 for x in trecho if lotes.get(nome_receita, {}).get(x, 0) > 0) / len(trecho)
                if com_lote < LOTE_PCT_DOS_DIAS and (pior is None or len(trecho) > pior[0]):
                    pior = (len(trecho), com_lote)
            trecho = []
        if pior:
            falhas.append(f"{bem} {pior[0]}d de falta com lote em {pior[1]:.0f}% deles")
    return ("ok", "") if not falhas else ("FALHA", "precisando e sem produzir: " + ", ".join(falhas))


def refeicoes_gratis(d):
    """(refeições grátis, % do total) na rodada inteira; None se a rodada não registra refeições."""
    if not any(m == "meals" for (m, _) in d):
        return None
    dias = range(1, ultimo_dia(d) + 1)
    pagas = sum(val(d, "meals", t, x) for t in ("paid_now", "paid_inventory") for x in dias)
    gratis = sum(val(d, "meals", t, x) for t in ("free_no_money", "free_could_pay", "free_no_stock", "free_other") for x in dias)
    if pagas + gratis == 0:
        return None
    return gratis, 100.0 * gratis / (pagas + gratis)


def progressao(d, meta):
    """Hipótese de experiência (não reprova): horas reais até Profissional (nível 25), em forja e em coleta."""
    ultimo = ultimo_dia(d)
    partes = []
    for nome, marco_nome, nivel_nome in (("forja", "forja25", "forja_nivel"), ("coleta", "coleta25", "coleta_nivel")):
        marco = next((v for (m, k), s in d.items() if m == "marco" and k == marco_nome for v in s.values()), None)
        if marco is None:
            partes.append(f"{nome}: não chegou ({jogador(d, nivel_nome, ultimo)} em {ultimo * 0.5:.0f} h)")
            continue
        horas = int(marco) * SEGUNDOS_POR_MINUTO_DE_JOGO / 3600.0
        faixa = "dentro" if PROFISSIONAL_HORAS[0] <= horas <= PROFISSIONAL_HORAS[1] else ("antes" if horas < PROFISSIONAL_HORAS[0] else "depois")
        partes.append(f"{nome}: {horas:.1f} h ({faixa} de {PROFISSIONAL_HORAS[0]}-{PROFISSIONAL_HORAS[1]} h)")
    return ", ".join(partes)


def avaliar(d, meta, estrategia, choque, alvos, receita):
    dia_do_choque = int(meta.get(("meta", "shock-day"), 20)) if choque else None
    com_jogador = estrategia in ("ferreiro", "coletor", "mercador")
    return {
        "O1 integridade": o1(d, meta),
        "O4 recupera": o4(d, dia_do_choque, alvos, receita) if choque else ("-", ""),
        "O5 mercado": o5(d, com_jogador, dia_do_choque),
        "O7 comerciantes": o7(d),
        "O8 produção volta": o8(d, alvos, receita),
    }


def antigos(d, meta):
    """Os 9 itens da régua de 06/12, para comparação histórica (None se a rodada é curta demais para ela)."""
    regua.HORAS_POSTO_DIA = 66 if "K1" in str(meta.get(("meta", "flags"), "")) else 144
    if ultimo_dia(d) < JANELA + 1:
        return None
    return [int(rotulo.split()[0]) for rotulo, ok in regua.veredito(regua.analisar_dados(d, meta)) if not ok]


def concentracao(d):
    ultimo = ultimo_dia(d)
    return {c: 100.0 * val(d, "coins", c, ultimo) / regua.DINHEIRO_TOTAL for c in ("npc", "merchant", "site", "market")}


def resumo_celula(resultados):
    """Várias sementes numa célula: quantas passam e, se nem todas, o estado das outras."""
    estados = [r[0] for r in resultados]
    if all(e == "-" for e in estados):
        return "-"
    if all(e == "n/m" for e in estados):
        return "n/m"
    ok = estados.count("ok")
    if ok == len(estados):
        return f"ok {ok}/{len(estados)}"
    outros = sorted(set(e for e in estados if e != "ok"))
    return f"{'/'.join(outros)} {len(estados) - ok}/{len(estados)}"


def ler_pastas(pastas):
    rodadas, repeticoes = {}, {}
    for pasta in pastas:
        for caminho in sorted(Path(pasta).glob("*.csv")):
            m = NOME.match(caminho.stem)
            if not m:
                print(f"(ignorado: nome fora do padrão: {caminho.name})", file=sys.stderr)
                continue
            dados, meta = regua.carregar(str(caminho))
            if ("end", "state_hash") not in meta:
                print(f"(ignorado: rodada incompleta: {caminho.name})", file=sys.stderr)
                continue
            estrategia = "nenhum" if m["estrategia"] == "p0" else m["estrategia"]
            chave = (m["braco"], estrategia, int(m["choque"]), ultimo_dia(dados), int(m["semente"]))
            if m["rep"]:
                repeticoes[chave] = meta[("end", "state_hash")]
            else:
                if chave in rodadas:
                    print(f"(AVISO: duas rodadas com a mesma chave {chave}: fica {caminho})", file=sys.stderr)
                rodadas[chave] = (dados, meta, caminho)
    return rodadas, repeticoes


def imprimir(pastas):
    alvos, receita = carregar_catalogo()
    rodadas, repeticoes = ler_pastas(pastas)
    if not rodadas:
        sys.exit("nenhuma rodada completa encontrada")
    grupos = {}
    for (braco, estrategia, choque, dias, semente), (dados, meta, _) in rodadas.items():
        grupos.setdefault((estrategia, choque, dias, braco), {})[semente] = (dados, meta)
    detalhes = []
    print("## Critérios obrigatórios (limites são hipótese)\n")
    print("| Estratégia | Choque | Dias | Braço | " + " | ".join(CRITERIOS) + " | Refeição grátis |")
    print("|---|---|---|---|" + "---|" * (len(CRITERIOS) + 1))
    for (estrategia, choque, dias, braco), sementes in sorted(grupos.items()):
        resultados = {s: avaliar(d, meta, estrategia, choque, alvos, receita) for s, (d, meta) in sorted(sementes.items())}
        gratis = [refeicoes_gratis(d) for d, _ in sementes.values()]
        texto_gratis = "n/m" if any(g is None for g in gratis) else ("nenhuma" if not any(g[0] for g in gratis) else f"{min(g[1] for g in gratis):.1f}-{max(g[1] for g in gratis):.1f}%")
        print(f"| {estrategia} | {'sim' if choque else 'não'} | {dias} | {braco} | " + " | ".join(resumo_celula([r[c] for r in resultados.values()]) for c in CRITERIOS) + f" | {texto_gratis} |")
        for c in CRITERIOS:
            falhas = [(s, r[c]) for s, r in resultados.items() if r[c][0] not in ("ok", "-") and r[c][1]]
            if falhas:
                detalhes.append(f"- {braco} {estrategia}{' choque' if choque else ''} {dias}d, {c}: s{falhas[0][0]}: {falhas[0][1][1]}")
    print("\n**Prova definitiva:** só vale sem refeição grátis; enquanto a coluna \"Refeição grátis\" não disser \"nenhuma\", nenhum arranjo está aprovado em definitivo.\n")
    print("## Diagnósticos (avisam, não reprovam)\n")
    print("| Estratégia | Choque | Dias | Braço | Itens antigos que reprovam | Moradores / comerciantes / produtores / mercados (% do dinheiro, fim) | Comerciantes: moedas trocadas nos últimos 30 dias | Profissional (hipótese) |")
    print("|---|---|---|---|---|---|---|---|")
    for (estrategia, choque, dias, braco), sementes in sorted(grupos.items()):
        itens = [antigos(d, meta) for d, meta in sementes.values()]
        texto_itens = "n/m" if any(i is None for i in itens) else (", ".join(str(n) for n in sorted(set(x for i in itens for x in i))) or "nenhum")
        partes = [concentracao(d) for d, _ in sementes.values()]
        texto_partes = " / ".join(f"{sum(p[c] for p in partes) / len(partes):.0f}" for c in ("npc", "merchant", "site", "market"))
        pro = "-" if estrategia == "nenhum" else "; ".join(sorted(set(progressao(d, meta) for d, meta in sementes.values())))
        trocas = [trocas_dos_comerciantes(d) for d, _ in sementes.values()]
        print(f"| {estrategia} | {'sim' if choque else 'não'} | {dias} | {braco} | {texto_itens} | {texto_partes} | {min(trocas)}-{max(trocas)} | {pro} |")
    if repeticoes:
        print("\n## Determinismo (O2)\n")
        for chave, hash_rep in sorted(repeticoes.items()):
            original = rodadas.get(chave)
            igual = original is not None and original[1][("end", "state_hash")] == hash_rep
            print(f"- {chave[0]} {chave[1]} s{chave[4]}: {'idêntico' if igual else 'DIFERENTE ou sem original'} ({hash_rep[:12]})")
    else:
        print("\n(O2 determinismo: nenhuma repetição `_rep` nas pastas: não medido aqui.)")
    if detalhes:
        print("\n## Detalhes do que não passou (primeira semente de cada)\n")
        print("\n".join(detalhes))


# --- Autoteste: mundo ARTIFICIAL, só para provar que cada critério lê "ok" e reprova pelo motivo certo -------------------
def mundo_sintetico(alvos, receita, dias=60):
    d = {}

    def poe(metrica, chave, valor, desde=0):
        d[(metrica, chave)] = {dia: valor for dia in range(desde, dias + 1)}

    poe("pop", "alive", 138)
    poe("pop", "dead", 0)
    poe("conservation", "money_ok", 1)
    poe("conservation", "goods_ok", 1)
    poe("conservation", "unexplained", 0)
    for x in "ABC":
        poe("market_coins", x, 900)
        for bem, alvo in alvos.items():
            poe("market_stock", f"{x}:{bem}", alvo // 3 + 1)
    for bem, nome_receita in receita.items():
        poe("batches", f"X:x_work:{nome_receita}", 2, desde=1)
    poe("comerciantes", "moedas", 1500)
    poe("comerciantes", "comercializavel", 400)
    poe("flow_coins", "market>merchant:trade", 50, desde=1)
    poe("meals", "paid_now", 100, desde=1)
    d[("player", "venda_ok")] = {dia: 2 * dia for dia in range(0, dias + 1)}
    d[("player", "pecas_vendidas")] = {dia: dia for dia in range(0, dias + 1)}
    return d


def autoteste():
    alvos, receita = carregar_catalogo()
    meta = {("meta", "shock-day"): "20", ("end", "world_problems"): "0", ("end", "harness_problems"): "0"}
    base = mundo_sintetico(alvos, receita)

    def mudar(*funcoes):
        d = copy.deepcopy(base)
        for funcao in funcoes:
            funcao(d)
        return d

    def estoque(bem, de, ate, fracao):
        def f(d):
            for i, x in enumerate("ABC"):
                for dia in range(de, ate + 1):
                    d[("market_stock", f"{x}:{bem}")][dia] = int(fracao(dia) * alvos[bem] / 3) if callable(fracao) else int(fracao * alvos[bem] / 3)
        return f

    def lote(bem, dias_com_lote, de=1, ate=60):
        def f(d):
            for dia in range(de, ate + 1):
                d[("batches", f"X:x_work:{receita[bem]}")][dia] = 2 if dia in dias_com_lote else 0
        return f

    def poe(chave, valores):
        return lambda d: d.__setitem__(chave, valores)

    def parou_de_vender(d):
        for chave in ("venda_ok", "pecas_vendidas"):
            for dia in range(11, 61):
                d[("player", chave)][dia] = d[("player", chave)][10]

    def acumulado(dias_marcados):
        return {dia: len([x for x in dias_marcados if x <= dia]) for dia in range(0, 61)}

    um_em_cada_cinco = [x for x in range(1, 61) if x % 5 == 0]
    comerciante = lambda moedas, mercadoria: (poe(("comerciantes", "moedas"), {x: moedas for x in range(61)}), poe(("comerciantes", "comercializavel"), {x: mercadoria for x in range(61)}))
    sem_jogador = {"O5 mercado": "n/m"}
    casos = [
        # (nome, mundo, meta, estratégia, choque, esperado além do O5 "n/m" das rodadas sem jogador)
        ("mundo bom, sem jogador", base, meta, "nenhum", False, {}),
        ("mundo bom, com jogador e choque", base, meta, "ferreiro", True, {}),
        ("uma morte", mudar(lambda d: d[("pop", "dead")].update({60: 1})), meta, "nenhum", False, {"O1 integridade": "FALHA"}),
        ("dinheiro não conserva num dia", mudar(lambda d: d[("conservation", "money_ok")].update({30: 0})), meta, "nenhum", False, {"O1 integridade": "FALHA"}),
        ("um problema do mundo", base, {**meta, ("end", "world_problems"): "1"}, "nenhum", False, {"O1 integridade": "FALHA"}),
        ("rodada que não registra problemas", base, {("meta", "shock-day"): "20"}, "nenhum", False, {"O1 integridade": "n/m"}),
        ("pão não volta depois do choque", mudar(estoque("bread", 20, 60, 0.0)), meta, "nenhum", True, {"O4 recupera": "FALHA"}),
        ("pão volta tarde", mudar(estoque("bread", 20, 55, 0.0)), meta, "nenhum", True, {"O4 recupera": "FALHA"}),
        ("pão para em 40% do alvo", mudar(estoque("bread", 20, 20, 0.0), estoque("bread", 21, 60, 0.4)), meta, "nenhum", True, {"O4 recupera": "parcial"}),
        ("pão volta e cai de novo", mudar(estoque("bread", 52, 60, 0.0)), meta, "nenhum", True, {"O4 recupera": "parcial"}),
        ("pão volta, mas falha em 2 de cada 10 dias", mudar(*[estoque("bread", x, x, 0.3) for x in (52, 54, 56)]), meta, "nenhum", True, {"O4 recupera": "parcial"}),
        ("pão vive de estoque que sobrou", mudar(estoque("bread", 20, 20, 0.0), estoque("bread", 21, 60, lambda dia: 1.5 - 0.025 * (dia - 21)), lote("bread", {21}, 20, 60)), meta, "nenhum", True, {"O4 recupera": "parcial"}),
        ("pão faltou e voltou sem nenhum lote novo", mudar(estoque("bread", 20, 24, 0.0), lote("bread", set(), 21, 60)), meta, "nenhum", True, {"O4 recupera": "parcial"}),
        ("lenha nunca faltou e a serraria não precisou voltar", mudar(lote("wood", set())), meta, "nenhum", True, {}),
        ("choque cedo demais para julgar", base, {**meta, ("meta", "shock-day"): "40"}, "nenhum", True, {"O4 recupera": "n/m"}),
        ("mercado pulado, venda feita em outro", mudar(poe(("player", "mercado_sem_caixa_para_peca_A"), acumulado(range(1, 61)))), meta, "ferreiro", False, {}),
        ("nenhum mercado paga a peça em 1 a cada 5 dias", mudar(*[poe(("player", f"mercado_sem_caixa_para_peca_{x}"), acumulado(um_em_cada_cinco)) for x in "ABC"], lambda d: [d[("player", "pecas_vendidas")].__setitem__(x, d[("player", "pecas_vendidas")][x - 1]) or None for x in um_em_cada_cinco]), meta, "ferreiro", False, {"O5 mercado": "FALHA"}),
        ("venda recusada por caixa em 1 a cada 5 dias", mudar(poe(("player", "peca_recusada_ECON_MARKET_NO_FUNDS"), acumulado(um_em_cada_cinco))), meta, "ferreiro", False, {"O5 mercado": "FALHA"}),
        ("recurso sem comprador por caixa em 1 a cada 5 dias", mudar(poe(("player", "sem_comprador_wood_caixa"), acumulado(um_em_cada_cinco))), meta, "ferreiro", False, {"O5 mercado": "FALHA"}),
        ("jogador travado só por teto de estoque", mudar(poe(("player", "sem_comprador_wood_teto"), acumulado(range(1, 61)))), meta, "ferreiro", False, {}),
        ("jogador parou de vender no dia 10", mudar(parou_de_vender), meta, "ferreiro", False, {"O5 mercado": "n/m"}),
        ("nunca vendeu: todo dia travado", mudar(poe(("player", "venda_ok"), {x: 0 for x in range(61)}), poe(("player", "pecas_vendidas"), {x: 0 for x in range(61)}), poe(("player", "sem_comprador_wood_caixa"), acumulado(range(1, 61)))), meta, "ferreiro", False, {"O5 mercado": "FALHA"}),
        ("comerciantes quebrados", mudar(*comerciante(100, 200), lambda d: d.pop(("flow_coins", "market>merchant:trade"))), meta, "nenhum", False, {"O7 comerciantes": "FALHA"}),
        ("sem moedas, com mercadoria e troca simbólica", mudar(*comerciante(0, 900), poe(("flow_coins", "market>merchant:trade"), {60: 1})), meta, "nenhum", False, {"O7 comerciantes": "FALHA"}),
        ("comerciante com o capital em mercadoria e trocando", mudar(*comerciante(300, 900)), meta, "nenhum", False, {}),
        ("rodada que não mede os comerciantes", mudar(lambda d: d.pop(("comerciantes", "moedas"))), meta, "nenhum", False, {"O7 comerciantes": "n/m"}),
        ("minério em falta e a mina não volta", mudar(estoque("ore", 10, 25, 0.0), lote("ore", set(), 10, 25)), meta, "nenhum", False, {"O8 produção volta": "FALHA"}),
        ("estoque zerado e um lote a cada 8 dias", mudar(estoque("ore", 1, 60, 0.0), lote("ore", set(range(8, 61, 8)))), meta, "nenhum", False, {"O8 produção volta": "FALHA"}),
        ("estoque zerado, mas produzindo todo dia (procura maior que a oferta)", mudar(estoque("ore", 1, 60, 0.0)), meta, "nenhum", False, {}),
        ("mina parada com estoque cheio", mudar(lote("ore", set())), meta, "nenhum", False, {}),
    ]
    certo = True
    for nome, d, meta_do_caso, estrategia, choque, esperado in casos:
        if estrategia == "nenhum":
            esperado = {**sem_jogador, **esperado}
        obtido = {c: e for c, (e, _) in avaliar(d, meta_do_caso, estrategia, choque, alvos, receita).items() if e not in ("ok", "-")}
        acertou = obtido == esperado
        certo = certo and acertou
        print(f"{'ok ' if acertou else 'ERRO'} {nome}: esperado {esperado or 'tudo passa'}; obtido {obtido or 'tudo passa'}")

    def conferir(nome, condicao):
        nonlocal certo
        certo = certo and bool(condicao)
        print(f"{'ok ' if condicao else 'ERRO'} {nome}")

    gratis = mudar(poe(("meals", "free_no_money"), {x: 25 for x in range(1, 61)}))
    pouca = mudar(poe(("meals", "free_could_pay"), {1: 1}))
    conferir("refeição grátis: nenhuma", refeicoes_gratis(base) == (0, 0.0))
    conferir("refeição grátis: 20%", abs(refeicoes_gratis(gratis)[1] - 20.0) < 0.01)
    conferir("uma única refeição grátis no dia 1 aparece", refeicoes_gratis(pouca)[0] == 1)
    conferir("rodada sem dado de refeição é n/m", refeicoes_gratis(mudar(lambda d: d.pop(("meals", "paid_now")))) is None)
    marcado = mudar(poe(("marco", "coleta25"), {60: int(8 * 3600 / SEGUNDOS_POR_MINUTO_DE_JOGO)}))
    conferir("Profissional por coleta aparece", "coleta: 8.0 h (dentro" in progressao(marcado, meta) and "forja: não chegou" in progressao(marcado, meta))
    conferir("célula com semente que não passa", resumo_celula([("ok", ""), ("FALHA", "x"), ("n/m", "")]) == "FALHA/n/m 2/3")
    conferir("célula toda não medida", resumo_celula([("n/m", ""), ("n/m", "")]) == "n/m")
    conferir("concentração soma o dinheiro por classe", abs(concentracao(mudar(poe(("coins", "npc"), {60: regua.DINHEIRO_TOTAL // 2})))["npc"] - 50.0) < 0.1)
    return certo


if __name__ == "__main__":
    if len(sys.argv) == 2 and sys.argv[1] == "--autoteste":
        sys.exit(0 if autoteste() else 1)
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    imprimir(sys.argv[1:])
