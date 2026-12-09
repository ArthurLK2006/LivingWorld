class_name Gather2Card
extends PanelContainer
## O cartão da coleta (cartão no canto, escolhido por Arthur em 08/12/2026): a imagem e o nome do material, o que falta, a barra, as linhas de baixo e o botão "Parar". Desenha o que o `Gather2CardData` traz e avisa quando o botão é apertado; não lê a ponte, não decide o momento e não tem texto próprio.
## Fica por cima do mundo, então nada nele pega o mouse, a não ser o botão, que só responde ao botão ESQUERDO (o direito é da câmera) e não pega o foco do teclado (as teclas do jogo seguem as de sempre).
## O estilo é o do Livro do mercador (`Inventory2Theme`): quem põe o cartão na tela dá o tema à raiz dele.

signal stop_pressed

## Valores [HIP] (px): a largura e a margem das bordas são as da proposta aprovada (236 px, a 16 px do canto de baixo à esquerda; quem põe o cartão na tela usa as duas); a imagem é pequena para o cartão ficar discreto.
const WIDTH_PX: float = 236.0
const EDGE_MARGIN_PX: float = 16.0
const IMAGE_PX: float = 40.0
const BAR_HEIGHT_PX: float = 10.0
const STOP_HEIGHT_PX: float = 32.0
const BAR_STEP: float = 0.001
const BAR_BORDER_PX: int = 1

var _image: Inventory2Icon
var _title: Label
var _lead: Label
var _bar: ProgressBar
var _notes: VBoxContainer
var _stop: Button


func _init() -> void:
	theme_type_variation = Inventory2Theme.PAGE
	custom_minimum_size = Vector2(WIDTH_PX, 0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = Inventory2Nodes.add(self, VBoxContainer.new(), "Ga2Column") as VBoxContainer
	var head: HBoxContainer = Inventory2Nodes.add(column, HBoxContainer.new(), "Ga2Head") as HBoxContainer
	_image = Inventory2Nodes.icon(head, "Ga2Image", Inventory2Icon.UNKNOWN, IMAGE_PX)
	_title = Inventory2Nodes.wrapped(head, "Ga2Title", Inventory2Theme.TITLE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lead = Inventory2Nodes.wrapped(column, "Ga2Lead", Inventory2Theme.MUTED)
	_bar = Inventory2Nodes.add(column, ProgressBar.new(), "Ga2Bar") as ProgressBar
	_style_bar()
	_notes = Inventory2Nodes.add(column, VBoxContainer.new(), "Ga2Notes") as VBoxContainer
	_stop = Inventory2Nodes.add(column, Button.new(), "Ga2Stop") as Button
	_stop.focus_mode = Control.FOCUS_NONE
	_stop.button_mask = MOUSE_BUTTON_MASK_LEFT
	_stop.custom_minimum_size = Vector2(0.0, STOP_HEIGHT_PX)
	_stop.pressed.connect(_on_stop_pressed)
	# Contêineres e a barra deixam o mouse passar para o mundo (os rótulos e a imagem já o deixam).
	for passive: Control in [column, head, _bar, _notes]:
		passive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Um cartão que ninguém preencheu ainda não tem barra nem botão.
	_bar.visible = false
	_stop.visible = false


## Troca o que o cartão mostra: refaz as linhas de baixo por inteiro, nunca soma às anteriores.
func show_card(data: Gather2CardData) -> void:
	var is_collecting: bool = data.moment == Gather2CardData.Moment.COLLECTING
	_image.icon_id = data.good_id
	_image.visible = not data.good_id.is_empty()
	_title.text = data.title
	_lead.text = data.lead
	_lead.visible = not data.lead.is_empty()
	_bar.value = data.progress
	_bar.visible = is_collecting
	_fill_notes(data.notes)
	_stop.text = data.stop_text
	_stop.visible = is_collecting and not data.stop_text.is_empty()


## O botão de parar, para a tela e os testes chegarem a ele.
func stop_button() -> Button:
	return _stop


func _fill_notes(lines: Array[String]) -> void:
	for old: Node in _notes.get_children():
		_notes.remove_child(old)
		old.queue_free()
	# Nomes com o número da linha: dois nós de mesmo nome no mesmo pai ganham outro nome sozinhos.
	for index: int in lines.size():
		Inventory2Nodes.wrapped(_notes, "Ga2Note%d" % index, Inventory2Theme.MUTED).text = lines[index]


## A barra de progresso no tom do livro: trilho do fundo mais escuro e preenchimento âmbar.
func _style_bar() -> void:
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.step = BAR_STEP
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT_PX)
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Inventory2Theme.COLOR_BACK
	track.border_color = Inventory2Theme.COLOR_BORDER
	track.set_border_width_all(BAR_BORDER_PX)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Inventory2Theme.COLOR_AMBER
	_bar.add_theme_stylebox_override("background", track)
	_bar.add_theme_stylebox_override("fill", fill)


func _on_stop_pressed() -> void:
	stop_pressed.emit()
