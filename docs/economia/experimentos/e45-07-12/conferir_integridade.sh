#!/bin/bash
# Repete, numa cópia instrumentada, as corridas que acusaram problema de integridade no fim: mostra o problema, avança
# 1 minuto de jogo e valida de novo. O hash final tem de ser o da matriz. Rode depois da rodar_matriz.sh.
# Uso: LW_TRAB=... bash conferir_integridade.sh NOME [NOME ...]   (nomes da matriz: BRACO_estrategia_sN_kC_dD)
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/diag/saida"
mkdir -p "$OUT"
for p in proj proj_s; do
	[ -f "$S/diag/$p/.pronto_diag" ] && continue
	rsync -a --delete "$S/e45/$p/" "$S/diag/$p/"
	python3 -I -B - "$S/diag/$p/tests/manual/medir_jogador.gd" <<'PY' || exit 1
import re, sys
p = sys.argv[1]
linhas = open(p, encoding="utf-8").read().split("\n")
alvo = [i for i, l in enumerate(linhas) if '"end", "harness_problems"' in l]
assert len(alvo) == 1, "ponto de instrumentação não encontrado"
extra = ['\tfor problem: Variant in world_problems:', '\t\tprint("PROBLEMA ", problem)', '\t_pass(1, "esperar")',
         '\tvar depois: Array = _game.host.runner.world.validate()', '\tprint("PROBLEMA depois de 1 minuto: ", depois.size(), " ", depois)']
linhas[alvo[0]:alvo[0]] = extra
open(p, "w", encoding="utf-8").write("\n".join(linhas))
PY
	touch "$S/diag/$p/.pronto_diag"
done
for nome in "$@"; do
	IFS=_ read -r braco estrategia s k d <<< "$nome"
	semente=${s#s}; choque=${k#k}; dias=${d#d}
	proj=proj; flags=""; dia_choque=0
	case "$braco" in F) flags="F" ;; J) flags="J" ;; FJ) flags="F,J" ;; AGS) flags="A,G"; proj=proj_s ;; JAGS) flags="J,A,G"; proj=proj_s ;; FJAGS) flags="F,J,A,G"; proj=proj_s ;; esac
	if [ "$choque" = 1 ]; then [ "$estrategia" = nenhum ] && dia_choque=20 || dia_choque=10; fi
	LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$S/diag/$proj" -s res://tests/manual/medir_jogador.gd -- \
		--days "$dias" --seed "$semente" --strategy "$estrategia" --shock "$choque" --shock-day "$dia_choque" --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
	original=$(rg -o 'hash=[0-9a-f]{12}' "$S/e45/saida/$nome.log")
	echo "$nome: $(rg 'PROBLEMA' "$OUT/$nome.log" | tr '\n' ' ') | hash instrumentado $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log") x matriz $original"
done
