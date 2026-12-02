#!/usr/bin/env python3
"""E4a: aplica um CHOQUE DE DADOS numa cópia dos JSON da economia (o `rodar_sist.sh` restaura os originais antes e depois de cada rodada).
Uso: dados_choque.py <pasta data/economy> <choque>
Choques: nenhum | ore_meio | madeira_meio | caixa_meio | pao_sem_demanda | metal_mais25 | metal_menos25
"""
import json
import sys
from pathlib import Path


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    folder = Path(sys.argv[1])
    shock = sys.argv[2]
    if shock == "nenhum":
        return
    if shock in ("ore_meio", "madeira_meio"):
        good = "ore" if shock == "ore_meio" else "wood"
        path = folder / "market_targets.json"
        rows = load(path)
        for row in rows:
            if row["good_id"] == good:
                row["initial_stock"] = row["initial_stock"] // 2
        save(path, rows)
    elif shock == "caixa_meio":
        path = folder / "owner_kinds.json"
        rows = load(path)
        for row in rows:
            if row["id"] == "market":
                row["initial_balance"] = 1500
        save(path, rows)
    elif shock == "pao_sem_demanda":
        path = folder / "goods.json"
        rows = load(path)
        for row in rows:
            if row["id"] == "bread":
                row.pop("need_id", None)
                row.pop("need_relief", None)
        save(path, rows)
    elif shock in ("metal_mais25", "metal_menos25"):
        path = folder / "goods.json"
        rows = load(path)
        for row in rows:
            if row["id"] == "metal":
                row["base_value"] = 20 if shock == "metal_mais25" else 12
        save(path, rows)
    else:
        sys.exit("choque desconhecido: " + shock)


main()
