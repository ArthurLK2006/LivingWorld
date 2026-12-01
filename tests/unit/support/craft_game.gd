class_name CraftGame
extends RefCounted
## O JOGO REAL da forja para os testes da LW-148 T5b1 (docs/modules/economy.md, 18.11; docs/modules/app.md, A7): os dados reais de `data/` (a receita `forge_sword`, os patamares, `forgeable_goods.json`), o `SimulationHostNode` e o `GameModules.register` de verdade, SEM janela e SEM a ponte, e o jogador com conta na economia e metal na mochila. O `load` é o do host (`SimulationHostNode.load_game`): runner e módulos NOVOS montados pelo mesmo `register`, como o jogo faz.
## Os módulos vêm SEMPRE dos acessos `economy()`, `character()` e `runner()`, porque um load troca todos. Sem população de NPCs (como os testes vizinhos da coleta): a forja só mexe no jogador. As falhas forçadas usam invólucros de teste no estoque e na porta, como o `CraftRig` da T2b (nenhum código de produção muda).

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1481
const START_MINUTE: int = 1000
const SETTLEMENT: String = "test_settlement_a"
const RECIPE: String = "forge_sword"
const ITEM: String = "item_sword"
const METAL: String = "metal"
const SKILL: String = "forging"
## Os números de `forge_recipes.json` para a espada: 3 de metal, 20 minutos, dificuldade 20, qualidade 30 (patamar Aprendiz, bônus 0: "common").
const QUANTITY: int = 3
const MINUTES: int = 20
const DIFFICULTY: int = 20
const QUALITY: int = 30
const QUALITY_TIER: String = "common"
## Metal na mochila ao montar: dois ciclos (6 x peso 5 = 30 de 60).
const HELD: int = 6
const UNDO_REFUSED: String = "CRAFT_GAME_UNDO_REFUSED"

var host: SimulationHostNode
var terrain: TerrainData
var character_setup: CharacterSetup
var economy_setup: EconomySetup
var world_setup: WorldSetup
var player: int = IdGenerator.NO_ID
var forging: SkillDef
## O que deu errado ao montar (vazio = montou).
var problems: Array[String] = []


## A porta REAL (o adaptador do `app`, com o `character` do jogo) com UMA falha forçada de teste: delega tudo, anota as chamadas e, ligada `fail_undo`, recusa o `undo_deliver` SEM tocar o `character` (a dupla falha).
class FlakyPort:
	extends ForgeDeliveryPort

	var inner: ForgeDeliveryAdapter
	var fail_undo: bool = false
	var calls: Array[String] = []

	func _init(character: CharacterModule) -> void:
		inner = ForgeDeliveryAdapter.new(character)

	func can_deliver(owner_id: int, item_def_id: String, goods_weight_after: int) -> Result:
		calls.append("can_deliver")
		return inner.can_deliver(owner_id, item_def_id, goods_weight_after)

	func deliver(owner_id: int, item_def_id: String) -> ForgeDeliveryPort.DeliverResult:
		calls.append("deliver")
		return inner.deliver(owner_id, item_def_id)

	func undo_deliver(owner_id: int, item_id: int) -> Result:
		calls.append("undo_deliver")
		if fail_undo:
			return Result.failure(CraftGame.UNDO_REFUSED, "FlakyPort.undo_deliver: recusa de propósito (teste).")
		return inner.undo_deliver(owner_id, item_id)

	func record_use(owner_id: int, item_def_id: String) -> Result:
		calls.append("record_use")
		return inner.record_use(owner_id, item_def_id)


## Monta o jogo no minuto 1000: o jogador nasce no `character`, abre a conta na economia sob o MESMO id e recebe `held_metal` de metal do estoque do mercado A (`request_transfer_goods`, a mesma chamada que o teste da coleta usa para a ferramenta).
static func mount(held_metal: int = HELD) -> CraftGame:
	var game: CraftGame = CraftGame.new()
	game._build(held_metal)
	return game


func _build(held_metal: int) -> void:
	var loaded_terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	if not loaded_terrain.result.ok:
		problems.append(loaded_terrain.result.message)
		return
	terrain = loaded_terrain.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain)
	if not settlements.result.ok:
		problems.append(settlements.result.message)
		return
	world_setup = WorldSetup.from_dir(WORLD_DIR, settlements.settlements, true)
	character_setup = CharacterSetup.from_dir()
	economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	for setup_result: Result in [world_setup.result, character_setup.result, economy_setup.result]:
		if not setup_result.ok:
			problems.append(setup_result.message)
	if not problems.is_empty():
		return
	for def: SkillDef in character_setup.skills.skills:
		if def.id == SKILL:
			forging = def
	host = SimulationHostNode.new()
	host.start_new_game(SEED, terrain, [], null, START_MINUTE, economy_setup, world_setup, character_setup)
	var spawned: SpawnResult = character().request_spawn()
	if not spawned.result.ok:
		problems.append(spawned.result.message)
		return
	player = spawned.actor_id
	var opened: Result = economy().request_open_owner(player, ContractTemplateLoader.KIND_PLAYER)
	if not opened.ok:
		problems.append(opened.message)
		return
	var moved: Result = economy().request_transfer_goods(economy().peek_market_of(SETTLEMENT).market_id, player, METAL, held_metal)
	if not moved.ok:
		problems.append(moved.message)


## Encerra o mundo atual e solta o nó do host.
func release() -> void:
	if host == null:
		return
	if host.runner != null:
		host.runner.finish()
	host.free()
	host = null


func economy() -> EconomyModule:
	return host.economy


func character() -> CharacterModule:
	return host.character


func runner() -> SimulationRunner:
	return host.runner


func state() -> EconomyState:
	return economy()._state


func minute() -> int:
	return host.runner.world.context.clock.total_minutes()


## O plano da espada que a ponte (T5b2) passará à economia, lido do `character`.
func plan() -> CraftPlanQuery:
	return character().peek_craft_plan(player, RECIPE)


func start() -> ActivityReplies.ActivityResult:
	var craft: CraftPlanQuery = plan()
	return economy().request_start_craft(player, RECIPE, craft.good_id, craft.quantity, craft.item_def_id, craft.duration_minutes)


func finish() -> ActivityReplies.CraftResult:
	return economy().request_finish_craft(player)


## Passa `minutes` minutos pelo relógio do jogo (um passo por minuto, com o despacho dos eventos).
func wait(minutes: int) -> void:
	host.runner.run_steps(minutes)


func session() -> ActivityReplies.ActivityQuery:
	return economy().peek_activity(player)


## As espadas na mochila do `character`, e todas as instâncias (os ids).
func swords() -> Array[ItemView]:
	var found: Array[ItemView] = []
	for view: ItemView in character().peek_inventory(player).items:
		if view.def_id == ITEM:
			found.append(view)
	return found


func item_ids() -> Array[int]:
	var ids: Array[int] = []
	for view: ItemView in character().peek_inventory(player).items:
		ids.append(view.item_id)
	return ids


func held(good_id: String = METAL) -> int:
	for row: Dictionary in economy().peek_inventory(player).rows:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


## O total do metal destruído com o motivo `forged`, lido do save da economia.
func forged_total() -> int:
	var destroyed: Dictionary = economy().serialize().get("goods", {}).get("destroyed", {})
	return int(destroyed.get(METAL, {}).get("forged", 0))


## `[nível, pontos]` de `forging` do jogador, e o que a `SkillRule` dá depois de `uses` usos da espada (a conta à mão).
func skill() -> Array:
	var query: SkillQuery = character().peek_skill(player, SKILL)
	return [query.level, query.points]


func expected_skill(uses: int) -> Array:
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, DIFFICULTY)
		level = outcome.level
		points = outcome.points
	return [level, points]


## Os bens e o dinheiro fecham (a conservação da economia).
func conserved() -> bool:
	return economy().peek_goods_conservation().ok and economy().peek_conservation().ok


func world_problems() -> Array[String]:
	return host.runner.world.validate()


## Assina o `GoodsForged` do mundo ATUAL (um load troca o barramento: assine de novo) e devolve a lista que enche; os eventos só chegam depois de `wait`.
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	host.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen


## O save do jogo (o do runner) e o load REAL dele: runner e módulos NOVOS pelo mesmo `GameModules.register`. O mundo atual só sai se o novo carregar.
func capture() -> Dictionary:
	return host.runner.capture_game()


func reload(payload: Dictionary) -> Result:
	return host.load_game(payload, terrain, [], null, economy_setup, world_setup, character_setup)


## Liga a porta com falha forçada (o adaptador real por dentro) no lugar da porta do `register`.
func flaky_port() -> FlakyPort:
	var port: FlakyPort = FlakyPort.new(character())
	economy().set_forge_delivery_port(port)
	return port


## Troca o estoque do módulo por uma cópia que recusa a destruição quando `refuse` liga (o duplo do `CraftRig`).
func arm_store() -> CraftRig.RefusingStore:
	var live: EconomyState = state()
	var armed: CraftRig.RefusingStore = CraftRig.RefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	if not armed.load_from(live.goods.serialize()).ok:
		problems.append("CraftGame.arm_store: o estoque duplo não carregou a cópia.")
	live.goods = armed
	return armed
