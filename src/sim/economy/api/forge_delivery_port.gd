class_name ForgeDeliveryPort
extends RefCounted
## A PORTA de entrega do item forjado (LW-148 T2b; docs/modules/economy.md, 18.3 e 18.11; contrato 4, emenda de 01/12/2026): um combinado curto, definido pela economia, que o `app` cumpre (o `ForgeDeliveryAdapter`, que chama os comandos públicos do `character`). A economia NÃO importa o `character` e só repassa o `item_def_id`, que é texto opaco. Esta classe é a BASE: cada método devolve FALHA por padrão, para o adaptador (ou o duplo de teste) sobrescrever; uma porta sem implementação nunca entrega nada.
## Os QUATRO métodos, na ordem em que o `request_finish_craft` os chama (passos 3 a 6): `can_deliver` só CONFERE (não escreve); `deliver` CRIA a instância SEM registrar o uso e devolve o `item_id`; `undo_deliver` apaga SÓ a instância recém-criada (chamado só no passo 5, quando a destruição do material falha); `record_use` registra UM uso de `forging` (só depois da destruição). A economia confere SEMPRE o que a porta devolve: nulo ou de tipo errado conta como falha do método, porque o GDScript não tem exceção (um erro de execução dentro da porta devolve nulo).


## O resultado do `deliver`: `result` (ok ou a falha, e nesta ninguém criou nada) e o `item_id` da instância criada (`IdGenerator.NO_ID` na falha). O `item_id` é opaco para a economia: ela só o guarda, durante a chamada, para entregá-lo ao `undo_deliver`.
class DeliverResult:
	extends RefCounted

	var result: Result
	var item_id: int = IdGenerator.NO_ID

	func _init(command_result: Result, created_item_id: int = IdGenerator.NO_ID) -> void:
		result = command_result
		item_id = created_item_id


## SÓ CONFERE (não escreve): dono conhecido, item e receita existentes, a instância CABE (com o peso dos materiais já descontado: `goods_weight_after`) e a habilidade `forging` existe e a dificuldade da receita é 0 ou mais (para o `record_use` não poder falhar depois).
func can_deliver(_owner_id: int, _item_def_id: String, _goods_weight_after: int) -> Result:
	return _not_implemented("can_deliver")


## CRIA a instância (qualidade pelo patamar lido ANTES) SEM registrar o uso; confere antes de criar (na falha, nada mudou) e devolve o `item_id` criado.
func deliver(_owner_id: int, _item_def_id: String) -> DeliverResult:
	return DeliverResult.new(_not_implemented("deliver"))


## Apaga SÓ a instância `item_id` que o `deliver` acabou de criar; chamado só pela economia e só no passo 5 do `finish`, quando a destruição do material falha.
func undo_deliver(_owner_id: int, _item_id: int) -> Result:
	return _not_implemented("undo_deliver")


## Registra UM uso de `forging` com a dificuldade da receita (a proficiência; pode publicar `SkillImproved` e `RecipeLearned`); chamado só depois da destruição do material.
func record_use(_owner_id: int, _item_def_id: String) -> Result:
	return _not_implemented("record_use")


func _not_implemented(method: String) -> Result:
	return Result.failure(EconomyCodes.NO_DELIVERY, "ForgeDeliveryPort.%s: a porta não tem implementação; esperado o adaptador da forja, que o app liga ao montar os módulos do jogo." % method)
