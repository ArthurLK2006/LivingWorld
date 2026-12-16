class_name Workshop2Tile
extends Button
## A casa de uma receita na página da esquerda da oficina (estilo B): a imagem oficial do que é feito, o nome e uma marca no canto (cadeado: travada; verde: pronta para concluir). A receita escolhida fica apertada (a moldura dourada do tema). A que falta material ou está travada sai esmaecida, mas continua escolhível: é por ela que o jogador lê o que falta ou o que a destrava.

const SIZE_PX: Vector2 = Vector2(104.0, 118.0)
const ART_PX: float = 62.0
const PAD_PX: int = 6
const NAME_FONT_PX: int = 12
const NAME_LINES: int = 2
const NAME_HEIGHT_PX: float = 32.0
const BADGE_PX: float = 20.0
const BADGE_EDGE_PX: float = 5.0
const LACKS_ALPHA: float = 0.62
const LOCKED_ALPHA: float = 0.4

var recipe_id: String = ""
var _art: Inventory2Icon
var _caption: Label
var _badge: Inventory2Icon


func _init() -> void:
	theme_type_variation = Inventory2Theme.TILE
	toggle_mode = true
	custom_minimum_size = SIZE_PX
	var margin: MarginContainer = Inventory2Nodes.add(self, MarginContainer.new(), "Wk2TileMargin") as MarginContainer
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, PAD_PX)
	var column: VBoxContainer = Inventory2Nodes.add(margin, VBoxContainer.new(), "Wk2TileColumn") as VBoxContainer
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_art = Inventory2Nodes.icon(column, "Wk2TileArt", Inventory2Icon.UNKNOWN, ART_PX)
	_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Sem `clip_text`, o rótulo com quebra mede a altura na largura zero e cai para fora da casa; com ele, a altura é a pedida (`NAME_HEIGHT_PX`), senão fica zero.
	_caption = Inventory2Nodes.wrapped(column, "Wk2TileName", Inventory2Theme.SMALL)
	_caption.clip_text = true
	_caption.max_lines_visible = NAME_LINES
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_caption.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caption.custom_minimum_size = Vector2(0.0, NAME_HEIGHT_PX)
	_caption.add_theme_font_size_override(&"font_size", NAME_FONT_PX)
	_badge = Inventory2Nodes.icon(self, "Wk2TileBadge", Inventory2Icon.UNKNOWN, BADGE_PX)
	_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	_badge.offset_left = -BADGE_PX - BADGE_EDGE_PX
	_badge.offset_right = -BADGE_EDGE_PX
	_badge.offset_top = BADGE_EDGE_PX
	_badge.offset_bottom = BADGE_EDGE_PX + BADGE_PX
	_badge.visible = false


## Escreve a receita na casa: imagem, nome, esmaecimento e marca do estado.
func show_recipe(data: Workshop2RecipeData) -> void:
	recipe_id = data.recipe_id
	_art.icon_id = data.image_id
	_caption.text = data.title
	match data.state:
		Workshop2RecipeData.State.LOCKED:
			_art.modulate.a = LOCKED_ALPHA
		Workshop2RecipeData.State.LACKS:
			_art.modulate.a = LACKS_ALPHA
		_:
			_art.modulate.a = 1.0
	var mark: String = ""
	if data.state == Workshop2RecipeData.State.LOCKED:
		mark = Inventory2Icon.LOCK
	elif data.is_done:
		mark = Inventory2Icon.EQUIPPED
	_badge.visible = not mark.is_empty()
	if _badge.visible:
		_badge.icon_id = mark


## A marca que a casa mostra (vazia = nenhuma), para os testes.
func badge_id() -> String:
	return _badge.icon_id if _badge.visible else ""


func art_id() -> String:
	return _art.icon_id
