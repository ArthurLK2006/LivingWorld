extends GutTest
## A oficina no estilo B (`Workshop2View`) numa partida real: as casas das receitas e o detalhe, Fabricar com o quadro aberto, andamento na faixa, indicador sobre a forja, Cancelar, Concluir, afastamento e teclado; e, na cena principal, quem o jogo monta.
## [LIM] Sem janela não há pixel: desenho e cor não são conferidos.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLASSIC_ENV: String = "LW_WORKSHOP_CLASSIC"
const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const METAL: String = "metal"
const HELD: int = 6
const RECIPES_DIR: String = "res://data/character"
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BASE_SIZE: Vector2i = Vector2i(1152, 648)

var _texts: UiText
## A receita da espada vem dos dados: quantidade de metal e tempo mudam sem o teste precisar mudar.
var _recipe: ForgeRecipeDef
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _body: PlayerBody
var _workshop: Workshop2View
var _actor_id: int = 0
var _old_size: Vector2i


func before_all() -> void:
	_texts = UiText.from_file(UiText.DEFAULT_PATH).texts
	for recipe: ForgeRecipeDef in ForgeRecipeLoader.load_dir(RECIPES_DIR).recipes:
		if recipe.id == SWORD_RECIPE:
			_recipe = recipe


func before_each() -> void:
	_old_size = get_tree().root.size
	get_tree().root.size = BASE_SIZE
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var terrain: TerrainView = TerrainView.new()
	add_child_autofree(terrain)
	terrain.setup(_bridge)
	terrain.set_focus(_forge())
	terrain.process_budget(HUGE_BUDGET_MS)
	for _frame: int in COLLISION_FRAMES:
		await get_tree().physics_frame
	var reference: Node3D = Node3D.new()
	add_child_autofree(reference)
	_body = PlayerBody.new()
	add_child_autofree(_body)
	assert_true(_body.setup(_bridge, terrain, reference))
	_body.set_physics_process(false)
	_actor_id = _body.get_actor_id()
	_stand_at(_forge() + Vector3(-BESIDE_M, 0.0, 0.0))
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, METAL, HELD).ok)
	_workshop = Workshop2View.new()
	add_child_autofree(_workshop)
	assert_true(_workshop.setup(_bridge, _texts, _actor_id, []))
	_workshop.set_process(false)


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()
	get_tree().root.size = _old_size


func test_the_board_has_a_tile_per_recipe_shows_the_chosen_one_and_fits_the_screen() -> void:
	_workshop.activate()
	await _settle()
	var model: WorkshopViewModel = _model()
	for recipe: WorkshopViewModel.RecipeRow in model.recipes():
		assert_not_null(_workshop.tile_of(recipe.recipe_id), recipe.recipe_id)
	assert_eq(_workshop.selected_id(), SWORD_RECIPE, "Abre na receita que dá para fazer.")
	assert_true(_workshop.tile_of(SWORD_RECIPE).button_pressed, "A casa dela está apertada.")
	assert_eq((_node("WorkshopDetailTitle") as Label).text, _texts.get_text("item.item_sword.name"), "O detalhe leva o nome dela.")
	assert_eq(_text("Wk2Input_0Value"), _texts.get_text("ui.craft.card_held", {"held": HELD}), "Com o que o jogador tem de verdade.")
	assert_eq(_text("Wk2Produces"), _texts.get_text("ui.craft.produces", {"quantity": 1, "name": _texts.get_text("item.item_sword.name")}))
	var make: Button = _workshop.detail().make_button()
	assert_eq([make.name, make.disabled], [StringName(WorkshopLayout.MAKE_PREFIX + SWORD_RECIPE), false])
	_assert_clean_layout("A 1152 x 648")
	assert_true(UiProbe.is_fully_in_view(make), "O botão Fabricar está à vista.")


func test_the_focus_starts_on_make_and_the_world_cross_never_takes_it() -> void:
	_workshop.activate()
	assert_eq(get_viewport().gui_get_focus_owner(), _workshop.detail().make_button(), "Enter fabrica a receita escolhida.")
	var cross: Button = _node(ActivityIndicator.STOP_NAME) as Button
	assert_eq([cross.focus_mode, cross.button_mask], [Control.FOCUS_NONE, MOUSE_BUTTON_MASK_LEFT])


func test_focusing_or_clicking_another_tile_chooses_it_and_the_detail_follows() -> void:
	_workshop.activate()
	await _settle()
	var other: WorkshopViewModel.RecipeRow = _other_recipe()
	var tile: Workshop2Tile = _workshop.tile_of(other.recipe_id)
	tile.grab_focus()
	assert_eq(_workshop.selected_id(), other.recipe_id, "Focar a casa escolhe a receita.")
	assert_true(tile.button_pressed)
	assert_false(_workshop.tile_of(SWORD_RECIPE).button_pressed, "A anterior se solta.")
	assert_eq((_node("WorkshopDetailTitle") as Label).text, _texts.get_text("item.%s.name" % other.item_def_id))
	assert_eq(_workshop.detail().make_button().disabled, not other.is_known or other.held < other.quantity, "O botão só liga se dá para fazer.")
	_workshop.tile_of(SWORD_RECIPE).grab_focus()
	await _settle()
	UiProbe.click(tile)
	await _settle()
	assert_eq(_workshop.selected_id(), other.recipe_id, "O clique também escolhe.")
	assert_true(tile.button_pressed, "E a casa continua apertada depois do clique.")
	var make: Button = _workshop.detail().make_button()
	assert_eq(get_viewport().gui_get_focus_owner(), tile if make.disabled else make, "O clique leva o foco ao Fabricar, se ele liga; senão a casa fica com ele.")
	_workshop.refresh()
	assert_eq([_workshop.selected_id(), tile.button_pressed, _workshop.tile_of(SWORD_RECIPE).button_pressed], [other.recipe_id, true, false], "Atualizar a leitura não desfaz a escolha.")
	assert_eq(get_viewport().gui_get_focus_owner(), tile if make.disabled else make, "Nem tira o foco de onde estava.")


func test_choosing_an_unknown_recipe_changes_nothing() -> void:
	_workshop.activate()
	await _settle()
	_workshop.select_recipe("receita_que_nao_existe")
	assert_eq(_workshop.selected_id(), SWORD_RECIPE)
	assert_true(_workshop.tile_of(SWORD_RECIPE).button_pressed)


func test_opening_the_board_again_chooses_again_the_recipe_that_can_be_made() -> void:
	_workshop.activate()
	await _settle()
	_workshop.select_recipe(_other_recipe().recipe_id)
	_workshop.close()
	_workshop.open()
	assert_eq(_workshop.selected_id(), SWORD_RECIPE, "A escolha de uma visita não vale na seguinte: abre na que dá para fazer.")
	assert_eq(_workshop.detail().make_button().name, StringName(WorkshopLayout.MAKE_PREFIX + SWORD_RECIPE))
	assert_eq(get_viewport().gui_get_focus_owner(), _workshop.detail().make_button(), "E o foco vai ao Fabricar dela.")
	_workshop.open()
	_workshop.select_recipe(_other_recipe().recipe_id)
	_workshop.open()
	assert_eq(_workshop.selected_id(), _other_recipe().recipe_id, "Pedir para abrir um quadro que já está aberto não mexe na escolha.")


func test_make_keeps_the_board_open_and_the_strip_tracks_the_craft() -> void:
	_make_a_sword()
	assert_true(_workshop.is_open(), "Fabricar não fecha o quadro.")
	var strip: Workshop2Strip = _workshop.strip()
	assert_true(strip.is_visible_in_tree(), "A faixa do andamento aparece.")
	assert_eq(strip.progress.text, _texts.get_text("ui.craft.progress", {"item": _texts.get_text("item.item_sword.name"), "percent": 0}))
	assert_eq(strip.remaining.text, _texts.get_text("ui.craft.remaining", {"minutes": _recipe.duration_minutes}))
	assert_true(strip.cancel_button.visible and not strip.cancel_button.disabled)
	assert_false(strip.finish_button.visible, "Sem estar pronta, não há Concluir.")
	assert_eq(strip.note.text, _texts.get_text("ui.craft.cancel_note"), "Cancelar não gasta o material, e a tela diz.")
	assert_eq(get_viewport().gui_get_focus_owner(), _node(WorkshopLayout.CLOSE_NAME), "Um Enter a mais não cancela: o foco vai para o ✕.")
	assert_true(_workshop.detail().make_button().disabled, "A forja está ocupada: o botão apaga.")
	assert_eq(_text("Wk2Reason"), _texts.get_text("ui.craft.progress", {"item": _texts.get_text("item.item_sword.name"), "percent": 0}), "E o motivo é o de hoje.")
	var half: int = floori(_recipe.duration_minutes / 2.0)
	_advance(half)
	_workshop.refresh()
	assert_almost_eq(strip.bar.value, float(half) / _recipe.duration_minutes, 0.001)
	await _settle()
	_assert_clean_layout("Com a faixa de pé")


func test_the_strip_stays_in_view_whatever_recipe_is_chosen() -> void:
	_make_a_sword()
	var other: WorkshopViewModel.RecipeRow = _other_recipe()
	_workshop.select_recipe(other.recipe_id)
	assert_true(_workshop.strip().is_visible_in_tree() and UiProbe.is_fully_in_view(_workshop.strip().cancel_button), "O andamento não depende da receita escolhida.")


func test_with_the_clock_paused_the_buttons_go_dark_and_nothing_is_sent() -> void:
	_workshop.activate()
	await _settle()
	assert_true(_bridge.request_pause(true).ok)
	_workshop.refresh()
	assert_true(_workshop.detail().make_button().disabled, "Pausado, o Fabricar apaga.")
	_workshop.start_craft(SWORD_RECIPE)
	assert_false(_bridge.peek_craft(_actor_id).active, "E nada é enviado.")
	assert_true(_bridge.request_pause(false).ok)
	_workshop.refresh()
	assert_false(_workshop.detail().make_button().disabled, "Andando, vale de novo.")
	_workshop.start_craft(SWORD_RECIPE)
	assert_true(_bridge.peek_craft(_actor_id).active, "E parte.")
	assert_true(_bridge.request_pause(true).ok)
	_workshop.refresh()
	assert_true(_workshop.strip().cancel_button.disabled, "Pausado, o Cancelar apaga.")
	_workshop.cancel_craft()
	assert_true(_bridge.peek_craft(_actor_id).active, "E cancelar não é enviado.")
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	assert_true(_workshop.strip().finish_button.disabled, "Pronta e pausado, o Concluir apaga.")
	_workshop.finish_craft()
	assert_true(_bridge.peek_craft(_actor_id).active, "E a conclusão não é enviada.")


func test_cancel_in_the_strip_keeps_the_material_and_says_it_was_the_player() -> void:
	_make_a_sword()
	_workshop.strip().cancel_button.pressed.emit()
	assert_false(_bridge.peek_craft(_actor_id).active, "A simulação cancelou.")
	assert_eq(_held(METAL), HELD, "Cancelar não gasta o material.")
	assert_eq((_node(WorkshopLayout.RESULT_NAME) as Label).text, _texts.get_text("ui.craft.cancelled_by_player"))
	assert_false(_workshop.strip().is_visible_in_tree(), "A faixa some.")
	assert_false(_workshop.detail().make_button().disabled, "E o botão volta a ligar.")


func test_when_ready_finish_in_the_strip_delivers_one_sword() -> void:
	var swords: int = _swords()
	_make_a_sword()
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	assert_eq(_workshop.strip().progress.text, _texts.get_text("ui.craft.ready", {"item": _texts.get_text("item.item_sword.name")}))
	assert_eq(_workshop.tile_of(SWORD_RECIPE).badge_id(), Inventory2Icon.EQUIPPED, "A casa dela leva a marca de pronta.")
	var finish: Button = _workshop.strip().finish_button
	assert_true(finish.visible)
	finish.pressed.emit()
	finish.pressed.emit()
	assert_eq([_swords(), _held(METAL)], [swords + 1, HELD - _recipe.quantity], "Uma espada, e o metal dela.")
	assert_true(_workshop.is_open(), "O quadro segue aberto mostrando o resultado.")
	assert_false(_workshop.strip().is_visible_in_tree())
	assert_eq(_workshop.tile_of(SWORD_RECIPE).badge_id(), "", "A marca sai com a conclusão.")


func test_the_veil_follows_the_board_and_the_cross_closes_it() -> void:
	var veil: Control = _node("WorkshopBack")
	assert_false(veil.visible, "Fechado, o mundo fica limpo.")
	_workshop.activate()
	await _settle()
	assert_true(veil.visible and _workshop.is_open(), "Aberto, o véu escurece o mundo.")
	UiProbe.click(_node(WorkshopLayout.CLOSE_NAME) as Button)
	await _settle()
	assert_false(_workshop.is_open() or veil.visible, "O ✕ fecha o quadro e leva o véu.")


func test_closed_board_leaves_only_a_small_bar_over_the_forge() -> void:
	_make_a_sword()
	_workshop.close()
	var row: Control = _node(ActivityIndicator.ROW_NAME)
	assert_true(row.visible)
	assert_false(_workshop.is_open() or _node("WorkshopBack").visible, "Fechado, nada do quadro fica sobre o mundo: só a barra pequena.")
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	assert_true(_workshop.indicator().is_message_pinned())
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.ready_away", {"item": _texts.get_text("item.item_sword.name"), "interact_key": _interact_key()}))
	assert_false(_node(ActivityIndicator.STOP_NAME).visible, "Pronta, não há × para jogar fora a peça.")
	_workshop.open()
	assert_false(row.is_visible_in_tree() and row.visible, "Aberto o quadro, o indicador sai.")


func test_the_cross_over_the_forge_cancels_and_keeps_the_material() -> void:
	_make_a_sword()
	_workshop.close()
	(_node(ActivityIndicator.STOP_NAME) as Button).pressed.emit()
	assert_false(_bridge.peek_craft(_actor_id).active)
	assert_eq(_held(METAL), HELD)
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled_by_player"))
	assert_false(_node(ActivityIndicator.ROW_NAME).visible)


func test_walking_away_cancels_with_the_distance_notice() -> void:
	_make_a_sword()
	_workshop.close()
	_stand_at(_forge() + Vector3(-FAR_M, 0.0, 0.0))
	_advance(1)
	_workshop.refresh()
	assert_eq((_node(ActivityIndicator.MESSAGE_NAME) as Label).text, _texts.get_text("ui.craft.cancelled"))
	assert_eq(_held(METAL), HELD)


func test_e_concludes_when_ready_and_closes_otherwise_and_escape_always_closes() -> void:
	var swords: int = _swords()
	_make_a_sword()
	_press(InputActions.INTERACT)
	assert_false(_workshop.is_open(), "Sem estar pronta, E fecha.")
	_workshop.open()
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	_press(InputActions.INTERACT)
	assert_eq(_swords(), swords + 1, "Pronta, E conclui.")
	assert_true(_workshop.is_open())
	_press(WorkshopView.ACTION_CANCEL)
	assert_false(_workshop.is_open(), "Esc fecha.")


func test_the_scene_mounts_the_board_and_the_variable_brings_the_panel_back() -> void:
	var old: String = OS.get_environment(CLASSIC_ENV)
	for classic: bool in [false, true]:
		if classic:
			OS.set_environment(CLASSIC_ENV, "1")
		else:
			OS.unset_environment(CLASSIC_ENV)
		var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
		add_child(main)
		await get_tree().process_frame
		assert_eq(main.get_node("WorkshopView") is Workshop2View, not classic, "variável=%s" % classic)
		remove_child(main)
		main.free()
	if old.is_empty():
		OS.unset_environment(CLASSIC_ENV)
	else:
		OS.set_environment(CLASSIC_ENV, old)


func test_a_refused_conclusion_with_the_board_closed_stays_long_enough_to_be_read() -> void:
	_workshop.open()
	_workshop.start_craft(SWORD_RECIPE)
	_workshop.close()
	# O metal sai da mochila antes de concluir: a forja recusa (o material só é cobrado na conclusão).
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(_actor_id, market_id, METAL, HELD).ok)
	_advance(_recipe.duration_minutes)
	_workshop.refresh()
	var ready_notice: String = _away_message()
	_workshop.finish_craft()
	var refusal: String = _away_message()
	assert_ne(refusal, ready_notice, "A forja recusa e diz por quê.")
	assert_true(_model().is_active(), "A fabricação segue pendente.")
	_workshop.refresh()
	assert_eq(_away_message(), refusal, "A leitura seguinte não passa o aviso de pronta por cima.")
	_workshop.tick(ActivityIndicator.MESSAGE_SECONDS + 1.0)
	_workshop.refresh()
	assert_eq(_away_message(), ready_notice, "Depois do tempo dela, volta o aviso de pronta.")


func _away_message() -> String:
	return (_workshop.indicator().find_child(ActivityIndicator.MESSAGE_NAME, true, false) as Label).text


func _make_a_sword() -> void:
	_workshop.activate()
	_workshop.detail().make_button().pressed.emit()


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_workshop._input(event)


## Uma receita que não é a espada (a primeira da leitura).
func _other_recipe() -> WorkshopViewModel.RecipeRow:
	for recipe: WorkshopViewModel.RecipeRow in _model().recipes():
		if recipe.recipe_id != SWORD_RECIPE:
			return recipe
	assert_true(false, "O jogo tem outra receita além da espada.")
	return null


## Nada sai da tela, nenhum texto é cortado e nada se sobrepõe (a sonda de layout); a falha diz o quê.
func _assert_clean_layout(where: String) -> void:
	var controls: Array[Control] = UiProbe.visible_controls(_workshop)
	for found: Array in [UiProbe.outside_window(controls), UiProbe.cut_texts(controls), UiProbe.overlaps(controls)]:
		assert_eq(found.size(), 0, "%s: %s" % [where, "; ".join(found)])


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _forge() -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == WORKSHOP_POI:
			return Vector3(point.x, point.y, point.z)
	return Vector3.ZERO


func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	assert_true(_bridge.request_report_position(_actor_id, position, 0.0).ok)


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


## A tecla de interagir como o jogo a escreve nas frases (a primeira palavra do evento do mapa de entrada).
func _interact_key() -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(InputActions.INTERACT)
	return events[0].as_text().get_slice(" ", 0) if not events.is_empty() else "?"


func _model() -> WorkshopViewModel:
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_true(model.refresh(_bridge, _actor_id))
	return model


func _held(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _swords() -> int:
	return _model().items().filter(func(item: WorkshopViewModel.ItemRow) -> bool: return item.def_id == SWORD).size()


func _node(node_name: String) -> Control:
	return _workshop.find_child(node_name, true, false) as Control


func _text(node_name: String) -> String:
	return (_workshop.find_child(node_name, true, false) as Label).text
