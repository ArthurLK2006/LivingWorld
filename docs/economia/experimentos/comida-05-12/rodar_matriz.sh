#!/bin/sh
# EXPERIMENTO comida (05/12/2026), SÓ no worktree descartável `exp-comida`. Roda, em sequência, V0..V3 x jogador 0/1 x sementes 1,2,3 x choque 0/1 (48 execuções) e a repetição de V0, semente 1, sem jogador e sem choque (determinismo).
# Um CSV e um log por execução em ./saida/. Só headless; cada execução entra na fila do lockf.
# Recortes por ambiente: DAYS, VARIANTS, PLAYERS, SEEDS, SHOCKS, SHOCK_DAY, OUT, REPETIR=0, RETOMAR=1 (pula CSV que já existe: só se o código não mudou).
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
GODOT_BIN=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
GODOT_LOCK=${GODOT_LOCK:-/private/tmp/claude-501/s/530802343190/scratchpad/godot.lock}
DAYS=${DAYS:-60}
VARIANTS=${VARIANTS:-"V0 V1 V2 V3"}
PLAYERS=${PLAYERS:-"0 1"}
SEEDS=${SEEDS:-"1 2 3"}
SHOCKS=${SHOCKS:-"0 1"}
SHOCK_DAY=${SHOCK_DAY:-20}
OUT=${OUT:-"$HERE/saida"}
REPETIR=${REPETIR:-1}
RETOMAR=${RETOMAR:-0}
FAILED=""

mkdir -p "$OUT" "$(dirname "$GODOT_LOCK")"
# O Godot importaria os CSV como tradução.
[ -f "$OUT/.gdignore" ] || : > "$OUT/.gdignore"

flags_of() {
	case "$1" in
		V0) echo "" ;;
		V1) echo "A,B,F,G" ;;
		V2) echo "H" ;;
		V3) echo "A,B,F,G,H" ;;
		*) echo "variante desconhecida: $1" >&2; exit 2 ;;
	esac
}

# run_one VARIANTE JOGADOR SEMENTE CHOQUE NOME
run_one() {
	csv="$OUT/$5.csv"
	log="$OUT/$5.log"
	if [ "$RETOMAR" = 1 ] && [ -s "$csv" ]; then
		echo "pula $5 (já existe)"
		return
	fi
	rm -f "$csv"
	started=$(date +%s)
	# --quit-after: um erro de script no meio não deixa o processo preso (o trabalho todo roda antes do primeiro quadro).
	LW_FLAGS="$(flags_of "$1")" lockf -k "$GODOT_LOCK" nice -n 10 "$GODOT_BIN" --headless --quit-after 2 --path "$ROOT" -s res://tests/manual/medir_comida.gd -- \
		--days "$DAYS" --seed "$3" --player "$2" --shock "$4" --shock-day "$SHOCK_DAY" --out "$csv" < /dev/null > "$log" 2>&1
	code=$?
	seconds=$(($(date +%s) - started))
	errors=$(grep -c "SCRIPT ERROR\|^ERROR" "$log")
	if [ "$code" -ne 0 ] || [ ! -s "$csv" ] || ! grep -q "^FIM " "$log"; then
		echo "FALHA $5 (saida $code, ver $log)"
		FAILED="$FAILED $5"
		return
	fi
	echo "ok $5 ${seconds}s erros_no_log=$errors $(grep '^FIM ' "$log")"
}

for v in $VARIANTS; do
	for p in $PLAYERS; do
		for s in $SEEDS; do
			for k in $SHOCKS; do
				run_one "$v" "$p" "$s" "$k" "${v}_p${p}_s${s}_k${k}"
			done
		done
	done
done

if [ "$REPETIR" = 1 ]; then
	run_one V0 0 1 0 V0_p0_s1_k0_rep
	if [ -s "$OUT/V0_p0_s1_k0.csv" ] && [ -s "$OUT/V0_p0_s1_k0_rep.csv" ]; then
		if cmp -s "$OUT/V0_p0_s1_k0.csv" "$OUT/V0_p0_s1_k0_rep.csv"; then
			echo "DETERMINISMO: CSV idênticos"
		else
			echo "DETERMINISMO: DIFERENTES"
			FAILED="$FAILED determinismo"
		fi
	fi
fi

if [ -n "$FAILED" ]; then
	echo "FALHARAM:$FAILED"
	exit 1
fi
echo "FIM DA MATRIZ"
