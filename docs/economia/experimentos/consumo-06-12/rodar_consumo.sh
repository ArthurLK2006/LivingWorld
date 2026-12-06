#!/bin/sh
# EXPERIMENTO consumo (06/12/2026), SÓ no worktree descartável `exp-comida`: roda `tests/manual/medir_consumo.gd` (sem jogador, sem choque) e grava um CSV e um log por execução em ./saida/. Só headless, uma execução por vez (lockf), stdin fechado, nice.
# Variantes: V3 (linha de base: flags A,B,F,G,H) e J1 a J4 (V3 + flag J com a intensidade da tabela abaixo, em unidades por morador por semana; reserva de 2 dias de refeição).
#   J1 = só madeira (2)                 J2 = madeira (2) + tecido (1)
#   J3 = madeira (2) + tecido (1) + ferramenta (0,25)      J4 = os três em dobro: 4, 2 e 0,5
#   J4r0 = como J4, mas SEM reserva (sensibilidade extra: o teto do que o saldo dos moradores permite)
# Recortes por variável de ambiente: DAYS (60), VARIANTS ("V3 J1 J2 J3 J4"), SEEDS ("1 2 3"), OUT, RESERVE (dias de refeição, 2).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
GODOT_BIN=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
GODOT_LOCK=${GODOT_LOCK:-/private/tmp/claude-501/s/530802343190/scratchpad/godot.lock}
DAYS=${DAYS:-60}
VARIANTS=${VARIANTS:-"V3 J1 J2 J3 J4 J4r0"}
SEEDS=${SEEDS:-"1 2 3"}
OUT=${OUT:-"$HERE/saida"}
RESERVE=${RESERVE:-2}
mkdir -p "$OUT" "$(dirname "$GODOT_LOCK")"
[ -f "$OUT/.gdignore" ] || : > "$OUT/.gdignore"
for v in $VARIANTS; do
	res=$RESERVE
	case "$v" in
		V3) flags="A,B,F,G,H"; wood=0; cloth=0; tool=0 ;;
		J1) flags="A,B,F,G,H,J"; wood=2; cloth=0; tool=0 ;;
		J2) flags="A,B,F,G,H,J"; wood=2; cloth=1; tool=0 ;;
		J3) flags="A,B,F,G,H,J"; wood=2; cloth=1; tool=0.25 ;;
		J4) flags="A,B,F,G,H,J"; wood=4; cloth=2; tool=0.5 ;;
		J4r0) flags="A,B,F,G,H,J"; wood=4; cloth=2; tool=0.5; res=0 ;;
		*) echo "variante desconhecida: $v" >&2; exit 2 ;;
	esac
	for s in $SEEDS; do
		name="${v}_s${s}"
		rm -f "$OUT/$name.csv"
		LW_FLAGS="$flags" LW_J_WOOD="$wood" LW_J_CLOTH="$cloth" LW_J_TOOL="$tool" LW_J_RESERVE_DAYS="$res" \
			lockf -k "$GODOT_LOCK" nice -n 10 "$GODOT_BIN" --headless --quit-after 2 --path "$ROOT" -s res://tests/manual/medir_consumo.gd -- \
			--days "$DAYS" --seed "$s" --player 0 --shock 0 --out "$OUT/$name.csv" < /dev/null > "$OUT/$name.log" 2>&1
		code=$?
		echo "$name saida=$code erros_no_log=$(grep -c 'SCRIPT ERROR\|^ERROR\|Parse Error' "$OUT/$name.log") $(grep '^FIM ' "$OUT/$name.log")"
	done
done
echo "FIM CONSUMO"
