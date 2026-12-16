extends GutTest
## E3-3 / S3a (contrato 18.14, seção 4 "valores do piloto"; docs/modules/economy.md): o PRIMEIRO TRECHO do ciclo de Arthur, só por DADOS e PELA PONTE, no JOGO REAL do app (`CraftAppGame`: `GameAppNode.start_default_game`, a população de NPCs e os dados de `data/`, sem janela). Comprar a picareta de pedra no mercado A, coletar minério no nó `node_ore_b` (que agora pede picareta nível 1),
## fundir o minério em barra na oficina (`forge_smelt_bronze`: 6 de `ore` viram 3 de `metal`), fabricar a picareta de bronze (`forge_pickaxe_bronze`: 3 de `metal` viram 1 `pickaxe_bronze`) e provar que a de bronze coleta mais depressa (`work_time_bp` 8000). Tudo o que se confere é lido PELAS LEITURAS DA PONTE e pelos livros da economia.
## Os valores são os da tabela do contrato (HIP; a S7 os mede no robô): se mudarem em `data/`, mudam aqui junto com os testes de dados. A tela da oficina e da coleta ficam de fora (S3b); aqui é o nível da ponte (`BridgePlayerCrafting` e `BridgePlayerGathering`).

const ORE_POI: String = "poi_ore_b"
const WOOD_POI: String = "poi_wood_a"
const ORE_NODE: String = "node_ore_b"
const WOOD_NODE: String = "node_wood_a"
const ORE: String = "ore"
const METAL: String = "metal"
const GENERIC_TOOL: String = "tool"
## S6b: o nó da madeira pede machado nível 1 (o bem `tool` genérico já não coleta madeira).
const STONE_AXE: String = "axe_stone"
const AXE: String = "axe"
const STONE_PICK: String = "pickaxe_stone"
const BRONZE_PICK: String = "pickaxe_bronze"
const PICKAXE: String = "pickaxe"
const SMELT: String = "forge_smelt_bronze"
const PICK_RECIPE: String = "forge_pickaxe_bronze"
const SWORD_RECIPE: String = "forge_sword"
## As receitas do Aprendiz (conhecidas desde o nível 0), em ordem alfabética; o machado de bronze entrou na S6b (P59: o jogador nasce conhecendo 4 receitas).
const KNOWN_FROM_THE_START: Array[String] = ["forge_axe_bronze", "forge_pickaxe_bronze", "forge_smelt_bronze", "forge_sword"]
## `resource_nodes.json`: o minério leva 7 minutos com a de pedra (tempo cheio) e rende 2 por coleta no patamar de aprendiz.
const ORE_MINUTES: int = 7
const ORE_YIELD: int = 2
## Com a de bronze: `floor(7 * 8000 / 10000)` = 5 minutos (R9: `work_time_bp` 8000).
const BRONZE_MINUTES: int = 5
## `forge_recipes.json`: fundir 6 de minério em 3 de metal (15 min, dificuldade 5); 3 de metal em 1 picareta de bronze (20 min, dificuldade 15).
const ORE_NEEDED: int = 6
const METAL_MADE: int = 3
const SMELT_MINUTES: int = 15
const SMELT_DIFFICULTY: int = 5
const PICK_MINUTES: int = 20
const PICK_DIFFICULTY: int = 15
const BESIDE_M: float = 2.0
const MAX_GATHERS: int = 8
const KEY_STARTED: String = "gather.started"
const KEY_TOOL_MISSING: String = "gather.tool_missing"

var _game: CraftAppGame
var _ore_position: Vector3 = Vector3.ZERO
var _wood_position: Vector3 = Vector3.ZERO
var _points_found: int = 0


func before_each() -> void:
	_game = CraftAppGame.mount("s3a_pilot")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	_points_found = 0
	for point: PointOfInterest in _game.host.interaction.peek_points():
		if point.id == ORE_POI:
			_ore_position = point.position
			_points_found += 1
		elif point.id == WOOD_POI:
			_wood_position = point.position
			_points_found += 1
	assert_eq(_points_found, 2, "Os pontos do minério e da madeira existem nos dados reais.")


func after_each() -> void:
	_game.release()


func _go_ore() -> Result:
	return _game.move_to(_ore_position + Vector3(-BESIDE_M, 0.0, 0.0))


func _go_wood() -> Result:
	return _game.move_to(_wood_position + Vector3(-BESIDE_M, 0.0, 0.0))


func _start_gather(poi_id: String = ORE_POI) -> BridgePlayerGatheringReplies.StartReply:
	return _game.bridge().request_start_gather(_game.player, poi_id)


## Parte a coleta do minério (o jogador já está junto do nó e com a ferramenta), deixa o relógio chegar ao fim e entrega. Devolve `[minutos que durou, o que entrou na mochila]`, conferindo que o que a resposta diz é o que a mochila ganhou.
func _gather_once() -> Array[int]:
	var before: int = _game.held(ORE)
	var begin: int = _game.minute()
	var started: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.node_id, started.text_key], [ORE_NODE, KEY_STARTED])
	var minutes: int = started.ends_minute - begin
	_game.advance_to(started.ends_minute)
	var delivered: BridgePlayerGatheringReplies.FinishReply = _game.bridge().request_finish_gather(_game.player)
	assert_true(delivered.result.ok, delivered.result.message)
	assert_eq([delivered.good_id, _game.held(ORE) - before], [ORE, delivered.quantity], "A mochila ganhou o que a coleta disse que entregou.")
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


## O que a regra da habilidade `forging` dá, de um jogador novo, depois de usar as dificuldades de `uses` em ordem (a conta à mão): `[nível, pontos]`.
func _expected_forging(uses: Array[int]) -> Array:
	var level: int = 0
	var points: int = 0
	for difficulty: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(_game.forging, level, points, difficulty)
		level = outcome.level
		points = outcome.points
	return [level, points]


## `a` está acima de `b` na escala nível e depois pontos.
func _is_above(a: Array, b: Array) -> bool:
	return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) > int(b[1]))


## Quanto do bem foi destruído com o motivo `forged` (lido do save da economia); só o jogador forja, os NPCs não usam esse motivo.
func _forged_total(good_id: String) -> int:
	var destroyed: Dictionary = _game.economy().serialize().get("goods", {}).get("destroyed", {})
	return int(destroyed.get(good_id, {}).get("forged", 0))


func _known_recipes() -> Array[String]:
	var known: Array[String] = []
	for entry: BridgePlayerCraftingReplies.RecipeEntry in _game.bridge().peek_recipes(_game.player).recipes:
		if entry.known:
			known.append(entry.recipe_id)
	known.sort()
	return known


func test_the_ore_node_refuses_without_the_pickaxe_and_the_generic_tool_does_not_count() -> void:
	assert_true(_go_ore().ok, "O jogador vai junto ao nó do minério.")
	var funds_before: int = _game.funds()
	var none: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([none.result.code, none.text_key, none.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Sem ferramenta nenhuma: falta a picareta.")
	assert_true(_game.give(1, GENERIC_TOOL).ok, "O estoque do mercado dá a ferramenta genérica.")
	assert_eq(_game.held(GENERIC_TOOL), 1, "A ferramenta genérica está na mochila.")
	var generic: BridgePlayerGatheringReplies.StartReply = _start_gather()
	assert_eq([generic.result.code, generic.text_key, generic.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Só com a `tool` genérica o nó do minério continua recusando: ele pede picareta.")
	assert_false(_game.bridge().peek_gather(_game.player).active, "Nenhuma recusa abriu coleta.")
	assert_eq([_game.held(ORE), _game.funds()], [0, funds_before], "Nenhuma recusa entregou ou moveu nada.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_wood_node_takes_the_stone_axe_and_no_longer_the_generic_tool() -> void:
	assert_true(_game.give(1, GENERIC_TOOL).ok, "O estoque do mercado dá a ferramenta genérica.")
	assert_true(_go_wood().ok, "O jogador vai junto ao bosque.")
	var generic: BridgePlayerGatheringReplies.StartReply = _start_gather(WOOD_POI)
	assert_eq([generic.result.code, generic.text_key, generic.ends_minute], [EconomyCodes.TOOL_MISSING, KEY_TOOL_MISSING, 0], "Só com a `tool` genérica o nó da madeira recusa: desde a S6b ele pede machado nível 1.")
	assert_true(_game.give(1, STONE_AXE).ok, "O estoque do mercado dá o machado de pedra.")
	var started: BridgePlayerGatheringReplies.StartReply = _start_gather(WOOD_POI)
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.node_id, started.text_key], [WOOD_NODE, KEY_STARTED], "Com o machado de pedra o nó da madeira coleta.")


func test_the_stone_pickaxe_bought_at_market_a_opens_the_ore_node_and_the_nodes_read_their_requirement() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(STONE_PICK)
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro do jogador é o do começo menos a compra.")
	var wood_entry: BridgePlayerGatheringReplies.GatherNodeEntry = null
	var ore_entry: BridgePlayerGatheringReplies.GatherNodeEntry = null
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in _game.bridge().peek_gather_nodes().nodes:
		if node.node_id == WOOD_NODE:
			wood_entry = node
		elif node.node_id == ORE_NODE:
			ore_entry = node
	assert_not_null(ore_entry, "A leitura dos nós traz o do minério.")
	assert_not_null(wood_entry, "A leitura dos nós traz o da madeira.")
	if ore_entry == null or wood_entry == null:
		return
	assert_eq([ore_entry.tool_kind, ore_entry.min_tool_level, ore_entry.tool_good_id], [PICKAXE, 1, ""], "O nó do minério pede picareta nível 1, sem bem exato.")
	assert_eq([wood_entry.tool_kind, wood_entry.min_tool_level, wood_entry.tool_good_id], [AXE, 1, ""], "O nó da madeira pede machado nível 1, sem bem exato (S6b).")
	assert_true(_go_ore().ok, "O jogador vai junto ao nó do minério.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [ORE_MINUTES, ORE_YIELD] as Array[int], "A de pedra coleta no tempo cheio do nó e rende o que o patamar de aprendiz manda.")
	assert_eq([_game.held(ORE), _game.held(STONE_PICK), _game.funds()], [ORE_YIELD, 1, funds_at_start - paid], "A picareta não se gasta e nenhum dinheiro se moveu na coleta.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_first_leg_buys_mines_smelts_forges_and_the_bronze_pickaxe_gathers_faster() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(STONE_PICK)
	assert_true(_go_ore().ok, "O jogador vai junto ao nó do minério.")
	var stone_minutes: int = 0
	for _round: int in MAX_GATHERS:
		if _game.held(ORE) >= ORE_NEEDED:
			break
		var gathered: Array[int] = _gather_once()
		if stone_minutes == 0:
			stone_minutes = gathered[0]
		assert_eq(gathered, [stone_minutes, ORE_YIELD] as Array[int], "Cada coleta com a de pedra dura o mesmo e rende o mesmo.")
	assert_eq([stone_minutes, _game.held(ORE)], [ORE_MINUTES, ORE_NEEDED], "Coletou o bastante para fundir: 6 de minério.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _game.bridge().peek_player_items(_game.player)
	assert_true(items.total_weight <= items.capacity, "Com os 6 de minério a mochila ainda cabe no limite.")
	assert_eq(_game.funds(), funds_at_start - paid, "Coletar não moveu dinheiro.")
	assert_true(_game.go_workshop().ok, "O jogador vai para junto da oficina.")
	assert_eq(_known_recipes(), KNOWN_FROM_THE_START, "As quatro receitas do Aprendiz (a espada, as duas do bronze e o machado de bronze) são conhecidas desde o começo; as armaduras seguem travadas.")
	var smelt_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SMELT)
	assert_eq([smelt_entry.known, smelt_entry.item_def_id, smelt_entry.good_id, smelt_entry.quantity, smelt_entry.held, smelt_entry.output_good_id, smelt_entry.output_quantity, smelt_entry.duration_minutes], [true, "", ORE, ORE_NEEDED, ORE_NEEDED, METAL, METAL_MADE, SMELT_MINUTES], "A lista mostra a fundição: o minério que há na mochila e a barra que sairá.")
	var forged_before: int = _forged_total(ORE)
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(SMELT)
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.recipe_id, started.ends_minute, started.output_good_id, started.output_quantity], [SMELT, begin + SMELT_MINUTES, METAL, METAL_MADE])
	assert_eq([_game.held(ORE), _game.held(METAL)], [ORE_NEEDED, 0], "Partir não gasta nada: o minério só sai na conclusão.")
	_game.advance_to(started.ends_minute)
	var smelted: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(smelted.result.ok, smelted.result.message)
	assert_eq([smelted.recipe_id, smelted.item_def_id, smelted.good_id, smelted.quantity, smelted.output_good_id, smelted.output_quantity], [SMELT, "", ORE, ORE_NEEDED, METAL, METAL_MADE], "Concluiu a fundição: 6 de minério por 3 de metal.")
	assert_eq([_game.held(ORE), _game.held(METAL)], [0, METAL_MADE], "Os 6 de minério foram destruídos e os 3 de metal estão na mochila.")
	assert_eq(_forged_total(ORE) - forged_before, ORE_NEEDED, "O livro de bens registra os 6 de minério destruídos com o motivo `forged`.")
	var after_smelt: Array = _game.skill()
	assert_eq(after_smelt, _expected_forging([SMELT_DIFFICULTY]), "UM uso de `forging`, na dificuldade da fundição: nível e pontos são os da regra da habilidade.")
	assert_true(_is_above(after_smelt, [0, 0]), "Os pontos de `forging` subiram.")
	assert_eq(_game.funds(), funds_at_start - paid, "Fundir não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fundir os livros fecham.")
	var pick_entry: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(PICK_RECIPE)
	assert_eq([pick_entry.known, pick_entry.item_def_id, pick_entry.good_id, pick_entry.quantity, pick_entry.held, pick_entry.output_good_id, pick_entry.output_quantity, pick_entry.duration_minutes], [true, "", METAL, METAL_MADE, METAL_MADE, BRONZE_PICK, 1, PICK_MINUTES], "A lista mostra a picareta: o metal que há na mochila e o bem que sairá.")
	var pick_begin: int = _game.minute()
	var pick_started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(PICK_RECIPE)
	assert_true(pick_started.result.ok, pick_started.result.message)
	assert_eq([pick_started.ends_minute, pick_started.output_good_id], [pick_begin + PICK_MINUTES, BRONZE_PICK])
	_game.advance_to(pick_started.ends_minute)
	var made: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(made.result.ok, made.result.message)
	assert_eq([made.recipe_id, made.item_def_id, made.good_id, made.quantity, made.output_good_id, made.output_quantity], [PICK_RECIPE, "", METAL, METAL_MADE, BRONZE_PICK, 1], "Concluiu a picareta: 3 de metal por 1 de bronze.")
	assert_eq([_game.held(METAL), _game.held(BRONZE_PICK), _game.held(STONE_PICK)], [0, 1, 1], "O metal foi gasto e a picareta de bronze está na mochila, junto da de pedra.")
	var after_pick: Array = _game.skill()
	assert_eq(after_pick, _expected_forging([SMELT_DIFFICULTY, PICK_DIFFICULTY]), "DOIS usos de `forging`: a conta à mão da regra continua certa.")
	assert_true(_is_above(after_pick, after_smelt), "Os pontos de `forging` subiram outra vez.")
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro só se moveu na compra da picareta de pedra: nada nasceu das fabricações.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de fabricar os livros fecham.")
	assert_true(_go_ore().ok, "O jogador volta ao nó do minério.")
	var bronze: Array[int] = _gather_once()
	assert_eq(bronze, [BRONZE_MINUTES, ORE_YIELD] as Array[int], "Com a de bronze a coleta dura 5 minutos e rende o mesmo (sem bônus de rendimento).")
	assert_lt(bronze[0], stone_minutes, "A coleta com a de bronze é mais rápida que a com a de pedra, mesmo com as duas na mochila.")
	assert_eq([_game.held(STONE_PICK), _game.held(BRONZE_PICK), _game.funds()], [1, 1, funds_at_start - paid], "As picaretas não se gastam e a coleta não moveu dinheiro.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_bronze_pickaxe_can_be_bought_at_market_a_instead_of_forged() -> void:
	var funds_at_start: int = _game.funds()
	var paid: int = _buy_one(BRONZE_PICK)
	assert_eq(_game.funds(), funds_at_start - paid, "O dinheiro do jogador é o do começo menos a compra.")
	assert_true(_go_ore().ok, "O jogador vai junto ao nó do minério.")
	var gathered: Array[int] = _gather_once()
	assert_eq(gathered, [BRONZE_MINUTES, ORE_YIELD] as Array[int], "A de bronze comprada coleta no tempo da de bronze: nível 2 serve ao nó que pede nível 1.")
	assert_eq(_game.funds(), funds_at_start - paid, "Coletar não moveu dinheiro.")
