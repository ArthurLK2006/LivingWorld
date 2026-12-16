class_name ForgeDeliveryAdapter
extends ForgeDeliveryPort
## O adaptador da forja (LW-148 T5b1; docs/modules/app.md, A7, segundo formato de adaptador, DEC-246 emendada; docs/modules/economy.md, 18.11; docs/modules/character.md, E10): CUMPRE a porta `ForgeDeliveryPort` que a economia define, para a economia entregar o item forjado ao `character` sem que um cite o outro (regra 4.17 do AGENTS).
## É por PORTA, e não por evento, porque a entrega do item não pode depender de a fila de eventos ser despachada nem de o adaptador estar vivo por uma assinatura: o `EconomyModule` guarda este objeto num campo (`set_forge_delivery_port`) e o chama DENTRO do `request_finish_craft`, de forma síncrona. O `GameModules.register` o cria depois do `character` e da `economy` e o liga; o load real monta módulos novos pelo mesmo `register`, então a porta volta ligada.
## Classe FINA, como o `GatherSkillAdapter`: cada um dos SEIS métodos chama UM comando público do `character` (E10; os dois últimos, `can_record_recipe_use` e `record_recipe_use`, são do caminho "saída em bem" do contrato 18.14) e devolve o que ele devolveu, SEM regra de jogo (a conta da qualidade, do peso e do uso é do `character`; a ordem dos passos e o desfazer são da economia). O `owner_id` da economia é o `actor_id` do jogador (o MESMO id: `BridgePlayerEconomy`). Sem personagem (nulo), os SEIS devolvem FALHA limpa (nada pôde ser criado). Com um resultado nulo do `character`, `can_deliver`, `undo_deliver`, `record_use`, `can_record_recipe_use` e `record_recipe_use` devolvem FALHA (nunca nulo e nunca exceção), porque a economia trata nulo e falha do mesmo jeito neles.
## EXCEÇÃO, só no `deliver`: o nulo do `character` (e o `ForgedItemResult` sem `Result`) NÃO vira falha; passa como NULO (e como `DeliverResult` sem `result`), porque a economia (18.11, passo 4 do `finish`) lê os dois como FALHA DE INTEGRIDADE. Como o GDScript não tem exceção, um erro de execução dentro do `request_create_forged_item` DEPOIS de a instância ser criada também devolve nulo: a economia não sabe se o item existe, então bloqueia a fabricação e a venda, e o `validate()` acusa para o jogo se recusar a salvar. Transformado em falha comum, o nulo faria a economia crer que "nada foi criado e nada foi gasto" (o ramo da integridade ficaria inalcançável no jogo real): o jogador ficaria com um item criado DE GRAÇA (o material não é destruído) e o jogo salvaria a corrupção. A revisão independente da C5-T4 achou o mesmo padrão no `ItemSaleAdapter.take` e o corrigiu; aqui é o mesmo conserto.

## Código da falha sem personagem ligado ao adaptador.
const CODE_NO_CHARACTER: String = "FORGE_ADAPTER_NO_CHARACTER"
## Código da falha quando o `character` devolve nulo (um erro de execução dentro dele): o GDScript não tem exceção, então `can_deliver`, `undo_deliver`, `record_use` e os dois da saída em bem (`can_record_recipe_use` e `record_recipe_use`) não deixam o nulo passar. O `deliver` NÃO usa este código: repassa o nulo à economia (18.11, falha de integridade).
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


## CRIA a instância (`character.request_create_forged_item`) SEM registrar o uso e devolve o `item_id` dela; a recusa do `character` segue como veio, com `item_id` do `character` (nenhuma instância criada). Sem personagem é FALHA limpa. A EXCEÇÃO ao "nunca nulo" (18.11): o resultado NULO do `character` passa como NULO e o `ForgedItemResult` sem `Result` passa como `DeliverResult` sem `result`; a economia lê os dois como FALHA DE INTEGRIDADE (não sabe se a instância existe), em vez de crer que nada foi criado.
func deliver(owner_id: int, item_def_id: String) -> ForgeDeliveryPort.DeliverResult:
	if _character == null:
		return ForgeDeliveryPort.DeliverResult.new(_no_character("deliver"))
	var created: ForgedItemResult = _character.request_create_forged_item(owner_id, item_def_id)
	if created == null:
		return null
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


## Caminho da SAÍDA EM BEM (18.14, R17). SÓ CONFERE (não escreve): repassa a resposta do `character.peek_can_record_recipe_use` como veio (o peso das instâncias e a capacidade de carga são contas dele).
func can_record_recipe_use(owner_id: int, recipe_id: String, goods_weight_after: int) -> Result:
	if _character == null:
		return _no_character("can_record_recipe_use")
	var checked: Result = _character.peek_can_record_recipe_use(owner_id, recipe_id, goods_weight_after)
	return checked if checked != null else _no_answer("can_record_recipe_use")


## Caminho da SAÍDA EM BEM (18.14, R17). Registra UM uso de `forging` com a dificuldade da receita (`character.request_record_recipe_use`); a economia só chama depois de destruir a entrada e criar a saída.
func record_recipe_use(owner_id: int, recipe_id: String) -> Result:
	if _character == null:
		return _no_character("record_recipe_use")
	var recorded: Result = _character.request_record_recipe_use(owner_id, recipe_id)
	return recorded if recorded != null else _no_answer("record_recipe_use")


func _no_character(method: String) -> Result:
	return Result.failure(CODE_NO_CHARACTER, "ForgeDeliveryAdapter.%s: sem personagem ligado ao adaptador; esperado o CharacterModule do jogo." % method)


func _no_answer(method: String) -> Result:
	return Result.failure(CODE_NO_ANSWER, "ForgeDeliveryAdapter.%s: o character devolveu nulo; esperado um resultado." % method)
