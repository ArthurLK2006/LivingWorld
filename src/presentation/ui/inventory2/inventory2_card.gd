class_name Inventory2Card
extends PanelContainer
## O cartão de detalhe da peça ou do bem escolhido (estudo B): o ícone, o nome, o estado em destaque, a raridade (losango e pílula), as linhas chave/valor e o botão de ação. Só monta os nós e mostra o que a `Inventory2View` manda: não conhece regra nem texto de catálogo.

## As linhas chave/valor, na ordem em que aparecem (a tela liga só as que a peça ou o bem tem).
const FIELDS: Array[String] = ["type", "quality", "durability", "quantity", "weight"]
## Medidas [HIP] (px): a largura do cartão e o lado do ícone e do losango.
const WIDTH_PX: float = 200.0
const ICON_PX: float = 56.0
const GEM_PX: float = 10.0

var icon: Inventory2Icon
var title: Label
var action: Button
var _state: Label
var _rarity: HBoxContainer
var _gem: Inventory2Icon
var _pill: Label
var _rows: Dictionary[String, HBoxContainer] = {}
var _keys: Dictionary[String, Label] = {}
var _values: Dictionary[String, Label] = {}


func _init() -> void:
	theme_type_variation = Inventory2Theme.INSET
	custom_minimum_size = Vector2(WIDTH_PX, 0.0)
	var column: VBoxContainer = _put(self, VBoxContainer.new(), "Inv2CardColumn") as VBoxContainer
	icon = _put(column, Inventory2Icon.new(), "Inv2DetailIcon") as Inventory2Icon
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title = _text(column, "Inv2DetailName", Inventory2Theme.HEADING)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state = _text(column, "Inv2DetailState", Inventory2Theme.ACCENT_TEXT)
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_rarity(column)
	for field: String in FIELDS:
		_rows[field] = _put(column, HBoxContainer.new(), "Inv2Field_" + field) as HBoxContainer
		_keys[field] = _text(_rows[field], "Inv2FieldKey", Inventory2Theme.KEY)
		_keys[field].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_values[field] = _text(_rows[field], "Inv2FieldValue", &"")
		_values[field].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var spacer: Control = _put(column, Control.new(), "Inv2CardSpacer") as Control
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action = _put(column, Button.new(), "Inv2Action") as Button
	action.theme_type_variation = Inventory2Theme.PRIMARY
	_reset()


## O cartão sem nada escolhido: só a frase, apagada.
func show_nothing(text: String) -> void:
	_reset()
	title.text = text
	title.theme_type_variation = Inventory2Theme.KEY


## Uma entrada escolhida: o ícone e o nome. O resto é ligado depois, só o que ela tem.
func show_entry(icon_id: String, entry_name: String) -> void:
	_reset()
	icon.icon_id = icon_id
	icon.visible = true
	title.text = entry_name
	title.theme_type_variation = Inventory2Theme.HEADING


## O estado em destaque; vermelho quando a peça está quebrada.
func show_state(text: String, is_warning: bool) -> void:
	_state.text = text
	_state.theme_type_variation = Inventory2Theme.WARN if is_warning else Inventory2Theme.ACCENT_TEXT
	_state.visible = true


## A raridade: o losango na cor dela e a pílula com o nome.
func show_rarity(text: String, rarity: String) -> void:
	_gem.modulate = Inventory2Theme.rarity_color(rarity)
	_pill.text = text
	_rarity.visible = true


## Liga uma linha chave/valor.
func set_field(field: String, key_text: String, value_text: String) -> void:
	_keys[field].text = key_text
	_values[field].text = value_text
	_rows[field].visible = true


## O botão de ação, com o texto e se pode ser usado agora.
func show_action(text: String, is_enabled: bool) -> void:
	action.text = text
	action.disabled = not is_enabled
	action.visible = true


func _build_rarity(column: Node) -> void:
	_rarity = _put(column, HBoxContainer.new(), "Inv2DetailRarity") as HBoxContainer
	_rarity.alignment = BoxContainer.ALIGNMENT_CENTER
	_gem = _put(_rarity, Inventory2Icon.new(), "Inv2DetailGem") as Inventory2Icon
	_gem.icon_id = Inventory2Icon.GEM
	_gem.custom_minimum_size = Vector2(GEM_PX, GEM_PX)
	_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill: PanelContainer = _put(_rarity, PanelContainer.new(), "Inv2DetailPill") as PanelContainer
	pill.theme_type_variation = Inventory2Theme.PILL
	_pill = _text(pill, "Inv2DetailPillText", Inventory2Theme.SMALL)


## Apaga tudo o que é opcional: cada entrada liga só o que tem.
func _reset() -> void:
	icon.visible = false
	_state.visible = false
	_rarity.visible = false
	for field: String in FIELDS:
		_rows[field].visible = false
	action.visible = false
	action.disabled = true


static func _put(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _text(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _put(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
