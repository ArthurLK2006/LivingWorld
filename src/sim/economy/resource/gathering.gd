class_name Gathering
extends RefCounted
## Os comandos da COLETA do jogador (LW-160c2; docs/modules/economy.md, 18.10): PARTIR (`start`), TERMINAR (`finish`) e CANCELAR (`cancel`). O par do `ResourceNodes` e do `FlowRunner`: trabalha sobre o `EconomyState` do momento (montado por chamada, só guarda a referência) e o `EconomyModule` só delega, com o minuto de simulação e o gerador de IDs. Não sorteia (o rendimento é determinístico), não agenda e não lê o relógio: tudo é por comando.
## `start` confere TUDO antes de escrever (sempre pela PROJEÇÃO do nó, `ResourceNodes.view_of`) e só depois materializa a regeneração, abre o nó (no primeiro uso) e guarda a atividade com a quantidade já calculada: recusa não muda nada, nem gasta ID. `finish` entrega por TRANSFERÊNCIA nó para jogador (nada é criado nem destruído; só a materialização cria, com o motivo `regrowth`) e apaga a atividade na mesma operação, então um segundo `finish` é `ECON_NO_ACTIVITY`: nenhuma entrega dupla. A ferramenta é exigida na partida e NÃO se gasta (v0.1). `cancel` (P55) entrega antes a PARTE CUMPRIDA do tempo, limitada pelo estoque e pela mochila, materializando o nó; sem `GoodsGathered` nem perícia. Na fabricação, cancelar não entrega nada.

## Pontos-base: 10000 = 100% (o `yield_bp` dos patamares de `gather_tiers.json`).
const BASIS_POINTS: int = 10000
## O piso do rendimento de uma coleta: um patamar baixo nunca a zera.
const MIN_YIELD: int = 1
## Quantas unidades da ferramenta a partida exige na mochila (ela não se gasta).
const TOOLS_REQUIRED: int = 1
## Quantas unidades do bem precisam caber no inventário do dono para a coleta partir.
const ROOM_REQUIRED: int = 1

var _state: EconomyState


func _init(economy_state: EconomyState) -> void:
	_state = economy_state


## PARTE a coleta do dono no nó, com o patamar `tier_id` (que vem da ponte), no minuto `now`; `ids` só serve para abrir o nó no primeiro uso. Confere, NESTA ORDEM e sem escrever nada: (1) dono `player` aberto (`ECON_NOT_GATHERER`); (2) nó conhecido (`ECON_UNKNOWN_NODE`); (3) sem atividade em curso (`ECON_ACTIVITY_BUSY`); (4) a ferramenta na mochila (`ECON_TOOL_MISSING`); (5) o nó com estoque, PROJETADO a `now` (`ECON_NODE_EMPTY`); (6) uma unidade cabe no inventário (`ECON_CAPACITY_EXCEEDED`); (7) patamar conhecido (`ECON_BAD_TIER`).
## Só depois escreve, nesta ordem: materializa o nó, abre-o se for o primeiro uso e guarda a atividade (`ends_minute` = `now` + duração do nó; `quantity` = `max(1, floor_div(yield_units * yield_bp, 10000))`, no máximo o `max_stock` do nó). Falha de `materialize` ou de `open_if_needed` (dado inconsistente) volta como veio.
func start(owner_id: int, node_id: String, tier_id: String, now: int, ids: IdGenerator, item_weight: int = 0) -> ActivityReplies.ActivityResult:
	var refused: Result = _check_start(owner_id, node_id, tier_id, now, item_weight)
	if not refused.ok:
		return ActivityReplies.ActivityResult.new(refused)
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	var nodes: ResourceNodes = ResourceNodes.new(_state)
	var materialized: Result = nodes.materialize(node_id, now)
	if not materialized.ok:
		return ActivityReplies.ActivityResult.new(materialized)
	var opened: Result = nodes.open_if_needed(node_id, now, ids)
	if not opened.ok:
		return ActivityReplies.ActivityResult.new(opened)
	var ends_minute: int = now + node.duration_minutes
	_state.activities.begin(owner_id, ActivityBook.ACTIVITY_GATHER, node_id, now, ends_minute, tier_id, _yield_of(node, _tier_of(tier_id)))
	return ActivityReplies.ActivityResult.new(Result.success(), ends_minute)


## TERMINA a coleta do dono no minuto `now`, UMA vez. Falhas, nesta ordem e sem escrever: `ECON_NO_ACTIVITY` (sem atividade `gather`; dono desconhecido também), `ECON_ACTIVITY_NOT_DONE` (antes de `ends_minute`; NO minuto exato já vale), a falha do `OwnerBook.check_open` (dono fechado) e `ECON_UNKNOWN_NODE` (defensivo). Depois, pela projeção do nó e do inventário: nó VAZIO encerra a atividade com `quantity` 0 (sucesso); nada cabe (`ECON_CAPACITY_EXCEEDED`) MANTÉM a atividade e não grava nem a regeneração; senão entrega `min(quantidade da atividade, estoque, o que cabe)` por transferência, materializando a regeneração antes, e encerra a atividade.
## `item_weight` (peso das peças, também no `start`) ocupa capacidade junto dos bens.
func finish(owner_id: int, now: int, item_weight: int = 0) -> ActivityReplies.GatherResult:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	var refused: Result = _check_finish(owner_id, row, now)
	if not refused.ok:
		return ActivityReplies.GatherResult.new(refused)
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var nodes: ResourceNodes = ResourceNodes.new(_state)
	var available: int = nodes.view_of(row.target_id, now).stock
	var wanted: int = mini(row.quantity, available)
	var fits: int = _fits(owner_id, node.good_id, wanted, item_weight)
	if available > 0 and fits <= 0:
		return _gather_failure(EconomyCodes.CAPACITY_EXCEEDED, "Gathering.finish: nada cabe no inventário do dono %d (peso %d de %d); libere espaço e termine de novo." % [owner_id, _state.goods.weight_of(owner_id) + item_weight, _state.goods.capacity_of(owner_id)])
	var materialized: Result = nodes.materialize(row.target_id, now)
	if not materialized.ok:
		return ActivityReplies.GatherResult.new(materialized)
	if available > 0:
		var moved: Result = _state.goods.transfer(_state.nodes.row_of(row.target_id).owner_id, owner_id, node.good_id, fits)
		if not moved.ok:
			return ActivityReplies.GatherResult.new(moved)
	_state.activities.end(owner_id)
	return ActivityReplies.GatherResult.new(Result.success(), fits, node.id, node.good_id, node.difficulty)


## CANCELA a atividade do dono (idempotente: sem atividade é sucesso sem efeito). Na COLETA (P55, aprovada por Arthur em 11/12/2026) entra antes a PARTE CUMPRIDA, por transferência do nó, e o resto fica nele; sem `GoodsGathered` (a habilidade só sobe na conclusão inteira). Na fabricação nada entra. Coleta que não dá para entregar (dono fechado, nó fora dos dados) encerra sem entrega.
func cancel(owner_id: int, now: int, item_weight: int = 0) -> ActivityReplies.CancelResult:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	var done: ActivityReplies.CancelResult = ActivityReplies.CancelResult.new()
	if row != null and row.kind == ActivityBook.ACTIVITY_GATHER and _can_deliver(owner_id, row):
		done = _deliver_part(owner_id, row, now, item_weight)
	_state.activities.end(owner_id)
	return done


## Quanto a coleta em curso entregaria se parasse agora (SÓ LEITURA; 0 sem coleta).
func part_now(owner_id: int, now: int, item_weight: int = 0) -> int:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	if row == null or row.kind != ActivityBook.ACTIVITY_GATHER or not _can_deliver(owner_id, row):
		return 0
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var available: int = ResourceNodes.new(_state).view_of(row.target_id, now).stock
	return _fits(owner_id, node.good_id, mini(_done_of(row, now), available), item_weight)


func _can_deliver(owner_id: int, row: ActivityBook.ActivityRow) -> bool:
	return _state.book.check_open(owner_id).ok and ResourceNodeBook.definition_in(_state.definitions, row.target_id) != null and _state.nodes.row_of(row.target_id) != null


## `piso(quantity × min(agora − partida, duração) ÷ duração)` (18.10, P55).
func _done_of(row: ActivityBook.ActivityRow, now: int) -> int:
	var duration: int = row.ends_minute - row.started_minute
	if duration <= 0:
		return row.quantity
	return IntMath.floor_div(row.quantity * clampi(now - row.started_minute, 0, duration), duration)


func _deliver_part(owner_id: int, row: ActivityBook.ActivityRow, now: int, item_weight: int) -> ActivityReplies.CancelResult:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var part: int = part_now(owner_id, now, item_weight)
	var materialized: Result = ResourceNodes.new(_state).materialize(row.target_id, now)
	if not materialized.ok:
		push_error("Gathering.cancel: o nó '%s' não materializou: %s" % [row.target_id, materialized.message])
		return ActivityReplies.CancelResult.new(0, node.good_id)
	if part > 0:
		var moved: Result = _state.goods.transfer(_state.nodes.row_of(row.target_id).owner_id, owner_id, node.good_id, part)
		if not moved.ok:
			push_error("Gathering.cancel: a parte da coleta do dono %d não passou do nó '%s': %s" % [owner_id, row.target_id, moved.message])
			part = 0
	return ActivityReplies.CancelResult.new(part, node.good_id)


## A primeira recusa da partida, na ordem do contrato (18.10); nenhuma escreve.
func _check_start(owner_id: int, node_id: String, tier_id: String, now: int, item_weight: int) -> Result:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	if not _state.book.check_open(owner_id).ok or _state.book.kind_of(owner_id) != ActivityBook.KIND_PLAYER:
		return Result.failure(EconomyCodes.NOT_GATHERER, "Gathering.start: o dono %d não existe, está fechado ou não é do tipo '%s'; só o jogador coleta." % [owner_id, ActivityBook.KIND_PLAYER])
	if node == null:
		return Result.failure(EconomyCodes.UNKNOWN_NODE, "Gathering.start: o nó '%s' não existe em resource_nodes.json." % node_id)
	if _state.activities.has_activity(owner_id):
		return Result.failure(EconomyCodes.ACTIVITY_BUSY, "Gathering.start: o dono %d já tem uma atividade em curso; só uma por vez." % owner_id)
	if _state.goods.quantity_of(owner_id, node.tool_good_id) < TOOLS_REQUIRED:
		return Result.failure(EconomyCodes.TOOL_MISSING, "Gathering.start: o dono %d precisa de '%s' na mochila para coletar no nó '%s'." % [owner_id, node.tool_good_id, node_id])
	if ResourceNodes.new(_state).view_of(node_id, now).stock <= 0:
		return Result.failure(EconomyCodes.NODE_EMPTY, "Gathering.start: o nó '%s' está vazio no minuto %d." % [node_id, now])
	var wanted: Dictionary[String, int] = {}
	wanted[node.good_id] = ROOM_REQUIRED
	if not _state.goods.has_room_for(owner_id, wanted) or _fits(owner_id, node.good_id, ROOM_REQUIRED, item_weight) < ROOM_REQUIRED:
		return Result.failure(EconomyCodes.CAPACITY_EXCEEDED, "Gathering.start: nem %d unidade de '%s' cabe no inventário do dono %d." % [ROOM_REQUIRED, node.good_id, owner_id])
	if _tier_of(tier_id) == null:
		return Result.failure(EconomyCodes.BAD_TIER, "Gathering.start: o patamar '%s' não existe em gather_tiers.json." % tier_id)
	return Result.success()


## A primeira recusa do fim da coleta que vem ANTES das contas do estoque e da mochila (a, b, c e d do contrato); `row` é a atividade do dono (nula se não há).
func _check_finish(owner_id: int, row: ActivityBook.ActivityRow, now: int) -> Result:
	if row == null or row.kind != ActivityBook.ACTIVITY_GATHER:
		return Result.failure(EconomyCodes.NO_ACTIVITY, "Gathering.finish: o dono %d não tem coleta em curso." % owner_id)
	if now < row.ends_minute:
		return Result.failure(EconomyCodes.ACTIVITY_NOT_DONE, "Gathering.finish: a coleta do dono %d só termina no minuto %d (agora é %d)." % [owner_id, row.ends_minute, now])
	var opened: Result = _state.book.check_open(owner_id)
	if not opened.ok:
		return opened
	if ResourceNodeBook.definition_in(_state.definitions, row.target_id) == null:
		return Result.failure(EconomyCodes.UNKNOWN_NODE, "Gathering.finish: o nó '%s' da coleta do dono %d não existe em resource_nodes.json." % [row.target_id, owner_id])
	if _state.nodes.row_of(row.target_id) == null:
		return Result.failure(EconomyCodes.DATA_INVALID, "Gathering.finish: o nó '%s' da coleta do dono %d nunca foi aberto (a partida o abre)." % [row.target_id, owner_id])
	return Result.success()


## `min(max_stock, max(1, floor_div(yield_units * yield_bp, 10000)))`: o rendimento do nó no patamar, em inteiros, com o piso de 1 e limitado ao estoque cheio do nó. Nunca se entrega mais que o estoque de qualquer jeito, e assim a quantidade guardada na atividade cabe no teto `ResourceNodeLoader.MAX_UNITS` que o `ActivityBook.load_from` exige, mesmo com `yield_units` e `yield_bp` nos tetos dos carregadores.
func _yield_of(node: ResourceNodeDef, tier: GatherTierDef) -> int:
	return mini(node.max_stock, maxi(MIN_YIELD, IntMath.floor_div(node.yield_units * tier.yield_bp, BASIS_POINTS)))


## O patamar de `gather_tiers.json` (nulo se não consta).
func _tier_of(tier_id: String) -> GatherTierDef:
	for tier: GatherTierDef in _state.definitions.gather_tiers:
		if tier.id == tier_id:
			return tier
	return null


## Quantas das `wanted` unidades do bem cabem no dono: `floor_div(capacidade - bens - peças, peso por unidade)`, nunca negativo e nunca mais que `wanted`; bem sem peso: tudo cabe.
func _fits(owner_id: int, good_id: String, wanted: int, item_weight: int) -> int:
	var unit_weight: int = _state.goods.weight_per_unit(good_id)
	if unit_weight <= 0:
		return wanted
	var free: int = _state.goods.capacity_of(owner_id) - _state.goods.weight_of(owner_id) - maxi(0, item_weight)
	return mini(wanted, maxi(0, IntMath.floor_div(free, unit_weight)))


func _gather_failure(code: String, message: String) -> ActivityReplies.GatherResult:
	return ActivityReplies.GatherResult.new(Result.failure(code, message))
