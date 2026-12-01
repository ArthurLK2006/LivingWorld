class_name GoodsForged
extends SimEvent
## Fato: o jogador concluiu uma produção e a economia destruiu o material (LW-148 T2b; docs/modules/economy.md, 18.3 e 18.11; docs/events.md): UM por conclusão que VALEU, publicado só no passo 7 do `request_finish_craft` (nunca na conclusão desfeita, na dupla falha ou numa falha dos passos 1 a 4), DEPOIS de o estado mudar (o `EventBus` só enfileira: quem ouve vê o estado final). É INFORMATIVO (crônica e painéis): nada depende dele para a correção, porque o item chega pela porta síncrona (`ForgeDeliveryPort`) e não por este evento.
## `owner_id` é o dono do jogador, `good_id` o bem destruído (motivo `forged`), `quantity` quantas unidades e `item_def_id` o item que a produção entregou (texto opaco para a economia). A classe mora em `economy/api/` para quem ouve poder citá-la tipada. `cause_id` é preenchido pelo EventBus.

var owner_id: int
var good_id: String
var quantity: int
var item_def_id: String


func _init(forger_id: int, forged_good_id: String, forged_quantity: int, forged_item_def_id: String) -> void:
	super("GoodsForged")
	owner_id = forger_id
	good_id = forged_good_id
	quantity = forged_quantity
	item_def_id = forged_item_def_id
