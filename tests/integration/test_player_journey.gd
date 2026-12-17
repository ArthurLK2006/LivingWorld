extends GutTest
## Jornada do jogador na CENA PRINCIPAL REAL (`res://scenes/main.tscn`), SEM janela: comprar a ferramenta, coletar, comprar material, fabricar, abrir a mochila, equipar, trocar e guardar, vender uma peça NÃO equipada, receber o dinheiro, ver a proficiência subir, salvar e carregar (F5 e F9). Prova que nada se perde nem duplica.
## O jogador age pelas TELAS: teclas do InputMap passadas pelo viewport e cliques do mouse (`UiProbe.click` nos botões; o mesmo clique num ponto da linha nas listas). Só o CAMINHAR é emulado (o corpo é posto no lugar e a posição relatada pela ponte) e o TEMPO é avançado pelo runner. O teste LÊ o estado pela ponte e pelos módulos, nunca age por eles. Jogo NOVO num host próprio (o dos autoloads volta no fim) e salvamento numa pasta temporária.
## Contas à mão (dados de `data/`, mercado `a_market_01` no estoque inicial): ferramenta 26 + margem 2 = 28; metal 17 + 18 + 21 = 56 (o preço sobe a cada unidade que sai); espada do kit: valor 60 e o mercado paga 50% = 30; coleta (dificuldade 5, nível 0): 3 madeiras e 4 x 225% = 9 pontos; forja (dificuldade 20, nível 0): 4 x 600% = 24 pontos = nível 2 (custos 10 e 12) e sobram 2.
## [LIM] Sem janela não há pixel: cor, contraste e desenho não são conferidos. Depois do F9 a recarga da cena é EMULADA (o teste solta a cena e monta outra: sem cena atual, o jogo não recarrega sozinho aqui).

const MAIN_SCENE: String = "res://scenes/main.tscn"
## A variável que traz o painel anterior: o teste a tira (a mochila aqui é a do jogo, o livro) e a devolve no fim.
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
## A variável que traz a tela de mercado anterior: a jornada dirige o mercado pelos nós dela (tabela, campo de quantidade, botões), então o teste a liga e a devolve no fim. A tela nova do mercado (`Market2View`) tem teste próprio.
const MARKET_CLASSIC_ENV: String = "LW_MARKET_CLASSIC"
## Os nós da mochila do jogo (o Livro do mercador, `Inventory2View`).
const WEIGHT_NODE: String = "Inv2Weight"
const CLOSE_NODE: String = "Inv2Close"
const ACTION_NODE: String = "Inv2Action"
const ENTRY_NODE: String = "Inv2Entry_item_%d"
const SLOT_NODE: String = "Inv2Slot_%s"
const WORLD_DIR: String = "res://data/world"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
const MARKET_PLACE_ID: String = "a_market_01"
const WORKSHOP_POI: String = "poi_workshop_a"
const WOOD_POI: String = "poi_wood_a"
const RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const WEAPON: String = "weapon"
const ARMOR: String = "armor"
## A coluna do preço de compra na tabela do mercado (nome, compra, venda, estoque, "você tem").
const ASK_COLUMN: int = 1
const ACTION_CANCEL: StringName = &"ui_cancel"
const GATHER_MINUTES: int = 10
const CRAFT_MINUTES: int = 20
const BESIDE_M: float = 2.0
const MARKET_STEP_M: float = 1.5
const WAIT_TRIES: int = 50
const WAIT_STEP_S: float = 0.1
const SETTLE_AFTER_DELIVERY_S: float = 0.6
const POSITION_TOLERANCE: Vector2 = Vector2(0.05, 0.05)

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _original_directory: String
var _save_directory: DirAccess
var _host: SimulationHostNode
var _main: Node
var _player: PlayerBody
var _interaction: InteractionView
var _inventory: InventoryView
var _workshop: WorkshopView
var _market: MarketView
var _texts: UiText
var _market_position: Vector3
var _actor_id: int = 0
var _had_env: bool = false
var _old_env: String = ""
var _had_market_env: bool = false
var _old_market_env: String = ""


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, loaded.terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	for place: Place in settlements.places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	OS.unset_environment(CLASSIC_ENV)
	_had_market_env = OS.has_environment(MARKET_CLASSIC_ENV)
	_old_market_env = OS.get_environment(MARKET_CLASSIC_ENV)
	OS.set_environment(MARKET_CLASSIC_ENV, "1")
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_original_directory = _app.dev_save_directory
	_save_directory = DirAccess.create_temp("lwjourney")
	_app.dev_save_directory = _save_directory.get_current_dir()
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	_original_size = get_tree().root.size
	get_tree().root.size = Vector2i(int(ProjectSettings.get_setting(WIDTH_SETTING)), int(ProjectSettings.get_setting(HEIGHT_SETTING)))
	assert_true(_app.peek_bridge().request_pause(false).ok)
	await _mount_scene()
	_actor_id = _player.get_actor_id()


func after_each() -> void:
	_unmount_scene()
	if _had_env:
		OS.set_environment(CLASSIC_ENV, _old_env)
	else:
		OS.unset_environment(CLASSIC_ENV)
	if _had_market_env:
		OS.set_environment(MARKET_CLASSIC_ENV, _old_market_env)
	else:
		OS.unset_environment(MARKET_CLASSIC_ENV)
	get_tree().root.size = _original_size
	_app.take_dev_notice()
	_app.dev_save_directory = _original_directory
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()
	for file_name: String in _save_directory.get_files():
		_save_directory.remove(file_name)
	DirAccess.remove_absolute(_save_directory.get_current_dir())


func test_the_whole_player_journey_loses_and_duplicates_nothing() -> void:
	# 1. Começo: 100 moedas, o kit na mochila, peso 10 de 60.
	var kit_sword: int = _ids_of(SWORD)[0]
	var light: int = _ids_of(LIGHT)[0]
	assert_eq([_funds(), _economy().carried_weight, _economy().capacity], [100, 10, 60], "100 moedas e peso 10 de 60.")
	assert_eq(_piece_ids(), [kit_sword, light] as Array[int], "Só o kit.")
	assert_eq([_slot_of(kit_sword), _slot_of(light)], ["", ""], "Nada equipado.")
	assert_eq([_skill("gathering"), _skill("forging")], [[0, 0], [0, 0]], "Nenhuma proficiência ainda.")
	await _open_inventory()
	assert_eq(_label(_inventory, WEIGHT_NODE), _weight_text(10, 60))
	await _click(_inventory, CLOSE_NODE)
	_assert_valid("começo")

	# 2. A ferramenta no mercado e a madeira no bosque.
	await _open_market()
	await _buy("tool", 28)
	await _click(_market, "MarketClose")
	assert_eq([_funds(), _owned("tool"), _economy().carried_weight], [72, 1, 12])
	_stand_at(_poi(WOOD_POI) + Vector3(-BESIDE_M, 0.0, 0.0))
	_press(InputActions.INTERACT)
	_host.runner.run_steps(GATHER_MINUTES)
	for _try: int in WAIT_TRIES:
		if _owned("wood") > 0:
			break
		await get_tree().create_timer(WAIT_STEP_S).timeout
	await get_tree().create_timer(SETTLE_AFTER_DELIVERY_S).timeout
	# O evento da entrega (a proficiência é um adaptador que o ouve) é processado no passo seguinte da simulação, como no jogo.
	_host.runner.run_steps(1)
	await _settle()
	assert_eq([_owned("wood"), _owned("tool"), _economy().carried_weight, _funds()], [3, 1, 27, 72], "A madeira entrou UMA vez; coletar não cobra nem gasta a ferramenta.")
	assert_eq(_skill("gathering"), [0, 9], "Um uso de coleta.")
	_assert_valid("coleta")

	# 3. Três de metal, a espada na oficina e a mochila aberta com a fabricação em andamento.
	await _open_market()
	for ask: int in [17, 18, 21]:
		await _buy("metal", ask)
	await _click(_market, "MarketClose")
	assert_eq([_funds(), _owned("metal"), _economy().carried_weight], [16, 3, 42])
	await _open_workshop()
	assert_eq(_label(_workshop, WorkshopLayout.SKILL_NAME), "Forja: Aprendiz, nível 0, pontos: 0")
	await _click(_workshop, WorkshopLayout.MAKE_PREFIX + RECIPE)
	assert_true(_workshop.is_open(), "Fabricar mantém o quadro aberto: o andamento fica no cartão da receita.")
	assert_eq([_app.peek_bridge().peek_craft(_actor_id).active, _owned("metal")], [true, 3], "Em andamento; o metal só sai na conclusão.")
	_press(ACTION_CANCEL)
	await _settle()
	assert_false(_workshop.is_open(), "Esc fecha o quadro.")
	assert_true(_app.peek_bridge().peek_craft(_actor_id).active, "Fechar o quadro não derruba a fabricação.")
	await _open_inventory()
	await _equip(kit_sword)
	assert_eq(_slot_of(kit_sword), WEAPON, "A espada do kit equipada durante a fabricação.")
	await _click(_inventory, CLOSE_NODE)
	_assert_free("mochila durante a fabricação")
	assert_true(_app.peek_bridge().peek_craft(_actor_id).active, "Mexer na mochila não derruba a fabricação.")
	_host.runner.run_steps(CRAFT_MINUTES)
	await _settle()
	_stand_at(_poi(WORKSHOP_POI))
	_press(InputActions.INTERACT)
	await _settle()
	assert_false(_app.peek_bridge().peek_craft(_actor_id).active, "A mesma tecla conclui.")
	var swords: Array[int] = _ids_of(SWORD)
	assert_eq(swords.size(), 2, "A espada nova chegou, uma só.")
	if swords.size() != 2:
		return
	var forged: int = swords[1] if swords[0] == kit_sword else swords[0]
	assert_eq(_piece_ids(), [kit_sword, light, forged] as Array[int], "As duas de antes e a nova.")
	assert_eq([_owned("metal"), _economy().carried_weight, _funds()], [0, 31, 16])
	assert_eq(_skill("forging"), [2, 2], "Um uso de forja.")
	assert_eq(_slot_of(kit_sword), WEAPON)
	_assert_valid("fabricação")

	# 4. Trocar, guardar, equipar de novo e vestir a armadura: o peso e as peças não mudam.
	await _open_inventory()
	await _equip(forged)
	_check_backpack("equipar a forjada", {kit_sword: "", light: "", forged: WEAPON})
	await _unequip(WEAPON)
	_check_backpack("guardar a arma", {kit_sword: "", light: "", forged: ""})
	await _equip(forged)
	_check_backpack("equipar de novo", {kit_sword: "", light: "", forged: WEAPON})
	await _equip(light)
	_check_backpack("vestir a armadura", {kit_sword: "", light: ARMOR, forged: WEAPON})
	await _click(_inventory, CLOSE_NODE)

	# 5. A oficina marca as peças equipadas.
	await _open_workshop()
	assert_eq(_label(_workshop, WorkshopLayout.PACK_NAME), "Na mochila: Espada (Comum) · Armadura leve (Comum, equipada) · Espada (Comum, equipada)")
	assert_eq(_label(_workshop, WorkshopLayout.SKILL_NAME), "Forja: Aprendiz, nível 2, pontos: 2")
	_press(ACTION_CANCEL)
	await _settle()
	assert_false(_workshop.is_open())
	_assert_free("oficina")

	# 6. Vender a espada NÃO equipada; as equipadas não se vendem.
	await _open_market()
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_inventory.is_open(), "Com o mercado aberto, a mochila não abre.")
	await _click(_market, "MarketTabSale")
	var list: Tree = _market.find_child("SaleList", true, false) as Tree
	var sell: Button = _market.find_child("SaleSell", true, false) as Button
	for worn: int in [forged, light]:
		await _click_row(list, _row(list, SaleLayout.COLUMN_ITEM, worn))
		assert_eq(_row(list, SaleLayout.COLUMN_ITEM, worn).get_text(SaleLayout.COLUMN_STATUS), _texts.get_text("sale.in_use"), "A situação da peça equipada.")
		assert_true(sell.disabled, "Peça equipada: Vender apagado.")
	await _click_row(list, _row(list, SaleLayout.COLUMN_ITEM, kit_sword))
	var offer: TreeItem = _row(list, SaleLayout.COLUMN_ITEM, kit_sword)
	assert_eq([offer.get_text(SaleLayout.COLUMN_VALUE), offer.get_text(SaleLayout.COLUMN_PAID), offer.get_text(SaleLayout.COLUMN_STATUS)], ["60", "30", ""])
	await _click(_market, "SaleSell")
	assert_eq(_label(_market, "SaleConfirmText"), "Vender Espada (Comum) por 30 moedas? A venda não se desfaz.")
	assert_eq([_funds(), _piece_ids().size()], [16, 3], "Abrir a confirmação ainda não vende.")
	var till: int = _market_balance()
	await _click(_market, "SaleConfirmYes")
	assert_eq(_funds(), 46, "O dinheiro sobe exatamente o valor mostrado.")
	assert_eq(_market_balance(), till - 30, "O mercado paga exatamente o que o jogador recebe.")
	_assert_conserved("venda")
	assert_eq(_piece_ids(), [light, forged] as Array[int], "Só a peça vendida some.")
	assert_eq([_slot_of(light), _slot_of(forged)], [ARMOR, WEAPON])
	assert_eq([_economy().carried_weight, _owned("wood"), _owned("tool")], [27, 3, 1])
	await _click(_market, "MarketTabMarket")
	assert_eq(_label(_market, "MarketFunds"), "Dinheiro: 46")
	await _click(_market, "MarketClose")
	_assert_free("mercado")
	_assert_valid("venda")

	# 7. F5, mudar, F9 e a cena de novo. Um passo antes do F5 entrega os eventos pendentes, como o jogo faz a cada tique.
	_host.runner.run_steps(1)
	await _settle()
	var saved: String = _snapshot()
	var saved_hash: String = _host.runner.world.state_hash()
	var saved_position: Vector3 = _host.character.peek_character(_actor_id).position
	_press(InputActions.QUICK_SAVE)
	assert_eq(_app.take_dev_notice().get("key"), "ui.dev.quick_saved", "F5 salvou.")
	assert_eq(_host.runner.world.state_hash(), saved_hash, "Salvar não muda o mundo.")
	await _open_inventory()
	await _unequip(WEAPON)
	await _click(_inventory, CLOSE_NODE)
	await _open_market()
	await _buy("bread", 0)
	await _click(_market, "MarketClose")
	_stand_at(_poi(WORKSHOP_POI))
	assert_ne(_snapshot(), saved, "Houve mudança depois do F5.")
	assert_null(get_tree().current_scene, "Sem cena atual no teste: o F9 não recarrega nada sozinho.")
	if get_tree().current_scene != null:
		return
	_press(InputActions.QUICK_LOAD)
	assert_eq(_app.take_dev_notice().get("key"), "ui.dev.quick_loaded", "F9 carregou.")
	_unmount_scene()
	assert_eq(_host.runner.world.state_hash(), saved_hash, "O mundo carregado é o do F5.")
	await _mount_scene()
	assert_eq(_player.get_actor_id(), _actor_id, "O corpo adota o mesmo jogador.")
	assert_eq(_host.character.peek_actor_ids(), [_actor_id] as Array[int], "Um só jogador.")
	assert_eq(_snapshot(), saved, "Peças (ids e equipadas), dinheiro, peso, bens, proficiências e posição do F5.")
	assert_almost_eq(Vector2(_player.global_position.x, _player.global_position.z), Vector2(saved_position.x, saved_position.z), POSITION_TOLERANCE, "O corpo volta ao lugar salvo.")
	assert_eq([_funds(), _economy().carried_weight, _owned("wood"), _owned("tool"), _owned("metal"), _owned("bread")], [46, 27, 3, 1, 0, 0])
	await _open_inventory()
	assert_eq(_label(_inventory, WEIGHT_NODE), _weight_text(27, 60))
	_assert_backpack(forged, light, [] as Array[int], "depois do F9")
	await _click(_inventory, CLOSE_NODE)
	_assert_valid("depois do F9")


func _mount_scene() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_player = _main.get_node("PlayerBody") as PlayerBody
	_player.set_physics_process(false)
	_interaction = _main.get_node("InteractionView") as InteractionView
	_inventory = _main.get_node("InventoryView") as InventoryView
	_workshop = _main.get_node("WorkshopView") as WorkshopView
	_market = _main.get_node("MarketView") as MarketView
	await _settle()


func _unmount_scene() -> void:
	if _main == null:
		return
	remove_child(_main)
	_main.free()
	_main = null


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## A tecla de verdade: a primeira que o InputMap liga à ação, passada pelo viewport.
func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)


## Clique de mouse no botão, que precisa estar à vista e ativo.
func _click(view: Node, node_name: String) -> void:
	var button: Button = view.find_child(node_name, true, false) as Button
	assert_true(button != null and UiProbe.is_fully_in_view(button), "%s está à vista para o clique." % node_name)
	if button == null:
		return
	assert_false(button.disabled, "%s está ativo." % node_name)
	UiProbe.click(button)
	await _settle()


## O mesmo clique do `UiProbe.click`, mas na linha de uma lista (o ponto é achado pela própria `Tree`).
func _click_row(tree: Tree, row: TreeItem) -> void:
	tree.scroll_to_item(row)
	await _settle()
	var x: float = tree.size.x * 0.1
	var hits: Array[float] = []
	for y: int in int(tree.size.y):
		if tree.get_item_at_position(Vector2(x, y)) == row:
			hits.append(float(y))
	assert_true(UiProbe.is_fully_in_view(tree) and not hits.is_empty(), "A linha está à vista em %s." % tree.name)
	if hits.is_empty():
		return
	var point: Vector2 = tree.get_global_transform_with_canvas() * Vector2(x, (hits[0] + hits[hits.size() - 1]) * 0.5)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	tree.get_viewport().push_input(motion, true)
	for is_down: bool in [true, false]:
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		if is_down:
			button.button_mask = MOUSE_BUTTON_MASK_LEFT
		button.pressed = is_down
		button.position = point
		button.global_position = point
		tree.get_viewport().push_input(button, true)
	await _settle()
	assert_eq(tree.get_selected(), row, "O clique escolhe a linha em %s." % tree.name)


func _row(tree: Tree, column: int, value: Variant) -> TreeItem:
	for item: TreeItem in tree.get_root().get_children():
		if str(item.get_metadata(column)) == str(value):
			return item
	assert_true(false, "A lista %s tem a linha %s." % [tree.name, str(value)])
	return null


## Junto ao mercado a tecla de interagir o abre; um NPC ao alcance teria a vez da tecla, então se tenta o passo ao lado.
func _open_market() -> void:
	var steps: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	for step: Vector3 in steps:
		_stand_at(_market_position + step * MARKET_STEP_M)
		_press(InputActions.INTERACT)
		if _market.is_open():
			break
	assert_true(_market.is_open(), "A tecla junto ao mercado o abre.")
	await _settle()


func _open_workshop() -> void:
	_stand_at(_poi(WORKSHOP_POI))
	_press(InputActions.INTERACT)
	assert_true(_workshop.is_open(), "A tecla junto à oficina a abre.")
	await _settle()


func _open_inventory() -> void:
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre a mochila.")
	await _settle()


## Compra UMA unidade pela tela: confere o preço mostrado (`ask`; 0 = sem conta à mão) e que o dinheiro desce exatamente ele.
func _buy(good_id: String, ask: int) -> void:
	var tree: Tree = _market.find_child("MarketGoods", true, false) as Tree
	await _click_row(tree, _row(tree, MarketLayout.COLUMN_NAME, good_id))
	assert_eq(int((_market.find_child("MarketQuantity", true, false) as SpinBox).value), 1, "A quantidade padrão é 1.")
	var shown: int = int(_row(tree, MarketLayout.COLUMN_NAME, good_id).get_text(ASK_COLUMN))
	if ask > 0:
		assert_eq(shown, ask, "O preço de %s na tela." % good_id)
	var funds: int = _funds()
	var owned: int = _owned(good_id)
	var till: int = _market_balance()
	await _click(_market, "MarketBuy")
	assert_eq(_market_balance() - till, shown, "O mercado recebe exatamente o que o jogador paga (%s)." % good_id)
	_assert_conserved("compra de %s" % good_id)
	assert_eq([_funds(), _owned(good_id)], [funds - shown, owned + 1], "A compra de %s muda o saldo exatamente pelo preço da tela." % good_id)
	assert_eq(_label(_market, "MarketFunds"), "Dinheiro: %d" % (funds - shown))
	_assert_valid("compra de %s" % good_id)


## No livro: escolhe a peça e usa o botão da ficha, que tem de oferecer equipar.
func _equip(item_id: int) -> void:
	await _click(_inventory, ENTRY_NODE % item_id)
	assert_eq((_inventory.find_child(ACTION_NODE, true, false) as Button).text, _texts.get_text("ui.inventory2.equip"))
	await _click(_inventory, ACTION_NODE)


## No livro: escolhe o lugar do corpo e usa o botão da ficha, que tem de oferecer desequipar.
func _unequip(slot: String) -> void:
	await _click(_inventory, SLOT_NODE % slot)
	assert_eq((_inventory.find_child(ACTION_NODE, true, false) as Button).text, _texts.get_text("ui.inventory2.unequip"))
	await _click(_inventory, ACTION_NODE)


## Confere onde está cada peça (nem a mais, nem a menos), o peso e a integridade.
func _check_backpack(step: String, expected: Dictionary) -> void:
	var slots: Dictionary = {}
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		slots[item.item_id] = item.equipped_slot
	assert_eq(slots, expected, "Depois de %s." % step)
	var worn: Dictionary = {WEAPON: 0, ARMOR: 0}
	var loose: Array[int] = []
	for item_id: int in expected:
		if str(expected[item_id]).is_empty():
			loose.append(item_id)
		else:
			worn[expected[item_id]] = item_id
	_assert_backpack(worn[WEAPON], worn[ARMOR], loose, step)
	assert_eq(_label(_inventory, WEIGHT_NODE), _weight_text(31, 60), "Equipar e guardar não mudam o peso.")
	assert_eq([_economy().carried_weight, _funds()], [31, 16])
	_assert_valid(step)


func _label(view: Node, node_name: String) -> String:
	return (view.find_child(node_name, true, false) as Label).text


func _stand_at(spot: Vector3) -> void:
	_player.global_position = spot
	assert_true(_app.peek_bridge().request_report_position(_actor_id, spot, 0.0).ok)
	_interaction.refresh()


func _poi(poi_id: String) -> Vector3:
	for point: BridgeReplies.PointReply in _app.peek_bridge().peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


func _economy() -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	return _app.peek_bridge().peek_player_economy(_actor_id)


func _funds() -> int:
	return _economy().funds


func _owned(good_id: String) -> int:
	for held: Dictionary in _economy().goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _piece_ids() -> Array[int]:
	var ids: Array[int] = []
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		ids.append(item.item_id)
	return ids


func _ids_of(def_id: String) -> Array[int]:
	var ids: Array[int] = []
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.def_id == def_id:
			ids.append(item.item_id)
	return ids


func _slot_of(item_id: int) -> String:
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.item_id == item_id:
			return item.equipped_slot
	return "?"


## Nível e pontos da habilidade.
func _skill(skill_id: String) -> Array:
	var query: SkillQuery = _host.character.peek_skill(_actor_id, skill_id)
	return [query.level, query.points]


## Tudo o que o save tem de devolver ao jogador, como texto (a diferença aparece na falha). Da posição vão só x e z: o corpo renasce `SPAWN_CLEARANCE_M` acima do chão (folga proposital do `PlayerBody`), como no teste do F9.
func _snapshot() -> String:
	var pieces: Array = []
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		pieces.append([item.item_id, item.def_id, item.equipped_slot, item.weight])
	var wallet: BridgePlayerEconomyReplies.PlayerEconomyReply = _economy()
	return var_to_str([_host.character.peek_actor_ids(), pieces, wallet.funds, wallet.carried_weight, wallet.goods, _skill("gathering"), _skill("forging"), _ground_position()])


## A posição guardada do jogador no plano do chão (m).
func _ground_position() -> Vector2:
	var position: Vector3 = _host.character.peek_character(_actor_id).position
	return Vector2(position.x, position.z)


## O peso como a tela o escreve (estilo B: "10 de 60", ao lado do título "Carga").
func _weight_text(weight: int, capacity: int) -> String:
	return _texts.get_text("ui.inventory2.weight", {"weight": weight, "capacity": capacity})


## O que a mochila MOSTRA: a peça de cada cartão (o nome dela; vazio, a linha "vazio") e um Equipar por peça solta, nem a mais nem a menos.
func _assert_backpack(weapon: int, armor: int, loose: Array[int], step: String) -> void:
	for pair: Array in [[WEAPON, weapon], [ARMOR, armor]]:
		var plate: Node = _inventory.find_child(SLOT_NODE % pair[0], true, false)
		var title: Label = plate.find_child("Inv2SlotName_" + str(pair[0]), true, false) as Label
		var state: Label = plate.find_child("Inv2SlotState_" + str(pair[0]), true, false) as Label
		if int(pair[1]) == 0:
			assert_eq([state.visible, state.text], [true, _texts.get_text("ui.inventory2.slot_empty")], "%s: o lugar %s está vazio." % [step, pair[0]])
		else:
			assert_eq([title.text, state.visible], [_item_name(int(pair[1])), false], "%s: o lugar %s mostra %s." % [step, pair[0], _item_name(int(pair[1]))])
	var unmarked: Array[int] = []
	var marked: Array[int] = []
	for entry: Node in _inventory.find_children("Inv2Entry_item_*", "Button", true, false):
		var item_id: int = int(String(entry.name).trim_prefix("Inv2Entry_item_"))
		if entry.find_child("Inv2Equipped", true, false) == null:
			unmarked.append(item_id)
		else:
			marked.append(item_id)
	var expected: Array[int] = loose.duplicate()
	var worn: Array[int] = []
	for item_id: int in [weapon, armor]:
		if item_id != 0:
			worn.append(item_id)
	for ids: Array[int] in [unmarked, marked, expected, worn]:
		ids.sort()
	assert_eq(unmarked, expected, "%s: as peças soltas estão na mochila sem a marca de equipado." % step)
	assert_eq(marked, worn, "%s: só as vestidas têm a marca." % step)


func _item_name(item_id: int) -> String:
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.item_id == item_id:
			return _texts.get_text(item.name_key)
	return "?"


## Fechado um painel, o jogador volta a andar e a tecla de interagir volta.
func _assert_free(step: String) -> void:
	assert_ne(_player.process_mode, Node.PROCESS_MODE_DISABLED, "%s: o jogador volta a andar." % step)
	assert_false(_interaction._is_blocked, "%s: a tecla de interagir volta." % step)


func _market_balance() -> int:
	return _host.economy.peek_balance(_host.economy.peek_market_of("test_settlement_a").market_id).balance


## O dinheiro e os bens do mundo fecham (nada criado nem perdido).
func _assert_conserved(step: String) -> void:
	assert_true(_host.economy.peek_conservation().ok, "%s: o dinheiro do mundo fecha." % step)
	assert_true(_host.economy.peek_goods_conservation().ok, "%s: os bens do mundo fecham." % step)


func _assert_valid(step: String) -> void:
	assert_eq(_host.character.validate(), [] as Array[String], "%s: character íntegro." % step)
	assert_eq(_host.economy.validate(), [] as Array[String], "%s: economia íntegra." % step)
