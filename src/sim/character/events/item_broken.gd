class_name ItemBroken
extends SimEvent
## Fato: a durabilidade de um item CHEGOU a zero (LW-148 parte 2b; docs/modules/character.md, E2). Publicado pelo `character` UMA única vez por item, no desgaste que o leva de mais que zero a zero; desgastar de novo o que já está em zero não publica nada. O item não é destruído nem sai do slot: fica inoperante (não equipa nem usa) e mantém o peso. Carga pequena: o item e o dono. `cause_id` é preenchido pelo EventBus. Catalogado em docs/events.md.

var item_id: int
var owner_id: int


func _init(broken_item_id: int, broken_owner_id: int) -> void:
	super("ItemBroken")
	item_id = broken_item_id
	owner_id = broken_owner_id
