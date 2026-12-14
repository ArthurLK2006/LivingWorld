class_name SaleAppGame
extends RefCounted
## O JOGO REAL DO APLICATIVO para os testes integrados da LW-148c C5-T4 (docs/modules/economy.md, 18.12; docs/modules/app.md, A7): o `GameAppNode.start_default_game` de verdade (dados reais de `data/`, a população de NPCs, a forja e a venda ligadas pelo `GameModules.register`), o jogador criado e a conta aberta PELA PONTE, e o F5 e o F9 pelo MESMO serviço do jogo (`GameAppNode.quick_save` e `quick_load`, o `DevQuickSave` numa pasta de teste), SEM janela e sem corpo.
## O que o teste LÊ vem da PONTE do app (`peek_*` do `SimBridge`) ou dos acessos `economy()`, `character()` e `runner()`, porque um load troca a ponte e todos os módulos. As falhas forçadas usam invólucros de teste (o adaptador real com o `take` recusado: `FlakyAdapter`; o `Ledger` que recusa o estorno: `SaleRig.RefusingLedger`; e, para a falha da FABRICAÇÃO, `CraftGame.FlakyPort` e `CraftRig.RefusingStore`); nenhum código de produção muda.

const WORLD_DIR: String = "res://data/world"
const SETTLEMENT: String = "test_settlement_a"
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
## O que o `validate` do núcleo diz entre um comando e o próximo passo (os eventos que o comando publicou ainda não foram entregues): é o normal, não uma falha.
const PENDING_EVENTS: String = "eventos pendentes"
const MARKET_PLACE_ID: String = "a_market_01"
const WORKSHOP_POI: String = "poi_workshop_a"
const RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"
const METAL: String = "metal"
## Os números dos dados reais: a espada vale 100 de base; Comum (qualidade 30) 100%, Bem-feito (50) 200%; o mercado paga 5000 bp (metade).
const QUALITY_COMMON: int = 30
const QUALITY_WELL_MADE: int = 50
const VALUE_COMMON: int = 100
const VALUE_WELL_MADE: int = 200
const PAID_COMMON: int = 50
const PAID_WELL_MADE: int = 100
const CRAFT_METAL: int = 2
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const REFUSED: String = "SALE_APP_GAME_TAKE_REFUSED"

var host: SimulationHostNode
var app: GameAppNode
var player: int = IdGenerator.NO_ID
var workshop: Vector3 = Vector3.ZERO
var market_position: Vector3 = Vector3.ZERO
var directory: DirAccess
## O que deu errado ao montar (vazio = montou).
var problems: Array[String] = []


## O adaptador REAL da venda que ANOTA cada chamada da porta (`can_take` e `take`) e, ligado `fail_take`, RECUSA a retirada ANTES de chamar o `character` (a peça não sai): é a porta que falha do contrato.
class FlakyAdapter:
	extends ItemSaleAdapter

	var calls: Array[String] = []
	var fail_take: bool = false

	func _init(module: CharacterModule) -> void:
		super(module)

	func can_take(owner_id: int, item_id: int) -> ItemSalePort.CanTakeResult:
		calls.append("can_take")
		return super(owner_id, item_id)

	func take(owner_id: int, market_id: int, item_id: int) -> Result:
		calls.append("take")
		if fail_take:
			return Result.failure(SaleAppGame.REFUSED, "FlakyAdapter.take: retirada recusada de propósito (duplo de teste).")
		return super(owner_id, market_id, item_id)


## Monta o jogo real num mundo NOVO, com a pasta de salvamento de teste própria. O jogador ainda não existe (`open_player` o cria).
static func mount(label: String = "lw148ct4") -> SaleAppGame:
	var game: SaleAppGame = SaleAppGame.new()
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


## Passa `minutes` minutos pelo relógio do jogo (um passo por minuto, com o despacho dos eventos).
func wait(minutes: int) -> void:
	host.runner.run_steps(minutes)


func advance_to(target_minute: int) -> void:
	if target_minute > minute():
		wait(target_minute - minute())


## Despacha o que um comando acabou de publicar: o jogo só pode ser salvo com a fila de eventos vazia, e só um passo a esvazia. Anda UM minuto se (e só se) preciso; devolve os minutos andados.
func settle() -> int:
	if host.runner.peek_capture_block() != SimulationRunner.BLOCK_EVENTS_PENDING:
		return 0
	wait(1)
	return 1


func move_to(point: Vector3) -> Result:
	return bridge().request_report_position(player, point, 0.0)


## Junto do mercado `a_market_01` (o alcance do mercado é de poucos metros).
func go_market() -> Result:
	return move_to(market_position)


func go_far_from_market() -> Result:
	return move_to(market_position + Vector3(FAR_M, 0.0, 0.0))


func go_workshop() -> Result:
	return move_to(workshop + Vector3(-BESIDE_M, 0.0, 0.0))


func market_id() -> int:
	return economy().peek_market_of(SETTLEMENT).market_id


## O dinheiro do jogador (lido PELA PONTE).
func funds() -> int:
	return bridge().peek_player_economy(player).funds


func market_funds() -> int:
	return economy().peek_balance(market_id()).balance


## As peças do jogador, em cópia (as do `character`; `equipped_slot` vazio = no inventário).
func pieces() -> Array[ItemView]:
	return character().peek_inventory(player).items


func item_ids() -> Array[int]:
	var ids: Array[int] = []
	for view: ItemView in pieces():
		ids.append(view.item_id)
	return ids


## Cria uma peça para o jogador (o `character`, como a fabricação faz) e devolve o `item_id`; 0 se recusou.
func add_piece(def_id: String = SWORD, quality: int = QUALITY_COMMON) -> int:
	var created: ItemCreateResult = character().request_create_item(player, def_id, quality)
	if not created.result.ok:
		problems.append(created.result.message)
		return 0
	return created.item_id


func equip(item_id: int) -> Result:
	return character().request_equip(player, item_id)


func sell(item_id: int) -> BridgePlayerSalesReplies.SellItemReply:
	return bridge().request_sell_item(player, market_id(), item_id)


func offers() -> BridgePlayerSalesReplies.SaleOffersReply:
	return bridge().peek_sale_offers(player, market_id())


## Arranjo: deixa o mercado com `amount` moedas, passando a diferença de ou para o jogador (antes de armar o `Ledger`).
func set_market_funds(amount: int) -> void:
	var spare: int = market_funds() - amount
	if spare == 0:
		return
	var from_id: int = market_id() if spare > 0 else player
	var to_id: int = player if spare > 0 else market_id()
	var moved: Result = economy()._state.ledger.transfer(from_id, to_id, absi(spare), Ledger.REASON_TRADE)
	if not moved.ok:
		problems.append(moved.message)


## O que NÃO fecha agora (vazio = tudo fecha): a conservação do dinheiro, a dos bens e o `validate` do mundo inteiro. Só a fila de eventos ainda por entregar (o que um comando acabou de publicar, antes do próximo passo) não conta como falha; depois de qualquer passo a fila está vazia e o `validate` inteiro vale.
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


## Assina o `ItemSold` do mundo ATUAL (um load troca o barramento: assine de novo) e devolve a lista que enche; os eventos só chegam depois de `wait`.
func listen_sold() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	host.runner.world.context.events.subscribe("ItemSold", func(event: SimEvent) -> void: seen.append(event))
	return seen


## Tudo o que o F9 precisa devolver, lido pela ponte e pelos módulos ATUAIS: o ator, a posição, o dinheiro do jogador e do mercado, as peças (com o slot) e o relógio.
func snapshot() -> Dictionary:
	var stored: BridgeReplies.CharacterReply = bridge().peek_character(player)
	var rows: Array[Array] = []
	for view: ItemView in pieces():
		rows.append([view.item_id, view.def_id, view.quality, view.equipped_slot])
	return {
		"actor_ids": character().peek_actor_ids(),
		"position": stored.position,
		"funds": funds(),
		"market_funds": market_funds(),
		"pieces": rows,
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


## Liga ao jogo vivo o adaptador REAL que anota as chamadas (e que recusa a retirada quando `fail_take` liga): troca a porta da economia, como o `GameModules.register` a ligou.
func flaky_adapter() -> FlakyAdapter:
	var adapter: FlakyAdapter = FlakyAdapter.new(character())
	economy().set_item_sale_port(adapter)
	return adapter


## Troca o `Ledger` vivo por um que recusa a transferência de ordem `N` desde agora (`modes`: N, de 1, para o modo): o pagamento é a 1ª, o estorno é a 2ª. A mesma contabilidade.
func arm_ledger() -> SaleRig.RefusingLedger:
	var live: EconomyState = economy()._state
	var armed: SaleRig.RefusingLedger = SaleRig.RefusingLedger.new(live.book, live.record_history)
	if not armed.load_from(live.ledger.serialize()).ok:
		problems.append("SaleAppGame.arm_ledger: o Ledger duplo não carregou a cópia.")
	live.ledger = armed
	return armed


## Move `quantity` de metal do ESTOQUE de UM mercado para a mochila (o primeiro dos três que cobre a quantidade INTEIRA; a transferência é tudo ou nada).
func give_metal(quantity: int = CRAFT_METAL) -> Result:
	var refusal: Result = Result.failure("SALE_APP_GAME_NO_MARKET", "SaleAppGame.give_metal: nenhum mercado tem %d de metal." % quantity)
	for settlement: String in SETTLEMENTS:
		var moved: Result = economy().request_transfer_goods(economy().peek_market_of(settlement).market_id, player, METAL, quantity)
		if moved.ok:
			return moved
		refusal = moved
	return refusal


## A fabricação da espada pela ponte, até o minuto do fim (o jogador junto da oficina e com o metal): deixa a sessão pronta para concluir.
func craft_until_the_end() -> BridgePlayerCraftingReplies.StartCraftReply:
	var started: BridgePlayerCraftingReplies.StartCraftReply = bridge().request_start_craft(player, RECIPE)
	if started.result.ok:
		advance_to(started.ends_minute)
	return started


## Liga a porta REAL da forja com a falha forçada no `undo_deliver` (a dupla falha da CONCLUSÃO, junto com `arm_store`).
func flaky_port() -> CraftGame.FlakyPort:
	var port: CraftGame.FlakyPort = CraftGame.FlakyPort.new(character())
	economy().set_forge_delivery_port(port)
	return port


## Troca o estoque do módulo por uma cópia que recusa a destruição quando `refuse` liga (o duplo do `CraftRig`).
func arm_store() -> CraftRig.RefusingStore:
	var live: EconomyState = economy()._state
	var armed: CraftRig.RefusingStore = CraftRig.RefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	if not armed.load_from(live.goods.serialize()).ok:
		problems.append("SaleAppGame.arm_store: o estoque duplo não carregou a cópia.")
	live.goods = armed
	return armed
