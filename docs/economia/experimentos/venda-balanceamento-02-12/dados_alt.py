#!/usr/bin/env python3
"""E4b, flag E: aplica a `data/economy` (a CÓPIA do worktree; o `rodar_alt.sh` restaura depois) as mudanças de `patches/alt_<E|Ec>_mudancas.json` (gerado por `calc_E.py`), editando SÓ os números das linhas afetadas (o diff fica mínimo).
Uso: dados_alt.py <data/economy> <mudancas.json>"""
import json
import re
import sys
from pathlib import Path

folder = Path(sys.argv[1])
changes = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))


def patch(name, table):
    path = folder / (name + ".json")
    lines = path.read_text(encoding="utf-8").split("\n")
    pending = {(item, key) for item, fields in table.items() for key in fields}
    for i, line in enumerate(lines):
        found = re.search(r'"id": "([^"]+)"', line)
        if found and found.group(1) in table:
            for key, value in table[found.group(1)].items():
                lines[i], count = re.subn(r'("%s": )\d+' % key, r"\g<1>%d" % value, lines[i])
                assert count == 1, (name, found.group(1), key)
                pending.discard((found.group(1), key))
    assert not pending, pending
    path.write_text("\n".join(lines), encoding="utf-8")


patch("recipes", changes.get("recipes", {}))
patch("recipe_outputs", {item: {"quantity": qty} for item, qty in changes.get("recipe_outputs", {}).items()})
print("dados aplicados:", json.dumps(changes, ensure_ascii=False))
