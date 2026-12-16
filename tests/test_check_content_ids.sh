#!/bin/sh
# LW-093a: prova que o verificador de ids de conteúdo passa com os dados certos e falha, apontando o arquivo e o id, quando um id citado some ou é trocado (constante do
# código e cada coluna que cita o id de outro módulo: need_id, occupation_id, owner_kind (LW-098f1), settlement_id, place_id, work_place_id, workers_wanted, start_place_id das origens e item_def_id do kit inicial (LW-149a), poi_id, good_id e tool_good_id dos nós de recurso (LW-160b1) e, desde a auditoria de 30/11/2026, as colunas dos postos de serviço, da população, das rotinas por ofício (action_id) e do provisório da comida (yield_occupation_id)) e, desde a LW-148 T1, as colunas das receitas de forja (item_def_id, good_id, station_kind, milestone_tier e instructor_occupation_id, com vazio permitido nas duas últimas) e o id dos patamares de forge_tiers.json, e que volta a passar ao consertar.
# Pacote econômico de 09/12/2026: o occupation_id das horas de serviço dos postos (economy/service_hours.json, arquivo OPCIONAL: presente é conferido contra os ofícios, ausente passa).
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lw093a.XXXXXX")
trap 'rm -r "$work"' EXIT HUP INT TERM
verifier="$project_dir/tools/check_content_ids"
tree="$work/tree"
# Árvore limpa: os dados reais e as constantes reais do npc e da economia.
fresh() {
    rm -rf "$tree"
    mkdir -p "$tree/src/sim/npc" "$tree/src/sim/economy" "$tree/src/sim/world"
    cp -R "$project_dir/data" "$tree/data"
    cp "$project_dir/src/sim/npc/decision/npc_thinker.gd" "$project_dir/src/sim/npc/social/social_actions.gd" "$tree/src/sim/npc/"
    cp "$project_dir/src/sim/economy/production/production_book.gd" "$tree/src/sim/economy/"
}
edit() { sed "$2" "$tree/data/$1" > "$work/edit.tmp" && mv "$work/edit.tmp" "$tree/data/$1"; }
sites() { printf '[\n%s\n]\n' "$1" > "$tree/data/economy/production_sites.json"; }
site() { printf '{"id": "site_x", "settlement_id": "%s", "place_id": "%s", "recipe_id": "bake_bread", "workers_wanted": %s}' "$1" "$2" "$3"; }
hours() { printf '[\n%s\n]\n' "$1" > "$tree/data/economy/service_hours.json"; }
hour() { printf '{"id": "%s", "occupation_id": "%s", "from_hour": %s, "to_hour": %s}' "$1" "$2" "$3" "$4"; }
expect_valid() {
    if ! "$verifier" "$tree" > "$work/output.log" 2>&1; then echo "FALHA: $1 deveria passar"; cat "$work/output.log"; exit 1; fi
    echo "OK: $1"
}
expect_invalid() {
    label=$1
    shift
    if "$verifier" "$tree" > "$work/output.log" 2>&1; then echo "FALHA: $label deveria falhar"; cat "$work/output.log"; exit 1; fi
    for fragment in "$@"; do
        if ! grep -F -- "$fragment" "$work/output.log" > /dev/null; then echo "FALHA: $label sem '$fragment' na mensagem"; cat "$work/output.log"; exit 1; fi
    done
    echo "OK: $label"
    fresh
}
fresh
expect_valid 'dados e constantes reais'
sites "$(site test_settlement_a a_work_01 4)"
edit population.json 's/"work_place_id": "a_work_01"/"work_place_id": "a_work_01"/'
expect_valid 'local de produção e work_place_id certos'
sites "$(site test_settlement_a a_work_01 12)"
expect_valid 'equipe desejada igual à capacidade do local'
sites "$(site test_settlement_a a_work_01 4)"
fresh
edit economy/goods.json 's/"need_id": "hunger"/"need_id": "ghost_need"/'
expect_invalid 'need_id que não existe' 'economy/goods.json' "campo 'need_id'" 'ghost_need'
edit economy/recipes.json 's/"occupation_id": "farmer"/"occupation_id": "ghost_job"/'
expect_invalid 'occupation_id que não existe' 'economy/recipes.json' "campo 'occupation_id'" 'ghost_job'
edit occupations.json 's/"owner_kind": "merchant"/"owner_kind": "ghost_kind"/'
expect_invalid 'owner_kind do ofício que não existe' 'occupations.json' "item 'merchant'" "campo 'owner_kind'" 'ghost_kind'
sites "$(site ghost_town a_work_01 4)"
expect_invalid 'settlement_id que não existe' 'economy/production_sites.json' "campo 'settlement_id'" 'ghost_town'
sites "$(site test_settlement_a ghost_place 4)"
expect_invalid 'place_id que não existe' 'economy/production_sites.json' "campo 'place_id'" 'ghost_place'
sites "$(site test_settlement_a a_home_01 4)"
expect_invalid 'place_id que não é local de trabalho' "o local 'a_home_01' é do tipo 'home'"
sites "$(site test_settlement_a b_work_01 4)"
expect_invalid 'place_id de outro povoado' "o local 'b_work_01' é do povoado 'test_settlement_b'"
sites "$(site test_settlement_a a_work_01 4),
$(site test_settlement_a a_work_01 4)"
expect_invalid 'dois locais de produção no mesmo local' 'um local de produção por local'
sites "$(site test_settlement_a a_work_01 13)"
expect_invalid 'workers_wanted acima da capacidade' "campo 'workers_wanted'" 'passa da capacidade (12)'
edit population.json 's/"work_place_id": "a_work_01"/"work_place_id": "ghost_place"/'
expect_invalid 'work_place_id que não existe' 'population.json' "campo 'work_place_id'" 'ghost_place'
edit character/origins.json 's/"start_place_id": "a_home_01"/"start_place_id": "ghost_place"/'
expect_invalid 'start_place_id da origem que não existe' 'character/origins.json' "item 'origin_field'" "campo 'start_place_id'" 'ghost_place'
edit character/starting_kit.json 's/"item_def_id": "item_sword"/"item_def_id": "item_ghost"/'
expect_invalid 'item_def_id do kit que não existe' 'character/starting_kit.json' "item 'kit__item_sword'" "campo 'item_def_id'" 'item_ghost'
edit economy/service_posts.json 's/"settlement_id": "test_settlement_a"/"settlement_id": "ghost_town"/'
expect_invalid 'settlement_id do posto de serviço que não existe' 'economy/service_posts.json' "item 'post_a_guard'" "campo 'settlement_id'" 'ghost_town'
edit economy/service_posts.json 's/"place_id": "a_work_06"/"place_id": "ghost_place"/'
expect_invalid 'place_id do posto de serviço que não existe' 'economy/service_posts.json' "item 'post_a_guard'" "campo 'place_id'" 'ghost_place'
edit economy/service_posts.json 's/"occupation_id": "guard"/"occupation_id": "ghost_job"/'
expect_invalid 'occupation_id do posto de serviço que não existe' 'economy/service_posts.json' "item 'post_a_guard'" "campo 'occupation_id'" 'ghost_job'
# Horas de serviço dos postos (pacote econômico de 09/12/2026): o arquivo é OPCIONAL; presente, o occupation_id é conferido; ausente, nada é conferido e nada falha.
hours "$(hour hours_guard_1 guard 7 13),
$(hour hours_guard_2 guard 15 20),
$(hour hours_inn_1 innkeeper 9 14),
$(hour hours_inn_2 innkeeper 15 21)"
expect_valid 'horas de serviço dos postos com os ofícios certos (arquivo opcional presente)'
hours "$(hour hours_guard_1 ghost_job 7 13)"
expect_invalid 'occupation_id das horas de serviço dos postos que não existe' 'economy/service_hours.json' "item 'hours_guard_1'" "campo 'occupation_id'" 'ghost_job'
rm -f "$tree/data/economy/service_hours.json"
expect_valid 'sem service_hours.json (arquivo opcional ausente não é problema)'
fresh
edit population.json 's/"occupation_id": "farmer"/"occupation_id": "ghost_job"/'
expect_invalid 'occupation_id da população que não existe' 'population.json' "item 'pop_a_farmer_1'" "campo 'occupation_id'" 'ghost_job'
edit population.json 's/"settlement_id": "test_settlement_a"/"settlement_id": "ghost_town"/'
expect_invalid 'settlement_id da população que não existe' 'population.json' "item 'pop_a_farmer_1'" "campo 'settlement_id'" 'ghost_town'
edit routine_blocks.json 's/"occupation_id": "farmer"/"occupation_id": "ghost_job"/'
expect_invalid 'occupation_id da rotina por ofício que não existe' 'routine_blocks.json' "item 'farmer_00_06'" "campo 'occupation_id'" 'ghost_job'
edit routine_blocks.json 's/"action_id": "sleep"/"action_id": "ghost_action"/'
expect_invalid 'action_id da rotina por ofício que não existe' 'routine_blocks.json' "item 'farmer_00_06'" "campo 'action_id'" 'ghost_action'
edit food_stub.json 's/"settlement_id": "test_settlement_a"/"settlement_id": "ghost_town"/'
expect_invalid 'settlement_id do provisório da comida que não existe' 'food_stub.json' "item 'food_test_settlement_a'" "campo 'settlement_id'" 'ghost_town'
edit food_stub.json 's/"yield_occupation_id": "farmer"/"yield_occupation_id": "ghost_job"/'
expect_invalid 'yield_occupation_id do provisório da comida que não existe' 'food_stub.json' "item 'food_test_settlement_a'" "campo 'yield_occupation_id'" 'ghost_job'
edit economy/resource_nodes.json 's/"poi_id": "poi_wood_a"/"poi_id": "ghost_poi"/'
expect_invalid 'poi_id do nó de recurso que não existe' 'economy/resource_nodes.json' "item 'node_wood_a'" "campo 'poi_id'" 'ghost_poi'
edit economy/resource_nodes.json 's/"good_id": "wood"/"good_id": "ghost_good"/'
expect_invalid 'good_id do nó de recurso que não existe' 'economy/resource_nodes.json' "item 'node_wood_a'" "campo 'good_id'" 'ghost_good'
# S6b: nenhum nó real pede mais o bem exato (o da madeira pede machado nível 1, tipo e nível): a prova do `tool_good_id` que não existe troca o par `tool_kind`/`min_tool_level` do nó da madeira pela forma antiga com o bem fantasma.
edit economy/resource_nodes.json 's/"tool_kind": "axe", "min_tool_level": 1/"tool_good_id": "ghost_tool"/'
expect_invalid 'tool_good_id do nó de recurso que não existe' 'economy/resource_nodes.json' "item 'node_wood_a'" "campo 'tool_good_id'" 'ghost_tool'
expect_valid 'nós de recurso com os ids certos de novo'
edit economy/forgeable_goods.json 's/"good_id": "metal"/"good_id": "ghost_good"/'
expect_invalid 'good_id do bem forjável que não existe' 'economy/forgeable_goods.json' "item 'forge_metal__player'" "campo 'good_id'" 'ghost_good'
edit economy/forgeable_goods.json 's/"owner_kind_id": "player"/"owner_kind_id": "ghost_kind"/'
expect_invalid 'owner_kind_id do bem forjável que não existe' 'economy/forgeable_goods.json' "item 'forge_metal__player'" "campo 'owner_kind_id'" 'ghost_kind'
expect_valid 'bens forjáveis com os ids certos de novo'
edit character/forge_recipes.json 's/"item_def_id": "item_sword"/"item_def_id": "item_ghost"/'
expect_invalid 'item_def_id da receita de forja que não existe' 'character/forge_recipes.json' "item 'forge_sword'" "campo 'item_def_id'" 'item_ghost'
edit character/forge_recipes.json 's/"good_id": "metal"/"good_id": "ghost_good"/'
expect_invalid 'good_id da receita de forja que não existe' 'character/forge_recipes.json' "item 'forge_sword'" "campo 'good_id'" 'ghost_good'
edit character/forge_recipes.json 's/"station_kind": "workshop"/"station_kind": "ghost_station"/'
expect_invalid 'station_kind da receita que não é kind de pois.json' 'character/forge_recipes.json' "item 'forge_sword'" "campo 'station_kind'" 'ghost_station' "coluna 'kind'"
edit character/forge_recipes.json 's/"milestone_tier": "apprentice"/"milestone_tier": "ghost_tier"/'
expect_invalid 'milestone_tier da receita que não é patamar' 'character/forge_recipes.json' "item 'forge_sword'" "campo 'milestone_tier'" 'ghost_tier'
edit character/forge_recipes.json 's/"instructor_occupation_id": "artisan"/"instructor_occupation_id": "ghost_job"/'
expect_invalid 'instructor_occupation_id da receita que não existe' 'character/forge_recipes.json' "item 'forge_armor_light'" "campo 'instructor_occupation_id'" 'ghost_job'
edit character/forge_tiers.json 's/"id": "master"/"id": "ghost_tier"/'
expect_invalid 'id do patamar de forja que não existe' 'character/forge_tiers.json' "item 'ghost_tier'" "campo 'id'" 'ghost_tier'
edit character/forge_recipes.json 's/"milestone_tier": "professional"/"milestone_tier": ""/'
expect_valid 'milestone_tier vazio (receita só por instrutor) e instrutor vazio (receita só por marco)'
fresh
grep -v '"id": "flee"' "$project_dir/data/actions.json" > "$tree/data/actions.json"
expect_invalid 'id removido de actions.json' 'npc_thinker.gd' 'FLEE_ACTION_ID' '"flee"' 'data/actions.json'
grep -v '"id": "site"' "$project_dir/data/economy/owner_kinds.json" > "$tree/data/economy/owner_kinds.json"
expect_invalid 'tipo de dono removido' 'production_book.gd' 'KIND_SITE' 'data/economy/owner_kinds.json'
grep -v '"id": "help_received"' "$project_dir/data/memory_kinds.json" | sed 's/},$/}/' > "$tree/data/memory_kinds.json"
expect_invalid 'tipo de memória removido' 'social_actions.gd' 'HELP_MEMORY_KIND' 'data/memory_kinds.json'
printf 'const GHOST_NEED_ID: String = "ghost_need"\n' > "$tree/src/sim/npc/ghost.gd"
expect_invalid 'constante de necessidade que não existe' 'ghost.gd:1' 'GHOST_NEED_ID' 'data/needs.json'
rm "$tree/data/economy/goods.json"
expect_invalid 'tabela ausente' 'data/economy/goods.json: arquivo ausente'
# Nomes que NÃO são ids de conteúdo passam: chave de save, código de erro e `KIND_` fora da economia (tipo de local do world).
printf 'const KEY_ACTION_ID: String = "action_id"\nconst CODE_UNKNOWN_MEMORY_KIND: String = "NPC_UNKNOWN_MEMORY_KIND"\n' > "$tree/src/sim/npc/keys.gd"
printf 'const KIND_HOME: String = "home"\n' > "$tree/src/sim/world/place.gd"
expect_valid 'nomes que não são ids de conteúdo'
echo 'LW-093a, LW-098f1, LW-149a, LW-160b1, LW-148 T1 e T2a, a auditoria de 30/11/2026 e as horas de serviço dos postos (pacote econômico de 09/12/2026): 9 casos válidos e 38 quebras detectadas.'
