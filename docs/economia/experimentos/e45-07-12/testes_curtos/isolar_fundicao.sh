#!/bin/bash
# Com a procura por lenha (J), a fundição precisa da regra A (só produz quando paga), da G (parada não gasta peças) ou
# das duas? Usa a cópia proj_s da matriz (regras só na fundição). Rode depois da ../rodar_matriz.sh.
# Uso: LW_TRAB=... bash isolar_fundicao.sh SEMENTE [SEMENTE ...]
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/curtos/fundicao"
mkdir -p "$OUT"
for s in "$@"; do
	for braco in JAS JGS; do
		flags="J,A"
		[ "$braco" = JGS ] && flags="J,G"
		nome="${braco}_ferreiro_s${s}_k0_d40"
		if [ -f "$OUT/$nome.csv" ] && rg -q ",end,state_hash," "$OUT/$nome.csv"; then
			echo "pula $nome"
			continue
		fi
		LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$S/e45/proj_s" -s res://tests/manual/medir_jogador.gd -- \
			--days 40 --seed "$s" --strategy ferreiro --shock 0 --shock-day 0 --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
		echo "$nome $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log")"
	done
done
echo FIM_FUNDICAO
