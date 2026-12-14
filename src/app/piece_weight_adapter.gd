class_name PieceWeightAdapter
extends PieceWeightPort
## O adaptador do peso das peças (docs/modules/economy.md, 18.10; DEC-246 emendada, adaptador por porta, como o `ForgeDeliveryAdapter`): cumpre a `PieceWeightPort` da economia com o inventário do `character`, para a coleta que entrega no passo do relógio contar as peças no limite de carga sem um módulo citar o outro (regra 4.17 do AGENTS). SEM regra de jogo e SEM estado salvo. O `owner_id` da economia é o `actor_id` do jogador (o MESMO id); sem personagem ou ator desconhecido, peso 0.

var _character: CharacterModule


func _init(character: CharacterModule) -> void:
	_character = character


func piece_weight(owner_id: int) -> int:
	if _character == null:
		return 0
	return maxi(0, _character.peek_inventory(owner_id).total_weight)
