class_name ItemSold
extends SimEvent
## Fato: uma instância de item SAIU do jogo porque o vendedor a vendeu a um mercado (LW-148c C5-T2; docs/modules/character.md, E11; docs/events.md). Publicado pelo `character` UMA vez, como o ÚLTIMO ato do `request_transfer_item` com a causa `sale`, depois de a peça sair; uma venda recusada não o publica. É informativo: nada da venda depende dele. Carga pequena: a peça, a definição, quem vendeu, o mercado (número opaco para o `character`) e a marca de origem que a peça já tinha (0 = sem marca).

var item_id: int
var def_id: String
var seller_id: int
var market_id: int
var origin_owner_id: int


func _init(sold_item_id: int, sold_def_id: String, sold_by_id: int, sold_to_market_id: int, sold_origin_owner_id: int) -> void:
	super("ItemSold")
	item_id = sold_item_id
	def_id = sold_def_id
	seller_id = sold_by_id
	market_id = sold_to_market_id
	origin_owner_id = sold_origin_owner_id
