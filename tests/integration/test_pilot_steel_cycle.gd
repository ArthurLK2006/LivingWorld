extends GutTest
## E6-2 / S6 (contrato 18.14, seção 4 "valores do piloto"; docs/modules/economy.md): o TERCEIRO TRECHO do ciclo de Arthur, só por DADOS e PELA PONTE, no JOGO REAL do app (`CraftAppGame`: `GameAppNode.start_default_game`, a população de NPCs e os dados de `data/`, sem janela), no molde de `test_pilot_iron_cycle.gd`. Com barras de ferro o jogador funde barra de aço na oficina
## (`forge_smelt_steel`: 3 de `iron_bar` viram 2 de `steel_bar`) e forja a picareta de aço (`forge_pickaxe_steel`: 3 de `steel_bar` viram 1 `pickaxe_steel`, nível 4, `work_time_bp` 6500 e `yield_bonus` 1). Não há nó novo: a picareta de aço colhe o MESMO nó de minério de ferro (`node_iron_c`), mais depressa (5 minutos em vez de 6) e rendendo o mesmo 3.
## As duas receitas de aço nascem TRAVADAS no nível 0 (marco Profissional ou instrutor). Tudo o que se confere é lido PELAS LEITURAS DA PONTE e pelos livros da economia. Os valores são os da tabela do contrato (HIP; a S7 os mede no robô): se mudarem em `data/`, mudam aqui junto com os testes de dados. A tela da oficina e da coleta ficam de fora; aqui é o nível da ponte (`BridgePlayerCrafting` e `BridgePlayerGathering`).

const IRON_POI: String = "poi_iron_c"
const IRON_NODE: String = "node_iron_c"
const IRON_ORE: String = "iron_ore"
const IRON_BAR: String = "iron_bar"
const STEEL_BAR: String = "steel_bar"
const STONE_PICK: String = "pickaxe_stone"
const BRONZE_PICK: String = "pickaxe_bronze"
const IRON_PICK: String = "pickaxe_iron"
const STEEL_PICK: String = "pickaxe_steel"
const SMELT: String = "forge_smelt_steel"
const PICK_RECIPE: String = "forge_pickaxe_steel"
const SKILL: String = "forging"
## As receitas do Aprendiz (conhecidas desde o nível 0), em ordem alfabética: as de ferro e as de aço NÃO entram.
const KNOWN_FROM_THE_START: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]
## No marco Profissional (nível 25, `skills.json`) a armadura leve, as duas de ferro e as duas de aço se juntam às do Aprendiz; a pesada só no Mestre.
const KNOWN_AT_PROFESSIONAL: Array[String] = ["forge_armor_light", "forge_axe_bronze", "forge_axe_iron", "forge_axe_steel", "forge_pickaxe_bronze", "forge_pickaxe_iron", "forge_pickaxe_steel", "forge_smelt_bronze", "forge_smelt_iron", "forge_smelt_steel", "forge_sword"]
## Ensinadas por instrutor no nível 0 (sem o marco), só as duas de aço: as do Aprendiz e as duas de aço (as de ferro seguem travadas).
const KNOWN_BY_INSTRUCTOR: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_pickaxe_steel", "forge_smelt_bronze", "forge_smelt_steel", "forge_sword"]
const PROFESSIONAL_LEVEL: int = 25
## Usos de `forging` na dificuldade da armadura pesada (a maior dos dados): sobem o nível depressa pelo mesmo comando que cada fabricação dispara.
const LEVELING_DIFFICULTY: int = 70
const MAX_SKILL_USES: int = 2000
## `resource_nodes.json`: o nó leva 8 minutos no tempo cheio e rende 2 por coleta no patamar de aprendiz. A picareta de ferro tem `work_time_bp` 8000 (R9: `floor(8 * 8000 / 10000)` = 6 minutos) e a de aço 6500 (`floor(8 * 6500 / 10000)` = 5 minutos); as duas somam `yield_bonus` 1 (2 + 1 = 3).
const IRON_MINUTES: int = 6
const STEEL_MINUTES: int = 5
const BONUS_YIELD: int = 3
## `forge_recipes.json`: fundir 3 de barra de ferro em 2 de barra de aço (30 min, dificuldade 55); 3 de barra de aço em 1 picareta de aço (40 min, dificuldade 70); as duas pelo marco Profissional ou por instrutor (500 e 600).
const BARS_NEEDED: int = 3
const STEEL_MADE: int = 2
const SMELT_MINUTES: int = 30
const SMELT_DIFFICULTY: int = 55
const STEEL_NEEDED: int = 3
const PICK_MINUTES: int = 40
const PICK_DIFFICULTY: int = 70
## Duas fundições dão 4 barras de aço: as 3 da picareta e 1 de sobra.
const SMELTS_FOR_A_PICKAXE: int = 2
const BESIDE_M: float = 2.0
const KEY_STARTED: String = "gather.started"
const KEY_RECIPE_LOCKED: String = "craft.locked"

var _game: CraftAppGame
var _iron_position: Vector3 = Vector3.ZERO
var _iron_found: bool = false


func before_each() -> void:
	_game = CraftAppGame.mount("s6_steel")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	_iron_found = false
	for point: PointOfInterest in _game.host.interaction.peek_points():
		if point.id == IRON_POI:
			_iron_position = point.position
			_iron_found = true
	assert_true(_iron_found, "O ponto da jazida de ferro existe nos dados reais.")


func after_each() -> void:
	_game.release()


func _go_iron() -> Result:
	return _game.move_to(_iron_position + Vector3(-BESIDE_M, 0.0, 0.0))


func _start_gather() -> BridgePlayerGatheringReplies.StartReply:
	return _game.bridge().request_start_gather(_game.player, IRON_POI)


## Parte a coleta do minério de ferro (o jogador já está junto do ponto e com a picareta), confere o que a leitura da coleta diz, deixa o relógio chegar ao fim e entrega. Devolve `[minutos que durou, o que entrou na mochila]`, conferindo que o que a resposta diz é o que a mochila ganhou.
func _gather_once() -> Array[int]:
	var before: int = _game.held(IRON_ORE)
	var begin: int = _game.minute()
	var started: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.node_id, started.text_key], [IRON_NODE, KEY_STARTED])
	var view: BridgePlayerGatheringReplies.GatherViewReply = _game.bridge().peek_gather(_game.player)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id, view.ends_minute], [true, IRON_NODE, IRON_POI, IRON_ORE, started.ends_minute], "A coleta partiu junto do ponto da jazida e a leitura diz o mesmo que a resposta.")
	var minutes: int = started.ends_minute - begin
	_game.advance_to(started.ends_minute)
	var delivered: BridgePlayerGatheringReplies.FinishReply = _game.bridge().request_finish_gather(_game.player)
	assert_true(delivered.result.ok, delivered.result.message)
	assert_eq([delivered.good_id, _game.held(IRON_ORE) - before], [IRON_ORE, delivered.quantity], "A mochila ganhou o que a coleta disse que entregou.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da coleta o dinheiro e os bens fecham.")
	return [minutes, delivered.quantity]


## O que a regra da habilidade `forging` dá, de um estado `[nível, pontos]`, depois de UM uso na dificuldade dada (a conta à mão): `[nível, pontos]`.
func _after_use(before: Array, difficulty: int) -> Array:
	var outcome: SkillRule.Outcome = SkillRule.apply_use(_game.forging, int(before[0]), int(before[1]), difficulty)
	return [outcome.level, outcome.points]


## Leva o jogador ao marco Profissional PELO CAMINHO DO JOGO: usos de `forging` (`request_use_skill`, o mesmo comando que cada fabricação dispara) até o nível chegar ao marco. Despacha os avisos do que o marco abriu.
func _reach_professional() -> void:
	var uses: int = 0
	while int(_game.skill()[0]) < PROFESSIONAL_LEVEL and uses < MAX_SKILL_USES:
		var used: SkillUseResult = _game.character().request_use_skill(_game.player, SKILL, LEVELING_DIFFICULTY)
		assert_true(used.result.ok, used.result.message)
		if not used.result.ok:
			return
		uses += 1
	assert_true(int(_game.skill()[0]) >= PROFESSIONAL_LEVEL, "O jogador chegou ao marco Profissional pelo uso da habilidade (%d usos): nível %s." % [uses, str(_game.skill())])
	_game.settle()


## `a` está acima de `b` na escala nível e depois pontos.
func _is_above(a: Array, b: Array) -> bool:
	return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) > int(b[1]))


## Quanto do bem foi destruído com o motivo `forged` (lido do save da economia); só o jogador forja, os NPCs não usam esse motivo.
func _forged_total(good_id: String) -> int:
	var destroyed: Dictionary = _game.economy().serialize().get("goods", {}).get("destroyed", {})
	return int(destroyed.get(good_id, {}).get("forged", 0))


## Quanto do bem foi criado com o motivo `produced` (lido do save da economia): a saída de uma fabricação entra por aqui.
func _produced_total(good_id: String) -> int:
	var created: Dictionary = _game.economy().serialize().get("goods", {}).get("created", {})
	return int(created.get(good_id, {}).get("produced", 0))


func _known_recipes() -> Array[String]:
	var known: Array[String] = []
	for entry: BridgePlayerCraftingReplies.RecipeEntry in _game.bridge().peek_recipes(_game.player).recipes:
		if entry.known:
			known.append(entry.recipe_id)
	known.sort()
	return known


## O estoque do mercado dá as barras de ferro de duas fundições (sem dinheiro): duas transferências de 3, cada uma tudo ou nada.
func _give_the_bars_for_two_smelts() -> void:
	for _round: int in SMELTS_FOR_A_PICKAXE:
		assert_true(_game.give(BARS_NEEDED, IRON_BAR).ok, "O estoque do mercado dá 3 de barra de ferro (sem dinheiro).")
	assert_eq(_game.held(IRON_BAR), SMELTS_FOR_A_PICKAXE * BARS_NEEDED, "As barras de duas fundições estão na mochila.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _game.bridge().peek_player_items(_game.player)
	assert_true(items.total_weight <= items.capacity, "Com as 6 barras de ferro a mochila ainda cabe no limite.")


## Parte a receita, confere que partir não gasta o material, deixa o relógio chegar ao fim e conclui (o jogador já está junto da oficina e com o material), conferindo os minutos. Devolve a resposta do `finish`.
func _craft(recipe_id: String, minutes: int) -> BridgePlayerCraftingReplies.FinishCraftReply:
	var input_good: String = _game.recipe_entry(recipe_id).good_id
	var held_before: int = _game.held(input_good)
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(recipe_id)
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, begin + minutes, "A receita dura o que o dado manda.")
	assert_eq(_game.held(input_good), held_before, "Partir não gasta nada: o material só sai na conclusão.")
	_game.advance_to(started.ends_minute)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	return done


## Funde UMA vez (o jogador já está junto da oficina, com 3 barras de ferro e a receita conhecida) e confere a conta inteira: o que a resposta diz, a mochila, o livro de bens (`forged` e `produced`), a habilidade e o dinheiro (que fica em `funds`). Devolve a habilidade depois do uso.
func _smelt_once(funds: int) -> Array:
	var iron_before: int = _game.held(IRON_BAR)
	var steel_before: int = _game.held(STEEL_BAR)
	var forged_before: int = _forged_total(IRON_BAR)
	var produced_before: int = _produced_total(STEEL_BAR)
	var skill_before: Array = _game.skill()
	var smelted: BridgePlayerCraftingReplies.FinishCraftReply = _craft(SMELT, SMELT_MINUTES)
	assert_eq([smelted.recipe_id, smelted.item_def_id, smelted.good_id, smelted.quantity, smelted.output_good_id, smelted.output_quantity], [SMELT, "", IRON_BAR, BARS_NEEDED, STEEL_BAR, STEEL_MADE], "Concluiu a fundição: 3 de barra de ferro por 2 de barra de aço.")
	assert_eq([iron_before - _game.held(IRON_BAR), _game.held(STEEL_BAR) - steel_before], [BARS_NEEDED, STEEL_MADE], "As 3 barras de ferro foram destruídas e as 2 de aço estão na mochila.")
	assert_eq([_forged_total(IRON_BAR) - forged_before, _produced_total(STEEL_BAR) - produced_before], [BARS_NEEDED, STEEL_MADE], "O livro de bens registra as 3 de ferro destruídas com o motivo `forged` e as 2 de aço criadas com o motivo `produced`.")
	var after: Array = _game.skill()
	assert_eq(after, _after_use(skill_before, SMELT_DIFFICULTY), "UM uso de `forging`, na dificuldade da fundição do aço: nível e pontos são os da regra da habilidade.")
	assert_true(_is_above(after, skill_before), "Os pontos de `forging` subiram.")
	assert_eq(_game.funds(), funds, "Fundir não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fundir os livros fecham.")
	return after


## Forja a picareta de aço (o jogador já está junto da oficina, com 3 barras de aço ou mais e a receita conhecida) e confere a conta inteira, como `_smelt_once`. `held_steel` é o que há de barra de aço antes. Devolve a habilidade depois do uso.
func _forge_pickaxe(funds: int, held_steel: int) -> Array:
	assert_eq(_game.held(STEEL_BAR), held_steel, "As barras de aço que a picareta vai gastar estão na mochila.")
	var forged_before: int = _forged_total(STEEL_BAR)
	var produced_before: int = _produced_total(STEEL_PICK)
	var skill_before: Array = _game.skill()
	var made: BridgePlayerCraftingReplies.FinishCraftReply = _craft(PICK_RECIPE, PICK_MINUTES)
	assert_eq([made.recipe_id, made.item_def_id, made.good_id, made.quantity, made.output_good_id, made.output_quantity], [PICK_RECIPE, "", STEEL_BAR, STEEL_NEEDED, STEEL_PICK, 1], "Concluiu a picareta: 3 barras de aço por 1 picareta de aço.")
	assert_eq([_game.held(STEEL_BAR), _game.held(STEEL_PICK)], [held_steel - STEEL_NEEDED, 1], "As 3 barras de aço foram gastas e a picareta de aço está na mochila.")
	assert_eq([_forged_total(STEEL_BAR) - forged_before, _produced_total(STEEL_PICK) - produced_before], [STEEL_NEEDED, 1], "As 3 barras de aço foram destruídas com o motivo `forged` e a picareta de aço criada com o motivo `produced`.")
	var after: Array = _game.skill()
	assert_eq(after, _after_use(skill_before, PICK_DIFFICULTY), "UM uso de `forging`, na dificuldade da picareta de aço: nível e pontos são os da regra da habilidade.")
	assert_true(_is_above(after, skill_before), "Os pontos de `forging` subiram.")
	assert_eq(_game.funds(), funds, "Forjar não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fabricar os livros fecham.")
	return after


func test_the_two_steel_recipes_start_locked_at_level_zero_and_refuse_to_start() -> void:
	assert_eq(_game.skill(), [0, 0] as Array, "Jogador novo: nível 0 e nenhum ponto de `forging`.")
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "As conhecidas continuam sendo só as quatro do Aprendiz (com o machado de bronze, P59); as de ferro, as de aço e as armaduras seguem travadas.")
	var smelt: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SMELT)
	var pickaxe: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(PICK_RECIPE)
	assert_not_null(smelt, "A lista da ponte traz a fundição do aço.")
	assert_not_null(pickaxe, "A lista da ponte traz a picareta de aço.")
	if smelt == null or pickaxe == null:
		return
	assert_eq([smelt.known, smelt.known_by, smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.output_good_id, smelt.output_quantity, smelt.duration_minutes, smelt.station_kind, smelt.locked_hint.milestone_tier, smelt.locked_hint.instructor_occupation_id, smelt.locked_hint.instructor_price], [false, "none", "", IRON_BAR, BARS_NEEDED, STEEL_BAR, STEEL_MADE, SMELT_MINUTES, "workshop", "professional", "artisan", 500], "A fundição do aço: travada, marco Profissional ou instrutor por 500.")
	assert_eq([pickaxe.known, pickaxe.known_by, pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.output_good_id, pickaxe.output_quantity, pickaxe.duration_minutes, pickaxe.station_kind, pickaxe.locked_hint.milestone_tier, pickaxe.locked_hint.instructor_occupation_id, pickaxe.locked_hint.instructor_price], [false, "none", "", STEEL_BAR, STEEL_NEEDED, STEEL_PICK, 1, PICK_MINUTES, "workshop", "professional", "artisan", 600], "A picareta de aço: travada, marco Profissional ou instrutor por 600.")
	assert_true(_game.give(BARS_NEEDED, IRON_BAR).ok, "O estoque do mercado dá 3 de barra de ferro (sem dinheiro).")
	assert_true(_game.give(STEEL_NEEDED, STEEL_BAR).ok, "O estoque do mercado dá 3 de barra de aço (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var locked_smelt: BridgePlayerCraftingReplies.StartCraftReply = _game.start(SMELT)
	assert_eq([locked_smelt.result.code, locked_smelt.text_key], [CharacterModule.CODE_RECIPE_LOCKED, KEY_RECIPE_LOCKED], "Fundição travada: o `character` recusa, mesmo com as barras de ferro na mochila.")
	var locked_pickaxe: BridgePlayerCraftingReplies.StartCraftReply = _game.start(PICK_RECIPE)
	assert_eq([locked_pickaxe.result.code, locked_pickaxe.text_key], [CharacterModule.CODE_RECIPE_LOCKED, KEY_RECIPE_LOCKED], "Picareta travada: o `character` recusa, mesmo com as barras de aço na mochila.")
	assert_false(_game.session().active, "As recusas não abriram sessão.")
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR), _game.held(STEEL_PICK)], [BARS_NEEDED, STEEL_NEEDED, 0], "Nada se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_at_the_professional_milestone_the_steel_is_smelted_twice_the_steel_pickaxe_forged_and_it_gathers_in_five_minutes() -> void:
	var funds_at_start: int = _game.funds()
	_give_the_bars_for_two_smelts()
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "Antes do marco as de aço seguem travadas.")
	_reach_professional()
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_known_recipes(), KNOWN_AT_PROFESSIONAL, "No marco Profissional a armadura leve, as duas de ferro e as duas de aço se juntam às do Aprendiz; a pesada segue travada (Mestre).")
	var smelt_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SMELT)
	assert_eq([smelt_entry.known, smelt_entry.known_by, smelt_entry.item_def_id, smelt_entry.good_id, smelt_entry.quantity, smelt_entry.held, smelt_entry.output_good_id, smelt_entry.output_quantity, smelt_entry.duration_minutes], [true, "milestone", "", IRON_BAR, BARS_NEEDED, SMELTS_FOR_A_PICKAXE * BARS_NEEDED, STEEL_BAR, STEEL_MADE, SMELT_MINUTES], "A lista mostra a fundição do aço conhecida pelo marco: as barras de ferro que há na mochila e a barra de aço que sairá.")
	var after_first: Array = _smelt_once(funds_at_start)
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR)], [BARS_NEEDED, STEEL_MADE], "Depois da primeira fundição: 3 barras de ferro sobram e 2 de aço estão na mochila.")
	var pick_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(PICK_RECIPE)
	assert_eq([pick_entry.known, pick_entry.known_by, pick_entry.held, pick_entry.quantity], [true, "milestone", STEEL_MADE, STEEL_NEEDED], "A picareta de aço já é conhecida pelo marco, mas 2 barras de aço ainda não bastam para as 3 que ela pede.")
	var after_second: Array = _smelt_once(funds_at_start)
	assert_true(_is_above(after_second, after_first), "A segunda fundição também subiu os pontos.")
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR)], [0, SMELTS_FOR_A_PICKAXE * STEEL_MADE], "Depois da segunda fundição: nenhuma barra de ferro e 4 de aço.")
	pick_entry = _game.recipe_entry(PICK_RECIPE)
	assert_eq([pick_entry.known, pick_entry.known_by, pick_entry.item_def_id, pick_entry.good_id, pick_entry.quantity, pick_entry.held, pick_entry.output_good_id, pick_entry.output_quantity, pick_entry.duration_minutes], [true, "milestone", "", STEEL_BAR, STEEL_NEEDED, SMELTS_FOR_A_PICKAXE * STEEL_MADE, STEEL_PICK, 1, PICK_MINUTES], "A lista mostra a picareta de aço conhecida pelo marco: as barras de aço que há na mochila e o bem que sairá.")
	var after_pickaxe: Array = _forge_pickaxe(funds_at_start, SMELTS_FOR_A_PICKAXE * STEEL_MADE)
	assert_true(_is_above(after_pickaxe, after_second), "Os pontos de `forging` subiram outra vez.")
	assert_eq([_game.held(STEEL_BAR), _game.held(STEEL_PICK)], [1, 1], "Sobrou 1 barra de aço e a picareta de aço está na mochila.")
	assert_eq(_game.funds(), funds_at_start, "Nenhum dinheiro se moveu: nada nasceu das fabricações.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var steel: Array[int] = _gather_once()
	assert_eq(steel, [STEEL_MINUTES, BONUS_YIELD] as Array[int], "Com a de aço a coleta dura 5 minutos (`floor(8 * 6500 / 10000)`) e rende 3 (2 do nó mais o bônus 1 da picareta).")
	assert_lt(steel[0], IRON_MINUTES, "A de aço é mais rápida que a de ferro.")
	assert_eq([_game.held(STEEL_PICK), _game.funds()], [1, funds_at_start], "A picareta não se gasta e a coleta não moveu dinheiro.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_instructor_teaches_the_steel_recipes_without_the_milestone_and_the_steel_is_made() -> void:
	_give_the_bars_for_two_smelts()
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_game.skill(), [0, 0] as Array, "Nível 0: o marco Profissional está longe.")
	assert_eq(_game.start(SMELT).result.code, CharacterModule.CODE_RECIPE_LOCKED, "Antes do instrutor a fundição do aço recusa.")
	assert_true(_game.character().request_learn_recipe(_game.player, SMELT).ok, "O instrutor ensina a fundição do aço.")
	assert_true(_game.character().request_learn_recipe(_game.player, PICK_RECIPE).ok, "O instrutor ensina a picareta de aço.")
	_game.settle()
	assert_eq(_known_recipes(), KNOWN_BY_INSTRUCTOR, "As duas de aço entram na lista das conhecidas; as de ferro e as armaduras seguem travadas.")
	assert_eq([_game.recipe_entry(SMELT).known_by, _game.recipe_entry(PICK_RECIPE).known_by], ["instructor", "instructor"], "Conhecidas por instrutor, não pelo marco.")
	var funds_after_teaching: int = _game.funds()
	var after_first: Array = _smelt_once(funds_after_teaching)
	var after_second: Array = _smelt_once(funds_after_teaching)
	assert_true(_is_above(after_second, after_first), "A segunda fundição também subiu os pontos.")
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR)], [0, SMELTS_FOR_A_PICKAXE * STEEL_MADE], "Fundiu 6 barras de ferro em 4 de aço.")
	_forge_pickaxe(funds_after_teaching, SMELTS_FOR_A_PICKAXE * STEEL_MADE)
	assert_eq([_game.held(STEEL_BAR), _game.held(STEEL_PICK)], [1, 1], "Forjou 1 picareta de aço com 3 das 4 barras de aço: sobra 1.")
	assert_eq(_game.broken(), [] as Array[String], "Depois do ensino e das três fabricações o dinheiro e os bens fecham.")


func test_the_steel_pickaxe_alone_gathers_three_of_iron_ore_in_five_minutes() -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(1, STEEL_PICK).ok, "O estoque do mercado dá a picareta de aço (sem dinheiro).")
	assert_eq([_game.held(STEEL_PICK), _game.held(IRON_PICK), _game.held(BRONZE_PICK), _game.held(STONE_PICK)], [1, 0, 0, 0], "Só a de aço na mochila.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [STEEL_MINUTES, BONUS_YIELD] as Array[int], "Com a de aço (nível 4) a coleta dura 5 minutos e rende 3: o bônus de rendimento soma ao do nó.")
	assert_eq([_game.held(IRON_ORE), _game.held(STEEL_PICK), _game.funds()], [BONUS_YIELD, 1, funds_at_start], "A picareta não se gasta e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_iron_pickaxe_alone_still_gathers_three_of_iron_ore_in_six_minutes() -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(1, IRON_PICK).ok, "O estoque do mercado dá a picareta de ferro (sem dinheiro).")
	assert_eq([_game.held(IRON_PICK), _game.held(STEEL_PICK)], [1, 0], "Só a de ferro na mochila.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [IRON_MINUTES, BONUS_YIELD] as Array[int], "Com a de ferro (nível 3) a coleta segue em 6 minutos e rende 3: o aço não mudou a de ferro.")
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_PICK), _game.funds()], [BONUS_YIELD, 1, funds_at_start], "A picareta não se gasta e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_with_the_steel_and_the_iron_pickaxe_in_the_pack_the_steel_one_is_the_one_used() -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(1, IRON_PICK).ok, "O estoque do mercado dá a picareta de ferro (sem dinheiro).")
	assert_true(_game.give(1, STEEL_PICK).ok, "O estoque do mercado dá a picareta de aço (sem dinheiro).")
	assert_eq([_game.held(IRON_PICK), _game.held(STEEL_PICK)], [1, 1], "As duas na mochila.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [STEEL_MINUTES, BONUS_YIELD] as Array[int], "Com as duas na mochila vale a de maior nível: a coleta dura 5 minutos, não 6.")
	assert_eq([_game.held(IRON_PICK), _game.held(STEEL_PICK), _game.funds()], [1, 1, funds_at_start], "As picaretas não se gastam e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])
