class_name Inventory2View
extends InventoryView
## O Inventário 2.0, a mochila do jogo, no estilo B (`docs/uxui/DIRECAO_VISUAL_B.md`); o painel anterior (`InventoryView`) volta com `LW_INVENTORY_CLASSIC=1` (`MainWorldView`). Herda dele o comportamento (tecla, Esc, congelar, bloqueio, pausa, `equip` e `unequip` pela ponte e o mesmo `InventoryViewModel`) e troca só o que se vê.
## Para o `open` herdado servir sem mudar o painel anterior, o `_layout` herdado recebe os dois nós que ele usa: o texto das dicas (aqui escondido) e o botão de fechar (o ✕ do alto).

const KEY: String = "ui.inventory2.%s"
## O desenho apagado de um slot que opera e está vazio.
const EMPTY_SLOT_ICONS: Dictionary[String, String] = {"weapon": "item_sword", "armor": "item_armor_light"}
const DIM: Color = Color(1.0, 1.0, 1.0, 0.35)
## A silhueta de um lugar do boneco sem peça ("slot_<lugar>", em `Inventory2Glyphs`) e o apagado dela nos lugares que ainda não operam.
const SLOT_GLYPH: String = "slot_%s"
const CLOSED_TINT: Color = Color(1.0, 1.0, 1.0, 0.55)
## A aba da barra de cima que é esta tela: as outras ainda não existem.
const NAV_HOME: String = "inventory"
## O arrasto (estilo B): da mochila para o cartão do lugar (equipa) e do cartão para a mochila (guarda). O que se leva é um dicionário com de onde veio (`from`), a peça (`item_id`), o lugar dela (`slot`) e a imagem (`icon`).
const DRAG_FROM_PACK: String = "pack"
const DRAG_FROM_SLOT: String = "slot"
const DRAG_PREVIEW_PX: float = 56.0
const DRAG_PREVIEW_ALPHA: float = 0.85
## A tecla que equipa a entrada em foco: só o Enter (o `ui_text_submit` do Godot). O `ui_accept` inclui o Espaço, que no mundo é o pulo: nas entradas ele só escolhe, como um clique.
const ACTION_EQUIP: StringName = &"ui_text_submit"
## Pela ordem de `Inventory2Entries.Category`.
const CATEGORY_KEYS: Array[String] = ["category.equipment", "category.consumables", "category.resources", "category.mission", "category.all"]
const SUBFILTER_KEYS: Array[String] = ["filter.all", "filter.weapons", "filter.armors", "filter.accessories", "filter.others"]
## Pela ordem de `Inventory2Entries.Order`; o botão de ordem roda na ordem de `ORDER_CYCLE`.
const ORDER_KEYS: Array[String] = ["sort.name", "sort.weight", "sort.quality", "sort.quantity"]
const ORDER_CYCLE: Array[int] = [Inventory2Entries.Order.QUALITY, Inventory2Entries.Order.NAME, Inventory2Entries.Order.WEIGHT, Inventory2Entries.Order.QUANTITY]

var _nodes: Inventory2Layout = Inventory2Layout.new()
var _entries: Array[Inventory2Entries.Entry] = []
var _category: int = Inventory2Entries.Category.ALL
var _subfilter: int = Inventory2Entries.Subfilter.ALL
var _order: int = Inventory2Entries.Order.QUALITY
var _query: String = ""
var _as_list: bool = false
var _selected: String = ""
var _detail: Inventory2Detail
var _hidden_layers: Inventory2HiddenLayers = Inventory2HiddenLayers.new()
## Há cartões acesos pelo arrasto (a beirada verde): ao fim dele o `_show_slots` os apaga.
var _drop_lit: bool = false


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
	root.theme = Inventory2ThemeB.build()
	add_child(root)
	_nodes.build(root)
	_detail = Inventory2Detail.new(_nodes.card, _texts)
	_layout.hints = _nodes.hints
	_layout.close_button = _nodes.close_button
	root.resized.connect(_fit_window.bind(root))
	_fit_window(root)
	_write_fixed()
	_connect_controls()
	# Com o livro aberto, os textos da tela que ficariam atrás dele somem.
	opened.connect(_hidden_layers.hide_below.bind(self))
	closed.connect(_hidden_layers.restore)
	refresh()
	return true


## Se a tela sair de cena ainda aberta, ela fecha: o que ela parou e o que ela escondeu voltam.
func _exit_tree() -> void:
	close()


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
	_filter_changed()


func toggle_mode() -> void:
	_as_list = not _as_list
	_show()
	_nodes.reveal(_selected)


## Os botões Grade e Lista: clicar no que já vale só o mantém marcado.
func _choose_mode(as_list: bool) -> void:
	if _as_list != as_list:
		toggle_mode()
		return
	_shown = ""
	_show()


func _next_order() -> void:
	set_order(ORDER_CYCLE[(ORDER_CYCLE.find(_order) + 1) % ORDER_CYCLE.size()])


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
	# Só depois de anotado o foco: mover os nós de lugar o solta.
	_nodes.arrange(_as_list)
	_show_filters()
	_show_entries()
	_show_slots()
	_detail.show(_model, Inventory2Entries.find(_entries, _selected), _is_paused)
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


## As entradas à mostra, na ordem da tela: no livro-razão em Tudo, grupo por grupo (a ordem escolhida vale dentro de cada um).
func _listed() -> Array[Inventory2Entries.Entry]:
	if not (_as_list and _category == Inventory2Entries.Category.ALL):
		return Inventory2Entries.filtered(_entries, _category, _subfilter, _query, _order)
	var grouped: Array[Inventory2Entries.Entry] = []
	for group: int in Inventory2Ledger.GROUPS:
		grouped.append_array(Inventory2Entries.filtered(_entries, group, Inventory2Entries.Subfilter.ALL, _query, _order))
	return grouped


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
	_nodes.close_button.tooltip_text = _word("close")
	_nodes.brand.name_label.text = _word("brand")
	_nodes.plaque_title.text = _word("page.inventory")
	for tab: String in _nodes.nav_tabs:
		var nav: Button = _nodes.nav_tabs[tab]
		nav.text = _word("nav." + tab)
		nav.set_pressed_no_signal(tab == NAV_HOME)
		if tab != NAV_HOME:
			nav.disabled = true
			nav.tooltip_text = _word("nav.soon")
	_nodes.over_note.text = _word("over_note")
	_nodes.load_title.text = _word("load_title")
	_nodes.equipment_title.text = _word("page.equipment")
	_nodes.backpack_title.text = _word("page.backpack")
	for slot: String in _nodes.slot_names:
		_nodes.slot_names[slot].text = _slot_word(slot)
	for attribute: String in _nodes.attributes:
		_nodes.attributes[attribute].text = _word("attr." + attribute)
		_nodes.attribute_values[attribute].text = _word("value.none")
	_nodes.attributes_note.text = _word("slots_note")
	for category: int in _nodes.categories:
		_nodes.categories[category].text = _word(CATEGORY_KEYS[category])
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].text = _word(SUBFILTER_KEYS[subfilter])
	_nodes.search.placeholder_text = _word("search")
	_nodes.mode_grid.text = _word("mode.grid")
	_nodes.mode.text = _word("mode.list")
	_nodes.ledger_title.text = _word("page.ledger")
	for column: String in _nodes.heads:
		_nodes.heads[column].text = _word("column." + ("item" if column == "name" else column))
	_nodes.worn.title.text = _word("worn_now")
	for slot: String in _nodes.worn.names:
		_nodes.worn.names[slot].text = _slot_word(slot)
	var unavailable: Array[Button] = [_nodes.categories[Inventory2Entries.Category.MISSION], _nodes.subfilters[Inventory2Entries.Subfilter.ACCESSORIES], _nodes.subfilters[Inventory2Entries.Subfilter.OTHERS]]
	for button: Button in unavailable:
		button.disabled = true
		button.tooltip_text = _word("slot_unavailable")


func _connect_controls() -> void:
	_nodes.close_button.pressed.connect(close)
	_nodes.nav_tabs[NAV_HOME].toggled.connect(_keep_home_tab)
	for category: int in _nodes.categories:
		_nodes.categories[category].pressed.connect(select_category.bind(category))
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].pressed.connect(select_subfilter.bind(subfilter))
	for slot: String in _nodes.slots:
		var plate: Button = _nodes.slots[slot]
		plate.pressed.connect(press_slot.bind(slot))
		plate.set_drag_forwarding(_drag_from_slot.bind(plate, slot), _can_drop_on_slot.bind(slot), _drop_on_slot.bind(slot))
	for page_part: Control in [_nodes.backpack_page, _nodes.scroll]:
		page_part.set_drag_forwarding(Callable(), _can_drop_on_pack, _drop_on_pack)
	# A ficha da peça também é mochila: o que nela não é botão (painel, espaçador) deixa o pedido de soltar subir até a página, porque o primeiro que o segura e recusa o encerra; o botão da ficha aceita por si.
	for node: Node in [_nodes.card] + _nodes.card.find_children("*", "Control", true, false):
		var part: Control = node as Control
		if part.mouse_filter == Control.MOUSE_FILTER_STOP and not part is BaseButton:
			part.mouse_filter = Control.MOUSE_FILTER_PASS
	_nodes.card.action.set_drag_forwarding(Callable(), _can_drop_on_pack, _drop_on_pack)
	_nodes.search.text_changed.connect(set_query)
	_nodes.order.pressed.connect(_next_order)
	_nodes.mode_grid.pressed.connect(_choose_mode.bind(false))
	_nodes.mode.pressed.connect(_choose_mode.bind(true))
	for column: String in Inventory2Ledger.ORDERS:
		_nodes.heads[column].pressed.connect(set_order.bind(Inventory2Ledger.ORDERS[column]))
	for slot: String in _nodes.worn.plates:
		_nodes.worn.plates[slot].pressed.connect(press_slot.bind(slot))
	_nodes.card.action.pressed.connect(act)
	_nodes.card.action.gui_input.connect(_action_input)


## A aba aberta é a deste inventário: clicar nela de novo não a desliga.
func _keep_home_tab(_is_on: bool) -> void:
	_nodes.nav_tabs[NAV_HOME].set_pressed_no_signal(true)


func _show_filters() -> void:
	for category: int in _nodes.categories:
		_nodes.categories[category].set_pressed_no_signal(category == _category)
	for subfilter: int in _nodes.subfilters:
		_nodes.subfilters[subfilter].set_pressed_no_signal(subfilter == _subfilter)
	_nodes.subfilter_bar.visible = _category == Inventory2Entries.Category.EQUIPMENT
	_nodes.mode_grid.set_pressed_no_signal(not _as_list)
	_nodes.mode.set_pressed_no_signal(_as_list)
	_nodes.order.text = _word(ORDER_KEYS[_order])
	for column: String in Inventory2Ledger.ORDERS:
		_nodes.heads[column].set_pressed_no_signal(Inventory2Ledger.ORDERS[column] == _order)


func _show_entries() -> void:
	_nodes.reset_tiles()
	_nodes.grid.visible = not _as_list
	_nodes.list.visible = _as_list
	var listed: Array[Inventory2Entries.Entry] = _listed()
	var group_shown: int = -1
	for entry: Inventory2Entries.Entry in listed:
		var broken: String = _word("broken_mark") if entry.item != null and entry.item.is_broken else ""
		var button: Button
		if _as_list:
			var group: int = Inventory2Ledger.group_of(entry)
			if _category == Inventory2Entries.Category.ALL and group != group_shown:
				group_shown = group
				_nodes.add_group(Inventory2Ledger.GROUPS[group], _word("category." + Inventory2Ledger.GROUPS[group]))
			button = _add_row(entry, broken)
		else:
			button = _nodes.add_tile(entry, _word("quantity", {"quantity": entry.quantity}) if entry.good != null else "", broken)
		button.tooltip_text = entry.name
		button.set_pressed_no_signal(entry.key == _selected)
		button.pressed.connect(select.bind(entry.key))
		button.gui_input.connect(_entry_input.bind(entry.key))
		button.set_drag_forwarding(_drag_from_entry.bind(button, entry.key), _can_drop_on_pack, _drop_on_pack)
	if not _as_list:
		_nodes.fill_blanks()
	_nodes.empty.visible = listed.is_empty()
	_nodes.empty.text = _word("empty") if _model.is_valid() else _texts.get_text(KEY_UNAVAILABLE)


func _add_row(entry: Inventory2Entries.Entry, broken: String) -> Button:
	if entry.item == null:
		# O bem não tem qualidade nem durabilidade.
		var none: String = _word("value.none")
		return _nodes.add_row(entry, none, none, broken)
	var durability: String = _word("value.durability_short", {"durability": entry.item.durability, "durability_max": entry.item.durability_max})
	return _nodes.add_row(entry, Inventory2Detail.tier_and_number(_texts, entry.item), durability, broken)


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


## O nome curto do lugar (o do tronco é "Tronco", para caber no cartão).
func _slot_word(slot: String) -> String:
	return _word("slot_short.armor" if slot == "armor" else "slot." + slot)


## O que a casa (ou a linha) da peça leva quando é arrastada; o bem não se veste: nada.
func drag_data_of_entry(key: String) -> Variant:
	var entry: Inventory2Entries.Entry = Inventory2Entries.find(_entries, key)
	if entry == null or entry.item == null:
		return null
	return {"from": DRAG_FROM_PACK, "item_id": entry.item.item_id, "slot": entry.item.slot, "icon": entry.icon_id}


## O que o cartão de um lugar com peça leva quando é arrastado; vazio ou fechado: nada.
func drag_data_of_slot(slot: String) -> Variant:
	var plate: Button = _nodes.slots.get(slot) as Button
	var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
	if plate == null or plate.disabled or piece == null:
		return null
	return {"from": DRAG_FROM_SLOT, "item_id": piece.item_id, "slot": slot, "icon": piece.def_id}


## O cartão de `slot` aceita a peça vinda da mochila que serve nele (e que ainda não está nele), com o jogo andando. Peça quebrada também cai: o `equip` herdado diz por que não veste.
func can_drop_on_slot(data: Variant, slot: String) -> bool:
	var plate: Button = _nodes.slots.get(slot) as Button
	if plate == null or plate.disabled or not _is_dragged(data, DRAG_FROM_PACK) or _is_game_paused():
		return false
	var row: InventoryViewModel.ItemRow = _model.item_row(int(data["item_id"]))
	return row != null and row.slot == slot and row.equipped_slot != slot


func drop_on_slot(data: Variant, slot: String) -> void:
	if can_drop_on_slot(data, slot):
		equip(int(data["item_id"]))


## A mochila aceita de volta a peça que veio de um cartão, com o jogo andando.
func can_drop_on_pack(data: Variant) -> bool:
	return _is_dragged(data, DRAG_FROM_SLOT) and not _is_game_paused()


func drop_on_pack(data: Variant) -> void:
	if can_drop_on_pack(data):
		unequip(str(data["slot"]))


func _is_dragged(data: Variant, from: String) -> bool:
	return data is Dictionary and (data as Dictionary).get("from") == from


func _drag_from_entry(_at: Vector2, source: Control, key: String) -> Variant:
	return _start_drag(source, drag_data_of_entry(key))


func _drag_from_slot(_at: Vector2, source: Control, slot: String) -> Variant:
	return _start_drag(source, drag_data_of_slot(slot))


func _can_drop_on_slot(_at: Vector2, data: Variant, slot: String) -> bool:
	return can_drop_on_slot(data, slot)


func _drop_on_slot(_at: Vector2, data: Variant, slot: String) -> void:
	drop_on_slot(data, slot)


func _can_drop_on_pack(_at: Vector2, data: Variant) -> bool:
	return can_drop_on_pack(data)


func _drop_on_pack(_at: Vector2, data: Variant) -> void:
	drop_on_pack(data)


## Sem nada para levar o arrasto não começa; com peça, a imagem dela, um pouco apagada, segue o mouse.
func _start_drag(source: Control, data: Variant) -> Variant:
	if data == null:
		return null
	var holder: Control = Control.new()
	holder.modulate.a = DRAG_PREVIEW_ALPHA
	var art: Inventory2Icon = Inventory2Nodes.icon(holder, "Inv2DragIcon", str(data["icon"]), DRAG_PREVIEW_PX)
	art.position = Vector2(DRAG_PREVIEW_PX, DRAG_PREVIEW_PX) * -0.5
	source.set_drag_preview(holder)
	return data


## Com a peça no ar, os cartões que a aceitam ganham a beirada verde; ao soltar (ou cancelar), voltam ao que eram.
func _notification(what: int) -> void:
	if _nodes.slots.is_empty():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		_light_drop_targets()
	elif what == NOTIFICATION_DRAG_END and _drop_lit:
		_drop_lit = false
		_show_slots()


func _light_drop_targets() -> void:
	var data: Variant = get_viewport().gui_get_drag_data()
	for slot: String in _nodes.slots:
		if can_drop_on_slot(data, slot):
			_nodes.slots[slot].theme_type_variation = Inventory2ThemeB.SLOT_DROP
			_drop_lit = true


## Só os lugares que a ponte lista operam; os demais ficam desligados, com o "em breve". Cada cartão mostra a silhueta bege do lugar quando está vazio ou fechado e, com peça, a imagem dela, o nome e a qualidade. A prévia segue a arma na mão.
func _show_slots() -> void:
	var operable: Array[String] = _model.slots()
	for slot: String in _nodes.slots:
		var plate: Button = _nodes.slots[slot]
		var icon: Inventory2Icon = _nodes.slot_icons[slot]
		var is_closed: bool = not operable.has(slot)
		var piece: InventoryViewModel.ItemRow = null if is_closed else _model.equipped_in(slot)
		plate.disabled = is_closed
		plate.theme_type_variation = Inventory2ThemeB.SLOT_ON if piece != null else Inventory2Theme.SLOT
		icon.icon_id = piece.def_id if piece != null else SLOT_GLYPH % slot
		icon.modulate = CLOSED_TINT if is_closed else Color.WHITE
		if is_closed:
			plate.tooltip_text = _word("slot_unavailable")
			Inventory2Slots.show_texts(plate, slot, _slot_word(slot), _word("slot_closed"))
		elif piece == null:
			plate.tooltip_text = _word("slot_empty")
			Inventory2Slots.show_texts(plate, slot, _slot_word(slot), _word("slot_empty"))
		else:
			plate.tooltip_text = "%s: %s" % [_slot_word(slot), _name_of(piece)]
			Inventory2Slots.show_texts(plate, slot, _name_of(piece), "")
		if piece == null:
			Inventory2Slots.show_quality(plate, slot, "", Color.WHITE, Color.WHITE)
		else:
			Inventory2Slots.show_quality(plate, slot, str(piece.quality), Inventory2Theme.tier_color(piece.quality_tier), Inventory2Theme.rarity_color(piece.rarity))
		Inventory2Slots.mark_broken(plate, slot, icon, _word("broken_mark") if piece != null and piece.is_broken else "")
	if _drop_lit:
		_light_drop_targets()
	var has_picture: bool = _nodes.preview.show_weapon(_model.equipped_in("weapon") != null)
	_nodes.preview_note.text = _word("preview.image" if has_picture else "preview.silhouette")
	_show_worn()


## O "Vestindo agora" da ficha grande: o que está em cada lugar que opera.
func _show_worn() -> void:
	# Sem inventário não se sabe o que está vestido: o quadro some em vez de dizer "vazio".
	_nodes.worn.visible = _as_list and _model.is_valid()
	for slot: String in Inventory2Worn.SLOTS:
		var piece: InventoryViewModel.ItemRow = _model.equipped_in(slot)
		if piece == null:
			_nodes.worn.show_slot(slot, EMPTY_SLOT_ICONS[slot], DIM, _word("slot_empty"), Inventory2Theme.COLOR_MUTED, _word("slot_empty"))
		elif piece.is_broken:
			# A linha de baixo diz a palavra no lugar da qualidade (que segue no cartão e na linha da peça).
			_nodes.worn.show_slot(slot, piece.def_id, Inventory2Tiles.BROKEN_TINT, _word("broken_mark"), Inventory2Theme.COLOR_WARN, _name_of(piece))
		else:
			_nodes.worn.show_slot(slot, piece.def_id, Color.WHITE, Inventory2Detail.tier_and_number(_texts, piece), Inventory2Theme.tier_color(piece.quality_tier), _name_of(piece))


## O rodapé: a carga ("X de Y") com a barra (a marca é o limite) e o aviso em vermelho quando passa; as moedas, aqui e na pílula do alto.
func _show_footer() -> void:
	var is_valid: bool = _model.is_valid()
	_nodes.footer.visible = is_valid
	_nodes.top_coins.text = str(_model.funds()) if is_valid else _word("value.none")
	if not is_valid:
		return
	var is_over: bool = _model.is_over_capacity()
	var carried: int = _model.total_weight()
	var limit: int = _model.capacity()
	_nodes.weight.text = _word("weight", {"weight": carried, "capacity": limit})
	_nodes.weight.theme_type_variation = Inventory2Theme.WARN if is_over else &""
	_nodes.over_note.visible = is_over
	_nodes.weight_bar.show_load(float(carried), float(limit))
	_nodes.coins.text = _word("coins", {"coins": _model.funds()})
