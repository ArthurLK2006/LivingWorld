class_name CraftGoodsGame
extends RefCounted
## O JOGO REAL com a PONTE para os testes da fabricação com SAÍDA EM BEM (E3-1 / S2b; contrato 18.14, R15 a R19; docs/modules/economy.md, 18.11): os dados reais de `data/` (mundo, economia e personagem), o `SimulationHostNode` e o `GameModules.register` de verdade, a `SimBridge` por cima, SEM janela e sem população de NPCs (a forja só mexe no jogador). O `CharacterModule` é o REAL; não há receita de bem nos dados reais, então a de teste (`INGOT`: 2 de minério viram 3 de metal, 9 minutos, dificuldade 20) entra EM MEMÓRIA nos catálogos lidos ANTES de os módulos nascerem (o `forge.recipes` do `CharacterSetup` refeito por `ForgeRecipeLoader.from_tables`, as três receitas reais mais a de bem) e o `ore` entra na lista de `forgeable_goods` do tipo `player`.
## O que o teste LÊ vem da PONTE (`peek_*`) ou dos acessos `economy()` e `character()`. Nenhum código de produção muda.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1481
const START_MINUTE: int = 1000
const WORKSHOP_POI: String = "poi_workshop_a"
const SKILL: String = "forging"
const ORE: String = "ore"
const METAL: String = "metal"
const SWORD_RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const SWORD_MINUTES: int = 18
const SWORD_QUANTITY: int = 3
const INGOT: String = "forge_ingot"
const INGOT_INPUT: int = 2
const INGOT_OUTPUT: int = 3
const INGOT_MINUTES: int = 9
const INGOT_DIFFICULTY: int = 20
const BESIDE_M: float = 2.0
## O que o `validate` do núcleo diz entre um comando e o próximo passo (os eventos que o comando publicou ainda não foram entregues): é o normal, não uma falha.
const PENDING_EVENTS: String = "eventos pendentes"

var host: SimulationHostNode
var bridge: SimBridge
var player: int = IdGenerator.NO_ID
var workshop: Vector3 = Vector3.ZERO
var forging: SkillDef
## O que deu errado ao montar (vazio = montou).
var problems: Array[String] = []


## Monta o jogo no minuto 1000: o jogador nasce e abre a conta PELA PONTE e recebe `held_ore` de minério na mochila (motivo `game_start`: só o cenário do teste).
static func mount(held_ore: int = 4) -> CraftGoodsGame:
	var game: CraftGoodsGame = CraftGoodsGame.new()
	game._build(held_ore)
	return game


func _build(held_ore: int) -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	if not terrain.result.ok:
		problems.append(terrain.result.message)
		return
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, terrain.terrain)
	if not settlements.result.ok:
		problems.append(settlements.result.message)
		return
	var points: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(WORLD_DIR, terrain.terrain)
	var world_setup: WorldSetup = WorldSetup.from_dir(WORLD_DIR, settlements.settlements, true)
	var character_setup: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, settlements.places)
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	for setup_result: Result in [points.result, world_setup.result, character_setup.result, economy_setup.result]:
		if not setup_result.ok:
			problems.append(setup_result.message)
	if not problems.is_empty():
		return
	_inject(character_setup, economy_setup)
	if not problems.is_empty():
		return
	for def: SkillDef in character_setup.skills.skills:
		if def.id == SKILL:
			forging = def
	host = SimulationHostNode.new()
	host.start_new_game(SEED, terrain.terrain, points.points, null, START_MINUTE, economy_setup, world_setup, character_setup)
	# Sem o `npc` na ponte: o relato de posição só guardaria o foco do LOD, que aqui não importa (e sem população o LOD nem tem parâmetros). O resto do relato (guardar a posição, cancelar a sessão que saiu do alcance) é o de sempre.
	bridge = SimBridge.new(host, terrain.terrain, settlements.places, null)
	for point: PointOfInterest in host.interaction.peek_points():
		if point.id == WORKSHOP_POI:
			workshop = point.position
	var spawned: BridgeReplies.SpawnCharacterReply = bridge.request_spawn_character()
	if not spawned.result.ok:
		problems.append(spawned.result.message)
		return
	player = spawned.actor_id
	var opened: Result = bridge.request_open_player_account(player)
	if not opened.ok:
		problems.append(opened.message)
		return
	give(ORE, held_ore)


## A receita de BEM (as três reais mais `INGOT`) e o minério forjável pelo jogador, EM MEMÓRIA, antes de os módulos nascerem.
func _inject(character_setup: CharacterSetup, economy_setup: EconomySetup) -> void:
	var rows: Array[Dictionary] = []
	for recipe: ForgeRecipeDef in character_setup.forge.recipes.recipes:
		rows.append(recipe.to_record())
	rows.append({"id": INGOT, "good_id": ORE, "quantity": INGOT_INPUT, "output_good_id": METAL, "output_quantity": INGOT_OUTPUT, "station_kind": "workshop", "duration_minutes": INGOT_MINUTES, "difficulty": INGOT_DIFFICULTY, "milestone_tier": "apprentice", "instructor_occupation_id": "", "instructor_price": 0})
	var tables: Dictionary[String, Array] = {}
	tables[ForgeRecipeLoader.RECIPES_TABLE] = rows
	var injected: ForgeRecipeLoader.LoadResult = ForgeRecipeLoader.from_tables(tables, CharacterSetup.DEFAULT_DIR)
	if not injected.result.ok:
		problems.append(injected.result.message)
		return
	character_setup.forge.recipes = injected
	economy_setup.definitions.forgeable_goods.append(ForgeableGoodDef.new("forge_ore__player", ORE, "player"))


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


func state() -> EconomyState:
	return host.economy._state


func minute() -> int:
	return host.runner.world.context.clock.total_minutes()


## Passa `minutes` minutos pelo relógio do jogo (um passo por minuto, com o despacho dos eventos).
func wait(minutes: int) -> void:
	host.runner.run_steps(minutes)


## Cria `units` do bem na mochila do jogador (motivo `game_start`: só o cenário do teste).
func give(good_id: String, units: int) -> void:
	if not state().goods.create(player, good_id, units, GoodsStore.REASON_GAME_START).ok:
		problems.append("CraftGoodsGame: %d de '%s' não couberam na mochila do jogador." % [units, good_id])


## O jogador junto da oficina (o relato de posição que a tela faz).
func go_workshop() -> Result:
	return bridge.request_report_position(player, workshop + Vector3(-BESIDE_M, 0.0, 0.0), 0.0)


## O que o jogador tem de `good_id` na economia (lido PELA PONTE).
func held(good_id: String) -> int:
	for row: Dictionary in bridge.peek_player_economy(player).goods:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


func funds() -> int:
	return bridge.peek_player_economy(player).funds


func item_ids() -> Array[int]:
	var ids: Array[int] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in bridge.peek_player_items(player).items:
		ids.append(entry.item_id)
	return ids


## `[nível, pontos]` de `forging` do jogador (lido pela ponte), e o que a `SkillRule` dá depois de `uses` usos de uma receita de dificuldade `difficulty` (a conta à mão).
func skill() -> Array:
	var reply: BridgePlayerCraftingReplies.CraftSkillReply = bridge.peek_craft_skill(player)
	return [reply.level, reply.points]


func expected_skill(uses: int, difficulty: int = INGOT_DIFFICULTY) -> Array:
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, difficulty)
		level = outcome.level
		points = outcome.points
	return [level, points]


func session() -> BridgePlayerCraftingReplies.CraftViewReply:
	return bridge.peek_craft(player)


func recipe_entry(recipe_id: String) -> BridgePlayerCraftingReplies.RecipeEntry:
	for entry: BridgePlayerCraftingReplies.RecipeEntry in bridge.peek_recipes(player).recipes:
		if entry.recipe_id == recipe_id:
			return entry
	return null


func start(recipe_id: String) -> BridgePlayerCraftingReplies.StartCraftReply:
	return bridge.request_start_craft(player, recipe_id)


func finish() -> BridgePlayerCraftingReplies.FinishCraftReply:
	return bridge.request_finish_craft(player)


## O total do bem destruído (`destroyed`) ou criado (`created`) com o motivo, lido do save da economia.
func ledger_total(side: String, good_id: String, reason: String) -> int:
	var goods: Dictionary = economy().serialize().get("goods", {})
	var by_good: Dictionary = goods.get(side, {})
	var by_reason: Dictionary = by_good.get(good_id, {})
	return int(by_reason.get(reason, 0))


## O que NÃO fecha agora (vazio = tudo fecha): a conservação do dinheiro, a dos bens e o `validate` do mundo inteiro (sem a linha dos eventos pendentes).
func broken() -> Array[String]:
	var found: Array[String] = []
	var money: EconomyReplies.ConservationQuery = economy().peek_conservation()
	if not money.ok:
		found.append("dinheiro: soma %d, criado %d, destruído %d" % [money.sum, money.created, money.destroyed])
	var goods: EconomyReplies.GoodsConservationQuery = economy().peek_goods_conservation()
	if not goods.ok:
		found.append("bens: %s" % [goods.rows])
	for problem: String in host.runner.world.validate():
		if not problem.contains(PENDING_EVENTS):
			found.append("validate: " + problem)
	return found


## Assina o `GoodsForged` do mundo e devolve a lista que enche; os eventos só chegam depois de `wait`.
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	host.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen
