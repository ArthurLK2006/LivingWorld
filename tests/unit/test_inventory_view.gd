extends GutTest
## LW-148b (PR 2 do inventário; docs/modules/presentation.md, P8): o COMPORTAMENTO da mochila e do equipamento (`InventoryView`), pela tela do jogo que o estende (`Inventory2View`, o Livro do mercador), SEM janela, com o `character` e a economia REAIS (`res://data`), a ponte real e os textos reais (`data/text/pt_br.json`).
## Confere: a tecla (ação de evento) e `ui_cancel` abrem e fecham e o evento é tratado; os nós de `frozen` ficam parados e voltam como eram; equipar (troca e "já equipada"), guardar e as recusas (quebrada e genérica) mudam o `character` e dizem a frase certa; relógio pausado = nada enviado; bloqueada ou sem `setup` = não abre; leitura que falha = "indisponível"; nenhum texto é chave que falta; a tela não pausa o relógio; a releitura só refaz os nós se algo mudou. O painel anterior saiu do jogo (17/12, P62 = B): o que ele desenhava é conferido nos testes do Livro (`test_inventory2_*`).

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1483
const SETTLEMENT: String = "test_settlement_a"
const MARKET_PLACE_ID: String = "a_market_01"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const BREAD: String = "bread"
const QUALITY: int = 60
const ACTION_CANCEL: StringName = &"ui_cancel"
const FAILED_CODE: String = "TEST_INVENTORY_READ_FAILED"
const HALF_TICK_S: float = 0.1
const VIEW_SIZE: Vector2i = Vector2i(1152, 648)
const FRAMES_TO_SETTLE: int = 3
## Os textos do catálogo real que o jogador lê (a conta à mão do teste, sem montar frase com as chaves da tela).
const TEXT_EQUIPPED: String = "Você equipou Espada."
const TEXT_SWAPPED: String = "Você equipou Armadura pesada; Armadura leve voltou à mochila."
const TEXT_ALREADY: String = "Espada já está equipada."
const TEXT_BROKEN_REFUSED: String = "Armadura pesada está quebrada e não pode ser equipada."
const TEXT_FAILED: String = "Não foi possível fazer isso agora."
const TEXT_PAUSED: String = "O jogo está pausado: equipar volta quando ele continuar."
const TEXT_UNAVAILABLE: String = "A mochila não está disponível agora."
## Todas as chaves `ui.inventory.*` que o comportamento usa (a lista é do teste: uma chave nova sem frase no arquivo aparece como texto-chave nos outros testes).
const KEYS: Array[String] = ["paused", "unavailable", "equipped", "swapped", "already", "unequipped", "broken_refused", "failed"]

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
var _port: SubViewport
var _view: Inventory2View
var _frozen_a: Node
var _frozen_b: Node


## A ponte do teste: conta os pedidos de equipar, guardar, pausar e mudar a velocidade e as leituras, e pode falhar a leitura (o resto é a ponte real).
class SpyBridge:
	extends SimBridge

	var equip_calls: int = 0
	var unequip_calls: int = 0
	var pause_calls: int = 0
	var speed_calls: int = 0
	var reads: int = 0
	var fail_reads: bool = false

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
		return super(actor_id)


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


## O jogo real com o jogador nascido, a conta aberta, junto ao mercado e o relógio ANDANDO, e a tela ligada (fechada) a dois nós de `frozen` de modos diferentes, num `SubViewport`.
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
	_port = SubViewport.new()
	_port.size = VIEW_SIZE
	add_child_autofree(_port)
	_view = Inventory2View.new()
	_port.add_child(_view)
	assert_true(_view.setup(_bridge, _texts, _actor_id, frozen))


## Um quadro para os nós que a tela refez (`queue_free`) serem liberados antes de o GUT contar órfãos.
func after_each() -> void:
	await get_tree().process_frame
	_host.runner.finish()
	_host.free()


func _add(def_id: String, quality: int = QUALITY) -> int:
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


func _node(node_name: String) -> Control:
	return _view.find_child(node_name, true, false) as Control


func _button(node_name: String) -> Button:
	return _node(node_name) as Button


## O botão do cartão da entrada escolhida: Equipar ou Desequipar.
func _action() -> Button:
	return _button("Inv2Action")


func _tile(item_id: int) -> Button:
	return _button("Inv2Entry_item_%d" % item_id)


## Escolhe a peça (como um clique na entrada) e aperta o botão do cartão.
func _press_action_on(item_id: int) -> void:
	_view.select("item_%d" % item_id)
	_action().pressed.emit()


func _slot_tooltip(slot: String) -> String:
	return _button("Inv2Slot_" + slot).tooltip_text


func _field(field: String) -> String:
	return (_node("Inv2Field_" + field).find_child("Inv2FieldValue", true, false) as Label).text


func _result() -> String:
	return (_node("Inv2Result") as Label).text


func _listed_count() -> int:
	return _view.find_children("Inv2Entry_*", "Button", true, false).size()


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
	_port.push_input(event)


func _settle() -> void:
	for frame: int in FRAMES_TO_SETTLE:
		await get_tree().process_frame


func test_the_toggle_action_opens_and_closes_and_ui_cancel_closes_and_the_event_is_handled() -> void:
	var sniffer: Sniffer = Sniffer.new()
	_port.add_child(sniffer)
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


func test_no_text_on_the_book_is_a_missing_key() -> void:
	var sword: int = _add(SWORD)
	_add(LIGHT)
	var heavy: int = _add(HEAVY)
	_break(heavy, HEAVY)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 2, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	_view.open()
	for is_list: bool in [false, true]:
		for key: String in ["item_%d" % sword, "item_%d" % heavy, "good_" + BREAD]:
			_view.select(key)
			assert_eq(_missing_texts(), [], "Nenhum texto é chave que falta (lista %s, escolhida %s)." % [is_list, key])
		_view.toggle_mode()


func test_swapping_says_which_piece_came_back_and_it_stays_in_the_backpack() -> void:
	var light: int = _add(LIGHT)
	var heavy: int = _add(HEAVY)
	assert_true(_bridge.request_equip(_actor_id, light).result.ok)
	_view.open()
	_press_action_on(heavy)
	assert_eq([_entry(heavy).equipped_slot, _entry(light).equipped_slot], [ItemDef.SLOT_ARMOR, ""], "A pesada ocupa o slot e a leve sai dele.")
	assert_eq(_result(), TEXT_SWAPPED, "A frase traz o nome da peça que voltou à mochila.")
	assert_not_null(_tile(light), "A leve continua na mochila.")
	_view.select("item_%d" % light)
	assert_false(_action().disabled, "E pode ser vestida de volta.")
	assert_eq(_slot_tooltip("armor"), "%s: %s" % [_texts.get_text("ui.inventory2.slot_short.armor"), _texts.get_text("item.item_armor_heavy.name")], "O lugar mostra a pesada.")


func test_a_stale_reading_that_equips_the_equipped_piece_says_already_and_changes_nothing() -> void:
	var sword: int = _add(SWORD)
	_view.open()
	_view.select("item_%d" % sword)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok, "Por trás da tela, a espada é equipada.")
	var saved: String = _state()
	_action().pressed.emit()
	assert_eq(_result(), TEXT_ALREADY, "Equipar o que já está equipado é sucesso sem efeito.")
	assert_eq(_state(), saved, "E nada muda.")


func test_a_broken_piece_has_its_button_disabled_and_a_forced_request_says_broken_refused() -> void:
	var sword: int = _add(SWORD)
	var heavy: int = _add(HEAVY)
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok)
	_break(heavy, HEAVY)
	_view.open()
	_view.select("item_%d" % heavy)
	assert_true(_action().disabled, "O Equipar da quebrada fica desativado.")
	assert_eq((_node("Inv2DetailState") as Label).text, _texts.get_text("ui.inventory2.state.broken_backpack"), "A ficha diz que está quebrada.")
	var saved: String = _state()
	_view.equip(heavy)
	assert_eq(_result(), TEXT_BROKEN_REFUSED, "Forçado, o `character` recusa e a tela diz que está quebrada.")
	assert_eq(_state(), saved, "E nada muda.")
	assert_eq(_bridge.equip_calls, 2, "O pedido foi (o da sala e o forçado): a recusa é do `character`.")
	assert_not_null(_tile(heavy), "A quebrada continua na mochila.")


func test_a_refused_unequip_says_failed_and_changes_nothing() -> void:
	_view.open()
	var saved: String = _state()
	_view.unequip(ItemDef.SLOT_ARMOR)
	assert_eq(_result(), TEXT_FAILED, "Slot vazio: a recusa do `character` vira a frase genérica.")
	assert_eq(_state(), saved)


func test_a_paused_clock_disables_the_buttons_and_sends_nothing() -> void:
	var sword: int = _add(SWORD)
	var armor: int = _add(LIGHT)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	assert_true(_bridge.request_pause(true).ok)
	_view.open()
	for item_id: int in [sword, armor]:
		_view.select("item_%d" % item_id)
		assert_true(_action().disabled, "Pausado, nem Equipar nem Desequipar ficam ativos.")
	assert_eq(_result(), TEXT_PAUSED, "E a linha diz por quê.")
	_bridge.equip_calls = 0
	var saved: String = _state()
	_view.equip(sword)
	_view.unequip(ItemDef.SLOT_ARMOR)
	_press_action_on(sword)
	_press_action_on(armor)
	assert_eq([_bridge.equip_calls, _bridge.unequip_calls], [0, 0], "Nada é enviado.")
	assert_eq(_state(), saved)
	assert_eq(_missing_texts(), [])
	assert_true(_bridge.request_pause(false).ok)
	_view.refresh()
	for row: Array in [[sword, "ui.inventory2.equip"], [armor, "ui.inventory2.unequip"]]:
		_view.select("item_%d" % row[0])
		assert_eq([_action().text, _action().disabled], [_texts.get_text(row[1]), false], "Andando, Equipar (a solta) e Desequipar (a vestida) voltam, ativos.")
	assert_eq(_result(), "", "E o aviso some.")


func test_a_blocked_or_unset_view_does_not_open_with_the_key() -> void:
	var sniffer: Sniffer = Sniffer.new()
	_port.add_child(sniffer)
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
	assert_true(_view.is_open(), "Bloquear não fecha a tela que já está aberta.")
	_press(InputActions.INVENTORY_TOGGLE)
	assert_false(_view.is_open(), "Mas a tecla ainda a fecha.")
	var unset: Inventory2View = Inventory2View.new()
	_port.add_child(unset)
	unset.open()
	unset.toggle()
	unset.equip(1)
	unset.unequip(ItemDef.SLOT_WEAPON)
	unset.refresh()
	unset.tick(1.0)
	assert_false(unset.is_open(), "Sem `setup`, nada abre e nada quebra.")


func test_a_failing_reading_says_unavailable_and_leaves_no_enabled_button() -> void:
	var sword: int = _add(SWORD)
	var armor: int = _add(LIGHT)
	assert_true(_bridge.request_equip(_actor_id, armor).result.ok)
	_view.open()
	_view.select("item_%d" % sword)
	assert_false(_action().disabled, "Com leitura boa há Equipar.")
	_bridge.fail_reads = true
	_view.refresh()
	assert_eq(_result(), TEXT_UNAVAILABLE)
	assert_eq(_listed_count(), 0, "Nenhuma entrada sobra: a lista é vazia.")
	assert_false(_action().is_visible_in_tree(), "Nem o botão do cartão.")
	assert_eq([_button("Inv2Slot_weapon").disabled, _button("Inv2Slot_armor").disabled], [true, true], "Nem os lugares do boneco.")
	assert_eq((_node("Inv2Empty") as Label).text, TEXT_UNAVAILABLE, "E nada diz que a mochila está vazia (não se sabe).")
	assert_false(_node("Inv2Footer").visible, "Nenhum peso velho.")
	assert_false(_button("Inv2Close").disabled, "O ✕ continua valendo.")
	var calls: int = _bridge.equip_calls
	_view.equip(sword)
	assert_eq(_bridge.equip_calls, calls, "Sem leitura não se envia nada.")
	assert_eq(_missing_texts(), [])
	_bridge.fail_reads = false
	_view.refresh()
	_view.select("item_%d" % sword)
	assert_eq([_action().disabled, _result()], [false, ""], "A leitura boa de novo refaz tudo.")


func test_every_text_key_exists_in_the_catalogue_and_is_not_the_key_itself() -> void:
	for suffix: String in KEYS:
		var key: String = "ui.inventory." + suffix
		assert_true(_texts.has_key(key), "A chave %s existe no pt_br.json." % key)
		assert_ne(_texts.get_text(key), "[%s]" % key, "A frase de %s não é a chave." % key)
	for slot: String in ItemDefsLoader.SLOTS:
		var title_key: String = "ui.inventory2.slot_short.armor" if slot == ItemDef.SLOT_ARMOR else "ui.inventory2.slot." + slot
		assert_true(_texts.has_key(title_key), "Cada slot da ponte tem título no Livro (o da armadura é o curto).")
	for tier: String in ["common", "well_made", "excellent"]:
		assert_true(_texts.has_key("quality_tier.%s.name" % tier))


func test_the_panel_never_pauses_the_clock_or_changes_the_speed() -> void:
	var sword: int = _add(SWORD)
	_view.open()
	_press_action_on(sword)
	_press_action_on(sword)
	_view.close()
	assert_eq([_bridge.equip_calls, _bridge.unequip_calls], [1, 1], "Os dois pedidos foram feitos.")
	assert_eq([_bridge.pause_calls, _bridge.speed_calls], [0, 0], "A tela não pediu pausa nem velocidade.")
	assert_false(_bridge.peek_time().is_paused, "E o relógio segue andando.")


func test_it_rereads_every_quarter_second_only_while_open_and_rebuilds_only_what_changed() -> void:
	var sword: int = _add(SWORD)
	var spare: int = _add(LIGHT)
	_view.tick(10.0)
	assert_false(_view.is_open())
	var reads: int = _bridge.reads
	_view.tick(10.0)
	assert_eq(_bridge.reads, reads, "Fechada, não lê.")
	_view.open()
	reads = _bridge.reads
	var before: Button = _tile(spare)
	_view.tick(HALF_TICK_S)
	_view.tick(HALF_TICK_S)
	assert_eq(_bridge.reads, reads, "Antes de 0,25 s não relê.")
	assert_true(_bridge.request_equip(_actor_id, sword).result.ok, "Por trás da tela, a espada é equipada.")
	_view.tick(HALF_TICK_S)
	assert_eq(_bridge.reads, reads + 1, "Passou de 0,25 s: relê.")
	assert_eq(_slot_tooltip("weapon"), "%s: %s" % [_texts.get_text("ui.inventory2.slot.weapon"), _texts.get_text("item.item_sword.name")], "A releitura mostra a mudança.")
	assert_true(_tile(spare) != before and not before.is_inside_tree(), "Mudou: os nós são refeitos e o velho sai da árvore.")
	var same: Button = _tile(spare)
	_view.refresh()
	assert_true(_tile(spare) == same and same.is_inside_tree(), "Nada mudou: os nós ficam (um clique em andamento não se perde).")


func test_the_focus_goes_to_an_entry_and_survives_a_rebuild() -> void:
	_add(SWORD)
	var light: int = _add(LIGHT)
	var heavy: int = _add(HEAVY)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	_view.open()
	await _settle()
	var focused: Control = _port.gui_get_focus_owner()
	var first: Node = _node("Inv2Grid").get_children().filter(func(child: Node) -> bool: return child is Button)[0]
	assert_eq(focused, first, "O foco abre na primeira entrada da mochila.")
	_tile(heavy).grab_focus()
	assert_true(_bridge.request_equip(_actor_id, light).result.ok, "Por trás da tela, a leve é equipada: a tela refaz.")
	_view.refresh()
	assert_eq(String(_port.gui_get_focus_owner().name), "Inv2Entry_item_%d" % heavy, "A lista foi refeita e o foco voltou à mesma entrada.")
	_button("Inv2Entry_good_" + BREAD).grab_focus()
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_SELL).result.ok, "Por trás da tela, o pão é vendido: a entrada focada some.")
	_view.refresh()
	focused = _port.gui_get_focus_owner()
	assert_true(focused != null and focused.is_inside_tree() and focused.is_visible_in_tree(), "Depois de a entrada sumir, o foco vai para um controle que existe.")


## A tela e os seus controles só APARECEM de verdade (na árvore visível) com ela aberta: os outros testes só leem texto e `disabled`, que não provam isso (o painel anterior já nasceu invisível por engano e nenhum deles notou).
func test_the_panel_and_its_buttons_are_visible_in_the_tree_only_while_open() -> void:
	var sword: int = _add(SWORD)
	var window: Control = _node("Inv2Window")
	assert_not_null(window, "A janela existe.")
	assert_false(window.is_visible_in_tree(), "Fechada, a janela não aparece.")
	_view.open()
	await _settle()
	_view.select("item_%d" % sword)
	assert_true(window.is_visible_in_tree(), "Aberta, a janela aparece.")
	for shown: Control in [_tile(sword), _action(), _button("Inv2Close")]:
		assert_true(shown.is_visible_in_tree(), "%s aparece na tela." % shown.name)
	_view.close()
	assert_false(window.is_visible_in_tree(), "Fechada de novo, a janela some.")
	assert_false(_action().is_visible_in_tree(), "E o botão some junto.")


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
	_button("Inv2Close").pressed.emit()
	assert_false(_view.is_open(), "O ✕ fecha.")
	assert_signal_emit_count(_view, "closed", 1)
	assert_eq([_frozen_a.process_mode, _frozen_b.process_mode], [Node.PROCESS_MODE_PAUSABLE, Node.PROCESS_MODE_ALWAYS], "E devolve os nós que estavam parados.")


func test_reopening_clears_the_phrase_of_the_last_request() -> void:
	var sword: int = _add(SWORD)
	_view.open()
	_press_action_on(sword)
	assert_eq(_result(), TEXT_EQUIPPED)
	_view.close()
	_view.open()
	assert_eq(_result(), "", "Reabrir não mostra a frase do pedido anterior.")


func test_a_durability_and_a_goods_quantity_change_show_up_while_open_without_reopening() -> void:
	var sword: int = _add(SWORD)
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok)
	_view.open()
	_view.select("item_%d" % sword)
	var max_durability: int = _def(SWORD).durability_max
	assert_eq(_field("durability"), _texts.get_text("ui.inventory2.value.durability", {"durability": max_durability, "durability_max": max_durability}))
	assert_true(_host.character.request_wear_item(_actor_id, sword, 10).result.ok, "Por trás da tela, a espada gasta 10 de durabilidade.")
	_view.tick(InventoryView.REFRESH_INTERVAL_S)
	assert_eq(_field("durability"), _texts.get_text("ui.inventory2.value.durability", {"durability": max_durability - 10, "durability_max": max_durability}), "A durabilidade nova aparece sem reabrir.")
	_view.select("good_" + BREAD)
	assert_eq(_field("quantity"), "1", "Uma unidade de pão.")
	assert_true(_bridge.request_trade(_actor_id, _market_id, BREAD, 1, BridgePlayerEconomyReplies.SIDE_BUY).result.ok, "Por trás da tela, compra mais um pão.")
	_view.tick(InventoryView.REFRESH_INTERVAL_S)
	assert_eq(_field("quantity"), "2", "A quantidade nova do bem aparece sem reabrir.")
