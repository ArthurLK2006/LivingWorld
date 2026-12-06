#!/bin/sh
# Roda os cenários do experimento E2 UM de cada vez (um Godot por vez, --headless, nice 10, stdin fechado) e grava o log de cada um.
#   rodar_renda.sh <pasta-de-logs> <teste> [<teste> ...]      (cada <teste> é o sufixo de test_<teste> em tests/integration/exp_renda.gd)
# Variáveis: WORKTREE (padrão: o worktree do experimento), GODOT_BIN (padrão: /Applications/Godot 2.app/Contents/MacOS/Godot).
set -u
logs=$1
shift
worktree=${WORKTREE:-/Users/arthurlk/LivingWorld/.worktrees/exp-renda-oportunidades}
godot_bin=${GODOT_BIN:-/Applications/Godot 2.app/Contents/MacOS/Godot}
mkdir -p "$logs"
for teste in "$@"; do
    inicio=$(date +%s)
    nice -n 10 "$godot_bin" --headless --path "$worktree" -s res://addons/gut/gut_cmdln.gd "-gtest=res://tests/integration/exp_renda.gd" "-gunit_test_name=test_$teste" -gexit < /dev/null > "$logs/run_$teste.log" 2>&1
    echo "$teste saiu com $? em $(( $(date +%s) - inicio )) s"
done
