#!/bin/sh
# Roda os cenários do experimento E4a (sistêmico) UM de cada vez (um Godot por vez, --headless, nice 10, stdin fechado) e grava o log de cada um.
#   rodar_sist.sh <pasta-de-logs> <rotulo>:<choque>:<dias>:<semente>:<jogador-por-dia> [...]
# Cada rodada: restaura os JSON originais (guardados em <pasta-de-logs>/dados_originais), aplica o choque (`dados_choque.py`), roda e restaura de novo (também ao sair).
# Variáveis: WORKTREE (padrão: o worktree do experimento), GODOT_BIN (padrão: /Applications/Godot 2.app/Contents/MacOS/Godot).
set -u
logs=$1
shift
worktree=${WORKTREE:?defina WORKTREE: a pasta da copia descartavel do jogo (um worktree de origin/main)}
godot_bin=${GODOT_BIN:-/Applications/Godot 2.app/Contents/MacOS/Godot}
here=$(cd "$(dirname "$0")" && pwd)
data=$worktree/data/economy
backup=$logs/dados_originais
mkdir -p "$logs" "$backup"
[ -f "$backup/goods.json" ] || cp "$data/goods.json" "$data/market_targets.json" "$data/owner_kinds.json" "$backup/"
restaurar() { cp "$backup/goods.json" "$backup/market_targets.json" "$backup/owner_kinds.json" "$data/"; }
trap restaurar EXIT INT TERM
for spec in "$@"; do
    label=$(echo "$spec" | cut -d: -f1)
    shock=$(echo "$spec" | cut -d: -f2)
    days=$(echo "$spec" | cut -d: -f3)
    seed=$(echo "$spec" | cut -d: -f4)
    player=$(echo "$spec" | cut -d: -f5)
    restaurar
    python3 "$here/dados_choque.py" "$data" "$shock" || { echo "$label: choque $shock falhou"; continue; }
    inicio=$(date +%s)
    E4_LABEL=$label E4_DAYS=$days E4_SEED=$seed E4_PLAYER=$player nice -n 10 "$godot_bin" --headless --path "$worktree" -s res://addons/gut/gut_cmdln.gd "-gtest=res://tests/integration/exp_sist.gd" "-gunit_test_name=test_mundo" -gexit < /dev/null > "$logs/run_$label.log" 2>&1
    echo "$label ($shock, $days dias, semente $seed, jogador $player) saiu com $? em $(( $(date +%s) - inicio )) s"
    restaurar
done
