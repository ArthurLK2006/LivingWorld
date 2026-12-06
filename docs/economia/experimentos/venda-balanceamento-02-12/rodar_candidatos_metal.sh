#!/bin/sh
# Experimento E3: roda cenários com DADOS CANDIDATOS do metal, UM de cada vez, aplicando a troca antes e RESTAURANDO os arquivos depois (também se o script for interrompido).
#   rodar_candidatos_metal.sh <pasta-de-logs> <pasta-de-backup> <candidato:teste> [<candidato:teste> ...]      ex.: k1:livre60 k1:extrair6 k2k3:livre60
# O candidato é um ou mais de k1..k5 (candidatos_metal.py); o teste é o sufixo de test_<teste> em tests/integration/exp_metal.gd; o cenário e o log levam o nome <teste>_<candidato>.
# No fim imprime `git diff --stat -- data` (tem de sair vazio). NUNCA rode outro Godot ao mesmo tempo: os dados do worktree estão trocados enquanto isto roda.
set -u
worktree=${WORKTREE:-/Users/arthurlk/LivingWorld/.worktrees/exp-renda-oportunidades}
logs=$1
backup=$2
shift 2
here=$(cd "$(dirname "$0")" && pwd)
restore() {
    python3 -I "$here/candidatos_metal.py" "$worktree" "$backup" restore
}
trap restore EXIT INT TERM
for item in "$@"; do
    cand=${item%%:*}
    teste=${item##*:}
    python3 -I "$here/candidatos_metal.py" "$worktree" "$backup" apply "$cand" || exit 2
    E3_LABEL="${teste}_${cand}" WORKTREE="$worktree" sh "$here/rodar_metal.sh" "$logs" "$teste"
done
restore
git -C "$worktree" diff --stat -- data
echo "diff de data acima (vazio = restaurado)"
