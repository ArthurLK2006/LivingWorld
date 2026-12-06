#!/bin/sh
# EXPERIMENTO comida (05/12/2026): prova que, SEM LW_FLAGS, o worktree dá o mesmo state_hash que o código sem mudança nenhuma (a base no main, numa cópia por `git archive`; nada no repositório é alterado).
# A terceira linha (LW_FLAGS=H) precisa DIFERIR: mostra que o hash é sensível. Uso: ./provar_neutralidade.sh [dias]. A cópia fica em $COPIA (não é apagada).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
GODOT_BIN=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
GODOT_LOCK=${GODOT_LOCK:-/private/tmp/claude-501/s/530802343190/scratchpad/godot.lock}
DAYS=${1:-5}
mkdir -p "$(dirname "$GODOT_LOCK")"
COPIA=${COPIA:-$(mktemp -d "$(dirname "$GODOT_LOCK")/base_main.XXXXXX")}
BASE=$(git -C "$ROOT" merge-base HEAD origin/main) || exit 1
git -C "$ROOT" archive "$BASE" -- . ':(exclude)docs' | tar -x -C "$COPIA" || exit 1
mkdir -p "$COPIA/tests/manual"
cp "$ROOT/tests/manual/hash_curto.gd" "$COPIA/tests/manual/hash_curto.gd"

godot() { lockf -k "$GODOT_LOCK" nice -n 10 "$GODOT_BIN" --headless "$@" < /dev/null 2>&1; }
hash_of() { godot --quit-after 2 --path "$1" -s res://tests/manual/hash_curto.gd -- --days "$DAYS" | awk '/^HASH /{print $3}'; }

godot --path "$COPIA" --import > "$COPIA/import.log"
main_hash=$(unset LW_FLAGS; hash_of "$COPIA")
tree_hash=$(unset LW_FLAGS; hash_of "$ROOT")
h_hash=$(export LW_FLAGS=H; hash_of "$ROOT")
echo "base $(echo "$BASE" | cut -c1-7) sem mudanças: $main_hash"
echo "worktree sem LW_FLAGS:  $tree_hash"
echo "worktree LW_FLAGS=H:    $h_hash"
[ -n "$main_hash" ] && [ "$main_hash" = "$tree_hash" ] && [ -n "$h_hash" ] && [ "$h_hash" != "$tree_hash" ] || { echo "NEUTRALIDADE: FALHOU"; exit 1; }
echo "NEUTRALIDADE: OK"
