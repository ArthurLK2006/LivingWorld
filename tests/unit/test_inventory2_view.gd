extends GutTest
## O rodapé e o cartão do Inventário 2.0 (`Inventory2View`) com uma ponte de teste que força a capacidade: a simulação real recusa passar do limite (criar item além dele falha), então o estado acima do limite só se alcança assim. O cartão da peça quebrada, o do jogo pausado, o sem nada escolhido e os textos dele também se conferem aqui.
## A tela vai dentro de um `SubViewport` do tamanho pedido, para conferir o pior caso na janela mínima. Sem janela de verdade: cor e desenho não são conferidos.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const SWORD_WEIGHT: int = 4
const QUALITY: int = 60
## A janela mal cabendo no mínimo (com a folga de cada lado) e a base do jogo.
const SIZES: Array[Vector2i] = [Vector2i(920, 590), Vector2i(1152, 648)]
const FRAMES_TO_SETTLE: int = 3
## Sem capacidade forçada: a ponte devolve a da simulação.
const NOT_FORCED: int = -1
## O que o rodapé mostra sempre, numa linha, da esquerda para a direita (estilo B): o título da carga, a barra, o peso contra o limite e a moeda com as moedas.
const FOOTER_PARTS: Array[String] = ["Inv2LoadTitle", "Inv2WeightBar", "Inv2Weight", "Inv2Coin", "Inv2Coins"]
## A trilha da barra tem de se distinguir do fundo do rodapé por pelo menos esta diferença de luminância (0 a 1) [HIP].
const MIN_TRACK_CONTRAST: float = 0.1

var _texts: UiText
var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: CapacityBridge
var _actor_id: int = 0


## A ponte real, só que a capacidade lida pode ser forçada.
class CapacityBridge:
	extends SimBridge

	var forced_capacity: int = NOT_FORCED
	## Liga o estado em que a ponte não devolve a mochila.
	var unavailable: bool = false

	func peek_inventory_view(actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
		if unavailable:
			return BridgePlayerEquipmentReplies.InventoryViewReply.new(Result.failure("test_unavailable", "A mochila não está disponível."))
		var reply: BridgePlayerEquipmentReplies.InventoryViewReply = super(actor_id)
		if forced_capacity != NOT_FORCED:
			reply.capacity = forced_capacity
		return reply


func before_all() -> void:
	var loaded_texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded_texts.result.ok, loaded_texts.result.message)
	_texts = loaded_texts.texts
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	var settlements: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(settlements.result.ok, settlements.result.message)
	_places = settlements.places
	for place: Place in _places:
		if place.id == MARKET_PLACE_ID:
			_market_position = place.position
	_economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(_economy_setup.result.ok, _economy_setup.result.message)
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


## O jogo real com o jogador nascido, a conta aberta e o relógio ANDANDO, e a mochila cheia até onde a simulação deixa.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = CapacityBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)
	var capacity: int = _bridge.peek_inventory_view(_actor_id).capacity
	while _bridge.peek_inventory_view(_actor_id).total_weight + SWORD_WEIGHT <= capacity:
		var created: ItemCreateResult = _host.character.request_create_item(_actor_id, SWORD, QUALITY)
		assert_true(created.result.ok, created.result.message)


func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func test_within_the_limit_the_footer_has_no_note_and_the_bar_shows_the_load() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	assert_false(_node(view, "Inv2OverNote").visible, "Dentro do limite: sem o aviso.")
	assert_ne((_node(view, "Inv2Weight") as Label).theme_type_variation, Inventory2Theme.WARN, "E o peso no texto comum.")
	assert_eq((_node(view, "Inv2Weight") as Label).text, _texts.get_text("ui.inventory2.weight", {"weight": reply.total_weight, "capacity": reply.capacity}))
	var bar: Inventory2Bar = _node(view, "Inv2WeightBar") as Inventory2Bar
	assert_eq(bar.current_fractions(), Inventory2Bar.fractions(float(reply.total_weight), float(reply.capacity)), "A barra mostra o peso contra a capacidade.")
	assert_eq(bar.fill_color(), Inventory2ThemeB.COLOR_LOAD_NEAR, "Mochila cheia: a barra no laranja forte de perto do limite.")
	_assert_footer_geometry(view, "dentro do limite")


func test_above_the_limit_the_note_appears_the_weight_turns_red_and_the_bar_overflows() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	var carried: int = _bridge.peek_inventory_view(_actor_id).total_weight
	_bridge.forced_capacity = carried - 1
	view.refresh()
	await _settle()
	var note: Label = _node(view, "Inv2OverNote") as Label
	assert_true(note.visible, "Acima do limite o aviso aparece.")
	assert_eq(note.text, _texts.get_text("ui.inventory2.over_note"))
	assert_eq((_node(view, "Inv2Weight") as Label).theme_type_variation, Inventory2Theme.WARN, "E o peso fica em vermelho.")
	assert_eq((_node(view, "Inv2Weight") as Label).text, _texts.get_text("ui.inventory2.weight", {"weight": carried, "capacity": carried - 1}))
	var bar: Inventory2Bar = _node(view, "Inv2WeightBar") as Inventory2Bar
	assert_eq(bar.current_fractions(), Inventory2Bar.fractions(float(carried), float(carried - 1)))
	assert_gt(bar.current_fractions().y, bar.current_fractions().x, "O excesso fica depois da marca do limite.")
	_bridge.forced_capacity = carried
	view.refresh()
	await _settle()
	assert_false(note.visible, "No limite exato o aviso some.")
	assert_ne((_node(view, "Inv2Weight") as Label).theme_type_variation, Inventory2Theme.WARN)


func test_without_the_backpack_the_footer_hides_and_comes_back_with_it() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	var footer: Control = _node(view, "Inv2Footer")
	assert_true(footer.visible, "Com a mochila lida, o rodapé aparece.")
	_bridge.unavailable = true
	view.refresh()
	await _settle()
	assert_false(footer.visible, "Sem a mochila o rodapé some: não fica peso, capacidade nem moedas velhos na tela.")
	_bridge.unavailable = false
	view.refresh()
	await _settle()
	assert_true(footer.visible, "Voltou a mochila, volta o rodapé.")


func test_the_footer_above_the_limit_fits_the_smallest_window_without_cuts_or_overlaps() -> void:
	for size: Vector2i in SIZES:
		var view: Inventory2View = await _open_in(size)
		_bridge.forced_capacity = _bridge.peek_inventory_view(_actor_id).total_weight - 1
		view.refresh()
		await _settle()
		assert_true(_node(view, "Inv2OverNote").visible, "O pior caso do rodapé: com o aviso.")
		for node_name: String in ["Inv2Footer", "Inv2LoadTitle", "Inv2Weight", "Inv2OverNote", "Inv2WeightBar", "Inv2Coin", "Inv2Coins"]:
			var node: Control = _node(view, node_name)
			assert_true(UiProbe.is_fully_in_view(node), "%s inteiro em %s: %s." % [node_name, size, UiProbe.screen_rect(node)])
		var controls: Array[Control] = UiProbe.visible_controls(view)
		assert_eq(UiProbe.outside_window(controls).size(), 0, "Fora da janela em %s: %s" % [size, "; ".join(UiProbe.outside_window(controls))])
		assert_eq(UiProbe.cut_texts(controls).size(), 0, "Texto cortado em %s: %s" % [size, "; ".join(UiProbe.cut_texts(controls))])
		assert_eq(UiProbe.overlaps(controls).size(), 0, "Sobreposição em %s: %s" % [size, "; ".join(UiProbe.overlaps(controls))])
		_assert_footer_geometry(view, "acima do limite em %s" % size)
		var weight: Rect2 = UiProbe.screen_rect(_node(view, "Inv2Weight"))
		var note: Rect2 = UiProbe.screen_rect(_node(view, "Inv2OverNote"))
		assert_true(UiProbe.screen_rect(_node(view, "Inv2Footer")).encloses(note), "O aviso fica dentro do rodapé em %s." % size)
		assert_gte(note.position.y, weight.end.y - UiProbe.SLACK_PX, "O aviso vem numa linha embaixo da linha do peso em %s." % size)
		var needed: Vector2 = _node(view, "Inv2Window").get_combined_minimum_size()
		assert_true(needed.x <= Inventory2Window.MIN_SIZE.x and needed.y <= Inventory2Window.MIN_SIZE.y, "Mesmo acima do limite o conteúdo cabe no mínimo prometido em %s: precisa de %s, o mínimo é %s." % [size, needed, Inventory2Window.MIN_SIZE])
		gut.p("MEDIDA acima do limite em %s: o conteúdo pede %s, o rodapé pede %s" % [size, needed, _node(view, "Inv2Footer").get_combined_minimum_size()])
		view.get_parent().free()
		_bridge.forced_capacity = NOT_FORCED


## O rodapé por dentro: é o painel de inserção, tudo cabe nele, o título da carga vem antes da barra, a barra antes do peso e este antes das moedas (a moeda antes do texto), a barra ocupa o espaço que sobra, e a trilha dela se distingue do fundo.
func _assert_footer_geometry(view: Inventory2View, label: String) -> void:
	var footer: Control = _node(view, "Inv2Footer")
	assert_eq(footer.theme_type_variation, Inventory2Theme.INSET, "O rodapé é o painel escuro (%s)." % label)
	var rects: Dictionary[String, Rect2] = {}
	for part: String in FOOTER_PARTS:
		rects[part] = UiProbe.screen_rect(_node(view, part))
		assert_true(UiProbe.screen_rect(footer).encloses(rects[part]), "%s dentro do rodapé (%s): %s em %s." % [part, label, rects[part], UiProbe.screen_rect(footer)])
	assert_lte(rects["Inv2LoadTitle"].end.x, rects["Inv2WeightBar"].position.x + UiProbe.SLACK_PX, "O título da carga vem antes da barra (%s)." % label)
	assert_lte(rects["Inv2WeightBar"].end.x, rects["Inv2Weight"].position.x + UiProbe.SLACK_PX, "A barra vem antes do peso (%s)." % label)
	assert_lte(rects["Inv2Weight"].end.x, rects["Inv2Coin"].position.x + UiProbe.SLACK_PX, "O peso vem antes das moedas (%s)." % label)
	assert_lte(rects["Inv2Coin"].end.x, rects["Inv2Coins"].position.x + UiProbe.SLACK_PX, "A moeda vem antes do texto das moedas (%s)." % label)
	assert_gt(rects["Inv2WeightBar"].size.x, rects["Inv2Weight"].size.x, "A barra ocupa o espaço que sobra, não só a largura do texto (%s)." % label)
	var inset: StyleBoxFlat = footer.get_theme_stylebox(&"panel") as StyleBoxFlat
	var track: Color = (_node(view, "Inv2WeightBar") as Inventory2Bar).track_color
	assert_gte(absf(track.get_luminance() - inset.bg_color.get_luminance()), MIN_TRACK_CONTRAST, "A parte vazia da barra aparece sobre o fundo do rodapé (%s)." % label)


func test_a_broken_piece_in_the_backpack_shows_the_broken_state_in_warning_and_cannot_be_equipped() -> void:
	var sword: int = _first_item(SWORD)
	_break(sword, SWORD)
	var view: Inventory2View = await _open_in(SIZES[1])
	view.select(Inventory2Entries.ITEM_KEY % sword)
	await _settle()
	var state: Label = _node(view, "Inv2DetailState") as Label
	assert_eq([state.text, state.theme_type_variation], [_texts.get_text("ui.inventory2.state.broken_backpack"), Inventory2Theme.WARN], "Quebrada na mochila: o estado em vermelho.")
	var action: Button = _node(view, "Inv2Action") as Button
	assert_eq([action.visible, action.disabled, action.text], [true, true, _texts.get_text("ui.inventory2.equip")], "O botão fica, desativado: peça quebrada não equipa.")


func test_a_broken_piece_in_its_slot_can_still_be_taken_out() -> void:
	var sword: int = _first_item(SWORD)
	var view: Inventory2View = await _open_in(SIZES[1])
	view.equip(sword)
	await _settle()
	_break(sword, SWORD)
	view.refresh()
	view.select(Inventory2Entries.ITEM_KEY % sword)
	await _settle()
	var state: Label = _node(view, "Inv2DetailState") as Label
	assert_eq([state.text, state.theme_type_variation], [_texts.get_text("ui.inventory2.state.broken_equipped"), Inventory2Theme.WARN], "Quebrada no slot: o estado em vermelho.")
	var action: Button = _node(view, "Inv2Action") as Button
	assert_eq([action.disabled, action.text], [false, _texts.get_text("ui.inventory2.unequip")], "A que já está no slot pode sair.")


func test_a_broken_equipped_piece_says_so_on_its_slot_and_in_wearing_now() -> void:
	var sword: int = _first_item(SWORD)
	var view: Inventory2View = await _open_in(SIZES[1])
	view.equip(sword)
	await _settle()
	var mark: Label = _node(view, "Inv2SlotBroken_weapon") as Label
	var art: Control = _node(view, "Inv2SlotIcon_weapon")
	assert_false(mark.visible, "Inteira: sem a palavra.")
	_break(sword, SWORD)
	view.refresh()
	await _settle()
	var word: String = _texts.get_text("ui.inventory2.broken_mark")
	assert_eq([mark.visible, mark.text, art.modulate], [true, word, Inventory2Tiles.BROKEN_TINT], "Quebrada: a palavra no cartão, não só a cor.")
	assert_false(UiProbe.screen_rect(art).intersects(UiProbe.screen_rect(mark)), "A imagem não cobre a palavra.")
	assert_false(_node(view, "Inv2SlotQuality_weapon").visible, "A palavra toma o lugar da qualidade.")
	var note: Label = _node(view, "Inv2WornNote_weapon") as Label
	assert_eq([note.text, (_node(view, "Inv2WornIcon_weapon") as Control).modulate], [word, Inventory2Tiles.BROKEN_TINT], "O Vestindo agora também diz.")
	assert_eq((_node(view, "Inv2DetailIcon") as Control).modulate, Inventory2Tiles.BROKEN_TINT, "E a imagem do cartão fica apagada.")
	view.unequip("weapon")
	await _settle()
	assert_false(mark.visible, "Fora do lugar: o cartão volta ao normal.")
	assert_ne(note.text, word)


func test_the_screen_texts_below_the_book_leave_while_it_is_open_and_come_back() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	view.close()
	var hud: CanvasLayer = CanvasLayer.new()
	view.get_parent().add_child(hud)
	view.open()
	assert_false(hud.visible, "Com o livro aberto, o texto da tela some.")
	view.close()
	assert_true(hud.visible, "Fechado, volta.")


func test_paused_the_button_stays_but_is_disabled() -> void:
	var sword: int = _first_item(SWORD)
	assert_true(_bridge.request_pause(true).ok)
	var view: Inventory2View = await _open_in(SIZES[1])
	view.select(Inventory2Entries.ITEM_KEY % sword)
	await _settle()
	var action: Button = _node(view, "Inv2Action") as Button
	assert_eq([action.visible, action.disabled, action.text], [true, true, _texts.get_text("ui.inventory2.equip")], "Pausado: o botão fica, desativado.")


func test_when_the_search_lists_nothing_the_card_shows_only_the_muted_phrase() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	assert_true(_node(view, "Inv2Action").visible, "Antes da busca há uma peça escolhida, com o botão.")
	view.set_query("zzz")
	await _settle()
	var phrase: Label = _node(view, "Inv2DetailName") as Label
	assert_eq([phrase.text, phrase.theme_type_variation], [_texts.get_text("ui.inventory2.detail.none"), Inventory2Theme.KEY], "Nada escolhido: só a frase, apagada.")
	for node_name: String in ["Inv2DetailIcon", "Inv2DetailState", "Inv2DetailRarity", "Inv2Field_type", "Inv2Field_weight", "Inv2Action"]:
		assert_false(_node(view, node_name).visible, "%s do item de antes não fica sem item escolhido." % node_name)


## Texto que falta não é pego pelas comparações com `get_text` (a chave ausente dá "[chave]" dos dois lados): por isso se confere aqui que as chaves existem, também as que vêm dos dados (espaço, raridade e categoria).
func test_the_row_labels_are_the_field_texts_and_every_text_the_card_can_show_exists() -> void:
	var view: Inventory2View = await _open_in(SIZES[1])
	view.select(Inventory2Entries.ITEM_KEY % _first_item(SWORD))
	await _settle()
	for field: String in ["type", "quality", "durability", "weight"]:
		var label_key: String = "column.durability" if field == "durability" else "field." + field
		assert_eq((_node(view, "Inv2Field_" + field).find_child("Inv2FieldKey", true, false) as Label).text, _texts.get_text("ui.inventory2." + label_key), "O rótulo da linha %s." % field)
	var keys: Array[String] = ["detail.none", "equip", "unequip", "value.quality", "value.durability", "rarity.common", "rarity.rare", "state.equipped", "state.backpack", "state.broken_equipped", "state.broken_backpack", "field.type", "field.quality", "field.durability", "field.quantity", "field.weight", "column.durability"]
	for def: ItemDef in _character_setup.items.items:
		keys.append_array(["type." + def.slot, "rarity." + def.rarity])
	for good: GoodDef in _economy_setup.definitions.goods:
		keys.append("type." + good.category)
	for key: String in keys:
		assert_true(_texts.has_key("ui.inventory2." + key), "Falta a chave ui.inventory2.%s: o cartão mostraria '[chave]'." % key)


## A tela aberta num `SubViewport` do tamanho pedido (ele some no fim do teste ou quando o teste o libera).
func _open_in(size: Vector2i) -> Inventory2View:
	var port: SubViewport = SubViewport.new()
	port.size = size
	add_child_autofree(port)
	var view: Inventory2View = Inventory2View.new()
	port.add_child(view)
	var frozen: Array[Node] = []
	assert_true(view.setup(_bridge, _texts, _actor_id, frozen))
	view.open()
	await _settle()
	return view


func _first_item(def_id: String) -> int:
	for item: ItemView in _host.character.peek_inventory(_actor_id).items:
		if item.def_id == def_id:
			return item.item_id
	assert_true(false, "O jogador tem %s." % def_id)
	return 0


## Gasta a peça até quebrar (durabilidade zero).
func _break(item_id: int, def_id: String) -> void:
	for def: ItemDef in _character_setup.items.items:
		if def.id == def_id:
			assert_true(_host.character.request_wear_item(_actor_id, item_id, def.durability_max).result.ok, "A peça quebrada de apoio.")
			return
	assert_true(false, "A definição '%s' deveria constar nos dados." % def_id)


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func _node(view: Node, node_name: String) -> Control:
	return view.find_child(node_name, true, false) as Control
