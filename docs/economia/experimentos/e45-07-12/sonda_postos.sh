#!/bin/bash
# Sonda dos postos: quantas horas de trabalhador ficam sem salário em posto que conta como funcionando (o pagamento
# parcial da reserva). Cópia descartável da matriz com contadores no pagamento; o hash final tem de ser o mesmo da
# matriz (a sonda só conta). Rode depois da rodar_matriz.sh. Uso: LW_TRAB=... bash sonda_postos.sh
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
PROJ="$S/postos/proj"
OUT="$S/postos/saida"
mkdir -p "$OUT"
rsync -a --delete "$S/e45/proj/" "$PROJ/"
python3 -I -B - "$PROJ/src/sim/economy/posts/service_post_book.gd" <<'PY' || exit 1
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
def troca(a, d):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, d)
troca("func hour_step(hour: int = 0) -> Array[SimEvent]:\n\tvar events: Array[SimEvent] = []\n",
      "static var sonda: Dictionary = {}\n\n\nfunc _sonda(chave: String, n: int) -> void:\n\tsonda[chave] = int(sonda.get(chave, 0)) + n\n"
      "\tif chave == \"postos_hora\" and int(sonda[chave]) % 240 == 0:\n\t\tprint(\"SONDA \", sonda)\n\n\n"
      "func hour_step(hour: int = 0) -> Array[SimEvent]:\n\tvar events: Array[SimEvent] = []\n")
troca("\t\tvar market_id: int = _markets.market_of(state[KEY_SETTLEMENT])\n\t\tif ExpFlags.has(\"F\") and market_id != IdGenerator.NO_ID:\n",
      "\t\tvar market_id: int = _markets.market_of(state[KEY_SETTLEMENT])\n\t\t_sonda(\"vagas_hora\", workers.size())\n\t\t_sonda(\"postos_hora\", 1)\n"
      "\t\tif ExpFlags.has(\"F\") and market_id != IdGenerator.NO_ID:\n")
troca("\t\t\tevents.append(WagesPaid.new(post_id, wage, team))\n\t\t\tcontinue\n",
      "\t\t\tevents.append(WagesPaid.new(post_id, wage, team))\n\t\t\t_sonda(\"pagas\", team.size())\n\t\t\tif team.size() < workers.size():\n"
      "\t\t\t\t_sonda(\"postos_hora_parcial\", 1)\n\t\t\t\t_sonda(\"sem_pagar_em_posto_ativo\", workers.size() - team.size())\n\t\t\tcontinue\n")
troca("\t\tstate[KEY_STOPPED] = false\n\t\tevents.append(WagesPaid.new(post_id, wage))\n\treturn events\n",
      "\t\tstate[KEY_STOPPED] = false\n\t\t_sonda(\"pagas\", workers.size())\n\t\tevents.append(WagesPaid.new(post_id, wage))\n\treturn events\n")
open(p, "w", encoding="utf-8").write(s)
PY

rodar() { # braco estrategia semente dias
	local nome="$1_$2_s$3_k0_d$4" flags=""
	[ "$1" = F ] && flags=F
	LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$PROJ" -s res://tests/manual/medir_jogador.gd -- \
		--days "$4" --seed "$3" --strategy "$2" --shock 0 --shock-day 0 --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
	echo "$nome | $(rg 'SONDA' "$OUT/$nome.log" | tail -1) | $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log") x matriz $(rg -o 'hash=[0-9a-f]{12}' "$S/e45/saida/$nome.log" 2>/dev/null)"
}
for s in 1 2 3; do rodar F ferreiro "$s" 40; done
rodar F nenhum 1 90
rodar V0 ferreiro 1 40
echo FIM_POSTOS
