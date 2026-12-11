class_name Workshop2Card
extends PanelContainer
## UM cartão do quadro de receitas da oficina (oficina B, escolhida por Arthur em 08/12/2026): a imagem do item, o nome, as linhas (qualidade, material e tempo), o motivo quando não dá para fabricar e o botão. Desenha o que o `Workshop2CardData` traz e avisa quando o botão é apertado; não lê a ponte, não decide estado e não tem texto próprio.
## O estilo é o do Livro do mercador (`Inventory2Theme`): quem põe o cartão na tela dá o tema à janela.

signal make_pressed(recipe_id: String)
## Os botões do andamento dentro do cartão.
signal cancel_pressed
signal finish_pressed

## Valores [HIP] (px): a largura mínima cabe três cartões na janela de 1040 px, a imagem é a da maquete e a figura do material, a mesma das linhas do inventário. A imagem da receita travada fica apagada.
const MIN_WIDTH_PX: float = 280.0
const IMAGE_PX: float = 150.0
const ROW_ICON_PX: float = 24.0
const MAKE_HEIGHT_PX: float = 50.0
const LOCKED_ALPHA: float = 0.45
const TRACK_BAR_PX: float = 12.0
## A caixa do cartão: folga, canto e a borda grossa da receita que está sendo fabricada.
const BOX_PADDING_PX: int = 14
const BOX_RADIUS_PX: int = 11
const ACTIVE_BORDER_PX: int = 2
const ACTIVE_TINT: float = 0.12
const TRACK_NAME: String = "Wk2Track"
const BAR_NAME: String = "Wk2Bar"
const LEFT_NAME: String = "Wk2Left"
const NOTE_NAME: String = "Wk2Note"
const CANCEL_NAME: String = "Wk2Cancel"
const FINISH_NAME: String = "Wk2Finish"

var _data: Workshop2CardData = Workshop2CardData.new()
var _image: Inventory2Icon
var _title: Label
var _rows: GridContainer
var _reason: Label
var _make: Button
var _track: VBoxContainer
var _bar: ProgressBar
var _left: Label
var _note: Label
var _cancel: Button
var _finish: Button


func _init() -> void:
	add_theme_stylebox_override(&"panel", _card_box(false))
	custom_minimum_size = Vector2(MIN_WIDTH_PX, 0.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = Inventory2Nodes.add(self, VBoxContainer.new(), "Wk2Column") as VBoxContainer
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	_image = Inventory2Nodes.icon(column, "Wk2Image", Inventory2Icon.UNKNOWN, IMAGE_PX)
	_image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title = Inventory2Nodes.wrapped(column, "Wk2Title", Inventory2Theme.TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows = Inventory2Nodes.add(column, GridContainer.new(), "Wk2Rows") as GridContainer
	_rows.columns = 2
	_reason = Inventory2Nodes.wrapped(column, "Wk2Reason", Inventory2Theme.MUTED)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# O vão que sobra fica sempre neste espaçador (e não no motivo, que some quando dá para fabricar): o botão fica no pé de todos os cartões, na mesma altura.
	var spacer: Control = Inventory2Nodes.add(column, Control.new(), "Wk2Spacer") as Control
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_track(column)
	_make = Inventory2Nodes.add(column, Button.new(), "Wk2Make") as Button
	_make.theme_type_variation = Inventory2Theme.PRIMARY
	_make.custom_minimum_size = Vector2(0.0, MAKE_HEIGHT_PX)
	# Apagado até `show_recipe` dizer o contrário: um cartão ainda vazio não emite `make_pressed` com receita vazia.
	_make.disabled = true
	_make.pressed.connect(_on_make_pressed)


## Troca o que o cartão mostra: refaz as linhas por inteiro, nunca soma às anteriores.
func show_recipe(data: Workshop2CardData) -> void:
	_data = data
	_image.icon_id = data.item_id
	_image.modulate = Color(1.0, 1.0, 1.0, LOCKED_ALPHA if data.state == Workshop2CardData.State.LOCKED else 1.0)
	_title.text = data.title
	_fill_rows(data.rows)
	_reason.text = data.reason
	_reason.visible = not data.reason.is_empty() and not _track.visible
	_reason.theme_type_variation = Inventory2Theme.WARN if data.state == Workshop2CardData.State.LACKS else Inventory2Theme.MUTED
	_make.text = data.make_text
	_make.disabled = data.state != Workshop2CardData.State.READY


## O botão de fabricar, para a tela dar o foco do teclado.
func make_button() -> Button:
	return _make


## Os textos fixos dos botões do andamento.
func name_track_buttons(cancel_text: String, finish_text: String) -> void:
	_cancel.text = cancel_text
	_finish.text = finish_text


## A fabricação desta receita em andamento, no lugar do botão de fabricar: a barra (0 a 1), a linha de quanto falta (ou que está pronta), o aviso e os botões. `can_act` falso (jogo pausado) apaga os botões.
func show_progress(fraction: float, left_text: String, note_text: String, is_ready: bool, can_act: bool) -> void:
	_track.visible = true
	add_theme_stylebox_override(&"panel", _card_box(true))
	_make.visible = false
	_reason.visible = false
	_bar.value = fraction
	_left.text = left_text
	_note.text = note_text
	_note.visible = not note_text.is_empty()
	_finish.visible = is_ready
	_finish.disabled = not can_act
	_cancel.disabled = not can_act


func hide_progress() -> void:
	if not _track.visible:
		return
	_track.visible = false
	add_theme_stylebox_override(&"panel", _card_box(false))
	_make.visible = true
	_reason.visible = not _data.reason.is_empty()


func is_tracking() -> bool:
	return _track.visible


func _fill_rows(rows: Array[Workshop2CardData.Row]) -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	# Nomes com o número da linha: dois nós de mesmo nome no mesmo pai ganham outro nome sozinhos.
	for index: int in rows.size():
		var row: Workshop2CardData.Row = rows[index]
		var caption: HBoxContainer = Inventory2Nodes.add(_rows, HBoxContainer.new(), "Wk2Caption%d" % index) as HBoxContainer
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not row.icon_id.is_empty():
			Inventory2Nodes.icon(caption, "Wk2RowIcon", row.icon_id, ROW_ICON_PX)
		Inventory2Nodes.label(caption, "Wk2Key", Inventory2Theme.KEY).text = row.caption
		var value: Label = Inventory2Nodes.label(_rows, "Wk2Value%d" % index, Inventory2Theme.VALUE)
		value.text = row.value
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Branca com linha fina; a da receita em fabricação ganha a borda de destaque e o fundo esverdeado.
static func _card_box(is_active: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	var white: Color = Color.WHITE
	box.bg_color = white.lerp(Inventory2Theme.COLOR_ACCENT, ACTIVE_TINT) if is_active else white
	box.border_color = Inventory2Theme.COLOR_ACCENT if is_active else Inventory2Theme.COLOR_BORDER
	box.set_border_width_all(ACTIVE_BORDER_PX if is_active else 1)
	box.set_corner_radius_all(BOX_RADIUS_PX)
	box.set_content_margin_all(BOX_PADDING_PX)
	return box


func _build_track(column: Node) -> void:
	_track = Inventory2Nodes.add(column, VBoxContainer.new(), TRACK_NAME) as VBoxContainer
	_left = Inventory2Nodes.wrapped(_track, LEFT_NAME, Inventory2Theme.HEADING)
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = Inventory2Nodes.bar(_track, BAR_NAME, TRACK_BAR_PX)
	_note = Inventory2Nodes.wrapped(_track, NOTE_NAME, Inventory2Theme.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row: HBoxContainer = Inventory2Nodes.add(_track, HBoxContainer.new(), "Wk2TrackButtons") as HBoxContainer
	_cancel = Inventory2Nodes.add(row, Button.new(), CANCEL_NAME) as Button
	_finish = Inventory2Nodes.add(row, Button.new(), FINISH_NAME) as Button
	_finish.theme_type_variation = Inventory2Theme.PRIMARY
	for button: Button in [_cancel, _finish]:
		button.custom_minimum_size = Vector2(0.0, MAKE_HEIGHT_PX)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(func() -> void: cancel_pressed.emit())
	_finish.pressed.connect(func() -> void: finish_pressed.emit())
	_track.visible = false


func _on_make_pressed() -> void:
	make_pressed.emit(_data.recipe_id)
