class_name Gathering
extends RefCounted
## Os comandos da COLETA do jogador (LW-160c2; docs/modules/economy.md, 18.10): PARTIR (`start`), TERMINAR (`finish`) e CANCELAR (`cancel`). O par do `ResourceNodes` e do `FlowRunner`: trabalha sobre o `EconomyState` do momento (montado por chamada, só guarda a referência) e o `EconomyModule` só delega, com o minuto de simulação e o gerador de IDs. Não sorteia (o rendimento é determinístico), não agenda e não lê o relógio: tudo é por comando.
## `start` confere TUDO antes de escrever (sempre pela PROJEÇÃO do nó, `ResourceNodes.view_of`) e só depois materializa a regeneração, abre o nó (no primeiro uso) e guarda a atividade com a quantidade já calculada: recusa não muda nada, nem gasta ID. Cada unidade entra na mochila quando se cumpre (`deliver_due`, no passo do relógio; emenda de 14/12/2026) e a linha passa a guardar o que FALTA; `finish` entrega o resto e apaga a atividade na mesma operação, então um segundo `finish` é `ECON_NO_ACTIVITY`: nenhuma entrega dupla. Toda entrega é por TRANSFERÊNCIA nó para jogador (nada é criado nem destruído; só a materialização cria, com o motivo `regrowth`). A ferramenta é exigida na partida e NÃO se gasta (v0.1). Nó por TIPO e NÍVEL (contrato 18.14, E4-1; o par `tool_kind` + `min_tool_level` no lugar de um bem exato): a ferramenta é a MELHOR do tipo na mochila (maior `tool_level`), dela vêm o tempo (`work_time_bp`) e o bônus de rendimento (`yield_bonus`), e a linha da coleta GUARDA qual foi (`tool_good_id`): o total e as entregas se calculam por ela, então vender a ferramenta no meio da coleta não muda o resultado. Nó da forma antiga (`tool_good_id`): nada disso, tudo como era. `cancel` não entrega parte: só o que já se cumpriu e ainda não tinha entrado, sem `GoodsGathered` nem perícia. Na fabricação, cancelar não entrega nada.

## Pontos-base: 10000 = 100% (o `yield_bp` dos patamares de `gather_tiers.json`).
const BASIS_POINTS: int = 10000
## O piso do rendimento de uma coleta: um patamar baixo nunca a zera.
const MIN_YIELD: int = 1
## O piso da duração de uma coleta com ferramenta por tipo e nível: um `work_time_bp` baixo nunca a zera (R9).
const MIN_DURATION: int = 1
## Quantas unidades da ferramenta a partida exige na mochila (ela não se gasta).
const TOOLS_REQUIRED: int = 1
## Quantas unidades do bem precisam caber no inventário do dono para a coleta partir.
const ROOM_REQUIRED: int = 1

var _state: EconomyState


func _init(economy_state: EconomyState) -> void:
	_state = economy_state


## PARTE a coleta do dono no nó, com o patamar `tier_id` (que vem da ponte), no minuto `now`; `ids` só serve para abrir o nó no primeiro uso. Confere, NESTA ORDEM e sem escrever nada: (1) dono `player` aberto (`ECON_NOT_GATHERER`); (2) nó conhecido (`ECON_UNKNOWN_NODE`); (3) sem atividade em curso (`ECON_ACTIVITY_BUSY`); (4) a ferramenta na mochila (`ECON_TOOL_MISSING`; no nó por tipo e nível, `ECON_TOOL_LEVEL_TOO_LOW` se a melhor do tipo está abaixo do nível mínimo do nó); (5) o nó com estoque, PROJETADO a `now` (`ECON_NODE_EMPTY`); (6) uma unidade cabe no inventário (`ECON_CAPACITY_EXCEEDED`); (7) patamar conhecido (`ECON_BAD_TIER`).
## Só depois escreve, nesta ordem: materializa o nó, abre-o se for o primeiro uso e guarda a atividade (`ends_minute` = `now` + duração do nó; `quantity` = `max(1, floor_div(yield_units * yield_bp, 10000))`, no máximo o `max_stock` do nó; com ferramenta por tipo e nível, a duração é `max(1, floor_div(duration_minutes * work_time_bp, 10000))` e o rendimento soma o `yield_bonus` a `yield_units`, e a linha guarda a ferramenta). Falha de `materialize` ou de `open_if_needed` (dado inconsistente) volta como veio.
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
	var used_tool: GoodDef = _best_tool_of(owner_id, node)
	var ends_minute: int = now + _duration_of(node, used_tool)
	# `good_id` e `item_def_id` são da `craft` (vazios aqui); a ferramenta é o último argumento.
	_state.activities.begin(owner_id, ActivityBook.ACTIVITY_GATHER, node_id, now, ends_minute, tier_id, _yield_of(node, _tier_of(tier_id), used_tool), "", "", "" if used_tool == null else used_tool.id)
	return ActivityReplies.ActivityResult.new(Result.success(), ends_minute)


## TERMINA a coleta do dono no minuto `now`, UMA vez, entregando o que falta. Falhas, nesta ordem e sem escrever: `ECON_NO_ACTIVITY` (sem atividade `gather`; dono desconhecido também), `ECON_ACTIVITY_NOT_DONE` (antes de `ends_minute`; NO minuto exato já vale), a falha do `OwnerBook.check_open` (dono fechado) e `ECON_UNKNOWN_NODE` (defensivo). Depois, pela projeção do nó e do inventário: nó VAZIO encerra a atividade (sucesso, com o total do que já tinha entrado); se nada cabe e NADA entrou durante a atividade (`ECON_CAPACITY_EXCEEDED`), ela FICA e nem a regeneração se grava; senão entrega `min(o que falta, estoque, o que cabe)` por transferência, materializando a regeneração antes, e encerra a atividade.
## `item_weight` (peso das peças, também no `start`) ocupa capacidade junto dos bens.
func finish(owner_id: int, now: int, item_weight: int = 0) -> ActivityReplies.GatherResult:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	var refused: Result = _check_finish(owner_id, row, now)
	if not refused.ok:
		return ActivityReplies.GatherResult.new(refused)
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var nodes: ResourceNodes = ResourceNodes.new(_state)
	var earlier: int = _delivered_of(row)
	var available: int = nodes.view_of(row.target_id, now).stock
	var fits: int = _fits(owner_id, node.good_id, mini(row.quantity, available), item_weight)
	if available > 0 and fits <= 0 and earlier == 0:
		return _gather_failure(EconomyCodes.CAPACITY_EXCEEDED, "Gathering.finish: nada cabe no inventário do dono %d (peso %d de %d); libere espaço e termine de novo." % [owner_id, _state.goods.weight_of(owner_id) + item_weight, _state.goods.capacity_of(owner_id)])
	var materialized: Result = nodes.materialize(row.target_id, now)
	if not materialized.ok:
		return ActivityReplies.GatherResult.new(materialized)
	if fits > 0:
		var moved: Result = _state.goods.transfer(_state.nodes.row_of(row.target_id).owner_id, owner_id, node.good_id, fits)
		if not moved.ok:
			return ActivityReplies.GatherResult.new(moved)
	_state.activities.end(owner_id)
	return ActivityReplies.GatherResult.new(Result.success(), earlier + fits, node.id, node.good_id, node.difficulty, fits)


## Entrega as unidades já CUMPRIDAS das coletas em curso (18.10, emenda de 14/12/2026), no passo do relógio: cada uma quando se cumpre, limitada ao estoque do nó e ao que cabe (com as peças, pela porta `weights`; nula: peso 0); o que não coube tenta de novo no passo seguinte. Coleta que já chegou ao fim não é tocada: o resto é do `finish`. A linha guarda o que FALTA (`quantity`), sem campo novo no save. Sem evento: o `GoodsGathered` sai uma vez, no fim.
func deliver_due(now: int, weights: PieceWeightPort) -> void:
	for owner_id: int in _state.activities.owner_ids():
		var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
		if row.kind != ActivityBook.ACTIVITY_GATHER or now >= row.ends_minute:
			continue
		# A última unidade só se cumpre no fim; o limite guarda a linha válida (1 ou mais) mesmo se o dado mudar entre builds.
		_take_due(owner_id, row, now, 0 if weights == null else weights.piece_weight(owner_id), row.quantity - 1)


## CANCELA a atividade do dono (idempotente: sem atividade é sucesso sem efeito). Na COLETA não há parte (emenda de 14/12/2026): o que já entrou fica, e antes de encerrar entra só o que JÁ se cumpriu e ainda não tinha entrado (tempo esgotado sem o `finish`, ou mochila que abriu); sem `GoodsGathered` (a habilidade só sobe na conclusão). Na fabricação nada entra. Coleta que não dá para entregar (dono fechado, nó fora dos dados) encerra sem entrega.
func cancel(owner_id: int, now: int, item_weight: int = 0) -> ActivityReplies.CancelResult:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	var done: ActivityReplies.CancelResult = ActivityReplies.CancelResult.new()
	if row != null and row.kind == ActivityBook.ACTIVITY_GATHER and _can_deliver(owner_id, row):
		var good_id: String = ResourceNodeBook.definition_in(_state.definitions, row.target_id).good_id
		done = ActivityReplies.CancelResult.new(_take_due(owner_id, row, now, item_weight, row.quantity), good_id)
	_state.activities.end(owner_id)
	return done


## Quantas unidades da coleta em curso já entraram na mochila (SÓ LEITURA; 0 sem coleta).
func delivered_in(owner_id: int) -> int:
	var row: ActivityBook.ActivityRow = _state.activities.row_of(owner_id)
	if row == null or row.kind != ActivityBook.ACTIVITY_GATHER:
		return 0
	return _delivered_of(row)


func _can_deliver(owner_id: int, row: ActivityBook.ActivityRow) -> bool:
	return _state.book.check_open(owner_id).ok and ResourceNodeBook.definition_in(_state.definitions, row.target_id) != null and _state.nodes.row_of(row.target_id) != null


## O total da coleta: o rendimento do nó no patamar da partida, com a ferramenta que a LINHA guardou (nunca a da mochila de hoje), nunca menos que o que falta. Nó ou patamar fora dos dados: o total é o que falta; ferramenta da linha que sumiu dos dados: o rendimento sem ela (R11).
func _total_of(row: ActivityBook.ActivityRow) -> int:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var tier: GatherTierDef = _tier_of(row.tier_id)
	if node == null or tier == null:
		return row.quantity
	return maxi(row.quantity, _yield_of(node, tier, _tool_of_row(row)))


## O que já entrou: o total menos o que falta (a linha só guarda o que falta).
func _delivered_of(row: ActivityBook.ActivityRow) -> int:
	return _total_of(row) - row.quantity


## Quantas unidades já se cumpriram: `piso(total × min(agora − partida, duração) ÷ duração)` (18.10).
func _completed_of(row: ActivityBook.ActivityRow, now: int) -> int:
	var duration: int = row.ends_minute - row.started_minute
	if duration <= 0:
		return _total_of(row)
	return IntMath.floor_div(_total_of(row) * clampi(now - row.started_minute, 0, duration), duration)


## Transfere do nó ao dono o que se cumpriu e ainda não entrou (no máximo `limit`, o estoque e o que cabe), materializando a regeneração antes, e desconta da linha. Devolve quanto entrou (0 se nada).
func _take_due(owner_id: int, row: ActivityBook.ActivityRow, now: int, item_weight: int, limit: int) -> int:
	if not _can_deliver(owner_id, row):
		return 0
	var due: int = mini(_completed_of(row, now) - _delivered_of(row), limit)
	if due <= 0:
		return 0
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, row.target_id)
	var nodes: ResourceNodes = ResourceNodes.new(_state)
	var taken: int = _fits(owner_id, node.good_id, mini(due, nodes.view_of(row.target_id, now).stock), item_weight)
	if taken <= 0:
		return 0
	var materialized: Result = nodes.materialize(row.target_id, now)
	if not materialized.ok:
		push_error("Gathering: o nó '%s' não materializou: %s" % [row.target_id, materialized.message])
		return 0
	var moved: Result = _state.goods.transfer(_state.nodes.row_of(row.target_id).owner_id, owner_id, node.good_id, taken)
	if not moved.ok:
		push_error("Gathering: a unidade da coleta do dono %d não passou do nó '%s': %s" % [owner_id, row.target_id, moved.message])
		return 0
	row.quantity -= taken
	return taken


## A primeira recusa da partida, na ordem do contrato (18.10); nenhuma escreve.
func _check_start(owner_id: int, node_id: String, tier_id: String, now: int, item_weight: int) -> Result:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	if not _state.book.check_open(owner_id).ok or _state.book.kind_of(owner_id) != ActivityBook.KIND_PLAYER:
		return Result.failure(EconomyCodes.NOT_GATHERER, "Gathering.start: o dono %d não existe, está fechado ou não é do tipo '%s'; só o jogador coleta." % [owner_id, ActivityBook.KIND_PLAYER])
	if node == null:
		return Result.failure(EconomyCodes.UNKNOWN_NODE, "Gathering.start: o nó '%s' não existe em resource_nodes.json." % node_id)
	if _state.activities.has_activity(owner_id):
		return Result.failure(EconomyCodes.ACTIVITY_BUSY, "Gathering.start: o dono %d já tem uma atividade em curso; só uma por vez." % owner_id)
	var tool_refusal: Result = _check_tool(owner_id, node)
	if not tool_refusal.ok:
		return tool_refusal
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


## `min(max_stock, max(1, floor_div((yield_units + yield_bonus) * yield_bp, 10000)))`: o rendimento do nó no patamar, em inteiros, com o piso de 1 e limitado ao estoque cheio do nó. `used_tool` é a ferramenta por tipo e nível da coleta (nula na forma antiga: bônus 0). Nunca se entrega mais que o estoque de qualquer jeito, e assim a quantidade guardada na atividade cabe no teto `ResourceNodeLoader.MAX_UNITS` que o `ActivityBook.load_from` exige, mesmo com `yield_units` e `yield_bp` nos tetos dos carregadores.
func _yield_of(node: ResourceNodeDef, tier: GatherTierDef, used_tool: GoodDef = null) -> int:
	var bonus: int = 0 if used_tool == null else used_tool.yield_bonus
	return mini(node.max_stock, maxi(MIN_YIELD, IntMath.floor_div((node.yield_units + bonus) * tier.yield_bp, BASIS_POINTS)))


## Quantos minutos dura a coleta: o `duration_minutes` do nó e, com ferramenta por tipo e nível, `max(1, floor_div(duration_minutes * work_time_bp, 10000))` com o `work_time_bp` dela (R9). Sem ferramenta (nó da forma antiga): o `duration_minutes`, como sempre.
func _duration_of(node: ResourceNodeDef, used_tool: GoodDef) -> int:
	if used_tool == null:
		return node.duration_minutes
	return maxi(MIN_DURATION, IntMath.floor_div(node.duration_minutes * used_tool.work_time_bp, BASIS_POINTS))


## A ferramenta POR TIPO E NÍVEL da partida (R7): o bem do tipo que o nó pede, com 1 ou mais na mochila do dono, de MAIOR nível (cada par tipo e nível é de um bem só, R4: sem empate). Nula na forma antiga (o nó pede um bem exato) e quando o dono não tem nenhum bem do tipo; se o melhor está abaixo do nível mínimo do nó ele volta mesmo assim (quem recusa é `_check_tool`).
func _best_tool_of(owner_id: int, node: ResourceNodeDef) -> GoodDef:
	var best: GoodDef = null
	if node.tool_kind.is_empty():
		return best
	for good: GoodDef in _state.definitions.goods:
		if good.tool_kind != node.tool_kind or _state.goods.quantity_of(owner_id, good.id) < TOOLS_REQUIRED:
			continue
		if best == null or good.tool_level > best.tool_level:
			best = good
	return best


## A ferramenta que a LINHA da coleta guardou (R11): nula se a linha não guarda nenhuma (nó da forma antiga) ou se o bem sumiu dos dados (build novo): aí vale o rendimento sem ferramenta.
func _tool_of_row(row: ActivityBook.ActivityRow) -> GoodDef:
	if row.tool_good_id.is_empty():
		return null
	for good: GoodDef in _state.definitions.goods:
		if good.id == row.tool_good_id:
			return good
	return null


## A etapa da ferramenta da partida (a 4ª recusa; nenhuma escreve). Forma antiga: o bem exato do nó na mochila (`ECON_TOOL_MISSING`). Por tipo e nível (R8): nenhum bem do tipo na mochila é `ECON_TOOL_MISSING`; o melhor do tipo abaixo do nível mínimo do nó é `ECON_TOOL_LEVEL_TOO_LOW`, com o nível pedido e o do melhor na mensagem.
func _check_tool(owner_id: int, node: ResourceNodeDef) -> Result:
	if node.tool_kind.is_empty():
		if _state.goods.quantity_of(owner_id, node.tool_good_id) < TOOLS_REQUIRED:
			return Result.failure(EconomyCodes.TOOL_MISSING, "Gathering.start: o dono %d precisa de '%s' na mochila para coletar no nó '%s'." % [owner_id, node.tool_good_id, node.id])
		return Result.success()
	var best: GoodDef = _best_tool_of(owner_id, node)
	if best == null:
		return Result.failure(EconomyCodes.TOOL_MISSING, "Gathering.start: o dono %d precisa de uma ferramenta do tipo '%s' (nível %d ou mais) na mochila para coletar no nó '%s'." % [owner_id, node.tool_kind, node.min_tool_level, node.id])
	if best.tool_level < node.min_tool_level:
		return Result.failure(EconomyCodes.TOOL_LEVEL_TOO_LOW, "Gathering.start: o nó '%s' pede ferramenta do tipo '%s' de nível %d ou mais, e a melhor do dono %d é de nível %d ('%s')." % [node.id, node.tool_kind, node.min_tool_level, owner_id, best.tool_level, best.id])
	return Result.success()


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
