class_name Inventory2Nodes
extends RefCounted
## Os construtores de nós que as partes do Inventário 2.0 compartilham: dá o nome, põe no pai e devolve. Sem texto e sem regra.


static func add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func label(parent: Node, node_name: String, role: StringName) -> Label:
	var made: Label = add(parent, Label.new(), node_name) as Label
	made.theme_type_variation = role
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func wrapped(parent: Node, node_name: String, role: StringName) -> Label:
	var made: Label = label(parent, node_name, role)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


## Ícone de lado fixo; o tamanho vale também fora de contêiner.
static func icon(parent: Node, node_name: String, icon_id: String, side: float) -> Inventory2Icon:
	var made: Inventory2Icon = add(parent, Inventory2Icon.new(), node_name) as Inventory2Icon
	made.icon_id = icon_id
	made.custom_minimum_size = Vector2(side, side)
	made.size = Vector2(side, side)
	return made


## O losango da raridade: o desenho é branco e a cor dela tinge.
static func gem(parent: Node, rarity: String, side: float) -> Inventory2Icon:
	var made: Inventory2Icon = icon(parent, "Inv2Gem", Inventory2Icon.GEM, side)
	made.modulate = Inventory2Theme.rarity_color(rarity)
	return made
