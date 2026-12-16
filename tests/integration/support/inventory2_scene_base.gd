class_name Inventory2SceneBase
extends GutTest
## A montagem e os auxiliares comuns aos testes do Livro do mercador na cena real (não é um teste: sem o prefixo `test_`).
## O Livro do mercador (Inventário 2.0), a mochila do jogo (`LW_INVENTORY_CLASSIC=1` traz o painel anterior), na CENA PRINCIPAL REAL, sem janela, no padrão de test_inventory_real_scene.gd: jogo novo num host próprio, teclas do InputMap e mouse pelo viewport.
## [LIM] Sem janela não há pixel: desenho, cor e contraste não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const GOODS_PATH: String = "res://data/economy/goods.json"
const ITEMS_PATH: String = "res://data/character/items.json"
## A variável que traz de volta o painel anterior (`main_world_view.gd`); sem ela, o livro.
const CLASSIC_ENV: String = "LW_INVENTORY_CLASSIC"
const WIDTH_SETTING: String = "display/window/size/viewport_width"
const HEIGHT_SETTING: String = "display/window/size/viewport_height"
## A primeira mal comporta o tamanho mínimo da janela (`Inventory2Window.MIN_SIZE` mais a folga de cada lado); a segunda é a base do jogo.
const SIZES: Array[Vector2i] = [Vector2i(920, 590), Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1920, 1080)]
## As duas páginas do livro têm a mesma largura (conferido da base para cima).
const RATIO_FROM_WIDTH: int = 1152
const RATIO_TOLERANCE: float = 0.01
const SETTLEMENTS: Array[String] = ["test_settlement_a", "test_settlement_b", "test_settlement_c"]
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const QUALITY: int = 60
const CAPACITY: int = 60
const SWORD_WEIGHT: int = 4
const ACTION_CANCEL: StringName = &"ui_cancel"
## Quantos quadros depois de abrir o livro a janela já precisa estar no retângulo da conta (o primeiro quadro pode ainda estar esticado).
const WINDOW_SETTLE_FRAMES: int = 3

var _app: GameAppNode
var _original_host: SimulationHostNode
var _original_size: Vector2i
var _had_env: bool = false
var _old_env: String = ""
var _host: SimulationHostNode
var _main: Node
var _inventory: InventoryView
var _texts: UiText
var _actor_id: int = 0
var _goods_weight: int = 0
var _good_weights: Dictionary[String, int] = {}


## A área virtual que uma janela `size` dá com a escala do projeto (`canvas_items` e `expand`); sem escala é a própria janela.
func _virtual_for(size: Vector2i) -> Vector2:
	var root: Window = get_tree().root
	if root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED:
		return Vector2(size)
	var base: Vector2 = Vector2(root.content_scale_size)
	if size.x * base.y < size.y * base.x:
		return Vector2(base.x, floorf(base.x * size.y / size.x))
	return Vector2(floorf(base.y * size.x / size.y), base.y)


func before_each() -> void:
	_had_env = OS.has_environment(CLASSIC_ENV)
	_old_env = OS.get_environment(CLASSIC_ENV)
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts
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


func _enter(classic: bool = false) -> void:
	if classic:
		OS.set_environment(CLASSIC_ENV, "1")
	else:
		OS.unset_environment(CLASSIC_ENV)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var player: PlayerBody = _main.get_node("PlayerBody") as PlayerBody
	player.set_physics_process(false)
	_actor_id = player.get_actor_id()
	_inventory = _main.get_node("InventoryView") as InventoryView
	await _settle()


func _settle() -> void:
	for frame: int in 3:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


## A janela do livro tem o retângulo que a conta dá para a tela de agora e o que fecha o livro está inteiro à vista.
func _assert_window_in_place(label: String) -> void:
	var virtual: Vector2 = get_viewport().get_visible_rect().size
	assert_eq(UiProbe.screen_rect(_node("Inv2Window")), Inventory2Window.rect_for(virtual), "%s: a janela tem o retângulo da conta em %s." % [label, virtual])
	for node_name: String in ["Inv2Close", "Inv2CloseTop", "Inv2Hints"]:
		assert_true(UiProbe.is_fully_in_view(_node(node_name)), "%s: %s inteiro à vista: %s." % [label, node_name, UiProbe.screen_rect(_node(node_name))])


func _press(action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)


func _open() -> void:
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_inventory.is_open(), "A tecla abre o painel.")
	await _settle()


func _click(node_name: String) -> void:
	var button: Button = _node(node_name) as Button
	assert_true(button != null and UiProbe.is_fully_in_view(button) and not button.disabled, "%s à vista e ativo." % node_name)
	if button == null:
		return
	UiProbe.click(button)
	await _settle()


func _node(node_name: String) -> Control:
	return _inventory.find_child(node_name, true, false) as Control


## As chaves das entradas à mostra, na ordem da grade (ou da lista).
func _listed() -> Array[String]:
	var keys: Array[String] = []
	var container: Control = _node("Inv2Grid") if _node("Inv2Grid").visible else _node("Inv2List")
	for child: Node in container.get_children():
		# As casas vazias que completam a grade não são botões nem entradas.
		if child is Button:
			keys.append(String(child.name).trim_prefix("Inv2Entry_"))
	return keys


## O peso, a capacidade e a barra do rodapé são os da simulação.
func _assert_footer_matches_the_simulation(bar: Inventory2Bar) -> void:
	var view: BridgePlayerEquipmentReplies.InventoryViewReply = _app.peek_bridge().peek_inventory_view(_actor_id)
	assert_eq((_node("Inv2Weight") as Label).text, _texts.get_text("ui.inventory2.weight", {"weight": view.total_weight, "capacity": view.capacity}))
	assert_eq(bar.current_fractions(), Inventory2Bar.fractions(float(view.total_weight), float(view.capacity)), "A barra mostra o peso contra a capacidade.")


## Dentro do quadro de uma peça equipada, o ícone, o nome, o losango, o selo e o número da qualidade não se tocam (o `UiProbe` não vê filhos de um botão) e o selo fica na metade direita.
func _assert_tile_parts_apart(tile: Control) -> void:
	var parts: Dictionary[String, Rect2] = {}
	for part: String in ["Inv2Icon", "Inv2Name", "Inv2Gem", "Inv2Equipped", "Inv2Quality"]:
		parts[part] = UiProbe.screen_rect(tile.find_child(part, true, false) as Control)
	assert_gte(parts["Inv2Equipped"].position.x, UiProbe.screen_rect(tile).get_center().x, "O selo de equipado fica na metade direita do quadro.")
	assert_gt(parts["Inv2Quality"].size.y, 0.0, "O número da qualidade tem altura.")
	var names: Array = parts.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			assert_false(parts[names[i]].intersects(parts[names[j]]), "%s e %s se sobrepõem no quadro: %s e %s." % [names[i], names[j], parts[names[i]], parts[names[j]]])


func _assert_clean_layout(label: String) -> void:
	var controls: Array[Control] = UiProbe.visible_controls(_inventory)
	assert_gt(controls.size(), 40, "%s: há o que conferir." % label)
	var outside: Array[String] = UiProbe.outside_window(controls)
	assert_eq(outside.size(), 0, "%s, fora da janela: %s" % [label, "; ".join(outside)])
	var cut: Array[String] = UiProbe.cut_texts(controls)
	assert_eq(cut.size(), 0, "%s, texto cortado: %s" % [label, "; ".join(cut)])
	var over: Array[String] = UiProbe.overlaps(controls)
	assert_eq(over.size(), 0, "%s, sobreposição: %s" % [label, "; ".join(over)])


## O nome de cada quadro da grade fica DENTRO do quadro e aparece inteiro (defeito visto na captura de 05/12/2026).
func _assert_names_inside_tiles(label: String) -> void:
	for tile: Node in _inventory.find_children("Inv2Entry_*", "Button", true, false):
		var name_label: Label = tile.get_node_or_null("Inv2Name") as Label
		if name_label == null or not name_label.is_visible_in_tree():
			continue
		var inside: Rect2 = UiProbe.screen_rect(tile as Control).grow(0.5)
		assert_true(inside.encloses(UiProbe.screen_rect(name_label)), "%s: o nome \"%s\" sai do quadro: %s em %s." % [label, name_label.text, UiProbe.screen_rect(name_label), inside])
		assert_eq(name_label.get_visible_line_count(), name_label.get_line_count(), "%s: o nome \"%s\" aparece cortado." % [label, name_label.text])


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


## O texto do valor de uma linha do cartão.
func _field(field: String) -> String:
	return (_node("Inv2Field_" + field).find_child("Inv2FieldValue", true, false) as Label).text


func _entry_of(item_id: int) -> BridgePlayerEquipmentReplies.InventoryItemEntry:
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in _app.peek_bridge().peek_inventory_view(_actor_id).items:
		if entry.item_id == item_id:
			return entry
	return null


func _quality_of(item_id: int) -> float:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.item_id == item_id:
			return float(view.quality)
	return -1.0


func _slot_of(item_id: int) -> String:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if view.item_id == item_id:
			return view.equipped_slot
	return "?"


## Um de cada bem, na ordem dos dados, ENQUANTO O JOGO ACEITAR (P63). Os 21 bens do piloto somam peso 67 contra a capacidade 60 do jogador: o jogo recusa o que passa (`ECON_CAPACITY_EXCEEDED`), então o jogador nunca carrega um de cada, e o apoio também não (antes eram 10 bens, peso 29, e cabiam todos). O que o jogo recusa por peso fica no mercado; qualquer outra recusa (mercado sem o bem) continua reprovando o teste.
func _give_every_good() -> void:
	var left_out: Array[String] = []
	for good: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(GOODS_PATH)):
		var given: bool = false
		var too_heavy: bool = false
		for settlement: String in SETTLEMENTS:
			if given or too_heavy:
				continue
			var market_id: int = _host.economy.peek_market_of(settlement).market_id
			var sent: Result = _host.economy.request_transfer_goods(market_id, _actor_id, str(good["id"]), 1)
			if sent.ok:
				given = true
				_goods_weight += int(good["weight"])
				_good_weights[str(good["id"])] = int(good["weight"])
			elif sent.code == EconomyCodes.CAPACITY_EXCEEDED:
				too_heavy = true
		if too_heavy:
			left_out.append(str(good["id"]))
		else:
			assert_true(given, "Algum mercado tem %s." % good["id"])
	assert_lte(_goods_weight, CAPACITY, "Os bens dados cabem na capacidade do jogador.")
	assert_gt(_good_weights.size(), 0, "O apoio deu pelo menos um bem.")
	gut.p("APOIO: %d bens dados (peso %d de %d); ficaram no mercado por peso: %s" % [_good_weights.size(), _goods_weight, CAPACITY, left_out])


func _carried_weight() -> int:
	var total: int = _goods_weight
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		total += view.weight
	return total
