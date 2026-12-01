class_name SaleReplies
extends RefCounted
## As respostas da venda de equipamento (LW-148c C5-T3; docs/modules/economy.md, 18.12): a cotação do `peek_sale_quote` e o resultado do `request_sell_item`. O `ok`, o `code` e a `message` ficam em `result` (`Result`), como nas outras respostas da economia.


## O que a venda daria. `item_value` (o valor da peça, do `character`) e `paid` (o que o mercado paga) vêm preenchidos quando a conta foi feita: no sucesso e no mercado sem fundos (para a tela mostrar quanto ele pagaria); nas outras recusas são 0.
class SaleQuote:
	extends RefCounted

	var result: Result
	var item_value: int
	var paid: int

	func _init(query_result: Result, value: int = 0, amount: int = 0) -> void:
		result = query_result
		item_value = value
		paid = amount


## O resultado da venda. Só no sucesso `item_value` e `paid` vêm preenchidos: numa falha nada foi pago (na falha de integridade os valores estão na mensagem).
class SellResult:
	extends RefCounted

	var result: Result
	var item_value: int
	var paid: int

	func _init(command_result: Result, value: int = 0, amount: int = 0) -> void:
		result = command_result
		item_value = value
		paid = amount
