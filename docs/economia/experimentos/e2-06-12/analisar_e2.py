"""E2 (06/12): folha dos postos x caixa dos mercados (hipótese 2, P16). Somente leitura; só biblioteca padrão; reaproveita o leitor e a régua
de `../regua-06-12/regua.py`. Uso:

    python3 -I analisar_e2.py PASTA            # PASTA tem os CSV `<VARIANTE>_p0_s<N>_k0.csv` da bancada (os que faltarem são ignorados)
    python3 -I analisar_e2.py --choque PASTA   # CSV `<VARIANTE>_p0_s<N>_k1.csv` (60 dias, choque no dia 20): o que se recupera

Os braços (variante da bancada = flags LW_FLAGS): V0 hoje (nenhuma); V0 + K1 (`E0K`: postos pagos só nas horas de `work` da rotina); V0 + F (`E0F`:
postos pagos só com o caixa do mercado acima de 600); V3 sem F (`E3N`: A,B,G,H); V3 sem F + K1 (`E3K`); V3 com F (`V3`: A,B,F,G,H); e, como medição
complementar (E2b), V3 sem F + L (`E3L`: o excedente de cada local volta ao mercado do povoado, `l_bancada.patch`); e a combinação V3 + K1 (`V3K`: A,B,F,G,H,K1). Imprime:
  1) por braço, em quantas das sementes cada item da régua passa, e em quantas passam os itens 2 E 3 juntos (o aceite do E2);
  2) por braço e janela de 30 dias (média das sementes): folha devida e paga por dia, o que voltou aos mercados pelas compras dos moradores,
     a queda do caixa dos mercados por dia e a ENTRADA EXTERNA que faltaria por dia para pagar a folha inteira sem o caixa cair
     (= queda do caixa + folha devida - folha paga; é o tamanho da "outra fonte", que só Arthur define);
  3) as medidas da semente 1 de cada braço, no formato da régua;
  4) por braço e horizonte (30, 60 e 90 dias, o rito dos experimentos), em quantas sementes passam os itens 2, 3, 4, 7 e 8 (os que o E2 mede) e o 2 E 3 juntos.
Nos braços com K1 as horas-posto devidas por dia são 66 (6 postos x 11 h de `work`), não 144: o item 3 usa o denominador do braço."""
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
_regua_py = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "regua-06-12", "regua.py")
if not os.path.exists(_regua_py):
    sys.exit(f"regua.py não encontrado em {_regua_py}: a régua (docs/economia/experimentos/regua-06-12) precisa estar no mesmo checkout.")
_spec = importlib.util.spec_from_file_location("regua", _regua_py)
regua = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(regua)

# (variante da bancada, nome do braço, folha devida por dia, horas-posto devidas por dia)
BRACOS = [
    ("V0", "V0 hoje", 720, 144),
    ("E0K", "V0 + K1", 330, 66),
    ("E0F", "V0 + F", 720, 144),
    ("E3N", "V3 sem F", 720, 144),
    ("E3K", "V3 sem F + K1", 330, 66),
    ("V3", "V3 (com F)", 720, 144),
    ("E3L", "V3 sem F + L", 720, 144),
    ("V3K", "V3 + K1", 330, 66),
]
SEMENTES = [1, 2, 3]
JANELAS = [(1, 30), (31, 60), (61, 90)]
HORIZONTES = [30, 60, 90]
ITENS_DO_E2 = [2, 3, 4, 7, 8]  # números dos itens da régua (1 a 9)
FOLHA = "market>npc:salary"
COMPRAS = "npc>market:trade"
# Choque da bancada (`tests/manual/medir_comida.gd`): no começo do dia 20, pão e grão zerados e lenha e minério pela metade nos três mercados.
DIA_DO_CHOQUE = 20
DIA_DE_CONFERIR = DIA_DO_CHOQUE + 30  # a recuperação é conferida 30 dias depois (critério O4 proposto)
# Alvo de estoque dos bens atingidos, somados os três mercados (`data/economy/market_targets.json` do commit da bancada).
ALVOS = {"bread": 300, "grain": 210, "wood": 370, "ore": 80}
RECEITA_DE = {"bread": "bake_bread", "grain": "grow_grain", "wood": "cut_wood", "ore": "mine_ore"}
VARIANTES_DO_CHOQUE = [("V0", "V0 hoje"), ("V1", "V1 (A,B,F,G)"), ("V2", "V2 (H)"), ("V3", "V3 (com F)"), ("E3N", "V3 sem F"), ("E3K", "V3 sem F + K1"), ("E3L", "V3 sem F + L"), ("V3K", "V3 + K1")]


def media_por_dia(dados, chave, a, b):
    s = regua.serie(dados, "flow_coins", chave)
    return sum(int(s.get(d, 0)) for d in range(a, b + 1)) / float(b - a + 1)


def medidas_da_janela(dados, devida, a, b):
    """Folha paga e compras dos moradores por dia, queda do caixa dos mercados por dia e a entrada externa que faltaria por dia."""
    pago = media_por_dia(dados, FOLHA, a, b)
    compras = media_por_dia(dados, COMPRAS, a, b)
    caixa = regua.serie(dados, "coins", "market")
    queda = (caixa[a - 1] - caixa[b]) / float(b - a + 1)
    return {"pago": pago, "compras": compras, "queda": queda, "falta": max(0.0, queda + devida - pago)}


def analisar_braco(pasta, variante, devida, horas):
    regua.HORAS_POSTO_DIA = horas  # a régua lê a constante do módulo na hora da conta
    por_semente = {}
    for semente in SEMENTES:
        caminho = f"{pasta}/{variante}_p0_s{semente}_k0.csv"
        if not os.path.exists(caminho):
            continue
        dados, meta = regua.carregar(caminho)
        ultimo = max(regua.serie(dados, "pop", "alive"))
        if ultimo < JANELAS[-1][1]:  # uma rodada curta esquecida na pasta (o script da matriz pula CSV que já existe) estragaria o quadro em silêncio
            sys.exit(f"rodada curta: {caminho} vai só até o dia {ultimo}; o E2 exige {JANELAS[-1][1]} dias")
        r = regua.analisar_dados(dados, meta)
        horizontes = {h: regua.veredito(regua.analisar_dados(ate_o_dia(dados, h), meta)) for h in HORIZONTES}
        por_semente[semente] = {"r": r, "itens": regua.veredito(r), "horizontes": horizontes, "cadeias": receitas_por_janela(dados), "janelas": [medidas_da_janela(dados, devida, a, b) for a, b in JANELAS if b <= ultimo]}
    return por_semente


def ate_o_dia(dados, h):
    """A mesma rodada cortada no dia `h` (as séries só até ele): a régua avaliada no horizonte `h`."""
    return {chave: {d: v for d, v in s.items() if d <= h} for chave, s in dados.items()}


def imprimir_itens(resultados):
    braços = [(nome, resultados[v]) for v, nome, _, _ in BRACOS if resultados[v]]
    print("1) Itens da régua: em quantas sementes cada braço passa (o item 3 usa as horas-posto devidas do braço)")
    print(("Item da régua".ljust(50) + "".join(nome.ljust(15) for nome, _ in braços)).rstrip())
    nomes_itens = [i[0] for i in next(iter(braços[0][1].values()))["itens"]]
    for k, item in enumerate(nomes_itens):
        linha = item.ljust(50)
        for _, por_semente in braços:
            linha += f"{sum(1 for s in por_semente.values() if s['itens'][k][1])}/{len(por_semente)}".ljust(15)
        print(linha.rstrip())
    linha = "Passa os itens 2 E 3 juntos (aceite do E2)".ljust(50)
    for _, por_semente in braços:
        linha += f"{sum(1 for s in por_semente.values() if s['itens'][1][1] and s['itens'][2][1])}/{len(por_semente)}".ljust(15)
    print(linha.rstrip())
    linha = "Reprovados (média dos 9 itens)".ljust(50)
    for _, por_semente in braços:
        linha += f"{sum(sum(1 for _, ok in s['itens'] if not ok) for s in por_semente.values()) / len(por_semente):.1f}".ljust(15)
    print(linha.rstrip())


def imprimir_folha(resultados):
    print("\n2) Folha dos postos e o que falta entrar nos mercados (moedas por dia, média das sementes; janelas de 30 dias)")
    print("braço            janela   devida   paga   compras dos moradores (volta)   queda do caixa   entrada externa que faltaria")
    for v, nome, devida, _ in BRACOS:
        por_semente = resultados[v]
        if not por_semente:
            continue
        for j, (a, b) in enumerate(JANELAS):
            amostras = [s["janelas"][j] for s in por_semente.values() if j < len(s["janelas"])]
            if not amostras:
                continue
            m = {k: sum(x[k] for x in amostras) / len(amostras) for k in ("pago", "compras", "queda", "falta")}
            volta = f"{m['compras']:7.0f} ({100.0 * m['compras'] / m['pago']:4.0f}% da paga)" if m["pago"] else "      -"
            print(f"{nome:16s} {a:2d}-{b:2d}   {devida:6d} {m['pago']:6.0f}   {volta:30s}   {m['queda']:+8.0f}      {m['falta']:8.0f}")


def imprimir_medidas(resultados):
    print("\n3) Medidas da semente 1 de cada braço (formato da régua)")
    for v, nome, _, horas in BRACOS:
        s1 = resultados[v].get(1)
        if s1:
            print(f"  {nome} (hash {s1['r']['hash']}): {regua.linha_de_medidas(s1['r'])}")


def imprimir_horizontes(resultados):
    print("\n4) Horizontes: em quantas sementes passam os itens 2, 3, 4, 7 e 8 e o 2 E 3 juntos (30, 60 e 90 dias)")
    print("braço            dias  " + "".join(f"item {n}".ljust(8) for n in ITENS_DO_E2) + "2 e 3")
    for v, nome, _, _ in BRACOS:
        por_semente = resultados[v]
        if not por_semente:
            continue
        for h in HORIZONTES:
            n = len(por_semente)
            linha = f"{nome:16s} {h:4d}  "
            for item in ITENS_DO_E2:
                linha += f"{sum(1 for s in por_semente.values() if s['horizontes'][h][item - 1][1])}/{n}".ljust(8)
            linha += f"{sum(1 for s in por_semente.values() if s['horizontes'][h][1][1] and s['horizontes'][h][2][1])}/{n}"
            print(linha.rstrip())


def receitas_por_janela(dados):
    """Para cada janela, as receitas (cadeias) em que algum local fez pelo menos um lote; e todas as receitas da rodada."""
    series = {}
    for (metrica, chave), s in dados.items():
        if metrica == "batches":
            series.setdefault(chave.split(":")[2], []).append(s)
    ativas = [{r for r, ss in series.items() if any(int(s.get(d, 0)) > 0 for s in ss for d in range(a, b + 1))} for a, b in JANELAS]
    return ativas, set(series)


def imprimir_cadeias(resultados):
    print("\n5) Cadeias que ainda produzem em cada janela (receitas com algum lote; mínimo e máximo entre as sementes) e as paradas na semente 1")
    for v, nome, _, _ in BRACOS:
        por_semente = resultados[v]
        if not por_semente:
            continue
        for j, (a, b) in enumerate(JANELAS):
            contas = [len(s["cadeias"][0][j]) for s in por_semente.values()]
            total = len(por_semente[min(por_semente)]["cadeias"][1])
            paradas = sorted(por_semente[min(por_semente)]["cadeias"][1] - por_semente[min(por_semente)]["cadeias"][0][j])
            faixa = f"{min(contas)}" if min(contas) == max(contas) else f"{min(contas)} a {max(contas)}"
            print(f"{nome:16s} {a:2d}-{b:2d}   {faixa} de {total}   paradas: {', '.join(paradas) or 'nenhuma'}")


def medir_choque(dados):
    """O que se recupera depois do choque: lotes dos dias 21 a 60, estoque 30 dias depois, caixa no dia 60 e por que os locais param."""
    lotes = {g: sum(int(s.get(d, 0)) for (m, k), s in dados.items() if m == "batches" and k.split(":")[2] == receita for d in range(DIA_DO_CHOQUE + 1, 61)) for g, receita in RECEITA_DE.items()}
    estoque = {g: sum(int(regua.serie(dados, "market_stock", f"{x}:{g}")[DIA_DE_CONFERIR]) for x in "ABC") for g in ALVOS}
    caixa = {x: int(regua.serie(dados, "market_coins", x)[60]) for x in "ABC"}
    motivos = {m: sum(int(regua.serie(dados, "stopped_hours", f"site:{m}").get(d, 0)) for d in range(DIA_DO_CHOQUE + 1, 61)) for m in ("NO_FUNDS", "NO_INPUT", "OUTPUT_FULL")}
    return {"lotes": lotes, "estoque": estoque, "caixa": caixa, "motivos": motivos}


def imprimir_choque(pasta):
    print("Choque no dia 20 (rodadas de 60 dias). Lotes nos dias 21-60; estoque no dia 50 em % do alvo (bens atingidos); caixa A/B/C no dia 60; motivo das paradas. Por semente.")
    print(f"{'braço':16s} s   lotes grão/pão/lenha/minério   estoque dia 50 pão/grão/lenha/minério   caixa A/B/C dia 60       sem dinheiro / estoque cheio")
    for v, nome in VARIANTES_DO_CHOQUE:
        for semente in SEMENTES:
            caminho = f"{pasta}/{v}_p0_s{semente}_k1.csv"
            if not os.path.exists(caminho):
                continue
            dados, _ = regua.carregar(caminho)
            ultimo = max(regua.serie(dados, "pop", "alive"))
            if ultimo < 60:
                sys.exit(f"rodada curta: {caminho} vai só até o dia {ultimo}; o choque exige 60 dias")
            m = medir_choque(dados)
            l, e, c, s = m["lotes"], m["estoque"], m["caixa"], m["motivos"]
            total = sum(s.values()) or 1
            lotes = f"{l['grain']}/{l['bread']}/{l['wood']}/{l['ore']}"
            pct = "/".join(f"{100.0 * e[g] / ALVOS[g]:.0f}%" for g in ("bread", "grain", "wood", "ore"))
            print(f"{nome:16s} {semente}   {lotes:28s}   {pct:37s}   {c['A']}/{c['B']}/{c['C']}".ljust(122) + f"   {100.0 * s['NO_FUNDS'] / total:.0f}% / {100.0 * s['OUTPUT_FULL'] / total:.0f}%")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--choque":
        imprimir_choque(sys.argv[2])
        sys.exit(0)
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    resultados = {v: analisar_braco(sys.argv[1], v, devida, horas) for v, _, devida, horas in BRACOS}
    if not any(resultados.values()):
        sys.exit(f"nenhum CSV encontrado em {sys.argv[1]}")
    imprimir_itens(resultados)
    imprimir_folha(resultados)
    imprimir_medidas(resultados)
    imprimir_horizontes(resultados)
    imprimir_cadeias(resultados)
