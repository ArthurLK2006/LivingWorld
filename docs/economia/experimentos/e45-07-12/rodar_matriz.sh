#!/bin/bash
# E4/E5 e reserva de caixa (07/12/2026): matriz com o jogador roteirizado CORRIGIDO (não coleta o que nenhum mercado
# compra, porque o jogo não deixa largar carga). Duas cópias descartáveis da bancada; nunca vão para o repositório.
#   proj   = bancada + jogador corrigido
#   proj_s = proj + regras A e G da bancada valendo SÓ na fundição
# Só --headless, uma corrida de cada vez (lockf, do macOS). Retomável: pula o CSV que já termina com end,state_hash.
# Uso: LW_BANCADA=/caminho/da/bancada LW_TRAB=/pasta/fora/do/repo bash rodar_matriz.sh
# Não edite este arquivo com a matriz rodando (o bash lê o roteiro aos poucos).
set -u
S=${LW_TRAB:?informe LW_TRAB (pasta de trabalho fora do repositório)}
BASE=${LW_BANCADA:?informe LW_BANCADA (a bancada montada; ver RESULTADO.md)}
G=${GODOT_BIN:-"/Applications/Godot 2.app/Contents/MacOS/Godot"}
# Trava de tarefas pesadas. No projeto use a única: LW_TRAVA=<checkout principal>/.worktrees/pesado.lock (sem aninhar).
TRAVA=${LW_TRAVA:-"$S/godot.lock"}
OUT="$S/e45/saida"
mkdir -p "$OUT"

preparar() { # nome patch_s(0|1)
	local proj="$S/e45/$1"
	[ -f "$proj/.pronto" ] && return 0
	rsync -a --delete --exclude '/.git' "$BASE/" "$proj/"
	python3 -I -B - "$proj" "$2" <<'PY' || exit 1
import sys
proj, patch_s = sys.argv[1], sys.argv[2] == "1"
def trocar(caminho, pares):
    s = open(caminho, encoding="utf-8").read()
    for antes, depois in pares:
        assert s.count(antes) == 1, f"trecho não encontrado em {caminho}: {antes!r}"
        s = s.replace(antes, depois)
    open(caminho, "w", encoding="utf-8").write(s)
trocar(f"{proj}/tests/manual/medir_jogador.gd", [("\t\tvar units: int = mini(free_units, stocks[good])\n",
    "\t\tvar room: int = 0\n\t\tfor settlement: String in SETTLEMENTS:\n\t\t\troom = maxi(room, _room(settlement, good))\n"
    "\t\tvar units: int = mini(mini(free_units, stocks[good]), room - _held(good))\n"
    "\t\tif units < int(_nodes_data[good][\"yield_units\"]):\n\t\t\tcontinue\n")])
if patch_s:
    so = ' and str(state[KEY_RECIPE]) == "smelt_metal"'
    trocar(f"{proj}/src/sim/economy/production/production_book.gd", [
        ('if has_buyer and ExpFlags.has("A") and', 'if has_buyer and ExpFlags.has("A")' + so + ' and'),
        ('if ExpFlags.has("G") and bool(state[KEY_STOPPED]):', 'if ExpFlags.has("G")' + so + ' and bool(state[KEY_STOPPED]):'),
        ('if ExpFlags.has("G") and batches < 1:', 'if ExpFlags.has("G")' + so + ' and batches < 1:')])
print(f"{proj.rsplit('/', 1)[-1]}: jogador corrigido" + (", regras A e G só na fundição" if patch_s else ""))
PY
	touch "$proj/.pronto"
}

# Braços: V0 como está; F reserva de caixa; J moradores compram lenha (procura simulada, 2 dias); A e G = a fundição só
# produz quando a venda paga insumos, folha e manutenção, e parada não gasta peças (S = regras só na fundição).
rodar() { # braco estrategia semente dias choque dia_choque [sufixo]
	local braco=$1 estrategia=$2 semente=$3 dias=$4 choque=$5 dia_choque=$6 sufixo=${7:-}
	local flags proj="$S/e45/proj"
	case "$braco" in
		V0) flags="" ;;
		F) flags="F" ;;
		J) flags="J" ;;
		FJ) flags="F,J" ;;
		AGS) flags="A,G"; proj="$S/e45/proj_s" ;;
		JAGS) flags="J,A,G"; proj="$S/e45/proj_s" ;;
		FJAGS) flags="F,J,A,G"; proj="$S/e45/proj_s" ;;
		*) echo "braço desconhecido: $braco"; exit 1 ;;
	esac
	local nome="${braco}_${estrategia}_s${semente}_k${choque}_d${dias}${sufixo}"
	local csv="$OUT/$nome.csv"
	if [ -f "$csv" ] && rg -q ",end,state_hash," "$csv"; then
		echo "pula $nome"
		return 0
	fi
	local inicio
	inicio=$(date +%s)
	LW_FLAGS="$flags" LW_J_WOOD=2 lockf -k "$TRAVA" nice -n 10 "$G" --headless --path "$proj" -s res://tests/manual/medir_jogador.gd -- \
		--days "$dias" --seed "$semente" --strategy "$estrategia" --shock "$choque" --shock-day "$dia_choque" --out "$csv" < /dev/null > "$OUT/$nome.log" 2>&1
	local codigo=$?
	if rg -q "SCRIPT ERROR|Parse Error" "$OUT/$nome.log" || ! rg -q ",end,state_hash," "$csv" 2>/dev/null; then
		echo "FALHOU $nome (exit $codigo); ver $OUT/$nome.log"
	else
		echo "ok $nome $(( $(date +%s) - inicio ))s $(rg -o 'hash=[0-9a-f]{12}' "$OUT/$nome.log")"
	fi
}

preparar proj 0
preparar proj_s 1
# Sem jogador: 90 dias na semente 1; choque no dia 20 (60 dias) nas três.
for b in V0 F FJ; do rodar "$b" nenhum 1 90 0 0; done
for s in 1 2 3; do
	for b in V0 F; do rodar "$b" nenhum "$s" 60 1 20; done
	# Com jogador: 40 dias (20 horas reais); choque no dia 10 (60 dias) para o ferreiro.
	for b in V0 F J FJ; do rodar "$b" coletor "$s" 40 0 0; done
	for b in V0 F J FJ AGS JAGS FJAGS; do rodar "$b" ferreiro "$s" 40 0 0; done
	for b in V0 F; do rodar "$b" ferreiro "$s" 60 1 10; done
	for b in V0 F; do rodar "$b" mercador "$s" 40 0 0; done
	echo "SEMENTE_PRONTA $s"
done
rodar FJ ferreiro 1 40 0 0 _rep # determinismo
echo "FIM_MATRIZ"
