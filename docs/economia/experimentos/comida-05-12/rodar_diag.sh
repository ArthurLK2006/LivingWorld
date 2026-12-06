#!/bin/sh
# DIAGNÓSTICO dos locais parados (05/12/2026), SÓ no worktree descartável `exp-comida`. Roda `diag_locais.gd` (sem jogador, sem choque) e grava um CSV e um log por execução em ./diag/. Só headless, uma por vez (lockf).
# Recortes: DAYS, VARIANTS (V0, V3 ou V3+<flag>, ex. V3+I1), SEEDS, OUT.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
GODOT_BIN=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
GODOT_LOCK=${GODOT_LOCK:-/private/tmp/claude-501/s/530802343190/scratchpad/godot.lock}
DAYS=${DAYS:-60}
VARIANTS=${VARIANTS:-"V0 V3"}
SEEDS=${SEEDS:-"1 2 3"}
OUT=${OUT:-"$HERE/diag"}
mkdir -p "$OUT" "$(dirname "$GODOT_LOCK")"
[ -f "$OUT/.gdignore" ] || : > "$OUT/.gdignore"
for v in $VARIANTS; do
	case "$v" in
		V0) flags="" ;;
		V3) flags="A,B,F,G,H" ;;
		V3+*) flags="A,B,F,G,H,${v#V3+}" ;;
		*) echo "variante desconhecida: $v" >&2; exit 2 ;;
	esac
	for s in $SEEDS; do
		name="${v}_s${s}"
		rm -f "$OUT/$name.csv"
		LW_FLAGS="$flags" lockf -k "$GODOT_LOCK" nice -n 10 "$GODOT_BIN" --headless --quit-after 2 --path "$ROOT" -s res://tests/manual/diag_locais.gd -- \
			--days "$DAYS" --seed "$s" --player 0 --shock 0 --out "$OUT/$name.csv" < /dev/null > "$OUT/$name.log" 2>&1
		code=$?
		echo "$name saida=$code erros_no_log=$(grep -c 'SCRIPT ERROR\|^ERROR' "$OUT/$name.log") $(grep '^FIM ' "$OUT/$name.log")"
	done
done
echo "FIM DIAG"
