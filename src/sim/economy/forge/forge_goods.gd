class_name ForgeGoods
extends RefCounted
## A DESTRUIÇÃO do bem da forja (LW-148 T2a; docs/modules/economy.md, 18.3 e 18.11): o passo interno de `request_finish_craft` (T2b), NÃO um comando da ponte. `check` CONFERE sem escrever e `forge` confere e só então
## destrói `quantity` de `good_id` do dono com o motivo `forged`: atômico (tudo ou nada) e SEM evento (o `GoodsForged` é do `finish`, que o publica uma vez por conclusão que valeu). A economia não conhece a instância nem a
## receita do item: só a lista fechada `forgeable_goods` (dados) e o tipo do dono. A ordem da conferência, sem mudar nada em nenhuma falha: (0) o dono existe (`ECON_UNKNOWN_OWNER`: sem dono não há tipo); (1) o bem consta
## de `forgeable_goods` para o tipo do dono (`ECON_NOT_FORGEABLE`: bem fora da lista ou tipo que não forja); (2) `quantity` de 1 ou mais (`ECON_BAD_QUANTITY`); (3) o `GoodsStore.check_destroy` com o motivo `forged`
## (as falhas de bens da seção 3: bem desconhecido, dono fechado, saldo curto, quantidade acima do teto). O passo 1 do `finish` usa a MESMA `check` do passo 5 (que é o `forge`): fonte única da regra.

var _state: EconomyState


func _init(state: EconomyState) -> void:
	_state = state


## Confere SEM escrever nada só as duas primeiras conferências do cabeçalho, (0) o dono existe (`ECON_UNKNOWN_OWNER`) e (1) o bem consta de `forgeable_goods` para o tipo dele (`ECON_NOT_FORGEABLE`): a primeira metade de `check`, que o `start` da sessão de produção (T2b) usa antes de conferir quantidade, duração e atividade (a ordem do contrato 18.11).
func check_listed(owner_id: int, good_id: String) -> Result:
	if not _state.book.has_owner(owner_id):
		return Result.failure(EconomyCodes.UNKNOWN_OWNER, "EconomyModule.request_forge_goods: o dono %d não existe." % owner_id)
	var kind_id: String = _state.book.kind_of(owner_id)
	var kind_forges: bool = false
	var listed: Array[String] = []
	for entry: ForgeableGoodDef in _state.definitions.forgeable_goods:
		if entry.owner_kind_id != kind_id:
			continue
		kind_forges = true
		listed.append(entry.good_id)
	if not kind_forges:
		return Result.failure(EconomyCodes.NOT_FORGEABLE, "EconomyModule.request_forge_goods: o dono %d é do tipo '%s', que não forja nada; esperado um tipo de dono de forgeable_goods.json." % [owner_id, kind_id])
	if not listed.has(good_id):
		return Result.failure(EconomyCodes.NOT_FORGEABLE, "EconomyModule.request_forge_goods: o bem '%s' não é forjável pelo tipo '%s' (dono %d); esperado um de: %s." % [good_id, kind_id, owner_id, ", ".join(listed)])
	return Result.success()


## Confere SEM escrever nada. Mesmas falhas de `forge`, na ordem do cabeçalho.
func check(owner_id: int, good_id: String, quantity: int) -> Result:
	var listed: Result = check_listed(owner_id, good_id)
	if not listed.ok:
		return listed
	if quantity < 1:
		return Result.failure(EconomyCodes.BAD_QUANTITY, "EconomyModule.request_forge_goods: quantidade %d inválida; esperado 1 ou mais." % quantity)
	return _state.goods.check_destroy(owner_id, good_id, quantity, GoodsStore.REASON_FORGED)


## Confere (`check`) e, só se tudo estiver certo, destrói `quantity` de `good_id` do dono com o motivo `forged`. Sem evento. Falha não muda nada.
func forge(owner_id: int, good_id: String, quantity: int) -> Result:
	var checked: Result = check(owner_id, good_id, quantity)
	if not checked.ok:
		return checked
	return _state.goods.destroy(owner_id, good_id, quantity, GoodsStore.REASON_FORGED)
