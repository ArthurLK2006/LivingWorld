extends GutTest
## LW-148b (acompanhamento pedido por Arthur): o painel "Mochila e equipamento" (o anterior ao Livro do mercador, que a variável `LW_INVENTORY_CLASSIC=1` traz de volta) na CENA PRINCIPAL REAL (`res://scenes/main.tscn`), SEM janela: o que o jogador VÊ e CLICA, e não só o texto (o painel já saiu invisível com todos os testes de texto verdes). Jogo NOVO num host próprio (o dos autoloads volta no fim), viewport no tamanho padrão do projeto, teclas do InputMap e mouse pelo viewport.
## Confere: fechado não aparece; aberto pela tecla aparece dentro da janela, sem texto cortado nem sobreposição (`UiProbe`); equipar, trocar, guardar e fechar por CLIQUE mudam o `character`; no pior caso (os 10 bens e peças até a capacidade) o painel continua inteiro na janela e todo Equipar se alcança pelo teclado; `ui_cancel` fecha. [LIM] Sem janela não há pixel: cor, contraste e desenho não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
## A variável que traz de volta o painel anterior (`main_world_view.gd`).
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
const GOODS_PATH: String = "res://data/economy/goods.json"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const WEAPON: String = "weapon"
const ARMOR: String = "armor"
const QUALITY: int = 60
const GOODS_COUNT: int = 10
## A capacidade de peso do jogador (`data/economy/owner_kinds.json`) e o peso da espada (`data/character/items.json`).
const CAPACITY: int = 60
const SWORD_WEIGHT: int = 4
const ACTION_CANCEL: StringName = &"ui_cancel"
const ACTION_NEXT: StringName = &"ui_focus_next"

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _host: SimulationHostNode
var _main: Node
var _inventory: InventoryView
var _actor_id: int = 0
var _goods_weight: int = 0
var _had_env: bool = false
var _old_env: String = ""


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	OS.set_environment(CLASSIC_ENV, "1")
	_app = get_node("/root/GameApp") as GameAppNode
	_original_host = _app._host
	_host = SimulationHostNode.new()
	_app.bind_host(_host)
	_app._bridge = null
	_app.start_default_game(_host)
	_original_size = get_tree().root.size
	get_tree().root.size = Vector2i(int(ProjectSettings.get_setting(WIDTH_SETTING)), int(ProjectSettings.get_setting(HEIGHT_SETTING)))
	assert_true(_app.peek_bridge().request_pause(false).ok)
	_goods_weight = 0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var player: PlayerBody = _main.get_node("PlayerBody") as PlayerBody
	player.set_physics_process(false)
	_actor_id = player.get_actor_id()
	_inventory = _main.get_node("InventoryView") as InventoryView
	await _settle()


func after_each() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	if _had_env:
		OS.set_environment(CLASSIC_ENV, _old_env)
	else:
		OS.unset_environment(CLASSIC_ENV)
	get_tree().root.size = _original_size
	_app.bind_host(_original_host)
	_app._bridge = null
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_closed_the_panel_is_not_on_screen() -> void:
	assert_false(_inventory.is_open(), "Nasce fechado.")
	assert_not_null(_node(InventoryLayout.PANEL_NAME), "O painel existe na cena.")
	assert_false(_node(InventoryLayout.PANEL_NAME).is_visible_in_tree(), "Fechado, o painel não aparece.")
	assert_eq(UiProbe.visible_controls(_inventory).size(), 0, "Nada da tela aparece.")


func test_the_key_opens_a_panel_that_is_on_screen_without_cut_text_or_overlap() -> void:
	var heavy: int = _create(HEAVY)
	await _open()
	var names: Array[String] = [InventoryLayout.PANEL_NAME, InventoryLayout.TITLE_NAME, InventoryLayout.CARD_PREFIX + WEAPON, InventoryLayout.CARD_PREFIX + ARMOR, InventoryLayout.EQUIP_PREFIX + str(heavy), InventoryLayout.CLOSE_NAME]
	for node_name: String in names:
		var control: Control = _node(node_name)
		assert_true(UiProbe.is_shown(control), "%s aparece." % node_name)
		assert_true(control != null and UiProbe.is_fully_in_view(control), "%s está inteiro dentro da janela: %s." % [node_name, UiProbe.screen_rect(control)])
	_assert_clean_layout("caso normal")


func test_real_mouse_clicks_equip_swap_unequip_and_close() -> void:
	var sword: int = _first(SWORD)
	var light: int = _first(LIGHT)
	var heavy: int = _create(HEAVY)
	assert_eq([_slot_of(sword), _slot_of(light), _slot_of(heavy)], ["", "", ""], "As três peças começam na mochila.")
	await _open()
	await _click(InventoryLayout.EQUIP_PREFIX + str(light))
	assert_eq(_slot_of(light), ARMOR, "Clicar Equipar veste a armadura leve.")
	await _click(InventoryLayout.EQUIP_PREFIX + str(heavy))
	assert_eq([_slot_of(heavy), _slot_of(light)], [ARMOR, ""], "Com o slot ocupado, o clique troca.")
	await _click(InventoryLayout.EQUIP_PREFIX + str(sword))
	assert_eq(_slot_of(sword), WEAPON)
	_assert_clean_layout("dois slots ocupados, depois dos cliques")
	await _click(InventoryLayout.UNEQUIP_PREFIX + WEAPON)
	assert_eq([_slot_of(sword), _slot_of(heavy)], ["", ARMOR], "Guardar devolve só a peça daquele slot.")
	assert_true(_inventory.is_open())
	await _click(InventoryLayout.CLOSE_NAME)
	assert_false(_inventory.is_open(), "Clicar Fechar fecha.")


func test_worst_case_stays_on_screen_and_every_equip_button_is_reachable_by_keyboard() -> void:
	_give_every_good()
	while _carried_weight() + SWORD_WEIGHT <= CAPACITY:
		_create(SWORD)
	assert_between(_carried_weight(), CAPACITY - SWORD_WEIGHT + 1, CAPACITY, "Peso carregado junto da capacidade.")
	var pieces: Array[ItemView] = _host.character.peek_inventory(_actor_id).items
	assert_gt(pieces.size(), 5, "Várias peças.")
	await _open()
	assert_eq(_node(InventoryLayout.GOODS_NAME).get_child_count(), GOODS_COUNT, "Uma linha por bem.")
	_assert_clean_layout("pior caso, nada vestido")
	var reached: Dictionary[String, bool] = {}
	for step: int in 2 * (pieces.size() + 4):
		_press(ACTION_NEXT)
		await _settle()
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and String(focused.name).begins_with(InventoryLayout.EQUIP_PREFIX) and UiProbe.is_fully_in_view(focused):
			reached[String(focused.name)] = true
	var hidden: Array[String] = []
	for piece: ItemView in pieces:
		if not reached.has(InventoryLayout.EQUIP_PREFIX + str(piece.item_id)):
			hidden.append(InventoryLayout.EQUIP_PREFIX + str(piece.item_id))
	assert_eq(hidden.size(), 0, "Todo Equipar fica à vista ao receber o foco do teclado; faltam %s." % str(hidden))
	var last: Button = _node(InventoryLayout.EQUIP_PREFIX + str(pieces.back().item_id)) as Button
	last.grab_focus()
	await _settle()
	var last_name: String = String(last.name)
	var market_id: int = _host.economy.peek_market_of(SETTLEMENTS[0]).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, "bread", 1).ok, "Mais um pão: a releitura refaz as linhas.")
	_goods_weight += 1
	_inventory.refresh()
	await _settle()
	var again: Control = get_viewport().gui_get_focus_owner()
	assert_eq(String(again.name) if again != null else "", last_name, "A releitura devolve o foco ao mesmo botão.")
	assert_true(again != null and UiProbe.is_fully_in_view(again), "E ele continua à vista depois de refeitas as linhas.")
	var sword: int = _first(SWORD)
	var light: int = _first(LIGHT)
	for item_id: int in [light, sword]:
		(_node(InventoryLayout.EQUIP_PREFIX + str(item_id)) as Button).grab_focus()
		await _settle()
		await _click(InventoryLayout.EQUIP_PREFIX + str(item_id))
	assert_eq([_slot_of(sword), _slot_of(light)], [WEAPON, ARMOR], "Os cliques valem também no pior caso.")
	_assert_clean_layout("pior caso, dois slots ocupados e a linha de resultado")
	await _click(InventoryLayout.CLOSE_NAME)
	assert_false(_inventory.is_open(), "O Fechar continua à vista e clicável.")


func test_escape_closes_the_panel() -> void:
	await _open()
	_press(ACTION_CANCEL)
	await _settle()
	assert_false(_inventory.is_open())
	assert_false(_node(InventoryLayout.PANEL_NAME).is_visible_in_tree(), "Esc tira o painel da tela.")


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## A tecla de verdade: a primeira que o InputMap liga à ação, passada pelo viewport.
func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)


func _open() -> void:
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre o painel.")
	await _settle()


## Clique de mouse no botão `node_name`, que precisa estar à vista e ativo.
func _click(node_name: String) -> void:
	var button: Button = _node(node_name) as Button
	assert_true(button != null and UiProbe.is_fully_in_view(button), "%s está à vista para o clique." % node_name)
	if button == null:
		return
	assert_false(button.disabled, "%s está ativo." % node_name)
	UiProbe.click(button)
	await _settle()


func _node(node_name: String) -> Control:
	return _inventory.find_child(node_name, true, false) as Control


func _assert_clean_layout(label: String) -> void:
	var controls: Array[Control] = UiProbe.visible_controls(_inventory)
	var panel: Control = _node(InventoryLayout.PANEL_NAME)
	var bands: Array[int] = []
	for child: Node in _node(InventoryLayout.TITLE_NAME).get_parent().get_children():
		bands.append(int((child as Control).size.y))
	var widest_good: float = 0.0
	for child: Node in _node(InventoryLayout.GOODS_NAME).get_children():
		widest_good = maxf(widest_good, (child as Control).get_combined_minimum_size().x)
	gut.p("MEDIDA %s: janela %s, painel %s, faixas %s, bem mais largo %d px, %d controles" % [label, get_viewport().get_visible_rect().size, UiProbe.screen_rect(panel), bands, int(widest_good), controls.size()])
	assert_gt(controls.size(), 10, "%s: há o que conferir." % label)
	var outside: Array[String] = UiProbe.outside_window(controls)
	assert_eq(outside.size(), 0, "%s, fora da janela: %s" % [label, "; ".join(outside)])
	var cut: Array[String] = UiProbe.cut_texts(controls)
	assert_eq(cut.size(), 0, "%s, texto cortado: %s" % [label, "; ".join(cut)])
	var over: Array[String] = UiProbe.overlaps(controls)
	assert_eq(over.size(), 0, "%s, sobreposição: %s" % [label, "; ".join(over)])


func _create(def_id: String) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, QUALITY)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _first(def_id: String) -> int:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.def_id == def_id:
			return view.item_id
	assert_true(false, "O jogador tem %s." % def_id)
	return 0


func _slot_of(item_id: int) -> String:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.item_id == item_id:
			return view.equipped_slot
	return "?"


## Uma unidade de cada um dos 10 bens, tirada do primeiro mercado que a tenha (`request_transfer_goods`, como o `CraftGame`).
func _give_every_good() -> void:
	var goods: Array = JSON.parse_string(FileAccess.get_file_as_string(GOODS_PATH))
	assert_eq(goods.size(), GOODS_COUNT, "Os bens do jogo.")
	for good: Dictionary in goods:
		var given: bool = false
		for settlement: String in SETTLEMENTS:
			var market_id: int = _host.economy.peek_market_of(settlement).market_id
			if not given and _host.economy.request_transfer_goods(market_id, _actor_id, str(good["id"]), 1).ok:
				given = true
				_goods_weight += int(good["weight"])
		assert_true(given, "Algum mercado tem %s." % good["id"])


func _carried_weight() -> int:
	var total: int = _goods_weight
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		total += view.weight
	return total
