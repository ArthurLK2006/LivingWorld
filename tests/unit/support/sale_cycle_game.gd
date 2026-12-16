class_name SaleCycleGame
extends SaleAppGame
## O JOGO REAL do CICLO COMPLETO da LW-148c C5-T6 (docs/modules/economy.md, 18.12; docs/modules/app.md, A7): o `SaleAppGame` (o `GameAppNode.start_default_game` de verdade, a ponte, o mercado A e o F5 e o F9 do `DevQuickSave`) MAIS o que o ciclo coletar, comprar o metal, fabricar e vender precisa: a coleta do bosque, os três mercados (cotação e compra do metal em A, B e C), a fabricação pela ponte, a habilidade `forging` e os livros por motivo. SEM janela e sem corpo; nenhum código de produção muda.
## Os NÍVEIS de teste são dados de teste: `level_to` leva a `forging` ao nível pedido por usos da habilidade (`CharacterModule.request_use_skill`, a API pública), em vez de fabricar centenas de peças. O CAPITAL de teste (`top_up`) é uma bolsa inicial maior: dinheiro criado pelo `Ledger` com o motivo `game_start` (o mesmo da bolsa de 100 moedas do jogador novo), só quando falta para uma compra, e sempre somado em `topped_up`; a conta `criado - destruído = soma dos saldos` segue valendo.

const SKILL: String = "forging"
const WOOD_POI: String = "poi_wood_a"
const WOOD: String = "wood"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
## A espada: 2 de metal, 18 minutos, dificuldade 20 (`forge_recipes.json`).
const FORGE_MINUTES: int = 18
const FORGE_DIFFICULTY: int = 20
## A dificuldade acima de qualquer nível: cada uso de nível rende o ganho cheio.
const LEVEL_DIFFICULTY: int = 100
const MAX_LEVEL_USES: int = 5000
const MARKET_PLACES: Dictionary[String, String] = {"test_settlement_a": "a_market_01", "test_settlement_b": "b_market_01", "test_settlement_c": "c_market_01"}
## O que o mercado paga: `buyback_bp` 5000 de 10000 (a metade, para baixo, no mínimo 1).
const BUYBACK_BP: float = 5000.0
const BP: float = 10000.0

var wood: Vector3 = Vector3.ZERO
var market_positions: Dictionary[String, Vector3] = {}
var forging: SkillDef
## Todo o dinheiro de teste que o jogador recebeu (`top_up`).
var topped_up: int = 0


## Monta o jogo real num mundo NOVO (o jogador ainda não existe: `open_player` o cria), com os mercados, o bosque e a habilidade lidos.
static func open(label: String = "lw148ct6") -> SaleCycleGame:
	var game: SaleCycleGame = SaleCycleGame.new()
	game._build(label)
	game._load_extras()
	return game


func _load_extras() -> void:
	if not problems.is_empty():
		return
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	if not loaded.result.ok:
		problems.append(loaded.result.message)
		return
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, loaded.terrain)
	if not settlements.result.ok:
		problems.append(settlements.result.message)
		return
	for place: Place in settlements.places:
		for settlement: String in MARKET_PLACES:
			if place.id == MARKET_PLACES[settlement]:
				market_positions[settlement] = place.position
	for point: PointOfInterest in host.interaction.peek_points():
		if point.id == WOOD_POI:
			wood = point.position
	var setup: CharacterSetup = CharacterSetup.from_dir()
	if not setup.result.ok:
		problems.append(setup.result.message)
		return
	for def: SkillDef in setup.skills.skills:
		if def.id == SKILL:
			forging = def


## O valor da peça da faixa (conta à mão: `base_value` x `value_bp` ÷ 10000, para baixo) e o que o mercado paga dele (a metade, para baixo, no mínimo 1).
static func value_of(base_value: int, value_bp: int) -> int:
	return floori(float(base_value) * float(value_bp) / BP)


static func paid_for(item_value: int) -> int:
	return maxi(1, floori(float(item_value) * BUYBACK_BP / BP))


func market_of(settlement: String) -> int:
	return economy().peek_market_of(settlement).market_id


func balance_of(settlement: String) -> int:
	return economy().peek_balance(market_of(settlement)).balance


func go_to(settlement: String) -> Result:
	return move_to(market_positions[settlement])


func go_wood() -> Result:
	return move_to(wood + Vector3(-BESIDE_M, 0.0, 0.0))


## O ponto de coleta do bosque como a ponte o mostra (o estoque, o máximo).
func wood_node() -> BridgePlayerGatheringReplies.GatherNodeEntry:
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in bridge().peek_gather_nodes().nodes:
		if node.poi_id == WOOD_POI:
			return node
	return null


## Parte a coleta do bosque e deixa o relógio chegar ao minuto do fim (o jogador já está junto do bosque).
func gather_until_the_end() -> BridgePlayerGatheringReplies.StartReply:
	var started: BridgePlayerGatheringReplies.StartReply = bridge().request_start_gather(player, WOOD_POI)
	if started.result.ok:
		advance_to(started.ends_minute)
	return started


## O que o jogador tem de `good_id` na economia (lido PELA PONTE).
func held(good_id: String = METAL) -> int:
	for row: Dictionary in bridge().peek_player_economy(player).goods:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


## A cotação e a compra de `quantity` de `good_id` no mercado do povoado `settlement` (o jogador tem de estar junto dele: `go_to`).
func quote(settlement: String, quantity: int = CRAFT_METAL, good_id: String = METAL) -> BridgePlayerEconomyReplies.TradeQuoteReply:
	return bridge().peek_trade_quote(player, market_of(settlement), good_id, quantity, BridgePlayerEconomyReplies.SIDE_BUY)


func buy(settlement: String, quantity: int = CRAFT_METAL, good_id: String = METAL) -> BridgePlayerEconomyReplies.PlayerTradeReply:
	return bridge().request_trade(player, market_of(settlement), good_id, quantity, BridgePlayerEconomyReplies.SIDE_BUY)


func swords() -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	var found: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in bridge().peek_player_items(player).items:
		if entry.def_id == SWORD:
			found.append(entry)
	return found


## As espadas que NÃO estão em `known_ids` (as fabricadas depois).
func new_swords(known_ids: Array[int]) -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	var fresh: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in swords():
		if not known_ids.has(entry.item_id):
			fresh.append(entry)
	return fresh


## `[nível, pontos]` de `forging` do jogador (lido pela ponte) e o que a `SkillRule` dá depois de `uses` usos da espada (a conta à mão).
func skill() -> Array:
	var reply: BridgePlayerCraftingReplies.CraftSkillReply = bridge().peek_craft_skill(player)
	return [reply.level, reply.points]


func expected_skill(uses: int) -> Array:
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, FORGE_DIFFICULTY)
		level = outcome.level
		points = outcome.points
	return [level, points]


## Leva a `forging` ao nível `level` por usos da habilidade (nível de teste por dado). Devolve os usos gastos.
func level_to(level: int) -> int:
	var uses: int = 0
	while int(skill()[0]) < level and uses < MAX_LEVEL_USES:
		var used: SkillUseResult = character().request_use_skill(player, SKILL, LEVEL_DIFFICULTY)
		if not used.result.ok:
			problems.append(used.result.message)
			break
		uses += 1
	return uses


func start_forge() -> BridgePlayerCraftingReplies.StartCraftReply:
	return bridge().request_start_craft(player, RECIPE)


func finish_forge() -> BridgePlayerCraftingReplies.FinishCraftReply:
	return bridge().request_finish_craft(player)


func session() -> BridgePlayerCraftingReplies.CraftViewReply:
	return bridge().peek_craft(player)


## Parte, deixa o relógio chegar ao fim e conclui (o jogador já está junto da oficina e com o metal): devolve a resposta da conclusão.
func forge() -> BridgePlayerCraftingReplies.FinishCraftReply:
	var started: BridgePlayerCraftingReplies.StartCraftReply = start_forge()
	if not started.result.ok:
		return BridgePlayerCraftingReplies.FinishCraftReply.new(started.result)
	advance_to(started.ends_minute)
	return finish_forge()


## Os bens destruídos por bem e por motivo, lidos do save da economia, e o total do metal destruído com o motivo `forged`.
func goods_destroyed() -> Dictionary:
	return economy().serialize().get("goods", {}).get("destroyed", {})


func forged_total() -> int:
	return int(goods_destroyed().get(METAL, {}).get("forged", 0))


## Os totais do dinheiro por motivo no `Ledger`: `motivo -> [movido, criado, destruído]`.
func money_by_reason() -> Dictionary:
	var rows: Dictionary = {}
	for row: Dictionary in economy()._state.ledger.totals_rows():
		rows[row["reason"]] = [int(row["moved"]), int(row["created"]), int(row["destroyed"])]
	return rows


## O capital de teste: cria `amount` moedas na conta do jogador (motivo `game_start`) e soma em `topped_up`.
func top_up(amount: int) -> Result:
	var minted: Result = economy()._state.ledger.mint(player, amount, Ledger.REASON_GAME_START)
	if minted.ok:
		topped_up += amount
	return minted


## Assina o `GoodsForged` do mundo ATUAL (um load troca o barramento: assine de novo) e devolve a lista que enche.
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	host.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen


func world_hash() -> String:
	return host.runner.world.state_hash()


## O estado serializado dos módulos que o ciclo mexe (economia, personagem, NPCs), para comparar duas rodadas.
func serialized() -> Dictionary:
	return {"economy": economy().serialize(), "character": character().serialize(), "npc": host.npc.serialize()}
