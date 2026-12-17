class_name ItemSalePort
extends RefCounted
## A PORTA de venda do equipamento (LW-148c C5-T3; docs/modules/economy.md, 18.12): um combinado curto, definido pela economia, que o `app` cumpre (o `ItemSaleAdapter`, C5-T4, que chama os comandos públicos do `character`). A economia NÃO importa o `character`: o `item_id` é um número opaco, repassado sem conferir. Esta classe é a BASE: cada método devolve FALHA por padrão, para o adaptador (ou o duplo de teste) sobrescrever; uma porta sem implementação nunca vende nada.
## Os DOIS métodos, na ordem em que o `request_sell_item` os chama: `can_take` só CONFERE (não escreve) e devolve o valor da peça; `take` TIRA a instância do jogo (irreversível: é o ponto de confirmação, por isso vem por último, depois do pagamento). A economia confere SEMPRE o que a porta devolve: nulo ou de tipo errado é um erro de execução dentro da porta (o GDScript não tem exceção) e nunca vale como sucesso.


## O resultado do `can_take`: `result` (ok ou a recusa do dono da peça) e o `item_value` já calculado pelo `character` (pela qualidade; 0 na recusa).
class CanTakeResult:
	extends RefCounted

	var result: Result
	var item_value: int = 0
	## O tipo da peça (`items.json`), para o preço que cai por tipo (E1-2); vazio = todas contam como um tipo só.
	var item_def_id: String = ""

	func _init(command_result: Result, value: int = 0, def_id: String = "") -> void:
		result = command_result
		item_value = value
		item_def_id = def_id


## SÓ CONFERE (não escreve): dono conhecido, a instância existe, é do dono, não está equipada e o valor é de 1 ou mais (tudo o que o `take` vai exigir).
func can_take(_owner_id: int, _item_id: int) -> CanTakeResult:
	return CanTakeResult.new(_not_implemented("can_take"))


## TIRA a instância do jogo (irreversível). O `market_id` é só repassado ao `ItemSold`, que o `character` publica como último ato.
func take(_owner_id: int, _market_id: int, _item_id: int) -> Result:
	return _not_implemented("take")


func _not_implemented(method: String) -> Result:
	return Result.failure(EconomyCodes.NO_SALE_PORT, "ItemSalePort.%s: a porta não tem implementação; esperado o adaptador da venda, que o app liga ao montar os módulos do jogo." % method)
