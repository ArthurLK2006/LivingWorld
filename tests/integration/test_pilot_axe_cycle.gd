extends GutTest
## E6-2 / S6b (contrato 18.14, seção 4 "valores do piloto"; docs/modules/economy.md): o QUARTO TRECHO do ciclo de Arthur ("machado de pedra, bronze, ferro e aço, como as picaretas"), só por DADOS e PELA PONTE, no JOGO REAL do app (`CraftAppGame`: `GameAppNode.start_default_game`, a população de NPCs e os dados de `data/`, sem janela), no molde de `test_pilot_stone_bronze_cycle`.
## O nó da madeira (`node_wood_a`) deixou de pedir o bem genérico `tool` e passou a pedir MACHADO nível 1 (`tool_kind` "axe" e `min_tool_level` 1): sem machado a coleta é recusada (`ECON_TOOL_MISSING`), e o `tool` genérico, que segue só nas manutenções dos locais dos NPCs, não conta. Os quatro machados: pedra (nível 1, tempo cheio), bronze (nível 2, `work_time_bp` 8000), ferro (nível 3, 8000 e `yield_bonus` 1) e aço (nível 4, 6500 e `yield_bonus` 1).
## A receita do machado de bronze (`forge_axe_bronze`: 3 de `metal` viram 1 `axe_bronze`) é do Aprendiz, conhecida desde o nível 0 (P59: o jogador nasce conhecendo 4 receitas); as de ferro e de aço nascem TRAVADAS (marco Profissional ou instrutor). Tudo o que se confere é lido PELAS LEITURAS DA PONTE e pelos livros da economia. Os valores são os da tabela do contrato (HIP; a S7 os mede no robô): se mudarem em `data/`, mudam aqui junto com os testes de dados.

const WOOD_POI: String = "poi_wood_a"
const WOOD_NODE: String = "node_wood_a"
const ORE_NODE: String = "node_ore_b"
const IRON_NODE: String = "node_iron_c"
const WOOD: String = "wood"
const ORE: String = "ore"
const METAL: String = "metal"
const IRON_BAR: String = "iron_bar"
const STEEL_BAR: String = "steel_bar"
const GENERIC_TOOL: String = "tool"
const STONE_PICK: String = "pickaxe_stone"
const STONE_AXE: String = "axe_stone"
const BRONZE_AXE: String = "axe_bronze"
const IRON_AXE: String = "axe_iron"
const STEEL_AXE: String = "axe_steel"
const AXE: String = "axe"
const PICKAXE: String = "pickaxe"
const SMELT: String = "forge_smelt_bronze"
const AXE_RECIPE: String = "forge_axe_bronze"
const AXE_IRON_RECIPE: String = "forge_axe_iron"
const AXE_STEEL_RECIPE: String = "forge_axe_steel"
## As receitas do Aprendiz (conhecidas desde o nível 0), em ordem alfabética: as de ferro e de aço (e os dois machados delas) NÃO entram.
const KNOWN_FROM_THE_START: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]
## Ensinadas por instrutor no nível 0 (sem o marco), só os dois machados de ferro e de aço: as do Aprendiz e esses dois.
const KNOWN_BY_INSTRUCTOR: Array[String] = ["forge_axe_bronze", "forge_axe_iron", "forge_axe_steel", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]
## `resource_nodes.json`: a madeira leva 5 minutos no tempo cheio e rende 3 por coleta no patamar de aprendiz. Com o machado de bronze (8000) `floor(5 * 8000 / 10000)` = 4 minutos; com o de ferro (8000) também 4 e com o de aço (6500) `floor(5 * 6500 / 10000)` = 3; o de ferro e o de aço somam `yield_bonus` 1 (3 + 1 = 4).
const STONE_MINUTES: int = 5
const BRONZE_MINUTES: int = 4
const IRON_MINUTES: int = 4
const STEEL_MINUTES: int = 3
const WOOD_YIELD: int = 3
const BONUS_YIELD: int = 4
## `forge_recipes.json`: fundir 6 de minério em 3 de metal (15 min); 3 de metal em 1 machado de bronze (20 min, dificuldade 15), do Aprendiz sem instrutor; 3 de barra de ferro em 1 machado de ferro (30 min, dificuldade 50, instrutor por 400); 3 de barra de aço em 1 machado de aço (40 min, dificuldade 70, instrutor por 600).
const ORE_NEEDED: int = 6
const METAL_MADE: int = 3
const SMELT_MINUTES: int = 15
const METAL_NEEDED: int = 3
const AXE_MINUTES: int = 20
const AXE_DIFFICULTY: int = 15
const BARS_NEEDED: int = 3
const IRON_AXE_MINUTES: int = 30
const IRON_AXE_DIFFICULTY: int = 50
const STEEL_AXE_MINUTES: int = 40
const STEEL_AXE_DIFFICULTY: int = 70
const BESIDE_M: float = 2.0
const KEY_STARTED: String = "gather.started"
const KEY_TOOL_MISSING: String = "gather.tool_missing"
const KEY_RECIPE_LOCKED: String = "craft.locked"

var _game: CraftAppGame
var _wood_position: Vector3 = Vector3.ZERO
var _wood_found: bool = false


func before_each() -> void:
	_game = CraftAppGame.mount("s6b_axe")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	_wood_found = false
	for point: PointOfInterest in _game.host.interaction.peek_points():
		if point.id == WOOD_POI:
			_wood_position = point.position
			_wood_found = true
	assert_true(_wood_found, "O ponto do bosque existe nos dados reais.")


func after_each() -> void:
	_game.release()


func _go_wood() -> Result:
	return _game.move_to(_wood_position + Vector3(-BESIDE_M, 0.0, 0.0))


func _start_gather() -> BridgePlayerGatheringReplies.StartReply:
	return _game.bridge().request_start_gather(_game.player, WOOD_POI)


## Parte a coleta de madeira (o jogador já está junto do bosque e com o machado), confere o que a leitura da coleta diz, deixa o relógio chegar ao fim e entrega. Devolve `[minutos que durou, o que entrou na mochila]`, conferindo que o que a resposta diz é o que a mochila ganhou.
func _gather_once() -> Array[int]:
	var before: int = _game.held(WOOD)
	var begin: int = _game.minute()
	var started: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.node_id, started.text_key], [WOOD_NODE, KEY_STARTED])
	var view: BridgePlayerGatheringReplies.GatherViewReply = _game.bridge().peek_gather(_game.player)
	assert_eq([view.active, view.node_id, view.poi_id, view.good_id, view.ends_minute], [true, WOOD_NODE, WOOD_POI, WOOD, started.ends_minute], "A coleta partiu junto do bosque e a leitura diz o mesmo que a resposta.")
	var minutes: int = started.ends_minute - begin
	_game.advance_to(started.ends_minute)
	var delivered: BridgePlayerGatheringReplies.FinishReply = _game.bridge().request_finish_gather(_game.player)
	assert_true(delivered.result.ok, delivered.result.message)
	assert_eq([delivered.good_id, _game.held(WOOD) - before], [WOOD, delivered.quantity], "A mochila ganhou o que a coleta disse que entregou.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da coleta o dinheiro e os bens fecham.")
	return [minutes, delivered.quantity]


## O estoque do mercado dá `axe_id` (sem dinheiro), o jogador vai ao bosque, coleta UMA vez e confere o tempo e o rendimento esperados e que o machado não se gasta nem move dinheiro.
func _gather_wood_with(axe_id: String, minutes: int, quantity: int) -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(1, axe_id).ok, "O estoque do mercado dá o machado (sem dinheiro).")
	assert_eq(_game.held(axe_id), 1, "O machado está na mochila.")
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [minutes, quantity] as Array[int], "A coleta dura o que o `work_time_bp` do machado manda e rende o do nó mais o `yield_bonus`.")
	assert_eq([_game.held(WOOD), _game.held(axe_id), _game.funds()], [quantity, 1, funds_at_start], "O machado não se gasta e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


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
	assert_gt(bought.total, 0, "O machado custa dinheiro.")
	assert_eq([funds_before - _game.funds(), _game.market_funds() - market_before], [bought.total, bought.total], "O jogador pagou o que o mercado recebeu, até o último centavo.")
	assert_eq(_game.held(good_id), held_before + 1, "O machado está na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois da compra o dinheiro e os bens fecham.")
	return bought.total


## O que a regra da habilidade `forging` dá, de um estado `[nível, pontos]`, depois de UM uso na dificuldade dada (a conta à mão): `[nível, pontos]`.
func _after_use(before: Array, difficulty: int) -> Array:
	var outcome: SkillRule.Outcome = SkillRule.apply_use(_game.forging, int(before[0]), int(before[1]), difficulty)
	return [outcome.level, outcome.points]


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


## Forja um machado (o jogador já está junto da oficina, com o material e a receita conhecida) e confere a conta inteira: o que a resposta diz, a mochila, o livro de bens (`forged` destruindo o material e `produced` criando o machado), a habilidade e o dinheiro (que fica em `funds`). Devolve a habilidade depois do uso.
func _forge_axe(recipe_id: String, minutes: int, difficulty: int, input_good: String, axe_id: String, funds: int) -> Array:
	var input_before: int = _game.held(input_good)
	var forged_before: int = _forged_total(input_good)
	var produced_before: int = _produced_total(axe_id)
	var skill_before: Array = _game.skill()
	var made: BridgePlayerCraftingReplies.FinishCraftReply = _craft(recipe_id, minutes)
	assert_eq([made.recipe_id, made.item_def_id, made.good_id, made.quantity, made.output_good_id, made.output_quantity], [recipe_id, "", input_good, METAL_NEEDED, axe_id, 1], "Concluiu o machado: 3 do material por 1 machado.")
	assert_eq([input_before - _game.held(input_good), _game.held(axe_id)], [METAL_NEEDED, 1], "Os 3 do material foram gastos e o machado está na mochila.")
	assert_eq([_forged_total(input_good) - forged_before, _produced_total(axe_id) - produced_before], [METAL_NEEDED, 1], "O material foi destruído com o motivo `forged` e o machado criado com o motivo `produced`.")
	var after: Array = _game.skill()
	assert_eq(after, _after_use(skill_before, difficulty), "UM uso de `forging`, na dificuldade do machado: nível e pontos são os da regra da habilidade.")
	assert_true(_is_above(after, skill_before), "Os pontos de `forging` subiram.")
	assert_eq(_game.funds(), funds, "Forjar não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fabricar os livros fecham.")
	return after


func test_the_wood_node_refuses_without_an_axe_and_neither_the_generic_tool_nor_a_pickaxe_counts() -> void:
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var funds_before: int = _game.funds()
	var none: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([none.result.code, none.text_key, none.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Sem ferramenta nenhuma: falta o machado.")
	assert_true(_game.give(1, GENERIC_TOOL).ok, "O estoque do mercado dá a ferramenta genérica.")
	assert_eq(_game.held(GENERIC_TOOL), 1, "A ferramenta genérica está na mochila.")
	var generic: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([generic.result.code, generic.text_key, generic.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Só com a `tool` genérica o nó da madeira continua recusando: ele pede machado.")
	assert_true(_game.give(1, STONE_PICK).ok, "O estoque do mercado dá a picareta de pedra.")
	var pickaxe: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([pickaxe.result.code, pickaxe.text_key, pickaxe.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Uma picareta é de outro tipo: também não abre o nó da madeira.")
	assert_false(_game.bridge().peek_gather(_game.player).active, "Nenhuma recusa abriu coleta.")
	assert_eq([_game.held(WOOD), _game.funds()], [0, funds_before], "Nenhuma recusa entregou ou moveu nada.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_nodes_read_the_wood_requirement_as_axe_level_one_and_the_other_two_do_not_change() -> void:
	var found: Dictionary = {}
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in _game.bridge().peek_gather_nodes().nodes:
		found[node.node_id] = [node.tool_kind, node.min_tool_level, node.tool_good_id]
	assert_eq(found, {WOOD_NODE: [AXE, 1, ""], ORE_NODE: [PICKAXE, 1, ""], IRON_NODE: [PICKAXE, 2, ""]}, "A leitura dos nós: a madeira pede machado nível 1, sem bem exato; o minério e o minério de ferro seguem pedindo picareta nível 1 e 2.")


func test_the_stone_axe_bought_at_market_a_opens_the_wood_node_in_five_minutes() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(STONE_AXE)
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro do jogador é o do começo menos a compra.")
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [STONE_MINUTES, WOOD_YIELD] as Array[int], "A de pedra coleta no tempo cheio do nó e rende o que o patamar de aprendiz manda.")
	assert_eq([_game.held(WOOD), _game.held(STONE_AXE), _game.funds()], [WOOD_YIELD, 1, funds_at_start - paid], "O machado não se gasta e nenhum dinheiro se moveu na coleta.")
	assert_eq(_game.broken(), [] as Array[String])


## Arthur (15/12, ponto 4 do pedido): o jogador deve conseguir adquirir FACILMENTE as primeiras ferramentas de pedra, comprando-as no mercado inicial. As moedas do começo e o estoque inicial do mercado A bastam para as duas, uma depois da outra, e o dinheiro e os bens fecham.
func test_the_start_money_and_the_market_a_stock_buy_the_stone_axe_and_the_stone_pickaxe() -> void:
	var funds_at_start: int = _game.funds()
	var axe_paid: int = _buy_one(STONE_AXE)
	var pick_paid: int = _buy_one(STONE_PICK)
	assert_lt(axe_paid + pick_paid, funds_at_start, "As duas ferramentas de pedra cabem nas moedas do começo.")
	assert_eq(_game.funds(), funds_at_start - axe_paid - pick_paid, "O dinheiro é o do começo menos as duas compras, nada além disso.")
	assert_eq([_game.held(STONE_AXE), _game.held(STONE_PICK)], [1, 1], "Uma de cada na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois das duas compras o dinheiro e os bens fecham.")


func test_the_bronze_axe_alone_gathers_three_of_wood_in_four_minutes() -> void:
	_gather_wood_with(BRONZE_AXE, BRONZE_MINUTES, WOOD_YIELD)


func test_the_iron_axe_alone_gathers_four_of_wood_in_four_minutes() -> void:
	_gather_wood_with(IRON_AXE, IRON_MINUTES, BONUS_YIELD)


func test_the_steel_axe_alone_gathers_four_of_wood_in_three_minutes() -> void:
	_gather_wood_with(STEEL_AXE, STEEL_MINUTES, BONUS_YIELD)


func test_with_several_axes_in_the_pack_the_best_one_is_the_one_used() -> void:
	var funds_at_start: int = _game.funds()
	for axe_id: String in [STONE_AXE, BRONZE_AXE, STEEL_AXE]:
		assert_true(_game.give(1, axe_id).ok, "O estoque do mercado dá o machado (sem dinheiro).")
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [STEEL_MINUTES, BONUS_YIELD] as Array[int], "Com os três na mochila vale o de maior nível: 3 minutos e 4 de madeira, não os da de pedra.")
	assert_eq([_game.held(STONE_AXE), _game.held(BRONZE_AXE), _game.held(STEEL_AXE), _game.funds()], [1, 1, 1, funds_at_start], "Os machados não se gastam e nenhum dinheiro se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_axe_recipes_read_on_the_bridge_the_bronze_one_known_and_the_iron_and_steel_ones_locked() -> void:
	assert_eq(_game.skill(), [0, 0] as Array, "Jogador novo: nível 0 e nenhum ponto de `forging`.")
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "As conhecidas desde o nível 0 são as quatro do Aprendiz (P59), com o machado de bronze; os machados de ferro e de aço seguem travados.")
	var bronze: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(AXE_RECIPE)
	var iron: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(AXE_IRON_RECIPE)
	var steel: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(AXE_STEEL_RECIPE)
	assert_not_null(bronze, "A lista da ponte traz o machado de bronze.")
	assert_not_null(iron, "A lista da ponte traz o machado de ferro.")
	assert_not_null(steel, "A lista da ponte traz o machado de aço.")
	if bronze == null or iron == null or steel == null:
		return
	assert_eq([bronze.known, bronze.known_by, bronze.item_def_id, bronze.good_id, bronze.quantity, bronze.output_good_id, bronze.output_quantity, bronze.duration_minutes, bronze.station_kind], [true, "milestone", "", METAL, METAL_NEEDED, BRONZE_AXE, 1, AXE_MINUTES, "workshop"], "O machado de bronze é receita de bem conhecida pelo marco Aprendiz: 3 de metal por 1 machado.")
	assert_eq([iron.known, iron.known_by, iron.item_def_id, iron.good_id, iron.quantity, iron.output_good_id, iron.output_quantity, iron.duration_minutes, iron.station_kind, iron.locked_hint.milestone_tier, iron.locked_hint.instructor_occupation_id, iron.locked_hint.instructor_price], [false, "none", "", IRON_BAR, BARS_NEEDED, IRON_AXE, 1, IRON_AXE_MINUTES, "workshop", "professional", "artisan", 400], "O machado de ferro nasce travado: 3 de barra de ferro por 1 machado; marco Profissional ou instrutor por 400.")
	assert_eq([steel.known, steel.known_by, steel.item_def_id, steel.good_id, steel.quantity, steel.output_good_id, steel.output_quantity, steel.duration_minutes, steel.station_kind, steel.locked_hint.milestone_tier, steel.locked_hint.instructor_occupation_id, steel.locked_hint.instructor_price], [false, "none", "", STEEL_BAR, BARS_NEEDED, STEEL_AXE, 1, STEEL_AXE_MINUTES, "workshop", "professional", "artisan", 600], "O machado de aço nasce travado: 3 de barra de aço por 1 machado; marco Profissional ou instrutor por 600.")
	assert_true(_game.give(BARS_NEEDED, IRON_BAR).ok, "O estoque do mercado dá 3 de barra de ferro (sem dinheiro).")
	assert_true(_game.give(BARS_NEEDED, STEEL_BAR).ok, "O estoque do mercado dá 3 de barra de aço (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var locked_iron: BridgePlayerCraftingReplies.StartCraftReply = _game.start(AXE_IRON_RECIPE)
	assert_eq([locked_iron.result.code, locked_iron.text_key], [CharacterModule.CODE_RECIPE_LOCKED, KEY_RECIPE_LOCKED], "O machado de ferro travado: o `character` recusa, mesmo com as barras na mochila.")
	var locked_steel: BridgePlayerCraftingReplies.StartCraftReply = _game.start(AXE_STEEL_RECIPE)
	assert_eq([locked_steel.result.code, locked_steel.text_key], [CharacterModule.CODE_RECIPE_LOCKED, KEY_RECIPE_LOCKED], "O machado de aço travado: o `character` recusa, mesmo com as barras na mochila.")
	assert_false(_game.session().active, "As recusas não abriram sessão.")
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR), _game.held(IRON_AXE), _game.held(STEEL_AXE)], [BARS_NEEDED, BARS_NEEDED, 0, 0], "Nada se moveu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_three_of_market_metal_forge_the_bronze_axe_like_the_bronze_pickaxe_and_it_gathers_faster() -> void:
	var funds_at_start: int = _game.funds()
	assert_true(_game.give(METAL_NEEDED, METAL).ok, "O estoque do mercado dá 3 de metal (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(AXE_RECIPE)
	assert_eq([entry.known, entry.good_id, entry.quantity, entry.held, entry.output_good_id, entry.output_quantity, entry.duration_minutes], [true, METAL, METAL_NEEDED, METAL_NEEDED, BRONZE_AXE, 1, AXE_MINUTES], "A lista mostra o machado: o metal que há na mochila e o bem que sairá.")
	_forge_axe(AXE_RECIPE, AXE_MINUTES, AXE_DIFFICULTY, METAL, BRONZE_AXE, funds_at_start)
	assert_eq(_game.held(METAL), 0, "O metal foi gasto.")
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var bronze: Array[int] = _gather_once()
	assert_eq(bronze, [BRONZE_MINUTES, WOOD_YIELD] as Array[int], "Com o machado de bronze forjado a coleta dura 4 minutos e rende 3.")
	assert_lt(bronze[0], STONE_MINUTES, "O de bronze é mais rápido que o de pedra.")
	assert_eq([_game.held(BRONZE_AXE), _game.funds()], [1, funds_at_start], "O machado não se gasta e nenhum dinheiro se moveu: nada nasceu das fabricações nem da coleta.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_whole_leg_buys_the_stone_axe_smelts_the_ore_forges_the_bronze_axe_and_gathers_faster() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(STONE_AXE)
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var stone: Array[int] = _gather_once()
	assert_eq(stone, [STONE_MINUTES, WOOD_YIELD] as Array[int], "Com a de pedra a coleta dura 5 minutos e rende 3.")
	assert_true(_game.give(ORE_NEEDED, ORE).ok, "O estoque do mercado dá 6 de minério (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	var forged_before: int = _forged_total(ORE)
	var produced_before: int = _produced_total(METAL)
	var smelted: BridgePlayerCraftingReplies.FinishCraftReply = _craft(SMELT, SMELT_MINUTES)
	assert_eq([smelted.recipe_id, smelted.good_id, smelted.quantity, smelted.output_good_id, smelted.output_quantity], [SMELT, ORE, ORE_NEEDED, METAL, METAL_MADE], "Concluiu a fundição: 6 de minério por 3 de metal.")
	assert_eq([_forged_total(ORE) - forged_before, _produced_total(METAL) - produced_before], [ORE_NEEDED, METAL_MADE], "O minério foi destruído com o motivo `forged` e o metal criado com o motivo `produced`.")
	assert_eq([_game.held(ORE), _game.held(METAL)], [0, METAL_MADE], "Os 6 de minério foram destruídos e os 3 de metal estão na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fundir os livros fecham.")
	var skill_after_smelt: Array = _game.skill()
	_forge_axe(AXE_RECIPE, AXE_MINUTES, AXE_DIFFICULTY, METAL, BRONZE_AXE, funds_at_start - paid)
	assert_true(_is_above(_game.skill(), skill_after_smelt), "Os pontos de `forging` subiram outra vez.")
	assert_eq([_game.held(STONE_AXE), _game.held(BRONZE_AXE), _game.held(METAL)], [1, 1, 0], "O metal foi gasto e o machado de bronze está na mochila, junto do de pedra.")
	assert_true(_go_wood().ok, "O jogador volta ao bosque.")
	var bronze: Array[int] = _gather_once()
	assert_eq(bronze, [BRONZE_MINUTES, WOOD_YIELD] as Array[int], "Com o de bronze a coleta dura 4 minutos e rende o mesmo.")
	assert_lt(bronze[0], stone[0], "A coleta com o de bronze é mais rápida que a com o de pedra, mesmo com os dois na mochila.")
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro só se moveu na compra do machado de pedra: nada nasceu das fabricações nem das coletas.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_instructor_teaches_the_iron_and_steel_axes_without_the_milestone_and_they_are_forged() -> void:
	assert_true(_game.give(BARS_NEEDED, IRON_BAR).ok, "O estoque do mercado dá 3 de barra de ferro (sem dinheiro).")
	assert_true(_game.give(BARS_NEEDED, STEEL_BAR).ok, "O estoque do mercado dá 3 de barra de aço (sem dinheiro).")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_game.skill(), [0, 0] as Array, "Nível 0: o marco Profissional está longe.")
	assert_eq(_game.start(AXE_IRON_RECIPE).result.code, CharacterModule.CODE_RECIPE_LOCKED, "Antes do instrutor o machado de ferro recusa.")
	assert_true(_game.character().request_learn_recipe(_game.player, AXE_IRON_RECIPE).ok, "O instrutor ensina o machado de ferro.")
	assert_true(_game.character().request_learn_recipe(_game.player, AXE_STEEL_RECIPE).ok, "O instrutor ensina o machado de aço.")
	_game.settle()
	assert_eq(_known_recipes(), KNOWN_BY_INSTRUCTOR, "Os dois machados entram na lista das conhecidas; as de ferro e de aço das picaretas e as armaduras seguem travadas.")
	assert_eq([_game.recipe_entry(AXE_IRON_RECIPE).known_by, _game.recipe_entry(AXE_STEEL_RECIPE).known_by], ["instructor", "instructor"], "Conhecidos por instrutor, não pelo marco.")
	var funds_after_teaching: int = _game.funds()
	var after_iron: Array = _forge_axe(AXE_IRON_RECIPE, IRON_AXE_MINUTES, IRON_AXE_DIFFICULTY, IRON_BAR, IRON_AXE, funds_after_teaching)
	var after_steel: Array = _forge_axe(AXE_STEEL_RECIPE, STEEL_AXE_MINUTES, STEEL_AXE_DIFFICULTY, STEEL_BAR, STEEL_AXE, funds_after_teaching)
	assert_true(_is_above(after_steel, after_iron), "A segunda fabricação também subiu os pontos.")
	assert_eq([_game.held(IRON_BAR), _game.held(STEEL_BAR), _game.held(IRON_AXE), _game.held(STEEL_AXE)], [0, 0, 1, 1], "As barras foram gastas e os dois machados estão na mochila.")
	assert_eq(_game.broken(), [] as Array[String], "Depois do ensino e das duas fabricações o dinheiro e os bens fecham.")
