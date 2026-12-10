#!/bin/bash
# Qual evento fica na fila no fim das corridas que acusaram o aviso: imprime a fila antes do validate e de novo 1
# minuto depois, numa cópia da matriz. O hash tem de ser o da matriz (a sonda só lê). Rode depois da ../rodar_matriz.sh.
# Uso: LW_TRAB=... bash qual_evento.sh NOME [NOME ...]   (nomes da matriz: BRACO_estrategia_sN_kC_dD)
set -u
S=${LW_TRAB:?informe LW_TRAB (a mesma pasta da matriz)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/curtos/evento"
mkdir -p "$OUT"
for p in proj proj_s; do
	[ -f "$S/curtos/evento_$p/.pronto_evento" ] && continue
	rsync -a "$S/e45/$p/" "$S/curtos/evento_$p/"
	python3 -I -B - "$S/curtos/evento_$p/tests/manual/medir_jogador.gd" <<'PY' || exit 1
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
antes = '\tvar world_problems: Array = _game.host.runner.world.validate()\n'
depois = '\t_emit(_days, "end", "world_problems", world_problems.size())\n'
assert s.count(antes) == 1 and s.count(depois) == 1
sonda = ('\tfor evento: SimEvent in _game.host.runner.world.context.events._queue:\n'
         '\t\tprint("PENDENTE ", evento.get_script().get_global_name(), " no minuto ", _game.minute(), " (fim ", finish, ")")\n'
         '\tprint("PENDENTE salvar: \'", _game.host.runner.peek_capture_block(), "\'")\n')
s = s.replace(antes, sonda + antes)
s = s.replace(depois, depois + '\t_game.advance_to(_game.minute() + 1)\n\tprint("PENDENTE 1 minuto depois: fila ", '
              '_game.host.runner.world.context.events._queue.size(), ", salvar: \'", _game.host.runner.peek_capture_block(), "\'")\n')
open(p, "w", encoding="utf-8").write(s)
PY
	touch "$S/curtos/evento_$p/.pronto_evento"
done
for nome in "$@"; do
	IFS=_ read -r braco estrategia s k d <<< "$nome"
	semente=${s#s}; choque=${k#k}; dias=${d#d}
	proj=proj; flags=""; dia_choque=0
	case "$braco" in F) flags="F" ;; J) flags="J" ;; FJ) flags="F,J" ;; AGS) flags="A,G"; proj=proj_s ;; JAGS) flags="J,A,G"; proj=proj_s ;; FJAGS) flags="F,J,A,G"; proj=proj_s ;; esac
	if [ "$choque" = 1 ]; then [ "$estrategia" = nenhum ] && dia_choque=20 || dia_choque=10; fi
	LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$S/curtos/evento_$proj" -s res://tests/manual/medir_jogador.gd -- \
		--days "$dias" --seed "$semente" --strategy "$estrategia" --shock "$choque" --shock-day "$dia_choque" --out "$OUT/$nome.csv" < /dev/null > "$OUT/$nome.log" 2>&1
	echo "$nome: $(rg 'PENDENTE|SCRIPT ERROR' "$OUT/$nome.log" | tr '\n' ' ') | hash $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log") x matriz $(rg -o 'hash=[0-9a-f]{12}' "$S/e45/saida/$nome.log")"
done
