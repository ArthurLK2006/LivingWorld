extends GutTest
## LW-148c C5-T5 (ajuste da revisão independente): o painel `SaleConfirm` (src/presentation/ui/market/sale_confirm.gd; docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)") não herdou os testes do `AbandonConfirm` (LW-107f4b), de que foi copiado de propósito. Três testes ADAPTADOS de `test_abandon_confirm.gd`, no mesmo molde (um `SubViewport` com a tela, os botões de isca e as teclas e os cliques entrando
## pelo mesmo caminho de foco e de botão do Godot), sem jogo e sem janela: (a) o fundo ENGOLE o clique (o botão de baixo não o recebe); (b) Tab, Shift+Tab e as quatro setas só circulam entre os dois botões do painel (o foco não escapa, nem para as iscas dos quatro lados); (c) o painel é um `Control` de tela cheia, `top_level` e com o fundo que engole o clique, e aberto não desloca os irmãos da caixa onde está.

const ITEM_ID: int = 7
const VALUES: Dictionary = {"item": "Espada (Comum)", "paid": 30}
const VEIL: String = "SaleConfirm"
const PANEL: String = "SaleConfirmPanel"
const YES: String = "SaleConfirmYes"
const BACK: String = "SaleConfirmBack"
const SCREEN: Vector2 = Vector2(1280.0, 720.0)
## O botão de baixo (no canto, sob o fundo) e as quatro iscas (acima, abaixo, à esquerda e à direita do centro: se uma seta vazasse do painel, teria para onde ir).
const DECOY_SIZE: Vector2 = Vector2(80.0, 32.0)
const DECOY_AT: Array[Vector2] = [Vector2(600.0, 120.0), Vector2(600.0, 580.0), Vector2(120.0, 340.0), Vector2(1060.0, 340.0)]

var _texts: UiText
var _view: SubViewport
var _screen: Control
var _flow: VBoxContainer
var _below: Button
var _confirm: SaleConfirm
var _below_presses: int = 0
var _sold: Array[int] = []


func before_each() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts
	_sold.clear()
	_below_presses = 0
	_view = SubViewport.new()
	_view.size = Vector2i(SCREEN)
	add_child_autofree(_view)
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.theme = MarketTheme.build()
	_view.add_child(_screen)
	_flow = VBoxContainer.new()
	_screen.add_child(_flow)
	_below = _decoy(_flow, Vector2.ZERO)
	_below.pressed.connect(func() -> void: _below_presses += 1)
	for at: Vector2 in DECOY_AT:
		_decoy(_screen, at)
	_confirm = SaleConfirm.new()
	_confirm.build(_flow, _texts)
	_confirm.confirmed.connect(func(item_id: int) -> void: _sold.append(item_id))
	watch_signals(_confirm)
	await wait_process_frames(2)


func _decoy(parent: Control, at: Vector2) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = DECOY_SIZE
	button.position = at
	parent.add_child(button)
	return button


func _open() -> void:
	_confirm.open(ITEM_ID, VALUES)
	await wait_process_frames(2)


func _button(button_name: String) -> Button:
	return _view.find_child(button_name, true, false) as Button


func _focus_name() -> String:
	var focused: Control = _view.gui_get_focus_owner()
	return "(nenhum)" if focused == null else String(focused.name)


func _mouse(at: Vector2, is_pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = is_pressed
	if is_pressed:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	_view.push_input(event)


## Um clique de verdade no centro do controle: aperta e solta.
func _click(control: Control) -> void:
	_mouse(control.get_global_rect().get_center(), true)
	_mouse(control.get_global_rect().get_center(), false)


func _key(keycode: Key, shift: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.shift_pressed = shift
	_view.push_input(event)


func _flow_layout() -> Array:
	return [_flow.get_combined_minimum_size(), _below.get_global_rect(), _flow.get_global_rect()]


func test_the_background_swallows_the_click_so_the_control_below_never_receives_it() -> void:
	_click(_below)
	assert_eq(_below_presses, 1, "Controle: com o painel fechado o clique chega ao botão de baixo.")
	await _open()
	_click(_below)
	assert_eq(_below_presses, 1, "Aberto, o fundo engole o clique: o botão de baixo não recebe.")
	_click(_button(BACK))
	_click(_below)
	assert_eq([_below_presses, _confirm.is_open(), _sold], [2, false, [] as Array[int]], "Voltar fecha o painel sem vender e o clique volta a chegar ao botão de baixo.")


func test_tab_and_the_four_arrows_circulate_only_between_the_two_buttons() -> void:
	await _open()
	assert_eq(_focus_name(), BACK, "O foco inicial é \"Voltar\" (o Enter acidental não vende).")
	var trace: Array[String] = []
	for press: Array in [[KEY_TAB, false], [KEY_TAB, true], [KEY_LEFT, false], [KEY_RIGHT, false], [KEY_UP, false], [KEY_DOWN, false]]:
		for _step: int in 2:
			_key(press[0], press[1])
			trace.append(_focus_name())
	var cycle: Array[String] = [YES, BACK, YES, BACK, YES, BACK, YES, BACK, YES, BACK, YES, BACK]
	assert_eq(trace, cycle, "Tab, Shift+Tab e as quatro setas só trocam o foco entre \"Vender\" e \"Voltar\" (com botões de isca nos quatro lados, nenhum o recebe).")
	for pair: Array in [[_button(YES), _button(BACK)], [_button(BACK), _button(YES)]]:
		var button: Button = pair[0]
		for path: NodePath in [button.focus_next, button.focus_previous, button.focus_neighbor_left, button.focus_neighbor_right, button.focus_neighbor_top, button.focus_neighbor_bottom]:
			assert_eq(button.get_node(path), pair[1], "Os seis vizinhos de foco de '%s' apontam para o outro botão: o painel os fecha em si mesmo, sem depender da travessia do motor." % button.name)


func test_the_open_panel_is_a_top_level_full_screen_control_in_the_middle_without_moving_the_siblings_in_its_box() -> void:
	var veil: Control = _view.find_child(VEIL, true, false) as Control
	assert_eq([veil.visible, veil.top_level, veil.mouse_filter], [false, true, Control.MOUSE_FILTER_STOP], "Nasce escondido, fora do fluxo da caixa (`top_level`) e engolindo o clique: um `Control` da página, não uma `Window`.")
	var before: Array = _flow_layout()
	await _open()
	assert_eq(_flow_layout(), before, "Aberto, o painel não ocupa espaço nem muda a posição dos irmãos.")
	assert_eq(veil.get_global_rect(), Rect2(Vector2.ZERO, SCREEN), "O fundo cobre a tela inteira.")
	assert_almost_eq((_view.find_child(PANEL, true, false) as Control).get_global_rect().get_center(), SCREEN / 2.0, Vector2(1.0, 1.0), "E o painel fica no centro dela.")
