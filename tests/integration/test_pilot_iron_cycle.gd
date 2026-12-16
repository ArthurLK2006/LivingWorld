extends GutTest
## E3-3 / S5b (contrato 18.14, seção 4 "valores do piloto"; docs/modules/economy.md): o SEGUNDO TRECHO do ciclo de Arthur, só por DADOS e PELA PONTE, no JOGO REAL do app (`CraftAppGame`: `GameAppNode.start_default_game`, a população de NPCs e os dados de `data/`, sem janela), no molde de `test_pilot_stone_bronze_cycle.gd`. Com a picareta de bronze o jogador chega ao nó novo de minério de ferro (`node_iron_c`, junto do ponto `poi_iron_c`, que pede picareta nível 2),
## funde o minério em barra na oficina (`forge_smelt_iron`: 6 de `iron_ore` viram 3 de `iron_bar`) e forja a picareta de ferro (`forge_pickaxe_iron`: 3 de `iron_bar` viram 1 `pickaxe_iron`, nível 3, `work_time_bp` 8000 e `yield_bonus` 1). As duas receitas de ferro nascem TRAVADAS no nível 0 (marco Profissional ou instrutor). Tudo o que se confere é lido PELAS LEITURAS DA PONTE e pelos livros da economia.
## Os valores são os da tabela do contrato (HIP; a S7 os mede no robô): se mudarem em `data/`, mudam aqui junto com os testes de dados. A tela da oficina e da coleta ficam de fora; aqui é o nível da ponte (`BridgePlayerCrafting` e `BridgePlayerGathering`).

const IRON_POI: String = "poi_iron_c"
const IRON_NODE: String = "node_iron_c"
const ORE_NODE: String = "node_ore_b"
const WOOD_NODE: String = "node_wood_a"
const IRON_ORE: String = "iron_ore"
const IRON_BAR: String = "iron_bar"
const STONE_PICK: String = "pickaxe_stone"
const BRONZE_PICK: String = "pickaxe_bronze"
const IRON_PICK: String = "pickaxe_iron"
const PICKAXE: String = "pickaxe"
const SMELT: String = "forge_smelt_iron"
const PICK_RECIPE: String = "forge_pickaxe_iron"
const SKILL: String = "forging"
## As receitas do Aprendiz (conhecidas desde o nível 0), em ordem alfabética: as duas de ferro NÃO entram.
const KNOWN_FROM_THE_START: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]
## No marco Profissional (nível 25, `skills.json`) a armadura leve, as duas de ferro e (S6) as duas de aço se juntam às do Aprendiz; a pesada só no Mestre.
const KNOWN_AT_PROFESSIONAL: Array[String] = ["forge_armor_light", "forge_axe_bronze", "forge_axe_iron", "forge_axe_steel", "forge_pickaxe_bronze", "forge_pickaxe_iron", "forge_pickaxe_steel", "forge_smelt_bronze", "forge_smelt_iron", "forge_smelt_steel", "forge_sword"]
## Ensinadas por instrutor no nível 0 (sem o marco): as do Aprendiz e as duas de ferro.
const KNOWN_BY_INSTRUCTOR: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_pickaxe_iron", "forge_smelt_bronze", "forge_smelt_iron", "forge_sword"]
const PROFESSIONAL_LEVEL: int = 25
## Usos de `forging` na dificuldade da armadura pesada (a maior dos dados): sobem o nível depressa pelo mesmo comando que cada fabricação dispara.
const LEVELING_DIFFICULTY: int = 70
const MAX_SKILL_USES: int = 2000
## `resource_nodes.json`: o nó leva 8 minutos no tempo cheio e rende 2 por coleta no patamar de aprendiz. As picaretas de bronze e de ferro têm `work_time_bp` 8000 (R9: `floor(8 * 8000 / 10000)` = 6 minutos) e a de ferro soma `yield_bonus` 1 (2 + 1 = 3).
const IRON_MINUTES: int = 6
const IRON_YIELD: int = 2
const IRON_BONUS_YIELD: int = 3
## `forge_recipes.json`: fundir 6 de minério de ferro em 3 de barra (20 min, dificuldade 35); 3 de barra em 1 picareta de ferro (30 min, dificuldade 50); as duas pelo marco Profissional ou por instrutor (300 e 400).
const ORE_NEEDED: int = 6
const BAR_MADE: int = 3
const SMELT_MINUTES: int = 20
const SMELT_DIFFICULTY: int = 35
const PICK_MINUTES: int = 30
const PICK_DIFFICULTY: int = 50
const BESIDE_M: float = 2.0
const MAX_GATHERS: int = 8
const KEY_STARTED: String = "gather.started"
const KEY_LEVEL_TOO_LOW: String = "gather.tool_level_too_low"
const KEY_TOO_FAR: String = "gather.too_far"
const KEY_RECIPE_LOCKED: String = "craft.locked"

var _game: CraftAppGame
var _iron_position: Vector3 = Vector3.ZERO
var _iron_found: bool = false


func before_each() -> void:
	_game = CraftAppGame.mount("s5b_iron")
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


## Compra UMA unidade de `good_id` no mercado A PELA PONTE e confere a conta: a cotação, o que o jogador pagou e o que o mercado recebeu (o mesmo valor, até o último centavo), o bem na mochila e os livros fechados. Devolve o que pagou.
func _buy_one(good_id: String) -> int:
	assert_true(_game.go_market().ok, "O jogador está junto ao mercado.")
	var quote: BridgePlayerEconomyReplies.TradeQuoteReply = _game.bridge().peek_trade_quote(_game.player, _game.market_id(), good_id, 1, BridgePlayerEconomyReplies.SIDE_BUY)
	assert_true(quote.result.ok, quote.result.message)
	var funds_before: int = _game.funds()
	var market_before: int = _game.market_funds()
	var held_before: int = _game.held(good_id)
	var bought: BridgePlayerEconomyReplies.PlayerTradeReply = _game.buy(1, good_id)
	assert_true(bought.result.ok, bought.result.message)
	assert_eq([bought.quantity, bought.total], [1, quote.total], "Comprou a unidade que a cotação disse, pelo preço dela.")
	assert_gt(bought.total, 0, "A picareta custa dinheiro.")
	assert_eq([funds_before - _game.funds(), _game.market_funds() - market_before], [bought.total, bought.total], "O jogador pagou o que o mercado recebeu, até o último centavo.")
	assert_eq(_game.held(good_id), held_before + 1, "A picareta está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da compra o dinheiro e os bens fecham.")
	return bought.total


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


## Parte a receita, deixa o relógio chegar ao fim e conclui (o jogador já está junto da oficina e com o material), conferindo os minutos. Devolve a resposta do `finish`.
func _craft(recipe_id: String, minutes: int) -> BridgePlayerCraftingReplies.FinishCraftReply:
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(recipe_id)
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, begin + minutes, "A receita dura o que o dado manda.")
	_game.advance_to(started.ends_minute)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	return done


func test_the_stone_pickaxe_is_refused_at_the_iron_node_with_the_level_text_and_nothing_moves() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(STONE_PICK)
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var refused: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([refused.result.code, refused.text_key, refused.ends_minute], [EconomyCodes.TOOL_LEVEL_TOO_LOW, KEY_LEVEL_TOO_LOW, 0], "A de pedra (nível 1) não serve ao nó que pede nível 2.")
	assert_false(_game.bridge().peek_gather(_game.player).active, "A recusa não abriu coleta.")
	var node: ResourceNodeReplies.ResourceNodeQuery = _game.economy().peek_resource_node(IRON_NODE)
	assert_eq([node.opened, node.stock], [false, node.max_stock], "A recusa nem abriu o nó: o estoque segue cheio.")
	assert_eq([_game.held(IRON_ORE), _game.held(STONE_PICK), _game.funds()], [0, 1, funds_at_start - paid], "Nada se moveu: sem minério, a picareta na mochila e o dinheiro só da compra.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_bronze_pickaxe_bought_at_the_market_gathers_iron_in_six_minutes_beside_the_point() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(BRONZE_PICK)
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro do jogador é o do começo menos a compra.")
	var too_far: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([too_far.result.code, too_far.text_key, too_far.ends_minute], [InteractionService.CODE_TOO_FAR, KEY_TOO_FAR, 0], "No mercado, longe do ponto da jazida, a coleta não parte.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [IRON_MINUTES, IRON_YIELD] as Array[int], "Com a de bronze (nível 2) a coleta dura 6 minutos (`floor(8 * 8000 / 10000)`) e rende 2 de minério de ferro.")
	assert_eq([_game.held(IRON_ORE), _game.held(BRONZE_PICK), _game.funds()], [IRON_YIELD, 1, funds_at_start - paid], "A picareta não se gasta e nenhum dinheiro se moveu na coleta.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_nodes_read_the_iron_requirement_and_the_wood_and_ore_ones() -> void:
	var found: Dictionary = {}
	var iron_entry: BridgePlayerGatheringReplies.GatherNodeEntry = null
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in _game.bridge().peek_gather_nodes().nodes:
		found[node.node_id] = [node.tool_kind, node.min_tool_level, node.tool_good_id]
		if node.node_id == IRON_NODE:
			iron_entry = node
	assert_eq(found, {WOOD_NODE: ["axe", 1, ""], ORE_NODE: [PICKAXE, 1, ""], IRON_NODE: [PICKAXE, 2, ""]}, "A leitura dos nós: a madeira pede machado nível 1 (S6b), o minério pede picareta nível 1 e o minério de ferro pede picareta nível 2.")
	assert_not_null(iron_entry, "A leitura dos nós traz o do minério de ferro.")
	if iron_entry == null:
		return
	assert_eq([iron_entry.poi_id, iron_entry.good_id, iron_entry.stock, iron_entry.max_stock, iron_entry.opened], [IRON_POI, IRON_ORE, 30, 30, false], "O nó novo fica junto do ponto da jazida, cheio e fechado.")


func test_the_two_iron_recipes_start_locked_at_level_zero_and_refuse_to_start() -> void:
	assert_eq(_game.skill(), [0, 0] as Array, "Jogador novo: nível 0 e nenhum ponto de `forging`.")
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "As conhecidas continuam sendo só as quatro do Aprendiz (com o machado de bronze, P59); as de ferro e as armaduras seguem travadas.")
	var smelt: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SMELT)
	var pickaxe: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(PICK_RECIPE)
	assert_not_null(smelt, "A lista da ponte traz a fundição do ferro.")
	assert_not_null(pickaxe, "A lista da ponte traz a picareta de ferro.")
	if smelt == null or pickaxe == null:
		return
	assert_eq([smelt.known, smelt.known_by, smelt.item_def_id, smelt.good_id, smelt.quantity, smelt.output_good_id, smelt.output_quantity, smelt.duration_minutes, smelt.station_kind, smelt.locked_hint.milestone_tier, smelt.locked_hint.instructor_occupation_id, smelt.locked_hint.instructor_price], [false, "none", "", IRON_ORE, ORE_NEEDED, IRON_BAR, BAR_MADE, SMELT_MINUTES, "workshop", "professional", "artisan", 300], "A fundição do ferro: travada, marco Profissional ou instrutor por 300.")
	assert_eq([pickaxe.known, pickaxe.known_by, pickaxe.item_def_id, pickaxe.good_id, pickaxe.quantity, pickaxe.output_good_id, pickaxe.output_quantity, pickaxe.duration_minutes, pickaxe.station_kind, pickaxe.locked_hint.milestone_tier, pickaxe.locked_hint.instructor_occupation_id, pickaxe.locked_hint.instructor_price], [false, "none", "", IRON_BAR, BAR_MADE, IRON_PICK, 1, PICK_MINUTES, "workshop", "professional", "artisan", 400], "A picareta de ferro: travada, marco Profissional ou instrutor por 400.")
	assert_true(_game.give(ORE_NEEDED, IRON_ORE).ok, "O estoque do mercado dá 6 de minério de ferro (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var locked: BridgePlayerCraftingReplies.StartCraftReply = _game.start(SMELT)
	assert_eq([locked.result.code, locked.text_key], [CharacterModule.CODE_RECIPE_LOCKED, KEY_RECIPE_LOCKED], "Receita travada: o `character` recusa, mesmo com o minério na mochila.")
	assert_false(_game.session().active, "A recusa não abriu sessão.")
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_BAR)], [ORE_NEEDED, 0], "Nada se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_at_the_professional_milestone_the_iron_is_smelted_the_iron_pickaxe_forged_and_it_gathers_three() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(BRONZE_PICK)
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	for _round: int in MAX_GATHERS:
		if _game.held(IRON_ORE) >= ORE_NEEDED:
			break
		assert_eq(_gather_once(), [IRON_MINUTES, IRON_YIELD] as Array[int], "Cada coleta com a de bronze dura 6 minutos e rende 2.")
	assert_eq(_game.held(IRON_ORE), ORE_NEEDED, "Coletou o bastante para fundir: 6 de minério de ferro.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _game.bridge().peek_player_items(_game.player)
	assert_true(items.total_weight <= items.capacity, "Com os 6 de minério de ferro a mochila ainda cabe no limite.")
	assert_eq(_game.funds(), funds_at_start - paid, "Coletar não moveu dinheiro.")
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "Antes do marco as de ferro seguem travadas.")
	_reach_professional()
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_known_recipes(), KNOWN_AT_PROFESSIONAL, "No marco Profissional a armadura leve, as duas de ferro e as duas de aço (S6) se juntam às do Aprendiz; a pesada segue travada (Mestre).")
	var smelt_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SMELT)
	assert_eq([smelt_entry.known, smelt_entry.known_by, smelt_entry.item_def_id, smelt_entry.good_id, smelt_entry.quantity, smelt_entry.held, smelt_entry.output_good_id, smelt_entry.output_quantity, smelt_entry.duration_minutes], [true, "milestone", "", IRON_ORE, ORE_NEEDED, ORE_NEEDED, IRON_BAR, BAR_MADE, SMELT_MINUTES], "A lista mostra a fundição conhecida pelo marco: o minério que há na mochila e a barra que sairá.")
	var forged_before: int = _forged_total(IRON_ORE)
	var produced_before: int = _produced_total(IRON_BAR)
	var skill_before_smelt: Array = _game.skill()
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(SMELT)
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.recipe_id, started.ends_minute, started.output_good_id, started.output_quantity], [SMELT, begin + SMELT_MINUTES, IRON_BAR, BAR_MADE])
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_BAR)], [ORE_NEEDED, 0], "Partir não gasta nada: o minério só sai na conclusão.")
	_game.advance_to(started.ends_minute)
	var smelted: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(smelted.result.ok, smelted.result.message)
	assert_eq([smelted.recipe_id, smelted.item_def_id, smelted.good_id, smelted.quantity, smelted.output_good_id, smelted.output_quantity], [SMELT, "", IRON_ORE, ORE_NEEDED, IRON_BAR, BAR_MADE], "Concluiu a fundição: 6 de minério de ferro por 3 de barra.")
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_BAR)], [0, BAR_MADE], "Os 6 de minério foram destruídos e as 3 barras estão na mochila.")
	assert_eq(_forged_total(IRON_ORE) - forged_before, ORE_NEEDED, "O livro de bens registra os 6 de minério destruídos com o motivo `forged`.")
	assert_eq(_produced_total(IRON_BAR) - produced_before, BAR_MADE, "O livro de bens registra as 3 barras criadas com o motivo `produced`.")
	var after_smelt: Array = _game.skill()
	assert_eq(after_smelt, _after_use(skill_before_smelt, SMELT_DIFFICULTY), "UM uso de `forging`, na dificuldade da fundição: nível e pontos são os da regra da habilidade.")
	assert_true(_is_above(after_smelt, skill_before_smelt), "Os pontos de `forging` subiram.")
	assert_eq(_game.funds(), funds_at_start - paid, "Fundir não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fundir os livros fecham.")
	var pick_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(PICK_RECIPE)
	assert_eq([pick_entry.known, pick_entry.known_by, pick_entry.item_def_id, pick_entry.good_id, pick_entry.quantity, pick_entry.held, pick_entry.output_good_id, pick_entry.output_quantity, pick_entry.duration_minutes], [true, "milestone", "", IRON_BAR, BAR_MADE, BAR_MADE, IRON_PICK, 1, PICK_MINUTES], "A lista mostra a picareta conhecida pelo marco: as barras que há na mochila e o bem que sairá.")
	var bars_forged_before: int = _forged_total(IRON_BAR)
	var pick_produced_before: int = _produced_total(IRON_PICK)
	var pick_begin: int = _game.minute()
	var pick_started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(PICK_RECIPE)
	assert_true(pick_started.result.ok, pick_started.result.message)
	assert_eq([pick_started.ends_minute, pick_started.output_good_id], [pick_begin + PICK_MINUTES, IRON_PICK])
	_game.advance_to(pick_started.ends_minute)
	var made: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(made.result.ok, made.result.message)
	assert_eq([made.recipe_id, made.item_def_id, made.good_id, made.quantity, made.output_good_id, made.output_quantity], [PICK_RECIPE, "", IRON_BAR, BAR_MADE, IRON_PICK, 1], "Concluiu a picareta: 3 barras por 1 picareta de ferro.")
	assert_eq([_game.held(IRON_BAR), _game.held(IRON_PICK), _game.held(BRONZE_PICK)], [0, 1, 1], "As barras foram gastas e a picareta de ferro está na mochila, junto da de bronze.")
	assert_eq(_forged_total(IRON_BAR) - bars_forged_before, BAR_MADE, "As 3 barras foram destruídas com o motivo `forged`.")
	assert_eq(_produced_total(IRON_PICK) - pick_produced_before, 1, "A picareta de ferro foi criada com o motivo `produced`.")
	assert_eq(_game.skill(), _after_use(after_smelt, PICK_DIFFICULTY), "DOIS usos de `forging` desde o marco: a conta à mão da regra continua certa.")
	assert_true(_is_above(_game.skill(), after_smelt), "Os pontos de `forging` subiram outra vez.")
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro só se moveu na compra da picareta de bronze: nada nasceu das fabricações.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fabricar os livros fecham.")
	assert_true(_go_iron().ok, "O jogador volta ao ponto da jazida de ferro.")
	var iron: Array[int] = _gather_once()
	assert_eq(iron, [IRON_MINUTES, IRON_BONUS_YIELD] as Array[int], "Com a de ferro a coleta dura 6 minutos e rende 3 (2 do nó mais o bônus 1 da picareta).")
	assert_gt(iron[1], IRON_YIELD, "A de ferro rende mais que a de bronze, mesmo com as duas na mochila.")
	assert_eq([_game.held(BRONZE_PICK), _game.held(IRON_PICK), _game.funds()], [1, 1, funds_at_start - paid], "As picaretas não se gastam e a coleta não moveu dinheiro.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_instructor_teaches_the_iron_recipes_without_the_milestone_and_the_smelting_works() -> void:
	assert_true(_game.give(ORE_NEEDED, IRON_ORE).ok, "O estoque do mercado dá 6 de minério de ferro (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_game.skill(), [0, 0] as Array, "Nível 0: o marco Profissional está longe.")
	assert_eq(_game.start(SMELT).result.code, CharacterModule.CODE_RECIPE_LOCKED, "Antes do instrutor a fundição do ferro recusa.")
	assert_true(_game.character().request_learn_recipe(_game.player, SMELT).ok, "O instrutor ensina a fundição do ferro.")
	assert_true(_game.character().request_learn_recipe(_game.player, PICK_RECIPE).ok, "O instrutor ensina a picareta de ferro.")
	_game.settle()
	assert_eq(_known_recipes(), KNOWN_BY_INSTRUCTOR, "As duas de ferro entram na lista das conhecidas; as armaduras seguem travadas.")
	assert_eq([_game.recipe_entry(SMELT).known_by, _game.recipe_entry(PICK_RECIPE).known_by], ["instructor", "instructor"], "Conhecidas por instrutor, não pelo marco.")
	var forged_before: int = _forged_total(IRON_ORE)
	var produced_before: int = _produced_total(IRON_BAR)
	var smelted: BridgePlayerCraftingReplies.FinishCraftReply = _craft(SMELT, SMELT_MINUTES)
	assert_eq([smelted.good_id, smelted.quantity, smelted.output_good_id, smelted.output_quantity], [IRON_ORE, ORE_NEEDED, IRON_BAR, BAR_MADE], "Fundiu 6 de minério de ferro em 3 de barra.")
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_BAR)], [0, BAR_MADE], "Os 6 de minério foram destruídos e as 3 barras estão na mochila.")
	assert_eq([_forged_total(IRON_ORE) - forged_before, _produced_total(IRON_BAR) - produced_before], [ORE_NEEDED, BAR_MADE], "`forged` destruiu o minério e `produced` criou as barras.")
	var made: BridgePlayerCraftingReplies.FinishCraftReply = _craft(PICK_RECIPE, PICK_MINUTES)
	assert_eq([made.good_id, made.quantity, made.output_good_id, made.output_quantity], [IRON_BAR, BAR_MADE, IRON_PICK, 1], "Forjou 1 picareta de ferro com as 3 barras.")
	assert_eq([_game.held(IRON_BAR), _game.held(IRON_PICK)], [0, 1], "As barras foram gastas e a picareta de ferro está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois do ensino e das duas fabricações o dinheiro e os bens fecham.")


func test_the_iron_pickaxe_alone_gathers_three_of_iron_ore_in_six_minutes() -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(1, IRON_PICK).ok, "O estoque do mercado dá a picareta de ferro (sem dinheiro).")
	assert_eq([_game.held(IRON_PICK), _game.held(BRONZE_PICK), _game.held(STONE_PICK)], [1, 0, 0], "Só a de ferro na mochila.")
	assert_true(_go_iron().ok, "O jogador vai junto ao ponto da jazida de ferro.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [IRON_MINUTES, IRON_BONUS_YIELD] as Array[int], "Com a de ferro (nível 3) a coleta dura 6 minutos e rende 3: o bônus de rendimento soma ao do nó.")
	assert_eq([_game.held(IRON_ORE), _game.held(IRON_PICK), _game.funds()], [IRON_BONUS_YIELD, 1, funds_at_start], "A picareta não se gasta e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])
