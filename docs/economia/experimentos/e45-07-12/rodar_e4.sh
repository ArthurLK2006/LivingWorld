#!/bin/bash
# E4: alavancas SÓ DE DADOS da fundição, em cópias descartáveis da bancada (nunca vão para o repositório). Só --headless.
# Uso: LW_BANCADA=... LW_TRAB=... bash rodar_e4.sh "M1 M2 M3" "1" [ferreiro|nenhum] [dias]. Retomável.
# Braços usados no relatório: M1 a M5, M2H, M3H, M5FJ e M5FJH.
set -u
S=${LW_TRAB:?informe LW_TRAB (pasta de trabalho fora do repositório)}
BASE=${LW_BANCADA:?informe LW_BANCADA (a bancada montada; ver RESULTADO.md)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/e4/saida"
mkdir -p "$OUT"
BRACOS=${1:-"M1 M2 M3"}
SEMENTES=${2:-"1"}
ESTRATEGIA=${3:-ferreiro}
DIAS=${4:-40}

preparar() { # braco
	local proj="$S/e4/proj_$1"
	[ -f "$proj/.pronto" ] && return 0
	rsync -a --delete --exclude '/.git' "$BASE/" "$proj/"
	python3 -I -B - "$proj/data/economy" "$1" <<'EOF' || exit 1
import json, sys
pasta, braco = sys.argv[1], sys.argv[2]
# M1: a fundição faz 2 lotes por hora com os 6 operários (todo pago produz). M2: salário 2 -> 1. M3: lote rende 4 metais em vez de 3.
# M4: o mercado compra metal só até 1,2 x o alvo (hoje 2 x), para o preço não cair abaixo do custo de fundir.
# M5: M4 mais a fundição SEM manutenção (parada, ela hoje gasta o caixa em peças até não poder voltar).
# M5FJ: M5 num mundo em que o jogador tem renda (flags F e J: reserva e moradores comprando lenha), para haver procura de metal.
mudancas = {"M1": ("recipes.json", "smelt_metal", "max_batches_per_hour", 1, 2),
            "M2": ("recipes.json", "smelt_metal", "wage_per_hour", 2, 1),
            "M3": ("recipe_outputs.json", "smelt_metal_out_metal", "quantity", 3, 4)}
# M2H e M3H: a mesma alavanca, com o jogador roteirizado corrigido (variantes H).
mudancas.update({"M2H": mudancas["M2"], "M3H": mudancas["M3"]})
if braco in ("M4", "M5", "M5FJ", "M5FJH"):
    arquivo, campo, antes, depois, quantos = "market_targets.json", "buy_cap_bp", 20000, 12000, 3
    caminho = f"{pasta}/{arquivo}"
    dados = json.load(open(caminho, encoding="utf-8"))
    alvos = [r for r in dados if r["good_id"] == "metal"]
    ident = "metal nos 3 mercados"
else:
    if braco in ("B0FJH", "AGS", "FJAGS"):
        sys.exit(0)  # sem mudança de dados: só o roteiro corrigido
    arquivo, ident, campo, antes, depois = mudancas[braco]
    quantos = 1
    caminho = f"{pasta}/{arquivo}"
    dados = json.load(open(caminho, encoding="utf-8"))
    alvos = [r for r in dados if r["id"] == ident]
assert len(alvos) == quantos and all(r[campo] == antes for r in alvos), f"alavanca {braco} não aplicada: {alvos}"
for r in alvos:
    r[campo] = depois
if braco in ("M5", "M5FJ", "M5FJH"):
    c = f"{pasta}/site_upkeep.json"
    pecas = json.load(open(c, encoding="utf-8"))
    sem = [r for r in pecas if r["recipe_id"] != "smelt_metal"]
    assert len(pecas) - len(sem) == 3, "manutenção da fundição: esperadas 3 linhas"
    json.dump(sem, open(c, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
    print(f"{braco}: site_upkeep.json sem as 3 linhas de smelt_metal")
json.dump(dados, open(caminho, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
print(f"{braco}: {arquivo} {ident}.{campo} {antes} -> {depois}")
EOF
	# Variantes H: o jogador roteirizado não coleta mais do que algum mercado compra (o jogo não deixa largar carga).
	case "$1" in *H)
		python3 -I -B - "$proj/tests/manual/medir_jogador.gd" <<'EOF2' || exit 1
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
antes = "\t\tvar units: int = mini(free_units, stocks[good])\n"
depois = ("\t\tvar room: int = 0\n\t\tfor settlement: String in SETTLEMENTS:\n\t\t\troom = maxi(room, _room(settlement, good))\n"
          "\t\tvar units: int = mini(mini(free_units, stocks[good]), room - _held(good))\n"
          "\t\tif units < int(_nodes_data[good][\"yield_units\"]):\n\t\t\tcontinue\n")
assert s.count(antes) == 1, "roteiro: trecho de _best_node não encontrado"
open(p, "w", encoding="utf-8").write(s.replace(antes, depois))
print("roteiro corrigido")
EOF2
		;;
	esac
	# Variantes S: as regras A e G da bancada valem SÓ na fundição (nos outros locais, o jogo como está).
	case "$1" in *S)
		python3 -I -B - "$proj/src/sim/economy/production/production_book.gd" <<'EOF3' || exit 1
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
so = ' and str(state[KEY_RECIPE]) == "smelt_metal"'
for antes, depois in [('if has_buyer and ExpFlags.has("A") and', 'if has_buyer and ExpFlags.has("A")' + so + ' and'),
                      ('if ExpFlags.has("G") and bool(state[KEY_STOPPED]):', 'if ExpFlags.has("G")' + so + ' and bool(state[KEY_STOPPED]):'),
                      ('if ExpFlags.has("G") and batches < 1:', 'if ExpFlags.has("G")' + so + ' and batches < 1:')]:
    assert s.count(antes) == 1, antes
    s = s.replace(antes, depois)
open(p, "w", encoding="utf-8").write(s)
print("regras A e G restritas à fundição")
EOF3
		;;
	esac
	touch "$proj/.pronto"
}

rodar() { # braco semente
	local nome="$1_${ESTRATEGIA}_s$2_k0_d${DIAS}"
	local csv="$OUT/$nome.csv"
	if [ -f "$csv" ] && rg -q ",end,state_hash," "$csv"; then
		echo "pula $nome"
		return 0
	fi
	local flags=""
	case "$1" in *FJ|*FJH) flags="F,J" ;; AGS) flags="A,G" ;; FJAGS) flags="F,J,A,G" ;; esac
	LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$S/e4/proj_$1" -s res://tests/manual/medir_jogador.gd -- \
		--days "$DIAS" --seed "$2" --strategy "$ESTRATEGIA" --shock 0 --shock-day 0 --out "$csv" < /dev/null > "$OUT/$nome.log" 2>&1
	local codigo=$?
	if rg -q "SCRIPT ERROR|Parse Error" "$OUT/$nome.log" || ! rg -q ",end,state_hash," "$csv" 2>/dev/null; then
		echo "FALHOU $nome (exit $codigo); ver $OUT/$nome.log"
	else
		echo "ok $nome $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log")"
	fi
}

for b in $BRACOS; do preparar "$b"; done
for s in $SEMENTES; do for b in $BRACOS; do rodar "$b" "$s"; done; done
echo "FIM_E4 $BRACOS $SEMENTES $ESTRATEGIA $DIAS"
