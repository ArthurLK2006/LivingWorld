extends GutTest
## LW-148b (PR 2 do inventário; docs/modules/presentation.md, P8): a interface da MOCHILA e do EQUIPAMENTO (`InventoryView`, `InventoryLayout` e `InventoryViewModel`), SEM janela, com o `character` e a economia REAIS (`res://data`), a ponte real e os textos reais (`data/text/pt_br.json`).
## Confere: a tecla (ação de evento) e `ui_cancel` abrem e fecham e o evento é tratado; os nós de `frozen` ficam parados e voltam como eram; os cartões, a mochila, os bens e o peso; equipar (livre, troca e "já equipada"), guardar e as recusas (quebrada e genérica) mudam o `character` e dizem a frase certa; relógio pausado = nada enviado; bloqueada ou sem `setup` = não abre; leitura que falha = "indisponível"; nenhum texto é chave que falta; a tela não pausa o relógio; a releitura só refaz os nós se algo mudou.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const BREAD: String = "bread"
const UNKNOWN_ID: int = 999999
const ACTION_CANCEL: StringName = &"ui_cancel"
const FAILED_CODE: String = "TEST_INVENTORY_READ_FAILED"
const HALF_TICK_S: float = 0.1
## Os textos do catálogo real que o jogador lê (a conta à mão do teste, sem montar frase com as chaves da tela).
const TEXT_EQUIPPED: String = "Você equipou Espada."
const TEXT_SWAPPED: String = "Você equipou Armadura pesada; Armadura leve voltou à mochila."
const TEXT_UNEQUIPPED: String = "Você guardou Espada na mochila."
const TEXT_ALREADY: String = "Espada já está equipada."
const TEXT_BROKEN_REFUSED: String = "Armadura pesada está quebrada e não pode ser equipada."
const TEXT_FAILED: String = "Não foi possível fazer isso agora."
const TEXT_PAUSED: String = "O jogo está pausado: equipar volta quando ele continuar."
const TEXT_UNAVAILABLE: String = "A mochila não está disponível agora."
const TEXT_EMPTY_SLOT: String = "vazio"
const TEXT_NO_PIECES: String = "Nenhuma peça na mochila."
const TEXT_NO_GOODS: String = "Nenhum bem."
## Todas as chaves `ui.inventory.*` que a tela usa (a lista é do teste: uma chave nova na tela sem frase no arquivo aparece como texto-chave nos outros testes).
const KEYS: Array[String] = ["title", "slot.weapon", "slot.armor", "empty_slot", "piece", "broken_tag", "weight", "weight_over", "backpack", "backpack_empty", "goods", "goods_empty", "good", "equip", "unequip", "close", "hints", "paused", "unavailable", "equipped", "swapped", "already", "unequipped", "broken_refused", "failed"]

var _texts: UiText
var _terrain: TerrainData
var _places: Array[Place] = []
var _market_position: Vector3
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup
var _host: SimulationHostNode
var _bridge: SpyBridge
var _actor_id: int = 0
var _market_id: int = 0
var _view: InventoryView
var _frozen_a: Node
var _frozen_b: Node
## As teclas da ação do inventário guardadas antes de um teste remapeá-la (o `after_each` as devolve, mesmo se o teste falhar).
var _saved_toggle_events: Array[InputEvent] = []
var _toggle_remapped: bool = false


## A ponte do teste: conta os pedidos de equipar, guardar, pausar e mudar a velocidade e as leituras, e pode falhar a leitura ou forçar a capacidade (o resto é a ponte real).
class SpyBridge:
	extends SimBridge

	var equip_calls: int = 0
	var unequip_calls: int = 0
	var pause_calls: int = 0
	var speed_calls: int = 0
	var reads: int = 0
	var fail_reads: bool = false
	var forced_capacity: int = -1

	func request_equip(actor_id: int, item_id: int) -> BridgePlayerEquipmentReplies.EquipReply:
		equip_calls += 1
		return super(actor_id, item_id)

	func request_unequip(actor_id: int, slot: String) -> BridgePlayerEquipmentReplies.EquipReply:
		unequip_calls += 1
		return super(actor_id, slot)

	func request_pause(is_paused: bool) -> Result:
		pause_calls += 1
		return super(is_paused)

	func request_speed(speed: int) -> Result:
		speed_calls += 1
		return super(speed)

	func peek_inventory_view(actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
		reads += 1
		if fail_reads:
			return BridgePlayerEquipmentReplies.InventoryViewReply.new(Result.failure(FAILED_CODE, "leitura recusada de propósito (duplo de teste)."))
		var reply: BridgePlayerEquipmentReplies.InventoryViewReply = super(actor_id)
		if forced_capacity >= 0:
			reply.capacity = forced_capacity
		return reply


## Um nó que só anota os eventos que chegam a ele sem ninguém os tratar.
class Sniffer:
	extends Node

	var seen: int = 0

	func _unhandled_input(_event: InputEvent) -> void:
		seen += 1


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


## O jogo real com o jogador nascido, a conta aberta, junto ao mercado e o relógio ANDANDO, e a tela ligada (fechada) a dois nós de `frozen` de modos diferentes.
func before_each() -> void:
	_host = SimulationHostNode.new()
	_host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	_bridge = SpyBridge.new(_host, _terrain, _places)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, _market_position, 0.0).ok)
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	assert_true(_bridge.request_pause(false).ok)
	_bridge.pause_calls = 0
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id
	_frozen_a = autofree(Node.new())
	_frozen_a.process_mode = Node.PROCESS_MODE_PAUSABLE
	_frozen_b = autofree(Node.new())
	_frozen_b.process_mode = Node.PROCESS_MODE_ALWAYS
	var frozen: Array[Node] = [_frozen_a, _frozen_b]
	_view = InventoryView.new()
	add_child_autofree(_view)
	assert_true(_view.setup(_bridge, _texts, _actor_id, frozen))


## Um quadro para os nós que a tela refez (`queue_free`) serem liberados antes de o GUT contar órfãos.
func after_each() -> void:
	if _toggle_remapped:
		InputMap.action_erase_events(InputActions.INVENTORY_TOGGLE)
		for event: InputEvent in _saved_toggle_events:
			InputMap.action_add_event(InputActions.INVENTORY_TOGGLE, event)
		_toggle_remapped = false
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func _add(def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _def(def_id: String) -> ItemDef:
	for def: ItemDef in _character_setup.items.items:
		if def.id == def_id:
			return def
	assert_true(false, "A definição '%s' deveria constar nos dados." % def_id)
	return null


func _break(item_id: int, def_id: String) -> void:
	assert_true(_host.character.request_wear_item(_actor_id, item_id, _def(def_id).durability_max).result.ok, "A peça quebrada de apoio.")


func _entry(item_id: int) -> BridgePlayerEquipmentReplies.InventoryItemEntry:
	for entry: BridgePlayerEquipmentReplies.InventoryItemEntry in _bridge.peek_inventory_view(_actor_id).items:
		if entry.item_id == item_id:
			return entry
	return null


func _state() -> String:
	return str([_host.character.serialize(), _host.economy.serialize()])


func _button(node_name: String) -> Button:
	return _view.find_child(node_name, true, false) as Button


func _label(node_name: String) -> Label:
	return _view.find_child(node_name, true, false) as Label


func _equip_button(item_id: int) -> Button:
	return _button(InventoryLayout.EQUIP_PREFIX + str(item_id))


func _piece_label(item_id: int) -> Label:
	return _label(InventoryLayout.PIECE_PREFIX + str(item_id))


func _result() -> String:
	return _label(InventoryLayout.RESULT_NAME).text


func _card_text(slot: String) -> String:
	return _label(InventoryLayout.SLOT_PIECE_PREFIX + slot).text


## "Espada · Bem-feito (60) · durabilidade 100/100 · peso 3" com os números do dado real, para a peça de definição `def_id`.
func _piece(def_id: String, label: String, tier: String, quality: int) -> String:
	var def: ItemDef = _def(def_id)
	return "%s · %s (%d) · durabilidade %d/%d · peso %d" % [label, tier, quality, def.durability_max, def.durability_max, def.weight]


func _buttons_named(pattern: String) -> Array[Node]:
	return _view.find_children(pattern, "Button", true, false)


func _enabled_pieces_buttons() -> int:
	var enabled: int = 0
	for button: Node in _buttons_named("InventoryEquip_*") + _buttons_named("InventoryUnequip_*"):
		if not (button as Button).disabled:
			enabled += 1
	return enabled


## Os textos de rótulo e botão que são uma chave que falta (o `UiText` devolve "[chave]").
func _missing_texts() -> Array[String]:
	var missing: Array[String] = []
	for node: Node in _view.find_children("*", "Label", true, false) + _view.find_children("*", "Button", true, false):
		var text: String = str(node.get("text"))
		if text.begins_with("[") and text.ends_with("]"):
			missing.append(text)
	return missing


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_the_toggle_action_opens_and_closes_and_ui_cancel_closes_and_the_event_is_handled() -> void:
	var sniffer: Sniffer = Sniffer.new()
	add_child_autofree(sniffer)
	watch_signals(_view)
	assert_false(_view.is_open(), "Nasce escondida.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_view.is_open(), "A ação do inventário abre.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_view.is_open(), "A mesma ação fecha.")
	_view.open()
	_press(ACTION_CANCEL)
	assert_false(_view.is_open(), "`ui_cancel` fecha.")
	assert_eq(sniffer.seen, 0, "Os eventos que a tela tratou não chegam adiante.")
	_press(ACTION_CANCEL)
	assert_eq(sniffer.seen, 1, "Fechada, `ui_cancel` não é da tela: segue adiante.")
	assert_signal_emit_count(_view, "opened", 2)
	assert_signal_emit_count(_view, "closed", 2)


func test_opening_freezes_the_nodes_and_closing_gives_each_back_its_own_mode() -> void:
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_PAUSABLE, Node.PROCESS_MODE_ALWAYS])
	_view.open()
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_DISABLED, Node.PROCESS_MODE_DISABLED], "Aberta, os dois param.")
	_view.close()
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_PAUSABLE, Node.PROCESS_MODE_ALWAYS], "Fechada, cada um volta ao modo que tinha.")


func test_the_panel_shows_a_card_per_slot_the_pieces_the_goods_and_the_weight() -> void:
	_view.open()
	assert_eq([_label(InventoryLayout.SLOT_PIECE_PREFIX + "weapon").text, _card_text("armor")], [TEXT_EMPTY_SLOT, TEXT_EMPTY_SLOT], "Sem peças, os dois cartões dizem vazio.")
	assert_eq([_label(InventoryLayout.BACKPACK_EMPTY_NAME).text, _label(InventoryLayout.GOODS_EMPTY_NAME).text], [TEXT_NO_PIECES, TEXT_NO_GOODS], "E a mochila e os bens também.")
	assert_eq(_enabled_pieces_buttons(), 0, "Nenhum botão de peça ativo.")
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 100)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 2, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	_view.refresh()
	var reply: BridgePlayerEquipmentReplies.InventoryViewReply = _bridge.peek_inventory_view(_actor_id)
	assert_eq(_label(InventoryLayout.TITLE_NAME).text, "Mochila e equipamento")
	assert_eq([_label(InventoryLayout.SLOT_TITLE_PREFIX + "weapon").text, _label(InventoryLayout.SLOT_TITLE_PREFIX + "armor").text], ["Arma", "Armadura"], "Um cartão por slot da ponte.")
	assert_eq(_card_text("weapon"), _piece(SWORD, "Espada", "Bem-feito", 60), "A peça equipada no cartão dela.")
	assert_eq(_card_text("armor"), TEXT_EMPTY_SLOT)
	assert_eq([_button(InventoryLayout.UNEQUIP_PREFIX + "weapon").disabled, _button(InventoryLayout.UNEQUIP_PREFIX + "armor").disabled], [false, true], "Só o cartão com peça tem o Guardar ativo.")
	assert_eq(_piece_label(armor).text, _piece(LIGHT, "Armadura leve", "Excelente", 100), "A armadura na mochila, com nível, durabilidade e peso.")
	assert_false(_equip_button(armor).disabled)
	assert_null(_piece_label(sword), "A equipada não está na lista da mochila.")
	assert_null(_label(InventoryLayout.BACKPACK_EMPTY_NAME), "A nota de mochila vazia some.")
	assert_eq(_label(InventoryLayout.GOOD_PREFIX + BREAD).text, "Pão: 2 (peso %d)" % (2 * _host.economy.peek_good(BREAD).weight), "O bem, a quantidade e o peso da pilha.")
	assert_eq(_label(InventoryLayout.WEIGHT_NAME).text, "Peso: %d / %d" % [reply.total_weight, reply.capacity])
	assert_eq(_missing_texts(), [], "Nenhum texto é chave que falta.")


func test_equipping_a_free_slot_changes_the_character_and_says_equipped() -> void:
	var sword: int = _add(SWORD, 60)
	_view.open()
	_equip_button(sword).pressed.emit()
	assert_eq(_entry(sword).equipped_slot, ItemDef.SLOT_WEAPON, "O `character` guarda a espada no slot.")
	assert_eq(_result(), TEXT_EQUIPPED)
	assert_eq(_card_text("weapon"), _piece(SWORD, "Espada", "Bem-feito", 60), "O cartão mostra a peça.")
	assert_null(_equip_button(sword), "E ela sai da lista da mochila (o botão velho não sobra).")
	assert_eq(_bridge.equip_calls, 1)


func test_swapping_says_which_piece_came_back_and_it_stays_in_the_backpack() -> void:
	var light: int = _add(LIGHT, 60)
	var heavy: int = _add(HEAVY, 60)
	assert_true(_bridge.request_equip(_actor_id, light).result.ok)
	_view.open()
	_equip_button(heavy).pressed.emit()
	assert_eq([_entry(heavy).equipped_slot, _entry(light).equipped_slot], [ItemDef.SLOT_ARMOR, ""], "A pesada ocupa o slot e a leve sai dele.")
	assert_eq(_result(), TEXT_SWAPPED, "A frase traz o nome da peça que voltou à mochila.")
	assert_not_null(_equip_button(light), "A leve continua na lista da mochila.")
	assert_false(_equip_button(light).disabled)
	assert_eq(_card_text("armor"), _piece(HEAVY, "Armadura pesada", "Bem-feito", 60))


func test_unequipping_returns_the_piece_and_says_unequipped() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	_view.open()
	_button(InventoryLayout.UNEQUIP_PREFIX + "weapon").pressed.emit()
	assert_eq(_entry(sword).equipped_slot, "", "A peça voltou à mochila.")
	assert_eq(_result(), TEXT_UNEQUIPPED)
	assert_eq([_card_text("weapon"), _button(InventoryLayout.UNEQUIP_PREFIX + "weapon").disabled], [TEXT_EMPTY_SLOT, true], "O cartão volta a vazio.")
	assert_not_null(_equip_button(sword), "A peça está na lista da mochila.")
	assert_eq(_bridge.unequip_calls, 1)


func test_a_stale_reading_that_equips_the_equipped_piece_says_already_and_changes_nothing() -> void:
	var sword: int = _add(SWORD, 60)
	_view.open()
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok, "Por trás da tela, a espada é equipada.")
	var saved: String = _state()
	_equip_button(sword).pressed.emit()
	assert_eq(_result(), TEXT_ALREADY, "Equipar o que já está equipado é sucesso sem efeito.")
	assert_eq(_state(), saved, "E nada muda.")


func test_a_broken_piece_has_its_button_disabled_and_a_forced_request_says_broken_refused() -> void:
	var sword: int = _add(SWORD, 60)
	var heavy: int = _add(HEAVY, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	_break(heavy, HEAVY)
	_view.open()
	assert_true(_equip_button(heavy).disabled, "O Equipar da quebrada fica desativado.")
	assert_true(_piece_label(heavy).text.ends_with(" · quebrada"), "A linha traz a marca de quebrada.")
	var saved: String = _state()
	_view.equip(heavy)
	assert_eq(_result(), TEXT_BROKEN_REFUSED, "Forçado, o `character` recusa e a tela diz que está quebrada.")
	assert_eq(_state(), saved, "E nada muda.")
	assert_eq(_bridge.equip_calls, 2, "O pedido foi (o da sala e o forçado): a recusa é do `character`.")
	assert_not_null(_equip_button(heavy), "A quebrada continua na mochila.")


func test_a_refused_unequip_says_failed_and_changes_nothing() -> void:
	_view.open()
	var saved: String = _state()
	_view.unequip(ItemDef.SLOT_ARMOR)
	assert_eq(_result(), TEXT_FAILED, "Slot vazio: a recusa do `character` vira a frase genérica.")
	assert_eq(_state(), saved)


func test_a_paused_clock_disables_the_buttons_and_sends_nothing() -> void:
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 60)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	assert_true(_bridge.request_pause(true).ok)
	_view.open()
	assert_eq(_enabled_pieces_buttons(), 0, "Pausado, nenhum Equipar nem Guardar fica ativo.")
	assert_eq(_result(), TEXT_PAUSED, "E a linha diz por quê.")
	_bridge.equip_calls = 0
	var saved: String = _state()
	_view.equip(sword)
	_view.unequip(ItemDef.SLOT_ARMOR)
	_equip_button(sword).pressed.emit()
	_button(InventoryLayout.UNEQUIP_PREFIX + "armor").pressed.emit()
	assert_eq([_bridge.equip_calls, _bridge.unequip_calls], [0, 0], "Nada é enviado.")
	assert_eq(_state(), saved)
	assert_eq(_missing_texts(), [])
	assert_true(_bridge.request_pause(false).ok)
	_view.refresh()
	assert_eq([_enabled_pieces_buttons(), _result()], [2, ""], "Andando, os dois botões voltam e o aviso some.")


func test_a_blocked_or_unset_view_does_not_open_with_the_key() -> void:
	var sniffer: Sniffer = Sniffer.new()
	add_child_autofree(sniffer)
	_view.set_blocked(true)
	_press(InputActions.INVENTORY_TOGGLE)
	_view.open()
	_view.toggle()
	assert_false(_view.is_open(), "Bloqueada, nada abre.")
	assert_eq(sniffer.seen, 1, "E a tecla não é tratada: segue adiante.")
	_view.set_blocked(false)
	_press(InputActions.INVENTORY_TOGGLE)
	assert_true(_view.is_open(), "Liberada, a tecla abre.")
	_view.set_blocked(true)
	assert_true(_view.is_open(), "Bloquear não fecha o painel que já está aberto.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_view.is_open(), "Mas a tecla ainda o fecha.")
	var unset: InventoryView = InventoryView.new()
	add_child_autofree(unset)
	unset.open()
	unset.toggle()
	unset.equip(1)
	unset.unequip(ItemDef.SLOT_WEAPON)
	unset.refresh()
	unset.tick(1.0)
	assert_false(unset.is_open(), "Sem `setup`, nada abre e nada quebra.")


func test_a_failing_reading_says_unavailable_and_leaves_no_enabled_button() -> void:
	var sword: int = _add(SWORD, 60)
	var armor: int = _add(LIGHT, 60)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	_view.open()
	assert_eq(_enabled_pieces_buttons(), 2, "Com leitura boa há Equipar e Guardar.")
	_bridge.fail_reads = true
	_view.refresh()
	assert_eq(_result(), TEXT_UNAVAILABLE)
	assert_eq([_enabled_pieces_buttons(), _buttons_named("InventoryEquip_*").size(), _buttons_named("InventoryUnequip_*").size()], [0, 0, 0], "Nenhum botão de peça sobra: a lista é vazia.")
	assert_null(_label(InventoryLayout.BACKPACK_EMPTY_NAME), "E nada diz 'mochila vazia' (não se sabe).")
	assert_false(_label(InventoryLayout.WEIGHT_NAME).visible, "Nenhum peso velho.")
	assert_false(_button(InventoryLayout.CLOSE_NAME).disabled, "O Fechar continua valendo.")
	var calls: int = _bridge.equip_calls
	_view.equip(sword)
	assert_eq(_bridge.equip_calls, calls, "Sem leitura não se envia nada.")
	assert_eq(_missing_texts(), [])
	_bridge.fail_reads = false
	_view.refresh()
	assert_eq([_enabled_pieces_buttons(), _result()], [2, ""], "A leitura boa de novo refaz tudo.")


func test_every_text_key_exists_in_the_catalogue_and_is_not_the_key_itself() -> void:
	for suffix: String in KEYS:
		var key: String = "ui.inventory." + suffix
		assert_true(_texts.has_key(key), "A chave %s existe no pt_br.json." % key)
		assert_ne(_texts.get_text(key), "[%s]" % key, "A frase de %s não é a chave." % key)
	for slot: String in ItemDefsLoader.SLOTS:
		assert_true(_texts.has_key("ui.inventory.slot.%s" % slot), "Cada slot da ponte tem título.")
	for tier: String in ["common", "well_made", "excellent"]:
		assert_true(_texts.has_key("quality_tier.%s.name" % tier))
	assert_true(_texts.get_text("ui.inventory.hints", {"toggle_key": "I", "cancel_key": "Esc"}).begins_with("I ou Esc"), "As dicas levam a tecla do inventário e a de fechar.")


func test_the_hints_name_the_keys_read_from_the_input_map() -> void:
	_view.open()
	var hints: String = _label(InventoryLayout.HINTS_NAME).text
	assert_true(hints.begins_with("I ou "), "A tecla do inventário vem do InputMap (hoje, I).")
	assert_false(hints.contains("{"), "Nenhum campo sem preencher.")


func test_the_panel_never_pauses_the_clock_or_changes_the_speed() -> void:
	var sword: int = _add(SWORD, 60)
	_view.open()
	_equip_button(sword).pressed.emit()
	_button(InventoryLayout.UNEQUIP_PREFIX + "weapon").pressed.emit()
	_view.close()
	assert_eq([_bridge.pause_calls, _bridge.speed_calls], [0, 0], "A tela não pediu pausa nem velocidade.")
	assert_false(_bridge.peek_time().is_paused, "E o relógio segue andando.")


func test_the_weight_line_warns_only_above_the_capacity() -> void:
	_add(SWORD, 60)
	_view.open()
	var weight: int = _bridge.peek_inventory_view(_actor_id).total_weight
	var capacity: int = _bridge.peek_inventory_view(_actor_id).capacity
	assert_eq(_label(InventoryLayout.WEIGHT_NAME).text, "Peso: %d / %d" % [weight, capacity])
	_bridge.forced_capacity = weight
	_view.refresh()
	assert_eq(_label(InventoryLayout.WEIGHT_NAME).text, "Peso: %d / %d" % [weight, weight], "No limite não há aviso.")
	_bridge.forced_capacity = weight - 1
	_view.refresh()
	assert_eq(_label(InventoryLayout.WEIGHT_NAME).text, "Peso: %d / %d (acima da capacidade)" % [weight, weight - 1], "Um acima, avisa.")


func test_it_rereads_every_quarter_second_only_while_open_and_rebuilds_only_what_changed() -> void:
	var sword: int = _add(SWORD, 60)
	var spare: int = _add(LIGHT, 60)
	_view.tick(10.0)
	assert_false(_view.is_open())
	var reads: int = _bridge.reads
	_view.tick(10.0)
	assert_eq(_bridge.reads, reads, "Fechada, não lê.")
	_view.open()
	reads = _bridge.reads
	var before: Button = _equip_button(spare)
	_view.tick(HALF_TICK_S)
	_view.tick(HALF_TICK_S)
	assert_eq(_bridge.reads, reads, "Antes de 0,25 s não relê.")
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok, "Por trás da tela, a espada é equipada.")
	_view.tick(HALF_TICK_S)
	assert_eq(_bridge.reads, reads + 1, "Passou de 0,25 s: relê.")
	assert_eq(_card_text("weapon"), _piece(SWORD, "Espada", "Bem-feito", 60), "A releitura mostra a mudança.")
	assert_true(_equip_button(spare) != before and not before.is_inside_tree(), "Mudou: os nós são refeitos e o velho sai da árvore.")
	var same: Button = _equip_button(spare)
	_view.refresh()
	assert_true(_equip_button(spare) == same and same.is_inside_tree(), "Nada mudou: os nós ficam (um clique em andamento não se perde).")


func test_the_focus_goes_to_the_first_enabled_button_and_survives_a_rebuild() -> void:
	var sword: int = _add(SWORD, 60)
	var light: int = _add(LIGHT, 60)
	var heavy: int = _add(HEAVY, 60)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	_view.open()
	assert_eq(get_viewport().gui_get_focus_owner(), _button(InventoryLayout.UNEQUIP_PREFIX + "weapon"), "O foco abre no primeiro botão ativo.")
	_equip_button(heavy).grab_focus()
	assert_true(_bridge.request_equip(_actor_id, light).result.ok, "Por trás da tela, a leve é equipada: a lista muda.")
	_view.refresh()
	assert_eq(get_viewport().gui_get_focus_owner(), _equip_button(heavy), "A lista foi refeita e o foco voltou ao mesmo botão.")
	_equip_button(heavy).pressed.emit()
	assert_true(get_viewport().gui_get_focus_owner() != null and (get_viewport().gui_get_focus_owner() as Button).is_inside_tree(), "Depois de o botão sumir, o foco vai para um botão que existe.")


## O painel e os botões só APARECEM de verdade (na árvore visível) com a tela aberta: os outros testes só leem texto e `disabled`, que não provam isso (o painel já nasceu invisível por engano e nenhum deles notou).
func test_the_panel_and_its_buttons_are_visible_in_the_tree_only_while_open() -> void:
	var sword: int = _add(SWORD, 60)
	var panel: Control = _view.find_child(InventoryLayout.PANEL_NAME, true, false) as Control
	assert_not_null(panel, "O painel existe.")
	assert_false(panel.is_visible_in_tree(), "Fechada, o painel não aparece.")
	_view.open()
	assert_true(panel.is_visible_in_tree(), "Aberta, o painel aparece.")
	for shown: Control in [_label(InventoryLayout.TITLE_NAME), _equip_button(sword), _button(InventoryLayout.CLOSE_NAME), _button(InventoryLayout.UNEQUIP_PREFIX + "weapon")]:
		assert_true(shown.is_visible_in_tree(), "%s aparece na tela." % shown.name)
	_view.close()
	assert_false(panel.is_visible_in_tree(), "Fechada de novo, o painel some.")
	assert_false(_equip_button(sword).is_visible_in_tree(), "E o botão some junto.")


func test_opening_and_closing_twice_emit_once_and_give_each_node_its_own_mode_back() -> void:
	watch_signals(_view)
	_view.open()
	_view.open()
	assert_signal_emit_count(_view, "opened", 1, "Aberta, abrir de novo não faz nada.")
	_view.close()
	_view.close()
	assert_signal_emit_count(_view, "closed", 1, "Fechada, fechar de novo não faz nada.")
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_PAUSABLE, Node.PROCESS_MODE_ALWAYS], "O segundo abrir não guardou o modo desligado como se fosse o original.")


func test_the_close_button_closes_the_panel_and_gives_the_nodes_back() -> void:
	watch_signals(_view)
	_view.open()
	_button(InventoryLayout.CLOSE_NAME).pressed.emit()
	assert_false(_view.is_open(), "O botão Fechar fecha.")
	assert_signal_emit_count(_view, "closed", 1)
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_PAUSABLE, Node.PROCESS_MODE_ALWAYS], "E devolve os nós que estavam parados.")


func test_reopening_clears_the_phrase_of_the_last_request() -> void:
	var sword: int = _add(SWORD, 60)
	_view.open()
	_equip_button(sword).pressed.emit()
	assert_eq(_result(), TEXT_EQUIPPED)
	_view.close()
	_view.open()
	assert_eq(_result(), "", "Reabrir não mostra a frase do pedido anterior.")


func test_a_durability_and_a_goods_quantity_change_show_up_while_open_without_reopening() -> void:
	var sword: int = _add(SWORD, 60)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	_view.open()
	var max_durability: int = _def(SWORD).durability_max
	assert_eq(_piece_label(sword).text, _piece(SWORD, "Espada", "Bem-feito", 60))
	assert_true(_host.character.request_wear_item(_actor_id, sword, 10).result.ok, "Por trás da tela, a espada gasta 10 de durabilidade.")
	_view.tick(InventoryView.REFRESH_INTERVAL_S)
	assert_true(_piece_label(sword).text.contains("durabilidade %d/%d" % [max_durability - 10, max_durability]), "A durabilidade nova aparece sem reabrir.")
	assert_true(_label(InventoryLayout.GOOD_PREFIX + BREAD).text.begins_with("Pão: 1 "), "Uma unidade de pão.")
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok, "Por trás da tela, compra mais um pão.")
	_view.tick(InventoryView.REFRESH_INTERVAL_S)
	assert_true(_label(InventoryLayout.GOOD_PREFIX + BREAD).text.begins_with("Pão: 2 "), "A quantidade nova do bem aparece sem reabrir.")


## A dica da tecla vem do `InputMap` e não de uma letra escrita na tela: com a ação remapeada para J, a dica acompanha (o `after_each` devolve a tecla de verdade).
func test_the_hints_follow_the_key_the_action_has_in_the_input_map_now() -> void:
	_saved_toggle_events = InputMap.action_get_events(InputActions.INVENTORY_TOGGLE)
	_toggle_remapped = true
	InputMap.action_erase_events(InputActions.INVENTORY_TOGGLE)
	var remapped: InputEventKey = InputEventKey.new()
	remapped.physical_keycode = KEY_J
	InputMap.action_add_event(InputActions.INVENTORY_TOGGLE, remapped)
	_view.open()
	assert_true(_label(InventoryLayout.HINTS_NAME).text.begins_with("J ou "), "A dica leva a tecla que a ação tem agora.")
