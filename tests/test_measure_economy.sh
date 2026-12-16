#!/bin/sh
# Diagnóstico econômico (12/11/2026): tools/measure_economy roda o jogo real sem janela e imprime o cabeçalho mais UMA linha CSV por dia,
# aceita semente, é determinista, concorda com a partida padrão, imprime o estado dos mercados com --markets e rejeita argumento ruim.
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
output=$(mktemp "${TMPDIR:-/tmp}/measure_economy.XXXXXX")
second=$(mktemp "${TMPDIR:-/tmp}/measure_economy.XXXXXX")
trap 'rm -f "$output" "$second"' EXIT HUP INT TERM
runner="$project_dir/tools/measure_economy"
# Só as linhas da tabela: o cabeçalho (começa com "day,") e as de dado (começam com número); o resto é ruído do Godot ou linhas de comentário "#".
table_of() { grep -E '^(day|[0-9]+),' "$1"; }
if ! "$runner" --days 3 --seed 1 < /dev/null > "$output" 2>&1; then
    echo 'FALHA: measure_economy --days 3 --seed 1 deveria terminar com código 0'; cat "$output"; exit 1
fi
table_of "$output" > "$second"
rows=$(grep -cE '^[0-9]+,' "$second")
[ "$rows" -eq 4 ] || { echo "FALHA: esperava 4 linhas de dado (dias 0 a 3), vieram $rows"; cat "$output"; exit 1; }
columns=$(head -n 1 "$second" | awk -F, '{ print NF }')
bad=$(awk -F, -v n="$columns" 'NR > 1 && NF != n { count += 1 } END { print count + 0 }' "$second")
[ "$bad" -eq 0 ] || { echo "FALHA: $bad linha(s) com número de colunas diferente do cabeçalho ($columns)"; exit 1; }
for expected in 'day,alive,dead,' ',led_trade,' ',led_salary,' ',money_npc_alive,' ',money_site,' ',money_market,' ',sites_running,' ',food_market_' ',pmax_grain,pmin_grain,' ',problems,money_ok,goods_ok'; do
    head -n 1 "$second" | grep -F -- "$expected" > /dev/null || { echo "FALHA: cabeçalho sem '$expected'"; head -n 1 "$second"; exit 1; }
done
echo 'OK: cabeçalho e 4 linhas (dias 0 a 3), todas com o mesmo número de colunas'
# Cada dia fecha sem problema de validação, com o dinheiro e os bens conservados e sem burn (o destruído não muda). O dinheiro total só muda nos dias de renovação dos mercados (E1: dia múltiplo de algum
# `period_days` de data/economy/market_renewal.json; sem o arquivo nenhum dia muda) e, quando muda, cresce exatamente o que o livro-razão registra como criado.
header=$(head -n 1 "$second")
periods=$(grep -o '"period_days": *[0-9]*' "$project_dir/data/economy/market_renewal.json" 2>/dev/null | grep -o '[0-9]*$' | tr '\n' ' ')
awk -F, -v header="$header" -v periods="$periods" 'BEGIN { n = split(header, names, ",") ; for (i = 1; i <= n; i++) col[names[i]] = i ; np = split(periods, period, " ") }
    NR > 1 { day = $col["day"]; total = $col["money_total"]; created = $col["created"]; destroyed = $col["destroyed"]
             if ($col["problems"] != 0 || $col["money_ok"] != 1 || $col["goods_ok"] != 1) { bad += 1 }
             if (NR > 2) {
                 renewal = 0
                 for (i = 1; i <= np; i++) { if (day % period[i] == 0) { renewal = 1 } }
                 if (destroyed != last_destroyed || total - last_total != created - last_created || (created != last_created && !renewal)) { bad += 1 }
             }
             last_total = total; last_created = created; last_destroyed = destroyed }
    END { exit (bad > 0) }' "$second" || { echo 'FALHA: algum dia com problema de validação, conservação quebrada, dinheiro destruído ou dinheiro total variando fora da renovação dos mercados'; exit 1; }
echo 'OK: validate() vazio, dinheiro e bens conservados; o dinheiro total só muda nos dias de renovação, pelo que o livro-razão criou'
# Colunas de comerciantes (LW-098h4): os seis nomes, em ordem, no FIM e logo depois de goods_ok (as antigas não se mexem); contas coerentes em todo dia (em viagem mais held cabem
# nos vivos, viagens e lucro nunca descem, sem vivos a maior fome é 0, sem viagem o lucro é 0); sem comerciante no dia 0 (o jogo de hoje) tudo vale 0 em todos os dias.
tail_names='goods_ok,merchants_alive,merchants_travelling,merchants_held,merchants_trips,merchants_profit,merchants_hunger_max'
[ "$(head -n 1 "$second" | awk -F, '{ for (i = NF - 6; i <= NF; i++) printf "%s%s", $i, (i < NF ? "," : "") }')" = "$tail_names" ] || { echo "FALHA: o cabeçalho deveria terminar em '$tail_names'"; head -n 1 "$second"; exit 1; }
awk -F, -v header="$header" 'BEGIN { n = split(header, names, ",") ; for (i = 1; i <= n; i++) col[names[i]] = i }
    NR > 1 { alive = $col["merchants_alive"]; trips = $col["merchants_trips"]; profit = $col["merchants_profit"]; hunger = $col["merchants_hunger_max"]
             if ($col["merchants_travelling"] + $col["merchants_held"] > alive || (alive == 0 && hunger != 0) || (trips == 0 && profit != 0) || trips < last_trips || profit < last_profit) { bad += 1 }
             if (NR == 2) { none_at_start = (alive == 0) }
             if (none_at_start && alive + $col["merchants_travelling"] + $col["merchants_held"] + trips + profit + hunger != 0) { bad += 1 }
             last_trips = trips; last_profit = profit }
    END { exit (bad > 0) }' "$second" || { echo 'FALHA: colunas de comerciantes incoerentes (ou diferentes de 0 num jogo sem comerciante no dia 0)'; exit 1; }
echo 'OK: colunas de comerciantes no fim, coerentes e todas 0 num jogo sem comerciante'
"$runner" --days 3 --seed 1 < /dev/null > "$output" 2>&1
table_of "$output" > "$second.again"
cmp -s "$second" "$second.again" || { rm -f "$second.again"; echo 'FALHA: a mesma semente deveria dar a mesma tabela'; exit 1; }
rm -f "$second.again"
echo 'OK: mesma semente, mesma tabela'
"$runner" --days 3 < /dev/null > "$output" 2>&1
table_of "$output" > "$second.default"
cmp -s "$second" "$second.default" || { rm -f "$second.default"; echo 'FALHA: --seed 1 deveria dar a mesma tabela da partida padrão (start_default_game)'; exit 1; }
rm -f "$second.default"
echo 'OK: --seed 1 e a partida padrão (start_default_game) dão a mesma tabela'
"$runner" --days 6 --seed 2 < /dev/null > "$output" 2>&1
table_of "$output" | tail -n 1 > "$second.s2"
"$runner" --days 6 --seed 1 < /dev/null > "$output" 2>&1
table_of "$output" | tail -n 1 > "$second.s1"
if cmp -s "$second.s1" "$second.s2"; then rm -f "$second.s1" "$second.s2"; echo 'FALHA: sementes diferentes deveriam dar tabelas diferentes no dia 6'; exit 1; fi
rm -f "$second.s1" "$second.s2"
echo 'OK: semente diferente, tabela diferente'
"$runner" --days 1 --markets < /dev/null > "$output" 2>&1
[ "$(grep -c '^#market_money,' "$output")" -ge 1 ] && [ "$(grep -c '^#market,' "$output")" -ge 10 ] || { echo 'FALHA: --markets deveria imprimir #market_money e #market'; cat "$output"; exit 1; }
echo 'OK: --markets imprime o estado dos mercados'
if "$runner" --days abc < /dev/null > "$output" 2>&1; then
    echo 'FALHA: argumento inválido deveria falhar'; exit 1
fi
grep -F 'ERRO: argumento inválido' "$output" > /dev/null || { echo 'FALHA: mensagem de argumento inválido ausente'; cat "$output"; exit 1; }
if "$runner" --days -3 < /dev/null > "$output" 2>&1; then
    echo 'FALHA: dias negativos deveriam falhar'; exit 1
fi
if "$runner" --verbose < /dev/null > "$output" 2>&1; then
    echo 'FALHA: opção desconhecida deveria falhar'; exit 1
fi
echo 'OK: argumento inválido, dias negativos e opção desconhecida rejeitados'
# Colunas de solvência (régua P29, flag --solvency; opcional porque o cabeçalho sem ela termina em goods_ok,merchants_*): com a flag o cabeçalho é o de antes mais os 6 nomes NO FIM, as colunas antigas de cada linha ficam idênticas às da
# execução sem a flag, toda linha tem o mesmo número de colunas e as contas fecham (os 3 caixas somam o money_market; locais parados há mais de 7 dias cabem nos locais; a maior parada fica entre 0 e o dia; as horas de folha de posto
# começam em 0, nunca descem, cabem em postos x 24 x dia e terminam acima de 0).
solvency_names='money_market_a,money_market_b,money_market_c,sites_idle_max_days,sites_idle_over_7d,posts_paid_hours'
"$runner" --days 3 --seed 1 --solvency < /dev/null > "$output" 2>&1 || { echo 'FALHA: measure_economy --days 3 --seed 1 --solvency deveria terminar com código 0'; cat "$output"; exit 1; }
table_of "$output" > "$second.solvency"
solvency_header=$(head -n 1 "$second.solvency")
[ "$solvency_header" = "$header,$solvency_names" ] || { rm -f "$second.solvency"; echo "FALHA: o cabeçalho com --solvency deveria ser o sem a flag mais '$solvency_names'"; echo "$solvency_header"; exit 1; }
awk -F, -v n="$columns" '{ line = $1; for (i = 2; i <= n; i++) line = line "," $i; print line }' "$second.solvency" | cmp -s - "$second" || { rm -f "$second.solvency"; echo 'FALHA: com --solvency as colunas antigas deveriam ser idênticas às da execução sem a flag'; exit 1; }
bad=$(awk -F, -v n="$((columns + 6))" 'NF != n { count += 1 } END { print count + 0 }' "$second.solvency")
[ "$bad" -eq 0 ] || { rm -f "$second.solvency"; echo "FALHA: $bad linha(s) com --solvency com número de colunas diferente de $((columns + 6))"; exit 1; }
awk -F, -v header="$solvency_header" 'BEGIN { n = split(header, names, ",") ; for (i = 1; i <= n; i++) col[names[i]] = i }
    NR > 1 { day = $col["day"]; idle = $col["sites_idle_max_days"]; paid = $col["posts_paid_hours"]
             if ($col["money_market_a"] + $col["money_market_b"] + $col["money_market_c"] != $col["money_market"] || $col["sites_idle_over_7d"] > $col["sites"] || idle < 0 || idle > day || paid < last_paid || paid > $col["posts"] * 24 * day) { bad += 1 }
             if (NR == 2 && paid != 0) { bad += 1 }
             last_paid = paid }
    END { exit (bad > 0 || last_paid <= 0) }' "$second.solvency" || { rm -f "$second.solvency"; echo 'FALHA: colunas de solvência incoerentes (caixas, paradas ou folha de postos)'; exit 1; }
rm -f "$second.solvency"
echo 'OK: --solvency acrescenta as 6 colunas no fim, as antigas ficam idênticas e as contas fecham em todo dia'
echo 'measure_economy: aprovado em 8 casos válidos e 3 inválidos.'
