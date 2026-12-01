class_name ForgeDeliveryAdapter
extends ForgeDeliveryPort
## O adaptador da forja (LW-148 T5b1; docs/modules/app.md, A7, segundo formato de adaptador, DEC-246 emendada; docs/modules/economy.md, 18.11; docs/modules/character.md, E10): CUMPRE a porta `ForgeDeliveryPort` que a economia define, para a economia entregar o item forjado ao `character` sem que um cite o outro (regra 4.17 do AGENTS).
## É por PORTA, e não por evento, porque a entrega do item não pode depender de a fila de eventos ser despachada nem de o adaptador estar vivo por uma assinatura: o `EconomyModule` guarda este objeto num campo (`set_forge_delivery_port`) e o chama DENTRO do `request_finish_craft`, de forma síncrona. O `GameModules.register` o cria depois do `character` e da `economy` e o liga; o load real monta módulos novos pelo mesmo `register`, então a porta volta ligada.
## Classe FINA, como o `GatherSkillAdapter`: cada um dos QUATRO métodos chama UM comando público do `character` (E10) e devolve o que ele devolveu, SEM regra de jogo (a conta da qualidade, do peso e do uso é do `character`; a ordem dos passos e o desfazer são da economia). O `owner_id` da economia é o `actor_id` do jogador (o MESMO id: `BridgePlayerEconomy`). Sem personagem (nulo) ou com um resultado nulo do `character`, o método devolve FALHA: nunca nulo e nunca exceção.

## Código da falha sem personagem ligado ao adaptador.
const CODE_NO_CHARACTER: String = "FORGE_ADAPTER_NO_CHARACTER"
## Código da falha quando o `character` devolve nulo (um erro de execução dentro dele): o GDScript não tem exceção, então o adaptador não deixa o nulo passar.
const CODE_NO_ANSWER: String = "FORGE_ADAPTER_NO_ANSWER"

var _character: CharacterModule


func _init(character: CharacterModule) -> void:
	_character = character


## SÓ CONFERE (não escreve): repassa a resposta do `character.peek_can_create_forged_item` como veio.
func can_deliver(owner_id: int, item_def_id: String, goods_weight_after: int) -> Result:
	if _character == null:
		return _no_character("can_deliver")
	var checked: Result = _character.peek_can_create_forged_item(owner_id, item_def_id, goods_weight_after)
	return checked if checked != null else _no_answer("can_deliver")


## CRIA a instância (`character.request_create_forged_item`) SEM registrar o uso e devolve o `item_id` dela; a recusa do `character` segue como veio, com `item_id` do `character` (nenhuma instância criada).
func deliver(owner_id: int, item_def_id: String) -> ForgeDeliveryPort.DeliverResult:
	if _character == null:
		return ForgeDeliveryPort.DeliverResult.new(_no_character("deliver"))
	var created: ForgedItemResult = _character.request_create_forged_item(owner_id, item_def_id)
	if created == null or created.result == null:
		return ForgeDeliveryPort.DeliverResult.new(_no_answer("deliver"))
	return ForgeDeliveryPort.DeliverResult.new(created.result, created.item_id)


## Apaga SÓ a instância `item_id` (`character.request_retract_forged_item`); a economia só chama quando a destruição do material falhou.
func undo_deliver(owner_id: int, item_id: int) -> Result:
	if _character == null:
		return _no_character("undo_deliver")
	var retracted: Result = _character.request_retract_forged_item(owner_id, item_id)
	return retracted if retracted != null else _no_answer("undo_deliver")


## Registra UM uso de `forging` (`character.request_record_forging_use`); a economia só chama depois de destruir o material.
func record_use(owner_id: int, item_def_id: String) -> Result:
	if _character == null:
		return _no_character("record_use")
	var recorded: Result = _character.request_record_forging_use(owner_id, item_def_id)
	return recorded if recorded != null else _no_answer("record_use")


func _no_character(method: String) -> Result:
	return Result.failure(CODE_NO_CHARACTER, "ForgeDeliveryAdapter.%s: sem personagem ligado ao adaptador; esperado o CharacterModule do jogo." % method)


func _no_answer(method: String) -> Result:
	return Result.failure(CODE_NO_ANSWER, "ForgeDeliveryAdapter.%s: o character devolveu nulo; esperado um resultado." % method)
