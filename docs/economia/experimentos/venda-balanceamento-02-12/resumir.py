#!/usr/bin/env python3
"""E1 (02/12/2026): resume os .csv de saida/ (UM por rodada) nas tabelas do relatório.

Uso: python3 -I resumir.py <pasta_saida>   (imprime e grava <pasta_saida>/resumo.txt)

Convenção: `dia 0` = o PRIMEIRO dia; o dia N começa N x 24 h depois do começo da rodada (minuto 345 = 05:45 do mundo novo).
`paid típica` = a mediana do que a venda pagou na rodada (sem venda paga: o valor da peça x recompra do dado).
Líquido do ciclo = paid - custo do metal; ciclo com a venda recusada nos três mercados conta paid = 0 (a peça encalha).
"""
import collections
import glob
import os
import statistics
import sys

PLANNED = {"aprendiz": "common", "profissional": "well_made", "mestre": "excellent"}
TIER_ORDER = ["aprendiz", "profissional", "mestre"]
CRAFT_GAME_MIN = 20  # duração da receita da espada, em minutos de jogo
REAL_MIN_PER_CRAFT = CRAFT_GAME_MIN * 1.25 / 60.0  # 1 minuto de jogo ~ 1,25 s reais a 1x
CRAFT_METAL = 3
NO_FUNDS = "ECON_MARKET_NO_FUNDS"


def load(path):
    cols = {}
    data = {"meta": [], "cycle": [], "day": [], "end": []}
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            parts = line.rstrip("\n").split(",")
            if parts[0].startswith("cols_"):
                cols[parts[0][5:]] = parts[1:]
            elif parts[0] in data:
                data[parts[0]].append(dict(zip(cols[parts[0]], parts[1:])))
    return data


def mean(values):
    return statistics.mean(values) if values else None


def f1(value):
    return "-" if value is None else "%.1f" % value


def stats(data):
    meta, end = data["meta"][0], data["end"][0]
    cyc, days = data["cycle"], data["day"]
    live = [c for c in cyc if c["skipped"] == "0"]
    nets = [int(c["net"]) for c in live]
    third = max(1, len(nets) // 3)
    sale, buy = collections.Counter(), collections.Counter()
    first_nofunds = None
    for c in cyc:
        for token in filter(None, c["sale_refusals"].split("|")):
            market, code = token.split(":")
            sale[(market, code)] += 1
            if code == NO_FUNDS and first_nofunds is None:
                first_nofunds = int(c["day"])
        for token in filter(None, c["buy_refusals"].split("|")):
            market, code = token.split(":")
            buy[(market, code)] += 1
    paids = [int(c["paid"]) for c in live if int(c["paid"]) > 0]
    values = [int(c["item_value"]) for c in live if int(c["item_value"]) > 0]
    typical = int(statistics.median(paids)) if paids else (int(values[0]) * int(meta["bp"]) // 10000 if values else None)
    below = {}
    for market in "abc":
        below[market] = next((int(r["day"]) for r in days if typical is not None and int(r["bal_" + market]) < typical), None)
    skipped_days = [int(c["day"]) for c in cyc if c["skipped"] == "1"]
    dry = next((int(r["day"]) for r in days if all(int(r["stock_" + m]) < CRAFT_METAL for m in "abc")), None)
    planned = PLANNED[meta["tier"]]
    drift = [(int(c["day"]), c["quality_tier"]) for c in live if c["quality_tier"] != planned]
    held = set(int(r["created"]) - int(r["destroyed"]) - int(r["topped_up"]) for r in days)
    ledger_ok = all(int(r["sum_all"]) == int(r["created"]) - int(r["destroyed"]) for r in days)
    conserved = (len(held) == 1 and ledger_ok and int(end["created_end"]) - int(end["topped_up"]) == int(end["created_start"])
                 and end["pieces_ok"] == "1" and end["forged_ok"] == "1" and end["broken_days"] == "")
    paid_by = {m: 0 for m in "ABC"}
    cost_by = {m: 0 for m in "ABC"}
    for c in live:
        cost_by[c["buy_market"]] += int(c["cost"])
        if c["sale_market"]:
            paid_by[c["sale_market"]] += int(c["paid"])
    last = days[-1]
    return {"paid_by": paid_by, "cost_by": cost_by,
        "meta": meta, "end": end, "days": days, "cycles": cyc, "live": live, "n": len(live), "skipped": len(cyc) - len(live),
        "skipped_days": skipped_days, "mean": mean(nets), "min": min(nets) if nets else None, "max": max(nets) if nets else None,
        "acc": sum(nets), "pos": sum(1 for n in nets if n > 0), "first_third": mean(nets[:third]), "last_third": mean(nets[-third:]),
        "cost_mean": mean([int(c["cost"]) for c in live]), "cost_first": mean([int(c["cost"]) for c in live[:third]]),
        "cost_last": mean([int(c["cost"]) for c in live[-third:]]), "topped_up": int(end["topped_up"]), "unsold": int(end["unsold"]),
        "sale": sale, "buy": buy, "first_nofunds": first_nofunds, "typical": typical, "below": below, "dry": dry,
        "drift": drift, "level_end": int(end["level_end"]), "conserved": conserved, "held": held, "ledger_ok": ledger_ok,
        "final": [int(last["bal_" + m]) for m in "abc"], "stock_final": [int(last["stock_" + m]) for m in "abc"],
        "price_final": [int(last["price_" + m]) for m in "abc"], "alive": int(last["npc_alive"]), "dead": int(last["npc_dead"]),
        "npc_funds": int(last["npc_funds"]), "player": int(last["player"]), "destroyed_same": end["destroyed_start"] == end["destroyed_end"],
        "nets": nets,
    }


def table(header, rows):
    widths = [max(len(str(x)) for x in col) for col in zip(header, *rows)]
    lines = ["  ".join(str(x).ljust(w) for x, w in zip(header, widths)).rstrip()]
    for row in rows:
        lines.append("  ".join(str(x).ljust(w) for x, w in zip(row, widths)).rstrip())
    return lines


def refusals(counter):
    return ", ".join("%s:%s x%d" % (m.upper(), code.replace("ECON_", ""), n) for (m, code), n in sorted(counter.items())) or "-"


def main(out_dir):
    rounds = {}
    for path in sorted(glob.glob(os.path.join(out_dir, "*.csv"))):
        data = load(path)
        if not data["meta"] or not data["end"]:
            continue
        s = stats(data)
        rounds[(s["meta"]["protocol"], s["meta"]["tier"], int(s["meta"]["bp"]))] = s
    out = []
    out.append("E1: resumo das %d rodadas de %s (dia 0 = primeiro dia)" % (len(rounds), out_dir))
    zero = set(tuple(s["days"][0][k] for k in ("bal_a", "bal_b", "bal_c", "stock_a", "stock_b", "stock_c", "price_a", "price_b", "price_c", "player", "npc_alive", "npc_funds", "sum_all")) for s in rounds.values())
    out.append("Condições do dia 0 (saldos, estoque e preço do metal em A/B/C, jogador, NPCs vivos e dinheiro, soma das contas): %s em todas as %d rodadas: %s" % (
        "IDÊNTICAS" if len(zero) == 1 else "DIFERENTES (%d variantes)" % len(zero), len(rounds), sorted(zero)[0]))
    out.append("")
    out.append("== 1. COM VENDA: por patamar x recompra x protocolo (líquido por ciclo = paid - metal; capital = dinheiro de teste somado) ==")
    header = ["patamar", "bp", "proto", "ciclos", "pulados", "liq_med", "min", "max", "liq_acum", "ciclos>0", "capital", "encalhadas", "1a NO_FUNDS", "recusas de venda (mercado:código)", "saldo final A/B/C", "controle A/B/C", "dif vs controle"]
    rows = []
    for tier in TIER_ORDER:
        for proto in ("p1", "p2"):
            ctl = next((s for (p, t, b), s in sorted(rounds.items()) if p == "controle-" + proto and t == tier), None)
            for bp in (5000, 6000, 7000):
                s = rounds.get((proto, tier, bp))
                if s is None:
                    continue
                cf = ctl["final"] if ctl else None
                rows.append([tier, bp, proto, s["n"], s["skipped"], f1(s["mean"]), s["min"], s["max"], s["acc"], "%d/%d" % (s["pos"], s["n"]), s["topped_up"], s["unsold"],
                             "-" if s["first_nofunds"] is None else "dia %d" % s["first_nofunds"], refusals(s["sale"]),
                             "/".join(map(str, s["final"])), "/".join(map(str, cf)) if cf else "-", "/".join("%+d" % (a - b) for a, b in zip(s["final"], cf)) if cf else "-"])
    out += table(header, rows)
    out.append("")
    out.append("== 2. DERIVADOS: líquido por minuto (só da forja: 20 min de jogo = %.4f min reais, sem deslocamento); tendência; metal; mercados abaixo da paid típica ==" % REAL_MIN_PER_CRAFT)
    header = ["patamar", "bp", "proto", "paid_tip", "liq/min_jogo", "liq/min_real", "liq 1o terço", "liq último terço", "metal 1o terço", "metal último terço", "1o dia sem metal (ciclo)", "1o dia estoque<3 nos 3", "dia mercado<paid A/B/C", "idem no controle", "nível fim", "faixa fora do patamar"]
    rows = []
    for tier in TIER_ORDER:
        for proto in ("p1", "p2"):
            for bp in (5000, 6000, 7000):
                s = rounds.get((proto, tier, bp))
                if s is None:
                    continue
                per_game = None if s["mean"] is None else s["mean"] / CRAFT_GAME_MIN
                per_real = None if s["mean"] is None else s["mean"] / REAL_MIN_PER_CRAFT
                ctl = next((c for (p, t, b), c in sorted(rounds.items()) if p == "controle-" + proto and t == tier), None)
                ctl_below = "-"
                if ctl is not None and s["typical"] is not None:
                    firsts = [next((int(r["day"]) for r in ctl["days"] if int(r["bal_" + m]) < s["typical"]), None) for m in "abc"]
                    ctl_below = "/".join("-" if d is None else "d%d" % d for d in firsts)
                rows.append([tier, bp, proto, s["typical"], f1(per_game), f1(per_real), f1(s["first_third"]), f1(s["last_third"]), f1(s["cost_first"]), f1(s["cost_last"]),
                             "-" if not s["skipped_days"] else "dia %d" % s["skipped_days"][0], "-" if s["dry"] is None else "dia %d" % s["dry"],
                             "/".join("-" if s["below"][m] is None else "d%d" % s["below"][m] for m in "abc"), ctl_below, s["level_end"],
                             "-" if not s["drift"] else "a partir do dia %d (%s)" % s["drift"][0]])
    out += table(header, rows)
    out.append("")
    out.append("== 3. MUNDO NO FIM x CONTROLE (saldos, estoque e preço do metal em A/B/C; NPCs vivos/mortos e dinheiro; jogador) ==")
    header = ["rodada", "saldos A/B/C", "estoque A/B/C", "preço A/B/C", "NPC vivos/mortos", "dinheiro NPCs", "jogador", "metal: recusas de compra", "dinheiro destruído = início", "mercados receberam (metal) A/B/C", "mercados pagaram (venda) A/B/C"]
    rows = []
    for key, s in sorted(rounds.items(), key=lambda kv: (kv[0][1] != "", TIER_ORDER.index(kv[0][1]), kv[0][0], kv[0][2])):
        rows.append(["%s %s %d" % (key[0], key[1], key[2]), "/".join(map(str, s["final"])), "/".join(map(str, s["stock_final"])), "/".join(map(str, s["price_final"])),
                     "%d/%d" % (s["alive"], s["dead"]), s["npc_funds"], s["player"], refusals(s["buy"]), "sim" if s["destroyed_same"] else "NÃO",
                     "/".join(str(s["cost_by"][m]) for m in "ABC"), "/".join(str(s["paid_by"][m]) for m in "ABC")])
    out += table(header, rows)
    out.append("")
    out.append("== 4. CONSERVAÇÃO (criado - destruído - capital de teste constante; soma das contas = criado - destruído; peças; metal destruído = 3 por espada; validate) ==")
    header = ["rodada", "conservou", "criado-destruído-capital (valores)", "livro-razão fecha", "capital de teste", "peças feitas/vendidas/encalhadas", "dia com quebra"]
    rows = []
    for key, s in sorted(rounds.items(), key=lambda kv: (TIER_ORDER.index(kv[0][1]), kv[0][0], kv[0][2])):
        rows.append(["%s %s %d" % (key[0], key[1], key[2]), "SIM" if s["conserved"] else "NÃO", sorted(s["held"]), "sim" if s["ledger_ok"] else "NÃO", s["topped_up"],
                     "%s/%s/%s" % (s["end"]["made"], s["end"]["sold"], s["end"]["unsold"]), s["end"]["broken_days"] or "-"])
    out += table(header, rows)
    out.append("")
    out.append("== 5. DETALHE POR DIA (começo do dia): saldos A/B/C | estoque A/B/C | preço A/B/C | jogador | capital | NPC vivos, dinheiro | nível; e o líquido de cada ciclo ==")
    for key, s in sorted(rounds.items(), key=lambda kv: (TIER_ORDER.index(kv[0][1]), kv[0][0], kv[0][2])):
        out.append("-- %s %s recompra %d (paid típica %s) --" % (key[0], key[1], key[2], s["typical"]))
        for r in s["days"]:
            out.append("  d%-2s A/B/C %5s/%5s/%5s | est %2s/%2s/%2s | pr %2s/%2s/%2s | jog %4s | cap %4s | NPC %s, %6s | nv %s" % (
                r["day"], r["bal_a"], r["bal_b"], r["bal_c"], r["stock_a"], r["stock_b"], r["stock_c"], r["price_a"], r["price_b"], r["price_c"], r["player"], r["topped_up"], r["npc_alive"], r["npc_funds"], r["level"]))
        out.append("  líquidos por ciclo: %s" % (" ".join(str(c["net"]) if c["skipped"] == "0" else "pulado" for c in s["cycles"])))
        out.append("  mercados da compra: %s | da venda: %s" % ("".join(c["buy_market"] or "-" for c in s["cycles"]), "".join(c["sale_market"] or "-" for c in s["cycles"])))
    out.append("")
    out.append("== 6. EFEITO DA VENDA CONTRA O CONTROLE (saldo da rodada - saldo do controle, em A/B/C, no começo de cada dia; e o dinheiro dos NPCs) ==")
    for key, s in sorted(rounds.items(), key=lambda kv: (TIER_ORDER.index(kv[0][1]), kv[0][0], kv[0][2])):
        if key[0].startswith("controle"):
            continue
        ctl = next((c for (p, t, b), c in sorted(rounds.items()) if p == "controle-" + key[0] and t == key[1]), None)
        if ctl is None:
            continue
        diffs = []
        for r, q in zip(s["days"], ctl["days"]):
            diffs.append("d%s:%s" % (r["day"], "/".join("%+d" % (int(r["bal_" + m]) - int(q["bal_" + m])) for m in "abc")))
        out.append("-- %s %s recompra %d: %s | NPC dinheiro fim %+d, vivos %+d" % (key[0], key[1], key[2], " ".join(diffs), s["npc_funds"] - ctl["npc_funds"], s["alive"] - ctl["alive"]))
    text = "\n".join(out) + "\n"
    with open(os.path.join(out_dir, "resumo.txt"), "w", encoding="utf-8") as handle:
        handle.write(text)
    print(text)
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
