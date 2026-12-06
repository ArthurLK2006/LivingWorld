#!/usr/bin/env python3
"""E4b: gera `patches/alt_<flag>.patch.txt` (um por flag; A e B são do mesmo arquivo e saem separados) e `patches/alt_todas.patch.txt` (tudo) a partir do worktree (lê `src/` e `data/`, não altera nada).
Uso: fazer_patches.py   (usa o worktree padrão; precisa rodar ANTES de `git checkout -- src data`)"""
import subprocess
import tempfile
from pathlib import Path

WT = Path("/Users/arthurlk/LivingWorld/.worktrees/exp-e4b")
OUT = Path(__file__).resolve().parent / "patches"
PB = "src/sim/economy/production/production_book.gd"


def git_show(path):
    return subprocess.run(["git", "-C", str(WT), "show", "HEAD:" + path], capture_output=True, text=True, check=True).stdout


def diff(old_text, new_text, path):
    with tempfile.TemporaryDirectory() as tmp:
        a, b = Path(tmp) / "a", Path(tmp) / "b"
        a.write_text(old_text, encoding="utf-8")
        b.write_text(new_text, encoding="utf-8")
        out = subprocess.run(["git", "diff", "--no-index", "--no-color", str(a), str(b)], capture_output=True, text=True).stdout
    return out.replace(str(a), "a/" + path).replace(str(b), "b/" + path).replace("a//", "a/").replace("b//", "b/")


def cut(text, start, end):
    i = text.index(start)
    j = text.index(end, i)
    return text[:i] + text[j:], text[i:j]


cur = (WT / PB).read_text(encoding="utf-8")
orig = git_show(PB)
# blocos de cada flag no arquivo atual
no_a_hour, a_hour = cut(cur, "\t\t# E4b flag A:", "\t\t_buy_what_is_missing(site_id, state, recipe, _batches_by_workers")
no_a, a_func = cut(no_a_hour, "## E4b flag A: a margem ESPERADA", "## (1) Compra o que falta")
no_b, b_block = cut(cur, "\t# E4b flag B:", "\tif _payer == null or _payer.can_pay(site_id, recipe.wage_per_hour, workers):")
only_a = cur.replace(b_block, "")
only_b = no_a if False else cur.replace(a_hour, "").replace(a_func, "")
flags_new = (WT / "src/sim/economy/exp_flags.gd").read_text(encoding="utf-8")
OUT.mkdir(exist_ok=True)


def flags_patch():
    return diff("", flags_new, "src/sim/economy/exp_flags.gd").replace("--- a/src/sim/economy/exp_flags.gd", "--- /dev/null")


def write(name, parts):
    (OUT / name).write_text("".join(parts), encoding="utf-8")


write("alt_A.patch.txt", [flags_patch(), diff(orig, only_a, PB)])
write("alt_B.patch.txt", [flags_patch(), diff(orig, only_b, PB)])
f_files = ["src/sim/economy/posts/service_post_book.gd", "src/sim/economy/production/wage_payer.gd", "src/sim/economy/support/economy_runtime.gd"]
write("alt_F.patch.txt", [flags_patch()] + [diff(git_show(p), (WT / p).read_text(encoding="utf-8"), p) for p in f_files])
write("alt_todas.patch.txt", [flags_patch(), diff(orig, cur, PB)] + [diff(git_show(p), (WT / p).read_text(encoding="utf-8"), p) for p in f_files])
(OUT / "alt_D.patch.txt").write_text("D = rodizio dos locais: JA EXISTE no main (LW-094b, regra R). `economy_runtime.gd:61` passa a hora absoluta a `ProductionBook.hour_step(hour)` e `production_book.gd:122` itera `SupplyRules.rotated_order(site_ids(), hour)` (`supply_rules.gd`). Nenhuma linha a mudar.\n", encoding="utf-8")
print("patches:", sorted(p.name for p in OUT.iterdir()))
