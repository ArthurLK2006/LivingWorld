#!/usr/bin/env python3
"""E4b: gera `patches/alt_E.patch.txt` e `patches/alt_Ec.patch.txt` (diff de `data/economy/recipes.json` e `recipe_outputs.json`) aplicando `dados_alt.py` a cópias dos arquivos de `HEAD` (não toca no `data/` do worktree)."""
import subprocess
import tempfile
from pathlib import Path

WT = Path("/Users/arthurlk/LivingWorld/.worktrees/exp-e4b")
HERE = Path(__file__).resolve().parent
for variant in ("E", "Ec"):
    with tempfile.TemporaryDirectory() as tmp:
        old, new = Path(tmp) / "old", Path(tmp) / "new"
        old.mkdir()
        new.mkdir()
        for name in ("recipes", "recipe_outputs"):
            text = subprocess.run(["git", "-C", str(WT), "show", f"HEAD:data/economy/{name}.json"], capture_output=True, text=True, check=True).stdout
            (old / f"{name}.json").write_text(text, encoding="utf-8")
            (new / f"{name}.json").write_text(text, encoding="utf-8")
        subprocess.run(["python3", str(HERE / "dados_alt.py"), str(new), str(HERE / "patches" / f"alt_{variant}_mudancas.json")], check=True, capture_output=True)
        out = subprocess.run(["git", "diff", "--no-index", "--no-color", "--src-prefix=a/data/economy/", "--dst-prefix=b/data/economy/", "old", "new"], cwd=tmp, capture_output=True, text=True).stdout
        out = out.replace("a/data/economy/old/", "a/data/economy/").replace("b/data/economy/new/", "b/data/economy/")
    (HERE / "patches" / f"alt_{variant}.patch.txt").write_text(out, encoding="utf-8")
    print(variant, "linhas mudadas:", sum(1 for line in out.splitlines() if line[:1] in "+-" and line[:3] not in ("+++", "---")))
