"""Tabela em markdown das corridas do ferreiro (40 dias, 3 sementes): dinheiro, peças, preço do metal, resultado do ofício, dia do nível, hash."""
import csv, collections, sys, os
def ler(caminho):
    p = collections.defaultdict(dict); fim = {}
    for dia, metrica, chave, valor in list(csv.reader(open(caminho, encoding="utf-8")))[1:]:
        if metrica == "player":
            try: p[int(dia)][chave] = int(valor)
            except ValueError: pass
        elif metrica == "end":
            fim[chave] = valor
    return p, fim
def linha(rot, semente, caminho):
    p, fim = ler(caminho)
    f = p[max(p)]
    def dia_nivel(n):
        d = next((d for d in sorted(p) if p[d].get("forja_nivel", 0) >= n), None)
        return "—" if d is None else str(d)
    pecas = max(1, f.get("pecas_vendidas", 0)); metal = max(1, f.get("comprado_metal", 0))
    return "| %s | %d | %s | %s | %s | %s | %d | %.1f | %.1f | %+d | %s | %s | %s | `%s` |" % (
        rot, semente, p.get(10, {}).get("funds"), p.get(20, {}).get("funds"), p.get(30, {}).get("funds"), f.get("funds"),
        f.get("fabricadas", 0), f.get("gasto_metal", 0) / metal, f.get("renda_pecas", 0) / pecas, f.get("renda_pecas", 0) - f.get("gasto_metal", 0),
        dia_nivel(20), dia_nivel(25), f.get("forja_nivel"), fim.get("state_hash", "?")[:12])
print("| caso | semente | fundos d10 | d20 | d30 | d40 | espadas | $/metal | $/espada | resultado do ofício | dia nível 20 | dia nível 25 | nível final | hash |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
casos = [("hoje (oficial, sem pacote)", "saida/ferreiro_hoje_s%d.csv", [1]), ("pacote (3 por semana, fundição)", "saida_fluxo/sk3_ferreiro_s%d.csv", [1, 2, 3]),
         ("v1: recompra 80%, 2 metais", "saida_fab/v1_ferreiro_s%d.csv", [1, 2, 3]), ("v6: 2 metais, valor da espada 100, recompra 50%", "saida_fab/v6_ferreiro_s%d.csv", [1, 2, 3]), ("v4: v1 + dificuldade 28", "saida_fab/v4_ferreiro_s%d.csv", [1, 2, 3]),
         ("v5: v4 + multiplicadores 1,5 e 2,0", "saida_fab/v5_ferreiro_s%d.csv", [1, 2, 3]), ("v2: v1 + dificuldade 35", "saida_fab/v2_ferreiro_s%d.csv", [1]), ("v3: recompra 100%, 3 metais", "saida_fab/v3_ferreiro_s%d.csv", [1])]
for rot, padrao, sementes in casos:
    for s in sementes:
        c = padrao % s
        if os.path.exists(c): print(linha(rot, s, c))
