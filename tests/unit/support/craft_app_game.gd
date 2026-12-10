class_name CraftAppGame
extends RefCounted
## O JOGO REAL DO APLICATIVO para os testes integrados da LW-148 T7 (docs/modules/economy.md, 18.11; docs/modules/app.md, A7): o `GameAppNode.start_default_game` de verdade (dados reais de `data/`, a população de NPCs, a forja ligada pelo `GameModules.register`), o jogador criado e a conta aberta PELA PONTE, e o F5 e o F9 pelo MESMO serviço do jogo (`GameAppNode.quick_save` e `quick_load`, o `DevQuickSave` numa pasta de teste), SEM janela e sem corpo.
## O que o teste LÊ vem da PONTE do app (`peek_*` do `SimBridge`) ou dos acessos `economy()`, `character()` e `runner()`, porque um load troca a ponte e todos os módulos. A diferença para o `CraftGame` da T5b1 (sem NPCs e sem ponte) é só esta: aqui o jogo é o do app. As falhas forçadas reaproveitam os invólucros dele (`CraftGame.FlakyPort` e `CraftRig.RefusingStore`); nenhum código de produção muda.

const WORLD_DIR: String = "res://data/world"
const SETTLEMENT: String = "test_settlement_a"
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
## O que o `validate` do núcleo diz entre um comando e o próximo passo (os eventos que o comando publicou ainda não foram entregues): é o normal, não uma falha.
const PENDING_EVENTS: String = "eventos pendentes"
const MARKET_PLACE_ID: String = "a_market_01"
const WORKSHOP_POI: String = "poi_workshop_a"
const RECIPE: String = "forge_sword"
const LOCKED_RECIPE: String = "forge_armor_light"
const ITEM: String = "item_sword"
const METAL: String = "metal"
const SKILL: String = "forging"
## Os números de `forge_recipes.json` para a espada: 2 de metal, 20 minutos, dificuldade 20, qualidade 30 (patamar Aprendiz, bônus 0: "common").
const QUANTITY: int = 2
const MINUTES: int = 20
const DIFFICULTY: int = 20
const QUALITY: int = 30
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0

var host: SimulationHostNode
var app: GameAppNode
var player: int = IdGenerator.NO_ID
var workshop: Vector3 = Vector3.ZERO
var market_position: Vector3 = Vector3.ZERO
var forging: SkillDef
var directory: DirAccess
## O que deu errado ao montar (vazio = montou).
var problems: Array[String] = []
## Os passos que deixaram evento na fila (vazio = a fila ficou vazia depois de cada `wait`); o `broken()` os acusa.
var undelivered: Array[String] = []


## Monta o jogo real num mundo NOVO, com a pasta de salvamento de teste própria. O jogador ainda não existe (`open_player` o cria).
static func mount(label: String = "lw148t7") -> CraftAppGame:
	var game: CraftAppGame = CraftAppGame.new()
	game._build(label)
	return game


func _build(label: String) -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	if not loaded.result.ok:
		problems.append(loaded.result.message)
		return
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, loaded.terrain)
	if not settlements.result.ok:
		problems.append(settlements.result.message)
		return
	for place: Place in settlements.places:
		if place.id == MARKET_PLACE_ID:
			market_position = place.position
	var character_setup: CharacterSetup = CharacterSetup.from_dir()
	if not character_setup.result.ok:
		problems.append(character_setup.result.message)
		return
	for def: SkillDef in character_setup.skills.skills:
		if def.id == SKILL:
			forging = def
	directory = DirAccess.create_temp(label)
	_open_app()
	for point: PointOfInterest in host.interaction.peek_points():
		if point.id == WORKSHOP_POI:
			workshop = point.position


## O host e o app NOVOS, o jogo novo padrão do app e a pasta de teste do F5 e do F9.
func _open_app() -> void:
	host = SimulationHostNode.new()
	app = GameAppNode.new()
	app.bind_host(host)
	app.dev_save_directory = directory.get_current_dir()
	app.start_default_game(host)


## O jogador pela ponte (nascer e abrir a conta), como o corpo faz num jogo novo.
func open_player() -> void:
	var spawned: BridgeReplies.SpawnCharacterReply = bridge().request_spawn_character()
	if not spawned.result.ok:
		problems.append(spawned.result.message)
		return
	player = spawned.actor_id
	var opened: Result = bridge().request_open_player_account(player)
	if not opened.ok:
		problems.append(opened.message)


## Fecha o mundo atual e solta os nós; apaga a pasta de teste.
func release() -> void:
	_close_world()
	if directory == null:
		return
	for file_name: String in directory.get_files():
		directory.remove(file_name)
	DirAccess.remove_absolute(directory.get_current_dir())
	directory = null


func _close_world() -> void:
	if app != null:
		app.free()
		app = null
	if host == null:
		return
	if host.runner != null:
		host.runner.finish()
	host.free()
	host = null


## FECHA o jogo e abre outro do zero (processo novo), sobre a MESMA pasta de teste, e carrega nele o F9. Devolve o resultado do carregamento.
func reopen() -> Result:
	_close_world()
	_open_app()
	return app.quick_load()


func bridge() -> SimBridge:
	return app.peek_bridge()


func economy() -> EconomyModule:
	return host.economy


func character() -> CharacterModule:
	return host.character


func runner() -> SimulationRunner:
	return host.runner


func minute() -> int:
	return host.runner.world.context.clock.total_minutes()


## Passa `minutes` minutos pelo relógio do jogo (um passo por minuto, com o despacho dos eventos). Depois do passo a fila de eventos TEM de estar vazia: um evento que ficou nela (nunca entregue) é anotado em `undelivered` e o `broken()` o acusa daí em diante.
func wait(minutes: int) -> void:
	host.runner.run_steps(minutes)
	if host.runner.peek_capture_block() == SimulationRunner.BLOCK_EVENTS_PENDING:
		undelivered.append("minuto %d: ficou evento na fila depois do passo" % minute())


func advance_to(target_minute: int) -> void:
	if target_minute > minute():
		wait(target_minute - minute())


## Os minutos que faltam para a sessão de fabricação acabar (0 sem sessão).
func remaining() -> int:
	return session().remaining_minutes


## Despacha o que um comando acabou de publicar: o jogo só pode ser salvo com a fila de eventos vazia, e só um passo a esvazia. Anda UM minuto se (e só se) preciso; devolve os minutos andados.
func settle() -> int:
	if host.runner.peek_capture_block() != SimulationRunner.BLOCK_EVENTS_PENDING:
		return 0
	wait(1)
	return 1


func move_to(point: Vector3) -> Result:
	return bridge().request_report_position(player, point, 0.0)


func go_market() -> Result:
	return move_to(market_position)


## A `offset_m` metros da oficina (negativo = para trás; o padrão é junto dela).
func go_workshop(offset_m: float = -BESIDE_M) -> Result:
	return move_to(workshop + Vector3(offset_m, 0.0, 0.0))


func go_far() -> Result:
	return go_workshop(-FAR_M)


func market_id() -> int:
	return economy().peek_market_of(SETTLEMENT).market_id


## O dinheiro do jogador (lido PELA PONTE).
func funds() -> int:
	return bridge().peek_player_economy(player).funds


func market_funds() -> int:
	return economy().peek_balance(market_id()).balance


## O que o jogador tem de `good_id` na economia (lido PELA PONTE).
func held(good_id: String = METAL) -> int:
	for row: Dictionary in bridge().peek_player_economy(player).goods:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


func items() -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	return bridge().peek_player_items(player).items


func swords() -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	var found: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in items():
		if entry.def_id == ITEM:
			found.append(entry)
	return found


func item_ids() -> Array[int]:
	var ids: Array[int] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in items():
		ids.append(entry.item_id)
	return ids


## As espadas que NÃO estão em `known_ids` (as fabricadas depois).
func new_swords(known_ids: Array[int]) -> Array[BridgePlayerItemsReplies.PlayerItemEntry]:
	var fresh: Array[BridgePlayerItemsReplies.PlayerItemEntry] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in swords():
		if not known_ids.has(entry.item_id):
			fresh.append(entry)
	return fresh


## `[nível, pontos]` de `forging` do jogador (lido pela ponte), e o que a `SkillRule` dá depois de `uses` usos da espada (a conta à mão).
func skill() -> Array:
	var reply: BridgePlayerCraftingReplies.CraftSkillReply = bridge().peek_craft_skill(player)
	return [reply.level, reply.points]


func expected_skill(uses: int) -> Array:
	var level: int = 0
	var points: int = 0
	for _use: int in uses:
		var outcome: SkillRule.Outcome = SkillRule.apply_use(forging, level, points, DIFFICULTY)
		level = outcome.level
		points = outcome.points
	return [level, points]


func session() -> BridgePlayerCraftingReplies.CraftViewReply:
	return bridge().peek_craft(player)


func recipe_entry(recipe_id: String = RECIPE) -> BridgePlayerCraftingReplies.RecipeEntry:
	for entry: BridgePlayerCraftingReplies.RecipeEntry in bridge().peek_recipes(player).recipes:
		if entry.recipe_id == recipe_id:
			return entry
	return null


## Compra `quantity` de `good_id` do mercado A PELA PONTE (o jogador tem de estar junto dele: `go_market`).
func buy(quantity: int, good_id: String = METAL) -> BridgePlayerEconomyReplies.PlayerTradeReply:
	return bridge().request_trade(player, market_id(), good_id, quantity, BridgePlayerEconomyReplies.SIDE_BUY)


## Move `quantity` de `good_id` do ESTOQUE de UM mercado para a mochila (a economia, sem dinheiro: o mesmo que o `CraftGame` e o teste da coleta fazem). Tenta o A, depois o B e o C: o primeiro que cobre a quantidade INTEIRA (a transferência é tudo ou nada); sem nenhum, devolve a última recusa.
func give(quantity: int, good_id: String = METAL) -> Result:
	var refusal: Result = Result.failure("CRAFT_APP_GAME_NO_MARKET", "CraftAppGame.give: nenhum mercado tem %d de '%s'." % [quantity, good_id])
	for settlement: String in SETTLEMENTS:
		var moved: Result = economy().request_transfer_goods(economy().peek_market_of(settlement).market_id, player, good_id, quantity)
		if moved.ok:
			return moved
		refusal = moved
	return refusal


func start(recipe_id: String = RECIPE) -> BridgePlayerCraftingReplies.StartCraftReply:
	return bridge().request_start_craft(player, recipe_id)


func finish() -> BridgePlayerCraftingReplies.FinishCraftReply:
	return bridge().request_finish_craft(player)


## Parte, deixa o relógio chegar ao fim e conclui (o jogador já está junto da oficina e com o material): devolve a resposta do `finish`. Não confere nada: o teste confere.
func run_cycle() -> BridgePlayerCraftingReplies.FinishCraftReply:
	var started: BridgePlayerCraftingReplies.StartCraftReply = start()
	if not started.result.ok:
		return BridgePlayerCraftingReplies.FinishCraftReply.new(started.result)
	advance_to(started.ends_minute)
	return finish()


## O total do metal destruído com o motivo `forged`, lido do save da economia.
func forged_total() -> int:
	var destroyed: Dictionary = economy().serialize().get("goods", {}).get("destroyed", {})
	return int(destroyed.get(METAL, {}).get("forged", 0))


## O que NÃO fecha agora (vazio = tudo fecha): os passos que deixaram evento na fila (`undelivered`), a conservação do dinheiro, a dos bens e o `validate` do mundo inteiro. A linha "eventos pendentes" do `validate` só é ignorada porque cada `wait` já provou que a fila ficou vazia depois do passo: o que está na fila agora só pode ter vindo de um comando dado depois dele.
func broken() -> Array[String]:
	var found: Array[String] = []
	found.append_array(undelivered)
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


## Assina o `GoodsForged` do mundo ATUAL (um load troca o barramento: assine de novo) e devolve a lista que enche; os eventos só chegam depois de `wait`.
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	host.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen


## Tudo o que o F9 precisa devolver, lido pela ponte e pelos módulos ATUAIS: o ator, a posição, o dinheiro, o metal, os itens, a habilidade, a sessão e o relógio.
func snapshot() -> Dictionary:
	var stored: BridgeReplies.CharacterReply = bridge().peek_character(player)
	var view: BridgePlayerCraftingReplies.CraftViewReply = session()
	return {
		"actor_ids": character().peek_actor_ids(),
		"position": stored.position,
		"funds": funds(),
		"goods": bridge().peek_player_economy(player).goods,
		"item_ids": item_ids(),
		"skill": skill(),
		"session": [view.active, view.recipe_id, view.started_minute, view.ends_minute],
		"minute": minute(),
	}


## O F5 e o F9 do jogo (o `quick_save` e o `quick_load` do app). Quem chama despacha a fila antes (`settle`).
func f5() -> Result:
	return app.quick_save()


func f9() -> Result:
	return app.quick_load()


## A tecla (F5 ou F9) como o app a recebe: devolve se o app a consumiu; o aviso na tela vem de `notice`.
func press(action: StringName) -> bool:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return app.handle_dev_key(event, true)


func notice() -> Dictionary:
	return app.take_dev_notice()


func store() -> SaveStore:
	return SaveStore.new(directory.get_current_dir(), JsonSaveCodec.new())


## Os bytes do arquivo principal do slot do F5 e a lista de arquivos da pasta (para provar que um F5 recusado não escreve nada).
func main_file_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(store().final_path(DevQuickSave.DEV_SLOT))


func saved_files() -> PackedStringArray:
	return directory.get_files()


## Liga a porta REAL com a falha forçada no `undo_deliver` (a dupla falha, junto com `arm_store`).
func flaky_port() -> CraftGame.FlakyPort:
	var port: CraftGame.FlakyPort = CraftGame.FlakyPort.new(character())
	economy().set_forge_delivery_port(port)
	return port


## Troca o estoque do módulo por uma cópia que recusa a destruição quando `refuse` liga (o duplo do `CraftRig`).
func arm_store() -> CraftRig.RefusingStore:
	var live: EconomyState = economy()._state
	var armed: CraftRig.RefusingStore = CraftRig.RefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	if not armed.load_from(live.goods.serialize()).ok:
		problems.append("CraftAppGame.arm_store: o estoque duplo não carregou a cópia.")
	live.goods = armed
	return armed
