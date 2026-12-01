class_name Crafting
extends RefCounted
## Os comandos da SESSÃO DE PRODUÇÃO do jogador (LW-148 T2b; docs/modules/economy.md, 18.3 e 18.11): PARTIR (`start`) e TERMINAR (`finish`); cancelar é o `Gathering.cancel`, que serve às duas atividades (em `craft` não há nada a devolver). O par do `Gathering`: trabalha sobre o `EconomyState` do momento (montado por chamada, só guarda a referência) e o `EconomyModule` só delega, com o minuto de simulação e a porta de entrega; a falha de integridade e o `GoodsForged` ficam no módulo. Não sorteia nem agenda: tudo é por comando.
## `start` confere TUDO antes de escrever e só então guarda a atividade `craft`; o bem NÃO sai do inventário (só no `finish`, uma vez) e cancelar não move bem. `finish` é UMA chamada de SETE passos e só os passos 4 a 7 escrevem (os 1 a 3 só leem: se falharem, nada mudou e a sessão fica): (1) a sessão (existe, o relógio chegou, dono aberto e a MESMA conferência da destruição, `ForgeGoods.check`); (2) a porta está ligada (`ECON_NO_DELIVERY`); (3) `can_deliver`; (4) `deliver` (cria o item SEM a proficiência); (5) a DESTRUIÇÃO do material (`ForgeGoods.forge`, motivo `forged`), o PONTO DE CONFIRMAÇÃO: se falhar (um resultado NULO do estoque, erro de execução, também conta como falha), DESFAZ a criação por `undo_deliver(owner_id, item_id)` (o `item_id` que o `deliver` devolveu) e devolve `ECON_FORGE_FAILED`, com a sessão MANTIDA; (6) `record_use` (a proficiência), só depois da destruição; (7) encerra a atividade.
## A porta é SEMPRE conferida: resultado nulo ou de tipo errado conta como FALHA do método. Efeitos: `can_deliver` (passo 3) inválido ou que recusa = nada mudou e a sessão fica (o nulo vira `ECON_NO_DELIVERY`, a recusa é repassada); `deliver` (passo 4) com falha devolvida = nada mudou e a sessão fica; `deliver` NULO, de tipo errado ou ok sem `item_id` válido = FALHA DE INTEGRIDADE (a economia não sabe se algo foi criado e não tem o `item_id` para desfazer); `undo_deliver` que também falha (ou devolve nulo) com a destruição falhando = FALHA DE INTEGRIDADE (a dupla falha, R2); `record_use` que falha = a conclusão vale, sem proficiência. FALHA DE INTEGRIDADE: encerra a sessão (para nunca repetir a entrega), faz `push_error` e devolve `ECON_INTEGRITY_FAULT` com o texto técnico (dono, `item_id` e bem), que o módulo guarda (`_integrity_fault`; não é salvo).

var _state: EconomyState
var _forge: ForgeGoods


func _init(economy_state: EconomyState) -> void:
	_state = economy_state
	_forge = ForgeGoods.new(economy_state)


## PARTE a sessão do dono no minuto `now`: `recipe_id` e `item_def_id` são textos opacos, e `quantity` e `duration_minutes` são os da receita, que a PONTE confere (a economia não conhece a receita). Confere, NESTA ORDEM e sem escrever: (1) dono aberto (`ECON_UNKNOWN_OWNER`, `ECON_OWNER_CLOSED`) e bem em `forgeable_goods` para o tipo dele (`ECON_NOT_FORGEABLE`); (2) `quantity` de 1 ou mais (`ECON_BAD_QUANTITY`), `duration_minutes` de 1 ou mais (`ECON_BAD_DURATION`) e `recipe_id` e `item_def_id` não vazios (`ECON_DATA_INVALID`: a sessão precisa guardá-los); (3) sem atividade em curso, de qualquer tipo (`ECON_ACTIVITY_BUSY`); (4) o dono TEM `quantity` do bem (as falhas de bens). Depois guarda a atividade com `ends_minute` = `now` + `duration_minutes` e o `tier_id` VAZIO (o patamar que vale é o da hora da entrega).
func start(owner_id: int, recipe_id: String, good_id: String, quantity: int, item_def_id: String, duration_minutes: int, now: int) -> ActivityReplies.ActivityResult:
	var refused: Result = _check_start(owner_id, recipe_id, good_id, quantity, item_def_id, duration_minutes)
	if not refused.ok:
		return ActivityReplies.ActivityResult.new(refused)
	var ends_minute: int = now + duration_minutes
	_state.activities.begin(owner_id, ActivityBook.ACTIVITY_CRAFT, recipe_id, now, ends_minute, "", quantity, good_id, item_def_id)
	return ActivityReplies.ActivityResult.new(Result.success(), ends_minute)


## TERMINA a sessão do dono no minuto `now` pelos SETE passos do cabeçalho, UMA vez: o segundo `finish` é `ECON_NO_ACTIVITY`. `port` é a porta de entrega do módulo (nula = não ligada). A guarda de entrada da falha de integridade é do módulo.
func finish(owner_id: int, now: int, port: ForgeDeliveryPort) -> ActivityReplies.CraftResult:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	var refused: Result = _check_finish(owner_id, row, now)
	if not refused.ok:
		return ActivityReplies.CraftResult.new(refused)
	if port == null:
		return ActivityReplies.CraftResult.new(Result.failure(EconomyCodes.NO_DELIVERY, "Crafting.finish: a porta de entrega do item não está ligada (set_forge_delivery_port); sem ela o material nunca é destruído."))
	var weight_after: int = _state.goods.weight_of(owner_id) - row.quantity * _state.goods.weight_per_unit(row.good_id)
	var verdict: Result = _result_of(port.can_deliver(owner_id, row.item_def_id, weight_after))
	if verdict == null:
		push_error("Crafting.finish: o can_deliver da porta devolveu nulo ou um tipo errado (dono %d, item '%s'); nada mudou e a sessão fica." % [owner_id, row.item_def_id])
		return ActivityReplies.CraftResult.new(Result.failure(EconomyCodes.NO_DELIVERY, "Crafting.finish: a porta de entrega não deu uma resposta válida ao can_deliver do item '%s'; nada mudou e a sessão do dono %d fica." % [row.item_def_id, owner_id]))
	if not verdict.ok:
		return ActivityReplies.CraftResult.new(verdict)
	var delivered: ForgeDeliveryPort.DeliverResult = _delivery_of(port.deliver(owner_id, row.item_def_id))
	if delivered == null or delivered.result == null:
		return _integrity_fault(owner_id, row, IdGenerator.NO_ID, "o deliver da porta devolveu nulo ou um tipo errado")
	if not delivered.result.ok:
		push_error("Crafting.finish: o deliver da porta falhou (%s); nada foi criado nem destruído e a sessão do dono %d fica." % [delivered.result.message, owner_id])
		return ActivityReplies.CraftResult.new(delivered.result)
	if delivered.item_id < IdGenerator.FIRST_ID:
		return _integrity_fault(owner_id, row, IdGenerator.NO_ID, "o deliver da porta deu ok sem um item_id válido (%d)" % delivered.item_id)
	var destroyed: Result = _result_of(_forge.forge(owner_id, row.good_id, row.quantity))
	if destroyed == null or not destroyed.ok:
		var destroyed_text: String = "resultado nulo ou de tipo errado" if destroyed == null else destroyed.message
		var undone: Result = _result_of(port.undo_deliver(owner_id, delivered.item_id))
		if undone == null or not undone.ok:
			return _integrity_fault(owner_id, row, delivered.item_id, "a destruição do material falhou (%s) e o undo_deliver também (%s)" % [destroyed_text, "resultado nulo ou de tipo errado" if undone == null else undone.message])
		var undone_text: String = "Crafting.finish: a destruição de %d de '%s' do dono %d falhou (%s); a criação do item %d foi DESFEITA (undo_deliver) e a sessão fica." % [row.quantity, row.good_id, owner_id, destroyed_text, delivered.item_id]
		push_error(undone_text)
		return ActivityReplies.CraftResult.new(Result.failure(EconomyCodes.FORGE_FAILED, undone_text))
	var used: Result = _result_of(port.record_use(owner_id, row.item_def_id))
	if used == null or not used.ok:
		push_error("Crafting.finish: o record_use da porta falhou (%s) depois da destruição do material (dono %d, item '%s'); a conclusão VALE, sem proficiência." % ["resultado nulo ou de tipo errado" if used == null else used.message, owner_id, row.item_def_id])
	_state.activities.end(owner_id)
	return ActivityReplies.CraftResult.new(Result.success(), row.target_id, row.good_id, row.quantity, row.item_def_id)


## A primeira recusa da partida, na ordem do contrato (18.11); nenhuma escreve.
func _check_start(owner_id: int, recipe_id: String, good_id: String, quantity: int, item_def_id: String, duration_minutes: int) -> Result:
	var opened: Result = _state.book.check_open(owner_id)
	if not opened.ok:
		return opened
	var listed: Result = _forge.check_listed(owner_id, good_id)
	if not listed.ok:
		return listed
	if quantity < 1:
		return Result.failure(EconomyCodes.BAD_QUANTITY, "Crafting.start: quantidade %d inválida; esperado 1 ou mais." % quantity)
	if duration_minutes < 1:
		return Result.failure(EconomyCodes.BAD_DURATION, "Crafting.start: duração %d inválida; esperado 1 minuto ou mais." % duration_minutes)
	if recipe_id.is_empty() or item_def_id.is_empty():
		return Result.failure(EconomyCodes.DATA_INVALID, "Crafting.start: recipe_id ('%s') e item_def_id ('%s') não podem ser vazios; a sessão precisa guardá-los." % [recipe_id, item_def_id])
	if _state.activities.has_activity(owner_id):
		return Result.failure(EconomyCodes.ACTIVITY_BUSY, "Crafting.start: o dono %d já tem uma atividade em curso; só uma por vez." % owner_id)
	return _forge.check(owner_id, good_id, quantity)


## O passo 1 do `finish` (só lê): sessão `craft` do dono (`ECON_NO_ACTIVITY`), relógio (`ECON_ACTIVITY_NOT_DONE`; NO minuto exato já vale), dono aberto e a MESMA conferência da destruição do passo 5 (`ForgeGoods.check`: bem ainda forjável e saldo inteiro).
func _check_finish(owner_id: int, row: ActivityBook.ActivityRow, now: int) -> Result:
	if row == null or row.kind != ActivityBook.ACTIVITY_CRAFT:
		return Result.failure(EconomyCodes.NO_ACTIVITY, "Crafting.finish: o dono %d não tem produção em curso." % owner_id)
	if now < row.ends_minute:
		return Result.failure(EconomyCodes.ACTIVITY_NOT_DONE, "Crafting.finish: a produção do dono %d só termina no minuto %d (agora é %d)." % [owner_id, row.ends_minute, now])
	var opened: Result = _state.book.check_open(owner_id)
	if not opened.ok:
		return opened
	return _forge.check(owner_id, row.good_id, row.quantity)


## ENCERRA a sessão (nunca repetir a entrega), faz `push_error` e devolve `ECON_INTEGRITY_FAULT` com o texto técnico: o dono, o `item_id` (desconhecido se a porta não o deu) e o bem. O módulo guarda esse texto.
func _integrity_fault(owner_id: int, row: ActivityBook.ActivityRow, item_id: int, cause: String) -> ActivityReplies.CraftResult:
	_state.activities.end(owner_id)
	var shown_id: String = "desconhecido" if item_id < IdGenerator.FIRST_ID else str(item_id)
	var text: String = "dono %d, item_id %s, bem '%s' x%d, item '%s': %s" % [owner_id, shown_id, row.good_id, row.quantity, row.item_def_id, cause]
	push_error("Crafting.finish: FALHA DE INTEGRIDADE (%s); a sessão foi encerrada e a fabricação fica bloqueada até o jogo ser reaberto." % text)
	return ActivityReplies.CraftResult.new(Result.failure(EconomyCodes.INTEGRITY_FAULT, "Crafting.finish: falha de integridade (%s)." % text))


## O que a porta (ou a destruição do estoque) devolveu, como `Result` (nulo se veio nulo ou de outro tipo: conta como FALHA).
# Variant: o que a porta devolve não é confiável (nulo e tipo errado são falhas); o tipo é conferido no `is`.
func _result_of(raw: Variant) -> Result:
	return raw as Result if raw is Result else null


## O que o `deliver` devolveu, como `DeliverResult` (nulo se veio nulo ou de outro tipo).
# Variant: o que a porta devolve não é confiável (nulo e tipo errado são falhas); o tipo é conferido no `is`.
func _delivery_of(raw: Variant) -> ForgeDeliveryPort.DeliverResult:
	return raw as ForgeDeliveryPort.DeliverResult if raw is ForgeDeliveryPort.DeliverResult else null
