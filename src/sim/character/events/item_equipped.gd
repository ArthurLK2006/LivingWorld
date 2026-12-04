class_name ItemEquipped
extends SimEvent
## Fato: um item foi EQUIPADO (LW-148 parte 2b; docs/modules/character.md, E2). Publicado pelo `character` só quando o estado mudou de fato: equipar o que já está equipado, ou um pedido recusado, não publica nada; trocar o item de um slot ocupado é UM evento, o do item novo. Carga pequena: o item, o ator e o slot (`weapon` ou `armor`). `cause_id` é preenchido pelo EventBus. Catalogado em docs/events.md.

var item_id: int
var actor_id: int
var slot: String


func _init(equipped_item_id: int, equipping_actor_id: int, equipped_slot: String) -> void:
	super("ItemEquipped")
	item_id = equipped_item_id
	actor_id = equipping_actor_id
	slot = equipped_slot
