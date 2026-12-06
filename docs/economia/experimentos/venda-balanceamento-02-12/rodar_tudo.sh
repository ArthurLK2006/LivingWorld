#!/bin/sh
# E1 (02/12/2026): roda as rodadas, UM Godot por vez e so --headless, trocando `buyback_bp` em
# data/economy/buyback_params.json e RESTAURANDO o dado no fim (trap). Idempotente: pula a
# rodada cujo log ja esta completo. Uso: rodar_tudo.sh [controle|venda|independencia|tudo]   (padrao: tudo)
# Variaveis: W (worktree), D (pasta dos logs), GODOT_BIN.
set -u
W=${W:-/Users/arthurlk/LivingWorld/.worktrees/exp-venda-balanceamento}
D=${D:-/private/tmp/claude-501/-Users-arthurlk-LivingWorld/42f6a974-1a60-4dc8-a2f5-233cb25a262e/scratchpad/missao/agente_E1_venda/logs}
export GODOT_BIN=${GODOT_BIN:-/Applications/Godot 2.app/Contents/MacOS/Godot}
JSON="$W/data/economy/buyback_params.json"
TEST=res://tests/integration/test_exp_sale_balance.gd
WHAT=${1:-tudo}
mkdir -p "$D"
[ -f "$D/buyback_params.orig.json" ] || cp "$JSON" "$D/buyback_params.orig.json"
restore() { cp "$D/buyback_params.orig.json" "$JSON"; }
trap restore EXIT INT TERM

set_bp() { printf '[\n\t{"id": "buyback", "buyback_bp": %s}\n]\n' "$1" > "$JSON"; }

run_round() { # protocolo tier controle(0|1) bp
  tag="$1_t$2_c$3_bp$4"
  log="$D/$tag.log"
  if [ -f "$log" ] && grep -q "CSV,end," "$log"; then echo "pulada $tag" >> "$D/progresso.txt"; return; fi
  set_bp "$4"
  start=$(date +%s)
  E1_PROTOCOL="$1" E1_TIER="$2" E1_CONTROL="$3" nice -n 10 "$W/tools/run_tests" "$TEST" < /dev/null > "$log" 2>&1
  code=$?
  echo "$tag exit=$code segundos=$(( $(date +%s) - start )) csv_end=$(grep -c 'CSV,end,' "$log")" >> "$D/progresso.txt"
}

if [ "$WHAT" = "controle" ] || [ "$WHAT" = "tudo" ]; then
  for proto in p1 p2; do for tier in 0 1 2; do run_round "$proto" "$tier" 1 5000; done; done
fi
if [ "$WHAT" = "venda" ] || [ "$WHAT" = "tudo" ]; then
  for bp in 5000 6000 7000; do
    for proto in p1 p2; do for tier in 0 1 2; do run_round "$proto" "$tier" 0 "$bp"; done; done
  done
fi
if [ "$WHAT" = "independencia" ] || [ "$WHAT" = "tudo" ]; then
  # o controle (nao vende) tem de dar o MESMO mundo com 7000 no dado: confere-se pelo hash dos dias
  run_round p1 0 1 7000
fi
restore
echo "FIM (dado restaurado: $(tr -d '\n\t' < "$JSON"))" >> "$D/progresso.txt"
