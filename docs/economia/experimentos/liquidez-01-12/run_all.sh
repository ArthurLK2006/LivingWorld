#!/bin/sh
# Roda, um Godot por vez e so --headless: fumaca, linha de base com S/W, C4 emulado e a variante de dados (FoodStub sem colheita).
D=/private/tmp/claude-501/-Users-arthurlk-LivingWorld/42f6a974-1a60-4dc8-a2f5-233cb25a262e/scratchpad/missao/liquidez
W=/Users/arthurlk/LivingWorld/.worktrees/exp-liquidez
G="/Applications/Godot 2.app/Contents/MacOS/Godot"
STUB=$W/data/food_stub.json
cp "$STUB" "$D/food_stub.orig.json"
trap 'cp "$D/food_stub.orig.json" "$STUB"' EXIT
run() { # nome, argumentos...
  name=$1; shift
  nice -n 10 "$G" --headless --path "$W" -s "$D/liq2.gd" -- "$@" < /dev/null > "$D/$name.out" 2> "$D/$name.err"
  echo "$name exit=$? linhas=$(wc -l < "$D/$name.out") V=$(grep -c '^V|' "$D/$name.out")" >> "$D/run_all.log"
}
: > "$D/run_all.log"
run smoke --days 1 --c4
if [ "$(grep -c '^V|' "$D/smoke.out")" -lt 2 ]; then echo "SMOKE FALHOU" >> "$D/run_all.log"; exit 1; fi
run base2 --days 30
run c4 --days 30 --c4
python3 - <<'EOF'
import re
p='/Users/arthurlk/LivingWorld/.worktrees/exp-liquidez/data/food_stub.json'
t=open(p).read()
t2=re.sub(r'("work_yield"\s*:\s*)5', r'\g<1>0', t)
open(p,'w').write(t2)
print('food_stub work_yield trocado:', t!=t2)
EOF
run stub0 --days 30
cp "$D/food_stub.orig.json" "$STUB"
if cmp -s "$D/food_stub.orig.json" "$STUB"; then echo "food_stub.json restaurado" >> "$D/run_all.log"; fi
echo "FIM" >> "$D/run_all.log"
