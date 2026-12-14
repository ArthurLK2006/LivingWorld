class_name Inventory2Tiles
extends RefCounted
## As casas da grade e as casas vazias do Inventário 2.0 (as linhas da lista são do `Inventory2Ledger`): só monta os nós. Na casa, a imagem fica no meio, o nome embaixo (uma linha, ou duas quando não cabe) e os sinais nos cantos de cima; nada se sobrepõe.

## Medidas [HIP] (px). A largura é o mínimo: a grade divide o que sobra entre as cinco colunas.
const TILE_SIZE: Vector2 = Vector2(68.0, 84.0)
const NAME_HEIGHT_PX: float = 34.0
## O pé do nome que cabe numa linha só: a imagem ganha o que sobra, como na maquete.
const ONE_LINE_PX: float = 17.0
const NAME_SLACK_PX: float = 2.0
const NAME_FONT_PX: int = 12
## A quantidade no canto: um ponto menor que o nome, para o maior número carregável caber ao lado da imagem.
const QUANTITY_FONT_PX: int = 11
## A faixa de cada lado reservada aos sinais: a imagem fica entre elas.
const CORNER_PX: float = 21.0
const EDGE_PX: float = 2.0
## Com o nome em duas linhas, a base da área da imagem: dali para baixo é o nome.
const ART_BOTTOM_PX: float = 49.0
## Os sinais da peça, numa linha no alto à esquerda como na maquete: o losango e, ao lado, o número da qualidade.
const GEM_PX: float = 7.0
const GEM_LEFT_PX: float = 4.0
const GEM_TOP_PX: float = 5.0
const QUALITY_LEFT_PX: float = 13.0
const QUALITY_RIGHT_PX: float = 30.0
const QUALITY_TOP_PX: float = 1.0
const QUALITY_BOTTOM_PX: float = 16.0
const BADGE_PX: float = 16.0
## A marca de quebrada ocupa o pé da área da imagem, que encolhe para ela.
const BROKEN_FONT_PX: int = 11
const BROKEN_HEIGHT_PX: float = 15.0
const BROKEN_TINT: Color = Color(0.45, 0.45, 0.45, 0.65)
const DASH_PX: float = 5.0


## A casa vazia que completa a grade: só o tracejado. Não é botão, não recebe foco nem mouse.
class Blank:
	extends Control

	func _init() -> void:
		custom_minimum_size = Inventory2Tiles.TILE_SIZE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var half: Vector2 = Vector2(0.5, 0.5)
		var corners: Array[Vector2] = [half, Vector2(size.x - half.x, half.y), size - half, Vector2(half.x, size.y - half.y)]
		for index: int in corners.size():
			draw_dashed_line(corners[index], corners[(index + 1) % corners.size()], Inventory2Theme.COLOR_BORDER, 1.0, Inventory2Tiles.DASH_PX)


## Uma casa da grade. Da peça: o losango da raridade e o número da qualidade (na cor da faixa) à esquerda, a marca de equipado à direita e a de quebrada (texto vazio = sem a marca). Do bem: a quantidade à direita.
static func tile(parent: Node, entry: Inventory2Entries.Entry, badge: String, broken: String) -> Button:
	var button: Button = _entry_button(parent, entry.key, TILE_SIZE)
	button.theme_type_variation = Inventory2Theme.TILE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var art: Inventory2Icon = Inventory2Nodes.icon(button, "Inv2Icon", entry.icon_id, 0.0)
	var caption: Label = Inventory2Nodes.wrapped(button, "Inv2Name", Inventory2Theme.SMALL)
	# Sem `clip_text`, o rótulo com quebra mede a altura na largura zero e cai para fora do quadro.
	caption.clip_text = true
	caption.max_lines_visible = 2
	caption.add_theme_font_size_override(&"font_size", NAME_FONT_PX)
	caption.add_theme_constant_override(&"line_spacing", 0)
	caption.text = entry.name
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var warning: Label = null
	if entry.item != null and not broken.is_empty():
		art.modulate = BROKEN_TINT
		warning = Inventory2Nodes.label(button, "Inv2Broken", Inventory2Theme.WARN_SMALL)
		warning.add_theme_font_size_override(&"font_size", BROKEN_FONT_PX)
		warning.text = broken
		warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var is_piece: bool = entry.item != null
	_arrange(button, art, caption, warning, is_piece)
	button.resized.connect(_arrange.bind(button, art, caption, warning, is_piece))
	if not badge.is_empty():
		var quantity: Label = Inventory2Nodes.label(button, "Inv2Quantity", Inventory2Theme.SMALL)
		quantity.add_theme_font_size_override(&"font_size", QUANTITY_FONT_PX)
		quantity.text = badge
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		quantity.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_place(quantity, Vector2(1.0, 1.0), -CORNER_PX, 0.0, -EDGE_PX, BADGE_PX)
	var item: InventoryViewModel.ItemRow = entry.item
	if item == null:
		return button
	Inventory2Nodes.gem(button, item.rarity, GEM_PX).position = Vector2(GEM_LEFT_PX, GEM_TOP_PX)
	var quality: Label = Inventory2Nodes.label(button, "Inv2Quality", Inventory2Theme.VALUE)
	quality.add_theme_font_size_override(&"font_size", NAME_FONT_PX)
	quality.add_theme_color_override(&"font_color", Inventory2Theme.tier_color(item.quality_tier))
	quality.text = str(item.quality)
	_place(quality, Vector2.ZERO, QUALITY_LEFT_PX, QUALITY_TOP_PX, QUALITY_RIGHT_PX, QUALITY_BOTTOM_PX)
	if item.is_equipped():
		var mark: Inventory2Icon = Inventory2Nodes.icon(button, "Inv2Equipped", Inventory2Icon.EQUIPPED, BADGE_PX)
		_place(mark, Vector2(1.0, 1.0), -BADGE_PX - EDGE_PX, EDGE_PX, -EDGE_PX, EDGE_PX + BADGE_PX)
	return button


## Divide a casa entre a imagem e o nome conforme a largura que a grade deu: nome de uma linha deixa a imagem maior. A marca de quebrada (nula = inteira) fica no pé da imagem. Na peça, a imagem sai de baixo dos sinais ou do lado deles, o que a deixar maior.
static func _arrange(tile_button: Button, art: Control, caption: Label, warning: Label, is_piece: bool) -> void:
	var width: float = caption.get_theme_font(&"font").get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_FONT_PX).x
	var is_one_line: bool = width <= tile_button.size.x - EDGE_PX * 2.0 - NAME_SLACK_PX
	var name_top: float = tile_button.size.y - ONE_LINE_PX - 1.0 if is_one_line else ART_BOTTOM_PX
	var name_height: float = ONE_LINE_PX if is_one_line else NAME_HEIGHT_PX
	_place(caption, Vector2(0.0, 1.0), EDGE_PX, name_top, -EDGE_PX, name_top + name_height)
	var art_bottom: float = name_top - (0.0 if warning == null else BROKEN_HEIGHT_PX)
	var art_left: float = CORNER_PX
	var art_top: float = EDGE_PX
	if is_piece:
		var below: float = minf(tile_button.size.x - CORNER_PX * 2.0, art_bottom - QUALITY_BOTTOM_PX)
		var beside: float = minf(tile_button.size.x - QUALITY_RIGHT_PX - CORNER_PX, art_bottom - EDGE_PX)
		if below >= beside:
			art_top = QUALITY_BOTTOM_PX
		else:
			art_left = QUALITY_RIGHT_PX
	_place(art, Vector2(0.0, 1.0), art_left, art_top, -CORNER_PX, art_bottom)
	if warning != null:
		_place(warning, Vector2(0.0, 1.0), EDGE_PX, name_top - BROKEN_HEIGHT_PX, -EDGE_PX, name_top)


static func blank(parent: Node, index: int) -> void:
	Inventory2Nodes.add(parent, Blank.new(), "Inv2Blank_%d" % index)


static func _entry_button(parent: Node, key: String, minimum: Vector2) -> Button:
	var button: Button = Inventory2Nodes.add(parent, Button.new(), "Inv2Entry_" + key) as Button
	button.custom_minimum_size = minimum
	button.toggle_mode = true
	return button


## Prende a parte à casa: `anchors` são as âncoras da esquerda e da direita; os quatro números, as folgas (em cima vale o topo da casa).
static func _place(node: Control, anchors: Vector2, left: float, top: float, right: float, bottom: float) -> void:
	node.anchor_left = anchors.x
	node.anchor_right = anchors.y
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom
