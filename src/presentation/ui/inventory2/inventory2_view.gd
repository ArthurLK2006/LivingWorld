class_name Inventory2View
extends InventoryView
## PROTÓTIPO visual V1 do Inventário 2.0 (ligado só por `LW_INVENTORY_V2=1`; o painel do jogo continua sendo a `InventoryView`). Herda dela o comportamento (tecla, Esc, congelar, bloqueio, pausa, `equip` e `unequip` pela ponte e o mesmo `InventoryViewModel`) e troca só o que se vê.
## Para o `open` herdado servir sem mudar o painel atual, o `_layout` herdado recebe os dois nós que ele usa: as dicas e o Fechar.

const KEY: String = "ui.inventory2.%s"
## O desenho apagado de um slot que opera e está vazio.
const EMPTY_SLOT_ICONS: Dictionary[String, String] = {"weapon": "item_sword", "armor": "item_armor_light"}
const DIM: Color = Color(1.0, 1.0, 1.0, 0.35)
const ACTION_NEXT: StringName = &"ui_focus_next"
## A tecla que equipa a entrada em foco: só o Enter (o `ui_text_submit` do Godot). O `ui_accept` inclui o Espaço, que no mundo é o pulo: nas entradas ele só escolhe, como um clique.
const ACTION_EQUIP: StringName = &"ui_text_submit"
const CATEGORY_KEYS: Array[String] = ["category.equipment", "category.consumables", "category.resources", "category.mission"]
const SUBFILTER_KEYS: Array[String] = ["filter.all", "filter.weapons", "filter.armors", "filter.accessories", "filter.others"]
const ORDER_KEYS: Array[String] = ["sort.name", "sort.weight", "sort.quality", "sort.quantity"]

var _nodes: Inventory2Layout = Inventory2Layout.new()
var _entries: Array[Inventory2Entries.Entry] = []
var _category: int = Inventory2Entries.Category.EQUIPMENT
var _subfilter: int = Inventory2Entries.Subfilter.ALL
var _order: int = Inventory2Entries.Order.NAME
var _query: String = ""
var _as_list: bool = false
var _selected: String = ""


func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if bridge == null or texts == null:
		push_error("Inventory2View.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_frozen.assign(frozen)
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Inventory2Theme.build()
	add_child(root)
	_nodes.build(root)
	_layout.hints = _nodes.hints
	_layout.close_button = _nodes.close_button
	root.resized.connect(_fit_window.bind(root))
	_fit_window(root)
	_write_fixed()
	_connect_controls()
	refresh()
	return true


func open() -> void:
	var was_open: bool = is_open()
	super()
	if is_open() and not was_open:
		_nodes.hint_bar.show_hints(_hint_list())


## As dicas do pé da janela: as teclas vêm do InputMap (se o jogador as trocar, a dica acompanha); o duplo clique é um gesto, não uma tecla.
func _hint_list() -> Array[Inventory2Hints.Hint]:
	return [
		Inventory2Hints.Hint.new([_key_of(InputActions.INVENTORY_TOGGLE), _key_of(ACTION_CANCEL)], _word("hint.close")),
		Inventory2Hints.Hint.new([_key_of(ACTION_NEXT)], _word("hint.focus")),
		Inventory2Hints.Hint.new([_key_of(ACTION_EQUIP)], _word("hint.equip")),
		Inventory2Hints.Hint.new([_word("hint.double_click")], _word("hint.equip")),
	]


func select_category(category: int) -> void:
	_category = category
	_subfilter = Inventory2Entries.Subfilter.ALL
	_filter_changed()


func select_subfilter(subfilter: int) -> void:
	_subfilter = subfilter
	_filter_changed()


func set_query(query: String) -> void:
	_query = query
	_filter_changed()


func set_order(order: int) -> void:
	_order = order
	_nodes.order.select(order)
	_filter_changed()


func toggle_mode() -> void:
	_as_list = not _as_list
	_show()


func select(key: String) -> void:
	_selected = key
	# O botão de alternância já mudou sozinho no clique: força o redesenho para a marca seguir a seleção.
	_shown = ""
	_show()


## Slot ocupado: seleciona a peça dele (o cartão oferece Desequipar). Vazio: nada.
func press_slot(slot: String) -> void:
	var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
	if piece != null:
		select(Inventory2Entries.ITEM_KEY % piece.item_id)


## O botão do cartão: equipa ou desequipa a peça selecionada.
func act() -> void:
	var entry: Inventory2Entries.Entry = Inventory2Entries.find(_entries, _selected)
	if entry == null or entry.item == null:
		return
	if entry.item.is_equipped():
		unequip(entry.item.equipped_slot)
	else:
		equip(entry.item.item_id)


## O Enter e o duplo clique numa entrada: escolhe e, sendo peça, pede para equipar. O bem só é escolhido. Peça já equipada, quebrada ou com o jogo pausado: a frase (ou o silêncio) é a do `equip` herdado.
func activate(key: String) -> void:
	select(key)
	var entry: Inventory2Entries.Entry = Inventory2Entries.find(_entries, key)
	if entry != null and entry.item != null:
		equip(entry.item.item_id)


## Digitando na busca, a tecla do inventário é letra: não fecha o painel.
func _input(event: InputEvent) -> void:
	if is_open() and _nodes.search.is_editing() and event.is_action_pressed(InputActions.INVENTORY_TOGGLE):
		return
	super(event)


func _show() -> void:
	_entries = Inventory2Entries.all(_model, _texts)
	if Inventory2Entries.find(_entries, _selected) == null:
		_selected = _first_listed()
	var digest: String = str([_model.signature(), _is_paused, _category, _subfilter, _order, _query, _as_list, _selected])
	if digest != _shown:
		_shown = digest
		_rebuild()
	_show_footer()
	_nodes.result.text = _result_text()


func _rebuild() -> void:
	var focus_key: String = _focused_key()
	var was_on_action: bool = is_inside_tree() and get_viewport().gui_get_focus_owner() == _nodes.card.action
	_show_filters()
	_show_entries()
	_show_slots()
	_show_detail()
	# O botão do cartão some e volta no redesenho e perde o foco: devolve-o (ou à entrada escolhida), para o teclado não ficar sem lugar.
	if was_on_action:
		if _nodes.card.action.visible and not _nodes.card.action.disabled:
			_nodes.card.action.grab_focus()
			return
		focus_key = _selected
	if not focus_key.is_empty():
		var again: Button = _nodes.tiles.get(focus_key) as Button
		if again != null:
			# A entrada recém-criada ainda não tem posição: com o acompanhamento do foco ligado, a rolagem saltaria e o segundo clique de um duplo clique cairia em outra peça.
			_nodes.scroll.follow_focus = false
			again.grab_focus()
			_nodes.scroll.follow_focus = true
		else:
			_focus_first()


func _focused_key() -> String:
	if not is_inside_tree():
		return ""
	var focused: Control = get_viewport().gui_get_focus_owner()
	for key: String in _nodes.tiles:
		if _nodes.tiles[key] == focused:
			return key
	return ""


## O foco vai à entrada selecionada ou à primeira; sem nenhuma, à aba da categoria.
func _focus_first() -> void:
	var tile: Button = _nodes.tiles.get(_selected) as Button
	if tile == null and not _nodes.tiles.is_empty():
		tile = _nodes.tiles.values()[0]
	if tile == null:
		tile = _nodes.categories[_category]
	tile.grab_focus()


func _listed() -> Array[Inventory2Entries.Entry]:
	return Inventory2Entries.filtered(_entries, _category, _subfilter, _query, _order)


func _first_listed() -> String:
	var listed: Array[Inventory2Entries.Entry] = _listed()
	return listed[0].key if not listed.is_empty() else ""


func _filter_changed() -> void:
	if Inventory2Entries.find(_listed(), _selected) == null:
		_selected = _first_listed()
	# Clicar de novo na aba ativa desliga o botão de alternância: o redesenho o religa.
	_shown = ""
	_show()


func _word(suffix: String, values: Dictionary = {}) -> String:
	return _texts.get_text(KEY % suffix, values)


## A janela acompanha o tamanho da tela (a janela do jogo muda de tamanho, e o teste também).
func _fit_window(root: Control) -> void:
	_nodes.fit_window(root.size)


func _write_fixed() -> void:
	_nodes.title.text = _word("title")
	_nodes.close_button.text = _word("close")
	_nodes.close_top.tooltip_text = _word("close")
	_nodes.over_note.text = _word("over_note")
	_nodes.tab_equipment.text = _word("tab.equipment")
	_nodes.tab_appearance.text = _word("tab.appearance")
	_nodes.tab_appearance.tooltip_text = _word("slot_unavailable")
	_nodes.preview_note.text = _word("preview.image" if _nodes.preview.load_picture() else "preview.silhouette")
	for attribute: String in _nodes.attributes:
		_nodes.attributes[attribute].text = _word("attr." + attribute)
	_nodes.attributes_note.text = _word("attr.later")
	for category: int in _nodes.categories:
		_nodes.categories[category].text = _word(CATEGORY_KEYS[category])
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].text = _word(SUBFILTER_KEYS[subfilter])
	_nodes.search.placeholder_text = _word("search")
	for key: String in ORDER_KEYS:
		_nodes.order.add_item(_word(key))
	var unavailable: Array[Button] = [_nodes.categories[Inventory2Entries.Category.MISSION], _nodes.subfilters[Inventory2Entries.Subfilter.ACCESSORIES], _nodes.subfilters[Inventory2Entries.Subfilter.OTHERS]]
	for button: Button in unavailable:
		button.disabled = true
		button.tooltip_text = _word("slot_unavailable")
	_nodes.category_icons[Inventory2Entries.Category.MISSION].modulate = DIM


func _connect_controls() -> void:
	_nodes.close_button.pressed.connect(close)
	_nodes.close_top.pressed.connect(close)
	_nodes.tab_equipment.pressed.connect(func() -> void: _nodes.tab_equipment.button_pressed = true)
	for category: int in _nodes.categories:
		_nodes.categories[category].pressed.connect(select_category.bind(category))
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].pressed.connect(select_subfilter.bind(subfilter))
	for slot: String in _nodes.slots:
		_nodes.slots[slot].pressed.connect(press_slot.bind(slot))
	_nodes.search.text_changed.connect(set_query)
	_nodes.order.item_selected.connect(set_order)
	_nodes.mode.pressed.connect(toggle_mode)
	_nodes.card.action.pressed.connect(act)
	_nodes.card.action.gui_input.connect(_action_input)


func _show_filters() -> void:
	for category: int in _nodes.categories:
		_nodes.categories[category].set_pressed_no_signal(category == _category)
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].set_pressed_no_signal(subfilter == _subfilter)
	_nodes.subfilter_bar.visible = _category == Inventory2Entries.Category.EQUIPMENT
	_nodes.mode.text = _word("mode.grid" if _as_list else "mode.list")


func _show_entries() -> void:
	_nodes.reset_tiles()
	_nodes.grid.visible = not _as_list
	_nodes.list.visible = _as_list
	var listed: Array[Inventory2Entries.Entry] = _listed()
	for entry: Inventory2Entries.Entry in listed:
		var badge: String = _word("quantity", {"quantity": entry.quantity}) if entry.good != null else ""
		var broken: String = _word("broken_mark") if entry.item != null and entry.item.is_broken else ""
		var button: Button
		if _as_list:
			button = _nodes.add_row(entry, _word("row", {"item": entry.name, "weight": entry.weight}), badge, broken)
		else:
			button = _nodes.add_tile(entry, badge, broken)
		button.tooltip_text = entry.name
		button.set_pressed_no_signal(entry.key == _selected)
		button.pressed.connect(select.bind(entry.key))
		button.gui_input.connect(_entry_input.bind(entry.key))
	_nodes.empty.visible = listed.is_empty()
	_nodes.empty.text = _word("empty") if _model.is_valid() else _texts.get_text(KEY_UNAVAILABLE)


## O segundo clique de um duplo clique no botão do cartão não vale: o primeiro troca "Equipar" por "Desequipar" e o segundo desfaria sem querer.
func _action_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.double_click and mouse.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()


## Na entrada, o Enter (`ACTION_EQUIP`) e o duplo clique com o botão ESQUERDO a ativam; o clique simples e o Espaço só escolhem.
func _entry_input(event: InputEvent, key: String) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	var is_double_click: bool = mouse != null and mouse.pressed and mouse.double_click and mouse.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed(ACTION_EQUIP, false, true) or is_double_click:
		get_viewport().set_input_as_handled()
		activate(key)


## Só os slots que a ponte lista operam; os demais ficam apagados, com cadeado e sem ação.
func _show_slots() -> void:
	var operable: Array[String] = _model.slots()
	for slot: String in _nodes.slots:
		var button: Button = _nodes.slots[slot]
		var icon: Inventory2Icon = _nodes.slot_icons[slot]
		var slot_name: String = _word("slot." + slot)
		button.disabled = not operable.has(slot)
		if button.disabled:
			button.text = slot_name
			button.tooltip_text = _word("slot_unavailable")
			icon.icon_id = Inventory2Icon.LOCK
			icon.modulate = DIM
			continue
		var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
		button.text = _word("slot_value", {"slot": slot_name, "item": _name_of(piece) if piece != null else _word("slot_empty")})
		button.tooltip_text = ""
		icon.icon_id = piece.def_id if piece != null else EMPTY_SLOT_ICONS.get(slot, Inventory2Icon.UNKNOWN)
		icon.modulate = Color.WHITE if piece != null else DIM


## O cartão da entrada escolhida: ícone e nome; da peça, o estado, a raridade e o botão; e as linhas chave/valor do que ela tem.
func _show_detail() -> void:
	var card: Inventory2Card = _nodes.card
	var entry: Inventory2Entries.Entry = Inventory2Entries.find(_entries, _selected)
	if entry == null:
		card.show_nothing(_word("detail.none"))
		return
	card.show_entry(entry.icon_id, entry.name)
	if entry.good != null:
		_field("type", _word("type." + entry.good.category))
		_field("quantity", str(entry.quantity))
		_field("weight", str(entry.weight))
		return
	var item: InventoryViewModel.ItemRow = entry.item
	var place: String = "equipped" if item.is_equipped() else "backpack"
	card.show_state(_word(("state.broken_" if item.is_broken else "state.") + place), item.is_broken)
	card.show_rarity(_word("rarity." + item.rarity), item.rarity)
	_field("type", _word("type." + item.slot))
	_field("quality", _word("value.quality", {"tier": _texts.get_text(KEY_QUALITY_TIER % item.quality_tier), "quality": item.quality}))
	_field("durability", _word("value.durability", {"durability": item.durability, "durability_max": item.durability_max}))
	_field("weight", str(entry.weight))
	# Peça quebrada não equipa, mas a que já está no slot pode sair.
	var can_act: bool = not _is_paused and not (item.is_broken and not item.is_equipped())
	card.show_action(_word("unequip" if item.is_equipped() else "equip"), can_act)


func _field(field: String, value: String) -> void:
	_nodes.card.set_field(field, _word("field." + field), value)


## O rodapé: o peso com a barra (a marca é o limite) e, acima dele, o texto em vermelho com o aviso; a capacidade e as moedas.
func _show_footer() -> void:
	var is_valid: bool = _model.is_valid()
	_nodes.footer.visible = is_valid
	if not is_valid:
		return
	var is_over: bool = _model.is_over_capacity()
	var carried: int = _model.total_weight()
	var limit: int = _model.capacity()
	_nodes.weight.text = _word("weight", {"weight": carried, "capacity": limit})
	_nodes.weight.theme_type_variation = Inventory2Theme.WARN if is_over else &""
	_nodes.over_note.visible = is_over
	_nodes.weight_bar.show_load(float(carried), float(limit))
	_nodes.capacity.text = _word("capacity", {"capacity": limit})
	_nodes.coins.text = _word("coins", {"coins": _model.funds()})
