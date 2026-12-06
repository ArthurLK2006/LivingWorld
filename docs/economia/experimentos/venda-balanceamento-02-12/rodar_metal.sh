#!/bin/sh
# Roda os cenários do experimento E3 (metal) UM de cada vez (um Godot por vez, --headless, nice 10, stdin fechado) e grava o log de cada um.
#   rodar_metal.sh <pasta-de-logs> <teste> [<teste> ...]      (cada <teste> é o sufixo de test_<teste> em tests/integration/exp_metal.gd)
# Variáveis: WORKTREE (padrão: o worktree do experimento), GODOT_BIN (padrão: /Applications/Godot 2.app/Contents/MacOS/Godot), SUITE (padrão: exp_metal).
set -u
logs=$1
shift
worktree=${WORKTREE:-/Users/arthurlk/LivingWorld/.worktrees/exp-renda-oportunidades}
godot_bin=${GODOT_BIN:-/Applications/Godot 2.app/Contents/MacOS/Godot}
suite=${SUITE:-exp_metal}
mkdir -p "$logs"
for teste in "$@"; do
    inicio=$(date +%s)
    # E3_LABEL (opcional) troca o rótulo do cenário dentro do teste e o nome do log (para dados candidatos).
    nice -n 10 "$godot_bin" --headless --path "$worktree" -s res://addons/gut/gut_cmdln.gd "-gtest=res://tests/integration/$suite.gd" "-gunit_test_name=test_$teste" -gexit < /dev/null > "$logs/run_${E3_LABEL:-$teste}.log" 2>&1
    echo "$teste saiu com $? em $(( $(date +%s) - inicio )) s"
done
