#!/bin/bash
# Por que o coletor espera: as corridas do coletor numa cópia que só ANOTA o motivo de cada espera (sonda_espera.py).
# O hash final tem de ser igual ao da matriz. Rode depois da ../rodar_matriz.sh.
# Uso: LW_TRAB=... bash motivos_da_espera.sh SEMENTE [SEMENTE ...]
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
AQUI=$(cd "$(dirname "$0")" && pwd)
OUT="$S/curtos/esperas"
PROJ="$S/curtos/proj_esperas"
mkdir -p "$OUT"
if [ ! -f "$PROJ/.pronto_esperas" ]; then
	rsync -a "$S/e45/proj/" "$PROJ/"
	python3 -I -B "$AQUI/sonda_espera.py" "$PROJ/tests/manual/medir_jogador.gd" || exit 1
	touch "$PROJ/.pronto_esperas"
fi
for s in "$@"; do
	for braco in V0 J; do
		flags=""
		[ "$braco" = J ] && flags=J
		nome="${braco}_coletor_s${s}_k0_d40"
		if [ -f "$OUT/$nome.csv" ] && rg -q ",end,state_hash," "$OUT/$nome.csv"; then
			echo "pula $nome"
			continue
		fi
		LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$PROJ" -s res://tests/manual/medir_jogador.gd -- \
			--days 40 --seed "$s" --strategy coletor --shock 0 --shock-day 0 --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
		echo "$nome $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log") x matriz $(rg -o 'hash=[0-9a-f]{12}' "$S/e45/saida/$nome.log")"
	done
done
echo FIM_ESPERAS
