class_name DevQuickNotice
extends CanvasLayer
## Aviso curto do salvar e carregar RÁPIDO de desenvolvimento (LW-176a), no molde do resultado da `GatherView`: o `GameApp` deixa o aviso do F5 e do F9 (chave de texto e valores; as
## frases moram em data/text/pt_br.json, só por chave, `UiText`) e esta camada o pega, mostra por `NOTICE_SECONDS` e esconde sozinha. Só existe em build de desenvolvimento
## (`mount`). Depois do F9 a cena recarrega: a antiga já está parada e nem pega o aviso, então ele aparece na cena nova.

## Valores [HIP]: a camada (acima de tudo, inclusive da tela de mercado), quanto tempo o aviso fica (s) e o desenho do texto.
const LAYER_INDEX: int = 90
const NOTICE_SECONDS: float = 5.0
const NOTICE_WIDTH_PX: float = 640.0
const NOTICE_TOP_PX: int = 48
const OUTLINE_PX: int = 6
## Nomes fixos dos nós (os testes os procuram por eles).
const NODE_NAME: String = "DevQuickNotice"
const ROOT_NAME: String = "DevQuickNoticeRoot"
const LABEL_NAME: String = "DevQuickNoticeLabel"

var _app: GameAppNode
var _texts: UiText
var _label: Label
var _left_s: float = 0.0


## Cria a camada como filho de `parent` e a liga ao `GameApp` e aos textos. Devolve a camada, ou nulo se não é build de desenvolvimento (nada é criado; `is_development_build` entra por
## parâmetro, como no `NpcInspectorMount`) ou se a ligação falhar (o motivo já foi registrado e a camada é solta).
static func mount(parent: Node, app: GameAppNode, texts: UiText, is_development_build: bool) -> DevQuickNotice:
	if not is_development_build:
		return null
	var notice: DevQuickNotice = DevQuickNotice.new()
	notice.name = NODE_NAME
	parent.add_child(notice)
	if not notice.setup(app, texts):
		notice.queue_free()
		return null
	return notice


func setup(app: GameAppNode, texts: UiText) -> bool:
	if app == null or texts == null:
		push_error("DevQuickNotice.setup: GameApp ou textos nulos; esperado os dois.")
		return false
	_app = app
	_texts = texts
	layer = LAYER_INDEX
	_build()
	return true


## Passa o tempo (s): pega o aviso novo, se houver, e esconde o texto depois de `NOTICE_SECONDS`.
func tick(delta_seconds: float) -> void:
	var notice: Dictionary = _app.take_dev_notice()
	if not notice.is_empty():
		var values: Dictionary = notice["values"]
		_label.text = _texts.get_text(String(notice["key"]), values)
		_label.visible = true
		_left_s = NOTICE_SECONDS
	if _left_s > 0.0:
		_left_s -= delta_seconds
		if _left_s <= 0.0:
			_label.visible = false


func _process(delta: float) -> void:
	if _app != null:
		tick(delta)


func _build() -> void:
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_label = Label.new()
	_label.name = LABEL_NAME
	_label.custom_minimum_size = Vector2(NOTICE_WIDTH_PX, 0.0)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_constant_override("outline_size", OUTLINE_PX)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.visible = false
	root.add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, NOTICE_TOP_PX)
