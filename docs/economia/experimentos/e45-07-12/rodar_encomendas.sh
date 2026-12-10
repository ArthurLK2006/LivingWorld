#!/bin/bash
# E5, encomendas: o jogo de hoje não posta nenhuma (contract_templates.json está vazio). Esta rodada usa uma CÓPIA
# descartável da bancada com os três modelos de contract_templates.initial.json ligados, só para medir. Só --headless.
# O mercador roteirizado aceita e entrega a encomenda quando chega a um povoado já carregando o bem pedido; ele não
# viaja de propósito atrás dela. Uso: LW_BANCADA=... LW_TRAB=... bash rodar_encomendas.sh
set -u
S=${LW_TRAB:?informe LW_TRAB (pasta de trabalho fora do repositório)}
BASE=${LW_BANCADA:?informe LW_BANCADA (a bancada montada; ver RESULTADO.md)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
PROJ="$S/encomendas/proj"
OUT="$S/encomendas/saida"
mkdir -p "$OUT"
rsync -a --exclude '/.git' "$BASE/" "$PROJ/"
cp "$PROJ/data/economy/contract_templates.initial.json" "$PROJ/data/economy/contract_templates.json"

for s in 1 2 3; do
	for b in V0 F; do
		nome="${b}_mercador_s${s}_k0_d40"
		flags=""
		[ "$b" = F ] && flags=F
		if [ -f "$OUT/$nome.csv" ] && rg -q ",end,state_hash," "$OUT/$nome.csv"; then
			echo "pula $nome"
			continue
		fi
		LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$PROJ" -s res://tests/manual/medir_jogador.gd -- \
			--days 40 --seed "$s" --strategy mercador --shock 0 --shock-day 0 --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
		echo "$nome $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log")"
	done
done
echo "FIM_ENCOMENDAS"
