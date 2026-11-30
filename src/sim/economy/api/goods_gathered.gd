class_name GoodsGathered
extends SimEvent
## Fato: o jogador terminou uma coleta e a economia entregou o bem (LW-160c2; docs/modules/economy.md, 18.10; docs/events.md): UM por coleta concluída, só com `quantity` de 1 ou mais (coleta zerada porque o nó esvaziou, ou falha, não publicam), publicado DEPOIS de o estado mudar (o `EventBus` só enfileira: quem ouve vê o estado final).
## `owner_id` é o dono do jogador, `node_id` o nó, `good_id` o bem entregue, `quantity` o que foi de fato transferido do nó para a mochila (já limitado pelo estoque e pela capacidade) e `difficulty` a dificuldade do nó (de `resource_nodes.json`), que o adaptador do `app` passa à habilidade de coleta (DEC-246). A classe mora em `economy/api/` para o adaptador do `app` poder citá-la tipada (a economia não importa o `character`). `cause_id` é preenchido pelo EventBus. Catalogado em docs/events.md.

var owner_id: int
var node_id: String
var good_id: String
var quantity: int
var difficulty: int


func _init(gatherer_id: int, gathered_node_id: String, gathered_good_id: String, gathered_quantity: int, gather_difficulty: int) -> void:
	super("GoodsGathered")
	owner_id = gatherer_id
	node_id = gathered_node_id
	good_id = gathered_good_id
	quantity = gathered_quantity
	difficulty = gather_difficulty
