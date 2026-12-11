class_name ItemSaleAdapter
extends ItemSalePort
## O adaptador da venda de equipamento (LW-148c C5-T4; docs/modules/app.md, A7, terceiro formato de adaptador, DEC-246 emendada; docs/modules/economy.md, 18.12; docs/modules/character.md, E11): CUMPRE a porta `ItemSalePort` que a economia define, para a economia pagar e tirar a peça vendida do `character` sem que um cite o outro (regra 4.17 do AGENTS).
## É por PORTA, como o da forja, e não por evento: a retirada da peça é o ponto de confirmação da venda e acontece DENTRO do `request_sell_item`, de forma síncrona, na ordem que a economia decide (conferir, pagar e só então tirar). O `EconomyModule` guarda este objeto num campo (`set_item_sale_port`); o `GameModules.register` o cria depois do `character` e da economia e o liga, e o load real monta módulos novos pelo mesmo `register`, então a porta volta ligada.
## Classe FINA, como o `ForgeDeliveryAdapter`: cada um dos DOIS métodos chama UM comando público do `character` (E11) e devolve o que ele devolveu, SEM regra de jogo (o valor pela qualidade, a recusa da peça equipada ou alheia e o `ItemSold` são do `character`; a conta do pago, o pagamento e o estorno são da economia). O `owner_id` da economia é o `actor_id` do jogador (o MESMO id: `BridgePlayerEconomy`). Sem personagem (nulo), os dois métodos devolvem FALHA. Com um resultado NULO do `character` (o que um erro de execução dentro dele devolveria, porque o GDScript não tem exceção), os dois métodos são DIFERENTES de propósito, como manda a 18.12: o `can_take` só confere, então o nulo vira FALHA limpa; o `take` é o ponto sem volta, então o nulo PASSA como veio e a economia o trata como FALHA DE INTEGRIDADE (ela não sabe se a peça saiu e por isso NÃO estorna). Transformar esse nulo em falha comum faria a economia estornar o pagamento de uma peça que talvez já tenha saído, e o jogador ficaria sem a peça e sem o dinheiro.

## A causa da retirada que o `character` aceita hoje (`ItemSaleRule.CAUSE_SALE`: a única do `request_transfer_item`). O valor se repete aqui porque o `app` não cita o interior do `character`; `tests/unit/test_item_sale_adapter.gd` confere que é o mesmo.
const CAUSE_SALE: String = "sale"
## Código da falha sem personagem ligado ao adaptador.
const CODE_NO_CHARACTER: String = "SALE_ADAPTER_NO_CHARACTER"
## Código da falha do `can_take` quando o `character` devolve nulo (um erro de execução dentro dele): a conferência não escreve nada, então a falha é limpa. O `take` NÃO usa este código: o nulo dele passa para a economia (falha de integridade).
const CODE_NO_ANSWER: String = "SALE_ADAPTER_NO_ANSWER"

var _character: CharacterModule


func _init(character: CharacterModule) -> void:
	_character = character


## SÓ CONFERE (não escreve): repassa a resposta do `character.peek_item_value` como veio (o `result` dele e o valor da peça pela qualidade). A recusa dele (peça inexistente, alheia ou EQUIPADA) segue com o código e a mensagem dele.
func can_take(owner_id: int, item_id: int) -> ItemSalePort.CanTakeResult:
	if _character == null:
		return ItemSalePort.CanTakeResult.new(_no_character("can_take"))
	var valued: ItemValue = _character.peek_item_value(owner_id, item_id)
	if valued == null or valued.result == null:
		return ItemSalePort.CanTakeResult.new(_no_answer("can_take"))
	return ItemSalePort.CanTakeResult.new(valued.result, valued.value, valued.def_id)


## TIRA a instância `item_id` de `owner_id` (`character.request_transfer_item` com a causa `sale`; irreversível, e o `character` publica o `ItemSold` como último ato). O `market_id` é só repassado: o `character` o trata como número opaco. A recusa do `character` segue como veio. **Resultado NULO do `character` PASSA como veio** (não vira falha): a economia o trata como falha de integridade, sem estorno (economy.md 18.12, passo 3); só SEM personagem a falha é limpa, porque nada pôde sair.
func take(owner_id: int, market_id: int, item_id: int) -> Result:
	if _character == null:
		return _no_character("take")
	return _character.request_transfer_item(owner_id, market_id, item_id, CAUSE_SALE)


func _no_character(method: String) -> Result:
	return Result.failure(CODE_NO_CHARACTER, "ItemSaleAdapter.%s: sem personagem ligado ao adaptador; esperado o CharacterModule do jogo." % method)


func _no_answer(method: String) -> Result:
	return Result.failure(CODE_NO_ANSWER, "ItemSaleAdapter.%s: o character devolveu nulo; esperado um resultado." % method)
