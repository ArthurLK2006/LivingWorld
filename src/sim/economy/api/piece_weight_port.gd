class_name PieceWeightPort
extends RefCounted
## A PORTA do peso das peças (docs/modules/economy.md, 18.10, emenda de 14/12/2026): a coleta entrega unidade a unidade no passo do relógio, sem a ponte no caminho, e a economia não conhece as instâncias de equipamento (não importa o `character`). O `app` a cumpre (`PieceWeightAdapter`) e a liga por `set_piece_weight_port`. Esta classe é a BASE: peso 0, o mesmo padrão do `carried_item_weight` dos comandos (NPC não muda).


## O peso das peças que o dono carrega (0 ou mais).
func piece_weight(_owner_id: int) -> int:
	return 0
