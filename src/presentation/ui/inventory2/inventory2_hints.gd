class_name Inventory2Hints
extends HFlowContainer
## A barra de dicas do pé da janela (estudo B): cada dica é uma ou mais teclas, desenhadas como tecla (uma plaquinha com borda), seguidas do que elas fazem. Quebra em outra linha, grupo por grupo, quando falta largura. Só monta os nós: o nome das teclas vem de quem a usa (do InputMap) e os textos, das chaves de texto.

## Espaço (px) entre as plaquinhas e o texto de uma mesma dica [HIP].
const GROUP_GAP_PX: int = 4
## Espaço (px) entre uma dica e a seguinte, bem maior, para cada uma se ler sozinha [HIP].
const HINT_GAP_PX: int = 18


## Uma dica: o nome das teclas (ou do gesto, como o duplo clique) e o que elas fazem.
class Hint:
	extends RefCounted

	var keys: Array[String]
	var action_text: String

	func _init(hint_keys: Array[String], hint_text: String) -> void:
		keys = hint_keys
		action_text = hint_text


func _init() -> void:
	add_theme_constant_override(&"h_separation", HINT_GAP_PX)


## Mostra estas dicas no lugar das que estavam.
func show_hints(hints: Array[Hint]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for hint: Hint in hints:
		var group: HBoxContainer = _put(self, HBoxContainer.new(), "Inv2Hint") as HBoxContainer
		group.add_theme_constant_override(&"separation", GROUP_GAP_PX)
		for key: String in hint.keys:
			var cap: PanelContainer = _put(group, PanelContainer.new(), "Inv2KeyCap") as PanelContainer
			cap.theme_type_variation = Inventory2Theme.KEYCAP
			_text(cap, "Inv2KeyCapText", Inventory2Theme.SMALL).text = key
		_text(group, "Inv2HintText", Inventory2Theme.ON_COVER).text = hint.action_text


static func _put(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


static func _text(parent: Node, node_name: String, role: StringName) -> Label:
	var label: Label = _put(parent, Label.new(), node_name) as Label
	label.theme_type_variation = role
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
