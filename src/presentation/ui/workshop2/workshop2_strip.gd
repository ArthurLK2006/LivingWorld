class_name Workshop2Strip
extends PanelContainer
## A faixa do ANDAMENTO da oficina (estilo B), sob as duas páginas: o que está sendo feito e quanto já foi, a barra, quanto falta (ou que está pronta) e os botões Cancelar e Concluir. Fica à vista seja qual for a receita escolhida e só existe com uma fabricação em curso. Sem texto: a tela escreve nos campos (`progress`, `remaining`, `note`) e nos botões.

signal cancel_pressed
signal finish_pressed

const BAR_PX: float = 14.0
const BAR_MIN_WIDTH_PX: float = 120.0
const BUTTON_HEIGHT_PX: float = 34.0
const BUTTON_MIN_WIDTH_PX: float = 92.0
const GAP_PX: int = 8
const PAD_PX: int = 8

var progress: Label
var bar: ProgressBar
var remaining: Label
var note: Label
var cancel_button: Button
var finish_button: Button


func _init() -> void:
	theme_type_variation = Inventory2ThemeB.CARD
	var margin: MarginContainer = Inventory2Nodes.add(self, MarginContainer.new(), "Wk2StripMargin") as MarginContainer
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, PAD_PX)
	var column: VBoxContainer = Inventory2Nodes.add(margin, VBoxContainer.new(), "Wk2StripColumn") as VBoxContainer
	column.add_theme_constant_override(&"separation", 2)
	var line: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Wk2StripLine") as HBoxContainer
	line.add_theme_constant_override(&"separation", GAP_PX)
	progress = Inventory2Nodes.label(line, "Wk2StripProgress", Inventory2Theme.HEADING)
	progress.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	progress.clip_text = true
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress.size_flags_stretch_ratio = 1.4
	bar = Inventory2Nodes.bar(line, "Wk2StripBar", BAR_PX)
	bar.custom_minimum_size = Vector2(BAR_MIN_WIDTH_PX, BAR_PX)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	remaining = Inventory2Nodes.label(line, "Wk2StripRemaining", Inventory2Theme.MUTED)
	remaining.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cancel_button = Inventory2Nodes.add(line, Button.new(), "Wk2StripCancel") as Button
	finish_button = Inventory2Nodes.add(line, Button.new(), "Wk2StripFinish") as Button
	finish_button.theme_type_variation = Inventory2Theme.PRIMARY
	for button: Button in [cancel_button, finish_button]:
		button.custom_minimum_size = Vector2(BUTTON_MIN_WIDTH_PX, BUTTON_HEIGHT_PX)
	note = Inventory2Nodes.label(column, "Wk2StripNote", Inventory2Theme.MUTED)
	note.clip_text = true
	cancel_button.pressed.connect(func() -> void: cancel_pressed.emit())
	finish_button.pressed.connect(func() -> void: finish_pressed.emit())
	visible = false


## Os textos fixos dos dois botões.
func name_buttons(cancel_text: String, finish_text: String) -> void:
	cancel_button.text = cancel_text
	finish_button.text = finish_text


## Os botões e o aviso do momento: Concluir só com a fabricação pronta; `can_act` falso (jogo pausado) apaga os dois; o aviso vazio some.
func show_actions(is_ready: bool, can_act: bool, note_text: String) -> void:
	finish_button.visible = is_ready
	finish_button.disabled = not can_act
	cancel_button.disabled = not can_act
	note.text = note_text
	note.visible = not note_text.is_empty()
