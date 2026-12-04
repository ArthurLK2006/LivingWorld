#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Modelo analitico da progressao do oficio (habilidade `forging`), 02/12/2026.

Replica EXATA de src/sim/character/skills/skill_rule.gd (cost_to_next, gain_for_use, apply_use), lendo os
parametros de data/character/skills.json, e usa os tempos MEDIDOS (1 min de jogo = 1,25 s reais a 1x:
src/core/clock/sim_clock.gd:23; 1 dia de jogo = 30 min reais). NAO altera o jogo e NAO usa o Godot.
Python 3, so biblioteca padrao.

Como simula: UM dia de jogo por vez, com o jogador jogando seguido a 1x (as horas de dedicacao ativa sao
dias x 0,5 h). Em cada dia o mundo entrega S unidades de metal ao jogador (suprimento sustentavel), o jogador
fabrica enquanto houver metal, dinheiro e tempo de oficio (metade do dia) e o resto do dia vai para outras
atividades (coleta, contratos, deslocamentos). Regra do jogador: escolhe a receita conhecida de maior ganho por
unidade de metal (por segundo, se o metal for ilimitado) e ESPERA o metal em vez de gastar em receita pior.

O que e DADO REAL do jogo: a regra da habilidade, os dados de receitas, itens e precos, a recompra (50%) e a escala
do relogio (1,25 s por minuto de jogo e o padrao do jogo: `sim_clock.gd` a marca como [HIP], nao e medicao de experiencia).
O que e HIPOTESE a calibrar (marcado nas saidas): suprimento S, renda extra G, contratos, instrutor/mentoria, livros,
bonus de novidade, marco alternativo, `overhead_s` (20 s por fabricacao), `oficio_frac` (metade do dia em oficio) e o preco
do metal fixo em 16. O dia e avaliado por inteiro (aula e marco no inicio do dia): conservador em ate 0,5 h por fase.

Uso:  python3 modelo_progressao.py            (imprime as tabelas em markdown)
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
SK = next(s for s in json.loads((ROOT / "data/character/skills.json").read_text()) if s["id"] == "forging")
MAXL, CB, CS, GB = SK["max_level"], SK["cost_base"], SK["cost_step"], SK["gain_base"]
UP, DN, MING = SK["harder_bonus_pct"], SK["easier_penalty_pct"], SK["min_gain"]
PRO, MAS = SK["professional_level"], SK["master_level"]

SEC_PER_GAME_MIN = 1.25                      # sim_clock.gd:23
DAY_REAL_S = 1440 * SEC_PER_GAME_MIN         # 1800 s reais por dia de jogo a 1x
H_PER_DAY = DAY_REAL_S / 3600.0              # 0,5 h
BUYBACK_BP = 5000                            # data/economy/buyback_params.json (nao muda)
QUALITY_BP = {"apprentice": 10000, "professional": 20000, "master": 25000}
P_METAL = 16                                 # valor base do metal (goods.json); o ritmo paciente mediu 15 a 16
START_CASH = 100


def cost(level):
    return 0 if level >= MAXL else CB + CS * level


def gain(level, d, gap_cap=None, mult_pct=100):
    g = min(max(d, 0), MAXL) - level
    if g > 0 and gap_cap is not None:
        g = min(g, gap_cap)
    f = 100 + (UP * g if g > 0 else DN * g if g < 0 else 0)
    base = max(MING, (GB * f) // 100)        # IntMath.floor_div
    return max(MING, (base * mult_pct) // 100)


def add(level, pts, g):
    pts += g
    while level < MAXL and pts >= cost(level):
        pts -= cost(level)
        level += 1
    if level >= MAXL:
        pts = 0
    return level, pts


def tier(level, pro, mas):
    return "master" if level >= mas else "professional" if level >= pro else "apprentice"


def paid(base_value, level, pro, mas):
    value = max(1, base_value * QUALITY_BP[tier(level, pro, mas)] // 10000)
    return max(1, value * BUYBACK_BP // 10000)


def uses_single(d, l0, l1, **kw):
    lvl, pts, n = l0, 0, 0
    while lvl < l1:
        lvl, pts = add(lvl, pts, gain(lvl, d, **kw))
        n += 1
    return n


def pontos_ate(l0, l1):
    return sum(cost(l) for l in range(l0, l1))


def validar():
    esperado = [(20, 0, 25, 228), (24, 0, 25, 88), (26, 0, 25, 69), (30, 0, 25, 50), (45, 0, 25, 26),
                (70, 0, 25, 15), (45, 25, 60, 1656), (70, 25, 60, 124)]
    linhas, ok = [], True
    for d, a, b, n in esperado:
        got = uses_single(d, a, b)
        ok &= got == n
        linhas.append([d, "%d a %d" % (a, b), n, got, "ok" if got == n else "DIVERGE"])
    return ok, linhas


def rec(rid, d, m, minutes, value):
    return {"id": rid, "d": d, "m": m, "min": minutes, "value": value}


HOJE = {"espada": rec("espada", 20, 3, 20, 60), "leve": rec("leve", 45, 4, 30, 70), "pesada": rec("pesada", 70, 8, 45, 140)}


def simular(receitas, plano, l0, l1, S, G=0, c=0, pro=PRO, mas=MAS, **o):
    """Simula dia a dia ate o nivel l1.
    plano: {id: (nivel em que o jogador aprende, taxa do instrutor)}; taxa > 0 = aula paga (com mentoria, se mentor_n).
    S: metal por dia entregue ao jogador (None = ilimitado). G: moedas/dia de outra fonte (coleta, etc.).
    c: contratos de encomenda por dia (material do cliente; o jogador recebe so a taxa de servico).
    Opcoes: gap_cap, nov, mentor_n, mentor_pct, livro_pts, livro_cada, livro_max, marco (bool), marco_frac,
    overhead_s, oficio_frac, contrato_taxa_pct, contrato_extra_s, cap_dias, max_dias."""
    over, frac = o.get("overhead_s", 20), o.get("oficio_frac", 0.5)
    nov, mentor_n, mentor_pct = o.get("nov", 0), o.get("mentor_n", 0), o.get("mentor_pct", 150)
    cap_dias, max_dias, gcap = o.get("cap_dias", 3), o.get("max_dias", 3000), o.get("gap_cap")
    level, pts, cash, day, estoque = l0, 0, START_CASH, 0, 0.0
    known, crafted, mentor, usos = {}, set(), {}, {}
    metal = taxas = books = 0
    cacc = 0.0
    min_cash, titulo = cash, None
    while level < l1 and day < max_dias:
        day += 1
        if S is not None:
            estoque = min(S * cap_dias, estoque + S)
        cash += G
        for rid, (lv, fee) in plano.items():
            if rid not in known and level >= lv and cash >= fee:
                cash -= fee
                taxas += fee
                known[rid] = day
                mentor[rid] = mentor_n if fee > 0 else 0
        if o.get("livro_cada") and day % o["livro_cada"] == 0 and books < o.get("livro_max", 99):
            level, pts = add(level, pts, o.get("livro_pts", 0) + o.get("livro_mult", 0) * cost(level))
            books += 1
        if o.get("marco") and books >= 1 and level >= int(o.get("marco_frac", 0.8) * l1) and level < l1:
            titulo = day                         # marco alternativo: obra excepcional com material raro (uma descoberta)
            break
        t_left = DAY_REAL_S * frac

        def evento(r, contrato):
            nonlocal level, pts, cash, metal, t_left
            mult = mentor_pct if mentor.get(r["id"], 0) > 0 else 100
            g = gain(level, r["d"], gap_cap=gcap, mult_pct=mult)
            if r["id"] not in crafted:
                g += nov
                crafted.add(r["id"])
            if mentor.get(r["id"], 0) > 0:
                mentor[r["id"]] -= 1
            valor = paid(r["value"], level, pro, mas)
            if contrato:
                cash += valor * 2 * o.get("contrato_taxa_pct", 40) // 100    # taxa de servico = 40% do valor cheio (hipotese)
                t_left -= r["min"] * SEC_PER_GAME_MIN + over + o.get("contrato_extra_s", 60)
            else:
                cash += valor - r["m"] * P_METAL
                metal += r["m"]
                t_left -= r["min"] * SEC_PER_GAME_MIN + over
            usos[r["id"]] = usos.get(r["id"], 0) + 1
            level, pts = add(level, pts, g)

        cacc += c
        n_c = int(cacc)
        cacc -= n_c
        for _ in range(n_c):
            if not known or t_left <= 0:
                break
            evento(max((receitas[k] for k in known), key=lambda r: gain(level, r["d"], gap_cap=gcap)), True)
        while t_left > 0 and level < l1 and known:
            ok = [receitas[k] for k in known if cash >= receitas[k]["m"] * P_METAL]
            if not ok:
                break
            if S is None:
                r = max(ok, key=lambda r: gain(level, r["d"], gap_cap=gcap) / (r["min"] * SEC_PER_GAME_MIN + over))
            else:
                r = max(ok, key=lambda r: (gain(level, r["d"], gap_cap=gcap) / r["m"], -r["m"]))
                if estoque < r["m"]:
                    break                         # espera o metal em vez de gastar em receita pior
                estoque -= r["m"]
            evento(r, False)
            min_cash = min(min_cash, cash)
    cheg = level >= l1 or titulo is not None
    return {"dias": day, "horas": day * H_PER_DAY, "usos": sum(usos.values()), "por_receita": usos, "metal": metal,
            "caixa_min": min_cash, "caixa_fim": cash, "taxas": taxas, "chegou": cheg, "titulo": titulo, "nivel": level}


def fh(r):
    return "**nao chega**" if not r["chegou"] else "%.1f h (%d d)" % (r["horas"], r["dias"])


def tabela(titulo, cab, linhas, nota=None):
    print("\n### " + titulo + "\n")
    print("| " + " | ".join(cab) + " |")
    print("|" + "---|" * len(cab))
    for l in linhas:
        print("| " + " | ".join(str(x) for x in l) + " |")
    if nota:
        print("\n" + nota)


def main():
    ok, linhas = validar()
    tabela("0. Validacao da replica (usos de UMA receita so; numeros ja documentados em balanceamento-venda-02-12.md)",
           ["dificuldade", "niveis", "documentado", "modelo", "resultado"], linhas,
           "Replica da regra: **%s**. Pontos para o Profissional (nivel 25): %d; do 25 ao Mestre (nivel 60): %d." %
           ("CONFERE" if ok else "DIVERGE (nao usar os resultados)", pontos_ate(0, 25), pontos_ate(25, 60)))

    niveis = [0, 10, 20, 25, 35, 45, 55]
    lin = []
    for k, r in HOJE.items():
        lin.append(["%s (d%d, %d metal)" % (k, r["d"], r["m"])] +
                   ["%d (%.1f)" % (gain(L, r["d"]), gain(L, r["d"]) / r["m"]) for L in niveis])
    tabela("1. Pontos por uso e, entre parenteses, por unidade de metal, em cada nivel (receitas de hoje)",
           ["receita"] + ["nivel %d" % L for L in niveis], lin,
           "Quando a dificuldade fica abaixo do nivel o ganho cai a 1 ponto por uso (piso). A espada (d20) rende 4 a 1 pontos por uso do nivel 20 em diante.")

    S_grade = [None, 12, 6, 3]
    rotulo = lambda s: "ilimitado" if s is None else "%d metal/dia" % s

    lin = []
    for s in S_grade:
        a = simular(HOJE, {"espada": (0, 0)}, 0, 25, s, G=40)
        b = simular(HOJE, {"espada": (0, 0), "leve": (0, 0)}, 25, 60, s, G=40)
        lin.append([rotulo(s), fh(a), a["usos"], a["metal"], fh(b), b["usos"], b["metal"]])
    tabela("2. HOJE sem instrutor (espada ate o 25; de 25 a 60 espada e armadura leve, porque a pesada so abre para Mestre) com 40 moedas/dia de outra renda (o limite da linha ilimitada e o caixa, nao o metal)",
           ["suprimento", "Aprendiz>Profissional", "usos", "metal", "Profissional>Mestre", "usos", "metal"], lin,
           "Sem outra renda o Aprendiz trava em 3 espadas (caixa de 100 e perda de cerca de 18 por espada). Sem a armadura pesada o Mestre exige cerca de 1.656 fabricacoes (a espada e a armadura leve rendem 1 ponto por uso no piso): **na pratica so se chega a Mestre comprando a armadura pesada do instrutor**.")

    plano_i = {"espada": (0, 0), "leve": (0, 400), "pesada": (25, 1200)}
    lin = []
    for s in S_grade:
        a = simular(HOJE, plano_i, 0, 25, s, G=400)
        b = simular(HOJE, plano_i, 25, 60, s, G=400)
        lin.append([rotulo(s), fh(a), a["usos"], a["metal"], a["taxas"], fh(b), b["usos"], b["metal"]])
    tabela("3. HOJE com o instrutor da DEC-243 sem limite (compra a leve no nivel 0 por 400 e a pesada no 25 por 1.200; renda de 400/dia so para nao travar)",
           ["suprimento", "Aprendiz>Profissional", "usos", "metal", "taxas", "Profissional>Mestre", "usos", "metal"], lin,
           "Com metal ilimitado o atalho leva o Aprendiz ao Profissional em 26 fabricacoes: **pagar o instrutor compra o titulo quase sem pratica**, o que Arthur nao quer.")

    # 4. escada coerente: limiares 20/45 (so dados de skills.json do forging) com as mesmas tres receitas
    PRO2, MAS2 = 20, 45
    plano_e = {"espada": (0, 0), "leve": (PRO2, 0), "pesada": (MAS2, 0)}
    print("\nPontos: Aprendiz>Profissional %d (hoje %d); Profissional>Mestre %d (hoje %d)." %
          (pontos_ate(0, PRO2), pontos_ate(0, 25), pontos_ate(PRO2, MAS2), pontos_ate(25, 60)))
    lin = []
    for s in S_grade:
        a = simular(HOJE, plano_e, 0, PRO2, s, G=40, pro=PRO2, mas=MAS2)
        b = simular(HOJE, plano_e, PRO2, MAS2, s, G=40, pro=PRO2, mas=MAS2)
        lin.append([rotulo(s), fh(a), a["usos"], a["metal"], fh(b), b["usos"], b["metal"], b["por_receita"]])
    tabela("4. ESCADA COERENTE: Profissional no nivel 20 e Mestre no 45 (2 numeros em skills.json), mesmas 3 receitas, abrindo no marco (sem instrutor)",
           ["suprimento", "Aprendiz>Profissional", "usos", "metal", "Profissional>Mestre", "usos", "metal", "receitas (P>M)"], lin)


    print("\nOnde se gastam os 228 usos da espada hoje: do nivel 0 ao 20 = %d usos; do 20 ao 25 = %d usos (a espada de d20 so rende 4 a 1 ponto por uso depois do 20)." %
          (uses_single(20, 0, 20), uses_single(20, 20, 25)))

    # 5. DESENHO Q: escada coerente (limiares 20/45) + menos metal por receita (espada 2, leve 3, pesada 5)
    Q = {"espada": rec("espada", 20, 2, 20, 60), "leve": rec("leve", 45, 3, 30, 70), "pesada": rec("pesada", 70, 5, 45, 140)}
    lin = []
    for s in S_grade:
        a = simular(Q, plano_e, 0, PRO2, s, G=40, pro=PRO2, mas=MAS2)
        b = simular(Q, plano_e, PRO2, MAS2, s, G=40, pro=PRO2, mas=MAS2)
        lin.append([rotulo(s), fh(a), a["usos"], a["metal"], a["caixa_min"], fh(b), b["usos"], b["metal"], b["caixa_min"]])
    tabela("5. DESENHO Q: limiares 20/45 e menos metal por receita (espada 2, leve 3, pesada 5), sem instrutor, 40 moedas/dia de outra renda",
           ["suprimento", "Aprendiz>Profissional", "usos", "metal", "caixa min.", "Profissional>Mestre", "usos", "metal", "caixa min."], lin)
    # 6. metal consumido (rota que gasta o metal na ordem de maior ganho por metal; renda de 400/dia so para o caixa nao ser o limite)
    lin = []
    for nome, rr, pl, pa, ma in (("hoje (limiares 25/60, 3 receitas, so marcos)", HOJE, {"espada": (0, 0), "leve": (25, 0), "pesada": (60, 0)}, 25, 60),
                                 ("limiares 20/45", HOJE, plano_e, 20, 45), ("desenho Q (20/45 e metal 2/3/5)", Q, plano_e, 20, 45)):
        a = simular(rr, pl, 0, pa, None, G=400, pro=pa, mas=ma)
        b = simular(rr, pl, pa, ma, None, G=400, pro=pa, mas=ma)
        lin.append([nome, pontos_ate(0, pa), a["usos"], a["metal"], "%.1f" % (pontos_ate(0, pa) / a["metal"]), "%.1f" % (a["metal"] / 20.0),
                    pontos_ate(pa, ma), b["usos"], b["metal"], "%.1f" % (pontos_ate(pa, ma) / b["metal"]), "%.1f" % (b["metal"] / 50.0)])
    tabela("6. Metal que cada desenho consome e o suprimento diario que as janelas de Arthur exigem (Aprendiz>Profissional em 10 h = 20 dias de jogo; Profissional>Mestre em 25 h = 50 dias)",
           ["desenho", "pontos A>P", "usos", "metal", "pontos/metal", "metal/dia p/ 10 h", "pontos P>M", "usos", "metal", "pontos/metal", "metal/dia p/ 25 h"], lin,
           "Suprimento exigido = metal da rota dividido pelos dias da janela. Quanto metal por dia o mundo consegue entregar ao jogador sem quebrar a economia e o que a mina e a fundicao dos NPCs produzem e consomem sao medidas do E4a e do E4b (estudo da sustentabilidade das cadeias), nao desta conta.")

    Q2 = {"espada": rec("espada", 20, 2, 20, 60), "leve": rec("leve", 45, 2, 30, 70), "pesada": rec("pesada", 70, 4, 45, 140)}
    # 7. rotas com as alavancas ESPECIAIS (HIPOTESES a calibrar), desenho Q, S = 6 metal/dia, 40 moedas/dia
    plano_a = {"espada": (0, 0), "leve": (20, 0), "pesada": (45, 0)}
    plano_b = {"espada": (0, 0), "leve": (20, 0), "pesada": (45, 0)}
    inst_a = {"espada": (0, 0), "leve": (17, 100), "pesada": (45, 0)}      # aula com tolerancia de 3 niveis antes do marco
    inst_b = {"espada": (0, 0), "leve": (20, 0), "pesada": (42, 300)}
    alav = {
        "contratos (1 a cada 2 dias, material do cliente, taxa de 40%)": ({"c": 0.5}, {"c": 0.5}, None, None),
        "instrutor (aula 3 niveis antes do marco + mentoria de 6 usos x1,25)": ({"mentor_n": 6, "mentor_pct": 125}, {"mentor_n": 6, "mentor_pct": 125}, inst_a, inst_b),
        "descobertas/livros (1 a cada 10 dias, vale 1 nivel de pontos, ate 3)": ({"livro_mult": 1, "livro_cada": 10, "livro_max": 3}, {"livro_mult": 1, "livro_cada": 10, "livro_max": 3}, None, None),
        "novidade (+20 pontos na 1a fabricacao de cada receita)": ({"nov": 20}, {"nov": 20}, None, None),
        "marco alternativo (titulo aos 95% com 1 descoberta)": ({"marco": True, "marco_frac": 0.95, "livro_cada": 10, "livro_max": 1}, {"marco": True, "marco_frac": 0.95, "livro_cada": 10, "livro_max": 1}, None, None),
    }

    def rodar(escolhidas, S=6, G=40, receitas=Q2):
        ka, kb = {}, {}
        pa, pb = dict(plano_a), dict(plano_b)
        for nome in escolhidas:
            a_, b_, ia, ib = alav[nome]
            for k, v in a_.items():
                if k in ("livro_cada", "livro_max") and k in ka and nome.startswith("marco"):
                    continue
                ka[k] = v
            for k, v in b_.items():
                if k in ("livro_cada", "livro_max") and k in kb and nome.startswith("marco"):
                    continue
                kb[k] = v
            if ia:
                pa = ia
            if ib:
                pb = ib
        a = simular(receitas, pa, 0, 20, S, G=G, pro=20, mas=45, **ka)
        b = simular(receitas, pb, 20, 45, S, G=G, pro=20, mas=45, **kb)
        return a, b

    nomes = list(alav)
    a0, b0 = rodar([])
    lin = [["Pratica convencional (so o desenho Q2)", fh(a0), "-", a0["usos"], fh(b0), "-", b0["usos"]]]
    for n in nomes:
        a, b = rodar([n])
        lin.append(["+ " + n, fh(a), "%d%%" % round(100 * (1 - a["horas"] / a0["horas"])), a["usos"], fh(b), "%d%%" % round(100 * (1 - b["horas"] / b0["horas"])), b["usos"]])
    a, b = rodar(nomes)
    lin.append(["**TUDO junto (planeja bem)**", fh(a), "%d%%" % round(100 * (1 - a["horas"] / a0["horas"])), a["usos"], fh(b), "%d%%" % round(100 * (1 - b["horas"] / b0["horas"])), b["usos"]])
    tabela("7. ROTAS no desenho Q2 (metal 2/2/4) com 6 metal/dia e 40 moedas/dia (tamanho das alavancas = HIPOTESES a calibrar)",
           ["rota", "Aprendiz>Profissional", "menos tempo", "usos", "Profissional>Mestre", "menos tempo", "usos"], lin)

    lin = []
    for n in nomes:
        a, b = rodar([x for x in nomes if x != n])
        lin.append(["tudo MENOS " + n.split(" (")[0], fh(a), "%d%%" % round(100 * (1 - a["horas"] / a0["horas"])), fh(b), "%d%%" % round(100 * (1 - b["horas"] / b0["horas"]))])
    lin.append(["so a pratica (nenhuma alavanca)", fh(a0), "0%", fh(b0), "0%"])
    tabela("8. Nenhuma rota e obrigatoria: tirar UMA alavanca por vez (mesmas hipoteses)", ["rota", "Aprendiz>Profissional", "menos tempo", "Profissional>Mestre", "menos tempo"], lin)

    # 9. mesma conta com o desenho Q2 (metal 2/2/4): menos metal por ponto na faixa do Mestre
    Q2 = {"espada": rec("espada", 20, 2, 20, 60), "leve": rec("leve", 45, 2, 30, 70), "pesada": rec("pesada", 70, 4, 45, 140)}
    a2 = simular(Q2, plano_e, 0, 20, None, G=400, pro=20, mas=45)
    b2 = simular(Q2, plano_e, 20, 45, None, G=400, pro=20, mas=45)
    aq, bq = simular(Q, plano_e, 0, 20, None, G=400, pro=20, mas=45), simular(Q, plano_e, 20, 45, None, G=400, pro=20, mas=45)
    tabela("9. Desenho Q (metal 2/3/5) contra Q2 (metal 2/2/4): metal consumido e suprimento exigido",
           ["desenho", "metal A>P", "metal/dia p/ 10 h", "metal P>M", "metal/dia p/ 25 h", "receitas P>M"],
           [["Q  (2/3/5)", aq["metal"], "%.1f" % (aq["metal"] / 20.0), bq["metal"], "%.1f" % (bq["metal"] / 50.0), dict(bq["por_receita"])],
            ["Q2 (2/2/4)", a2["metal"], "%.1f" % (a2["metal"] / 20.0), b2["metal"], "%.1f" % (b2["metal"] / 50.0), dict(b2["por_receita"])]])

    lin = []
    for S in (2, 3, 4, 6, 9, 12, None):
        a = simular(Q2, plano_e, 0, 20, S, G=40, pro=20, mas=45)
        b = simular(Q2, plano_e, 20, 45, S, G=40, pro=20, mas=45)
        of = "-" if S is None else "%.1f%%" % (100.0 * (S / 2.0) * (20 * SEC_PER_GAME_MIN + 20) / DAY_REAL_S)
        lin.append([rotulo(S), fh(a), fh(b), of])
    tabela("10. Sensibilidade ao suprimento: so a pratica no desenho Q2 (o tempo de oficio por dia mostra que a fabricacao ocupa pouco do dia; o resto e coleta, contratos e deslocamento)",
           ["suprimento", "Aprendiz>Profissional", "Profissional>Mestre", "fabricacao (espada) no dia"], lin)
    return ok


if __name__ == "__main__":
    main()
