#!/bin/sh
# EXPERIMENTO consumo (06/12/2026): a sequência completa, uma execução do Godot por vez (lockf dentro dos scripts). 1) V3 nas 3 sementes (linha de base refeita com o medidor novo: o hash e o CSV têm de bater com os de 05/12);
# 2) J1 a J4 nas 3 sementes; 3) J4r0 (sensibilidade extra, sem reserva); 4) a prova de neutralidade de 5 dias contra o código do main (comida-05-12/provar_neutralidade.sh).
HERE=$(cd "$(dirname "$0")" && pwd)
VARIANTS="V3" "$HERE/rodar_consumo.sh"
VARIANTS="J1 J2 J3 J4" "$HERE/rodar_consumo.sh"
VARIANTS="J4r0" "$HERE/rodar_consumo.sh"
"$HERE/../comida-05-12/provar_neutralidade.sh" 5 > "$HERE/neutralidade.log" 2>&1
echo "NEUTRALIDADE saida=$?"
echo "FIM TUDO"
