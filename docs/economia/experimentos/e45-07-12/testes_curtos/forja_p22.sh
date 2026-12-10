#!/bin/bash
# Os números da proposta P22 (02/12) numa cópia descartável com o abastecimento de metal da bancada (J e regras A e G
# só na fundição): forja Profissional no nível 20 e Mestre no 45; metal por peça 2, 2 e 4. Comparar com o braço JAGS.
# Rode depois da ../rodar_matriz.sh. Uso: LW_TRAB=... bash forja_p22.sh SEMENTE [SEMENTE ...]
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/curtos/p22"
PROJ="$S/curtos/proj_p22"
mkdir -p "$OUT"
if [ ! -f "$PROJ/.pronto_p22" ]; then
	rsync -a "$S/e45/proj_s/" "$PROJ/"
	python3 -I -B - "$PROJ" <<'PY' || exit 1
import sys
proj = sys.argv[1]
def trocar(caminho, antes, depois):
    s = open(caminho, encoding="utf-8").read()
    assert s.count(antes) == 1, (caminho, antes, s.count(antes))
    open(caminho, "w", encoding="utf-8").write(s.replace(antes, depois))
skills = f"{proj}/data/character/skills.json"
antes = ('"id": "forging", "name_key": "skill.forging.name", "max_level": 100, "cost_base": 10, "cost_step": 2, "gain_base": 4, '
         '"harder_bonus_pct": 25, "easier_penalty_pct": 20, "min_gain": 1, "professional_level": 25, "master_level": 60')
trocar(skills, antes, antes.replace('"professional_level": 25, "master_level": 60', '"professional_level": 20, "master_level": 45'))
receitas = f"{proj}/data/character/forge_recipes.json"
for item, de, para in (("item_sword", 3, 2), ("item_armor_light", 4, 2), ("item_armor_heavy", 8, 4)):
    trocar(receitas, f'"item_def_id": "{item}", "good_id": "metal", "quantity": {de},',
           f'"item_def_id": "{item}", "good_id": "metal", "quantity": {para},')
print("proj_p22 pronto")
PY
	touch "$PROJ/.pronto_p22"
fi
for s in "$@"; do
	nome="P22_ferreiro_s${s}_k0_d40"
	if [ -f "$OUT/$nome.csv" ] && rg -q ",end,state_hash," "$OUT/$nome.csv"; then
		echo "pula $nome"
		continue
	fi
	LW_FLAGS="J,A,G" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$PROJ" -s res://tests/manual/medir_jogador.gd -- \
		--days 40 --seed "$s" --strategy ferreiro --shock 0 --shock-day 0 --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
	echo "$nome $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log")"
done
echo FIM_P22
