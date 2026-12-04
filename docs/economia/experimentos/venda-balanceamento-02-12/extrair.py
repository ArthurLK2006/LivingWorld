#!/usr/bin/env python3
"""E1 (02/12/2026): lê os logs do GUT, separa as linhas `CSV,...` e grava UM .csv por rodada em saida/.

Uso: python3 -I extrair.py <pasta_saida> <log1> [<log2> ...]

O nome do arquivo vem da linha `meta` do próprio log: <protocolo>_<patamar>_<recompra>.csv
(controle: `controle-p1_aprendiz_5000.csv`; o controle não vende, a recompra do dado não interfere).
Cada arquivo traz as linhas na ordem do log, sem o prefixo `CSV,`: o primeiro campo é o tipo
(`cols_*` = os nomes das colunas de cada tipo; `meta`, `day`, `cycle` e `end` = os dados).
"""
import os
import re
import sys

ANSI = re.compile(r"\x1b\[[0-9;]*m")


def lines_of(path):
    rows = []
    status = {"passing": None, "failing": None}
    with open(path, encoding="utf-8", errors="replace") as handle:
        for raw in handle:
            line = ANSI.sub("", raw).strip()
            if line.startswith("CSV,"):
                rows.append(line[4:])
                continue
            found = re.match(r"^(Passing|Failing) Tests\s+(\d+)", line)
            if found:
                status[found.group(1).lower()] = int(found.group(2))
    return rows, status


def main(out_dir, logs):
    os.makedirs(out_dir, exist_ok=True)
    bad = 0
    for log in logs:
        rows, status = lines_of(log)
        meta = [r.split(",") for r in rows if r.startswith("meta,")]
        ends = [r for r in rows if r.startswith("end,")]
        if len(meta) != 1 or len(ends) != 1:
            print("FALHA  %s: meta=%d end=%d (rodada incompleta)" % (log, len(meta), len(ends)))
            bad += 1
            continue
        label = meta[0][1]
        cycles = sum(1 for r in rows if r.startswith("cycle,"))
        days = sum(1 for r in rows if r.startswith("day,"))
        with open(os.path.join(out_dir, label + ".csv"), "w", encoding="utf-8") as out:
            out.write("\n".join(rows) + "\n")
        verdict = "OK" if status["failing"] in (0, None) and status["passing"] == 1 else "ASSERCAO"
        print("%-7s %-34s ciclos=%2d dias=%2d testes passando=%s falhando=%s" % (verdict, label, cycles, days, status["passing"], status["failing"]))
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1], sys.argv[2:]))
