#!/bin/sh
# E4b: roda as rodadas das alternativas UMA de cada vez (um Godot por vez, --headless, nice 10, stdin fechado) e grava o log de cada uma.
#   rodar_alt.sh <pasta-de-logs> <rotulo>:<flags>:<dados>:<choque>:<dias>:<semente>:<jogador-por-dia>:<jogador-de>:<jogador-ate> [...]
# flags = lista com `+` (ex.: A+B+D; `-` = nenhuma; vira LW_FLAGS=A,B,D); dados = `E` ou `Ec` (aplica `patches/alt_<dados>_mudancas.json`, de `calc_E.py`) ou `-`; choque = um de `dados_choque.py` (ex.: ore_meio) ou `-`.
# Cada rodada: restaura os JSON originais (guardados em <pasta-de-logs>/dados_originais), aplica E e o choque, roda e restaura de novo (também ao sair). Variáveis: WORKTREE (padrão: o worktree do E4b), GODOT_BIN.
set -u
logs=$1
shift
worktree=${WORKTREE:?defina WORKTREE: a pasta da copia descartavel do jogo (um worktree de origin/main)}
godot_bin=${GODOT_BIN:-/Applications/Godot 2.app/Contents/MacOS/Godot}
here=$(cd "$(dirname "$0")" && pwd)
data=$worktree/data/economy
backup=$logs/dados_originais
mkdir -p "$logs" "$backup"
[ -f "$backup/goods.json" ] || cp "$data"/*.json "$backup/"
restaurar() { cp "$backup"/*.json "$data/"; }
trap restaurar EXIT INT TERM
for spec in "$@"; do
    label=$(echo "$spec" | cut -d: -f1)
    flags=$(echo "$spec" | cut -d: -f2)
    dados=$(echo "$spec" | cut -d: -f3)
    shock=$(echo "$spec" | cut -d: -f4)
    days=$(echo "$spec" | cut -d: -f5)
    seed=$(echo "$spec" | cut -d: -f6)
    player=$(echo "$spec" | cut -d: -f7)
    from=$(echo "$spec" | cut -d: -f8)
    until=$(echo "$spec" | cut -d: -f9)
    [ "$flags" = "-" ] && lw_flags="" || lw_flags=$(echo "$flags" | tr '+' ',')
    restaurar
    if [ "$dados" != "-" ]; then python3 "$here/dados_alt.py" "$data" "$here/patches/alt_${dados}_mudancas.json" || { echo "$label: dados $dados falharam"; continue; }; fi
    if [ "$shock" != "-" ]; then python3 "$here/dados_choque.py" "$data" "$shock" || { echo "$label: choque $shock falhou"; continue; }; fi
    inicio=$(date +%s)
    LW_FLAGS="$lw_flags" E4_LABEL=$label E4_DAYS=$days E4_SEED=$seed E4_PLAYER=$player E4_FROM=$from E4_TO=$until nice -n 10 "$godot_bin" --headless --path "$worktree" -s res://addons/gut/gut_cmdln.gd "-gtest=res://tests/integration/exp_alt.gd" "-gunit_test_name=test_mundo" -gexit < /dev/null > "$logs/run_$label.log" 2>&1
    echo "$label (flags=$flags dados=$dados choque=$shock, $days dias, semente $seed, jogador $player de $from a $until) saiu com $? em $(( $(date +%s) - inicio )) s"
    restaurar
done
