class_name ResourceNodes
extends RefCounted
## O serviço dos nós de recurso (LW-160b2; docs/modules/economy.md, 18.10): ABRIR o nó sob demanda, MATERIALIZAR a regeneração (preguiçosa, sem tick) e PROJETAR o estado para as consultas. O par do `FlowRunner`: trabalha sobre o `EconomyState` do momento (criado por chamada, só guarda a referência) e decide pela `RegrowthRule` (função pura). Os bens só nascem pelo motivo `regrowth` (`GoodsStore.create`); nenhum dinheiro muda. Não sorteia e não lê o relógio: o minuto de simulação vem de quem chama.
## NÃO há comando público de jogo aqui: `request_start_gather` e os outros são da LW-160c, que chamará `open_if_needed` e `materialize` (em TODO comando que toca o nó, antes de qualquer outra coisa). O `peek_resource_node` e o `peek_resource_nodes` do `EconomyModule` usam `view_of` e `views`, que PROJETAM o mesmo número da materialização sem escrever.

var _state: EconomyState


func _init(economy_state: EconomyState) -> void:
	_state = economy_state


## Abre o nó no PRIMEIRO uso: um dono do tipo `resource_node` com um ID NOVO de `ids` (nunca reutilizado), o estoque cheio (`max_stock`, criado com o motivo `regrowth`) e a linha no livro com `last_regrow_minute = now`. Nó já aberto: sucesso sem efeito (nada é criado nem gasta ID; quem materializa é `materialize`). Tudo o que os DADOS podem errar é conferido ANTES de gastar o ID (tipo, saldo, bem e capacidade), então com as definições reais a falha não muda nada. Ressalva: com definições inconsistentes montadas em memória (a capacidade do tipo nas definições diferente da que o `GoodsStore` guardou), a criação do estoque pode falhar DEPOIS de abrir o dono: o erro volta, o nó não entra no livro, mas ficam um ID gasto e um dono órfão (não há como "desabrir" um dono nem devolver um ID; registrado no REGISTRO_DE_ESCOLHAS).
## Falhas: `ECON_UNKNOWN_NODE` (o nó não consta de `resource_nodes.json`), `ECON_DATA_INVALID` (sem o tipo `resource_node` em `owner_kinds.json` ou com saldo inicial: o nó só guarda inventário), `ECON_UNKNOWN_GOOD` e `ECON_CAPACITY_EXCEEDED` (o estoque cheio não cabe na capacidade do tipo).
func open_if_needed(node_id: String, now: int, ids: IdGenerator) -> Result:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	if node == null:
		return _unknown("ResourceNodes.open_if_needed", node_id)
	if _state.nodes.row_of(node_id) != null:
		return Result.success()
	var refused: Result = _check_openable(node)
	if not refused.ok:
		return refused
	var owner_id: int = ids.next_id()
	var opened: Result = _state.book.open_owner(owner_id, ResourceNodeBook.KIND_NODE)
	if not opened.ok:
		return opened
	var created: Result = _state.goods.create(owner_id, node.good_id, node.max_stock, GoodsStore.REASON_REGROWTH)
	if not created.ok:
		return created
	_state.nodes.add(node_id, owner_id, now)
	return Result.success()


## MATERIALIZA o que cresceu até `now` (a `RegrowthRule`): cria as unidades com o motivo `regrowth` e leva `last_regrow_minute` ao novo valor, e só escreve se há o que criar ou se o relógio muda (estoque cheio: `last_regrow_minute` vai a `now`). Nó ainda não aberto: nada (sucesso). Nó desconhecido: `ECON_UNKNOWN_NODE`. Se a criação falha (capacidade), nada muda.
func materialize(node_id: String, now: int) -> Result:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	if node == null:
		return _unknown("ResourceNodes.materialize", node_id)
	var row: ResourceNodeBook.ResourceNodeRow = _state.nodes.row_of(node_id)
	if row == null:
		return Result.success()
	var outcome: RegrowthRule.Outcome = _outcome(node, row, now)
	if outcome.units > 0:
		var created: Result = _state.goods.create(row.owner_id, node.good_id, outcome.units, GoodsStore.REASON_REGROWTH)
		if not created.ok:
			return created
	if outcome.last_regrow_minute != row.last_regrow_minute:
		_state.nodes.set_last_regrow_minute(node_id, outcome.last_regrow_minute)
	return Result.success()


## A projeção do nó em `now`, SEM escrever nada: a MESMA conta da `materialize`. Nó ainda não aberto: `opened` falso e o estoque cheio (é como ele abriria). `ECON_UNKNOWN_NODE` se não consta de `resource_nodes.json`.
func view_of(node_id: String, now: int) -> ResourceNodeReplies.ResourceNodeQuery:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(_state.definitions, node_id)
	if node == null:
		return ResourceNodeReplies.ResourceNodeQuery.new(_unknown("peek_resource_node", node_id))
	var view: ResourceNodeReplies.ResourceNodeQuery = ResourceNodeReplies.ResourceNodeQuery.new(Result.success(), node)
	var row: ResourceNodeBook.ResourceNodeRow = _state.nodes.row_of(node_id)
	if row == null:
		view.stock = node.max_stock
		return view
	var outcome: RegrowthRule.Outcome = _outcome(node, row, now)
	view.opened = true
	view.stock = outcome.stock
	view.next_regrow_minute = RegrowthRule.next_regrow_minute(outcome, node.max_stock, node.regrow_minutes)
	return view


## Todos os nós das definições (abertos ou não), por `node_id` crescente, cada um como em `view_of`.
func views(now: int) -> ResourceNodeReplies.ResourceNodesQuery:
	var node_ids: Array[String] = []
	for node: ResourceNodeDef in _state.definitions.resource_nodes:
		node_ids.append(node.id)
	node_ids.sort()
	var rows: Array[ResourceNodeReplies.ResourceNodeQuery] = []
	for node_id: String in node_ids:
		rows.append(view_of(node_id, now))
	return ResourceNodeReplies.ResourceNodesQuery.new(Result.success(), rows)


## A regra sobre o estoque de agora do dono do nó e o relógio da linha.
func _outcome(node: ResourceNodeDef, row: ResourceNodeBook.ResourceNodeRow, now: int) -> RegrowthRule.Outcome:
	var stock: int = _state.goods.quantity_of(row.owner_id, node.good_id)
	return RegrowthRule.apply(stock, row.last_regrow_minute, now, node.max_stock, node.regrow_units, node.regrow_minutes)


## O que `open_if_needed` precisa estar certo ANTES de gastar o ID: o tipo existe e só guarda inventário, o bem existe e o estoque cheio cabe na capacidade do tipo (a conta compara a quantidade com a capacidade ANTES de multiplicar pelo peso, como `GoodsStore.has_room_for`).
func _check_openable(node: ResourceNodeDef) -> Result:
	var kind: OwnerKindDef = _kind_def()
	if kind == null:
		return Result.failure(EconomyCodes.DATA_INVALID, "ResourceNodes.open_if_needed: o tipo de dono '%s' não existe em owner_kinds.json; o nó '%s' precisa dele." % [ResourceNodeBook.KIND_NODE, node.id])
	if kind.initial_balance != 0:
		return Result.failure(EconomyCodes.DATA_INVALID, "ResourceNodes.open_if_needed: o tipo '%s' tem saldo inicial %d; o nó só guarda inventário (saldo 0)." % [kind.id, kind.initial_balance])
	if not _state.goods.has_good(node.good_id):
		return Result.failure(EconomyCodes.UNKNOWN_GOOD, "ResourceNodes.open_if_needed: o bem '%s' do nó '%s' não existe em goods.json." % [node.good_id, node.id])
	if node.max_stock > kind.weight_capacity or node.max_stock * _state.goods.weight_per_unit(node.good_id) > kind.weight_capacity:
		return Result.failure(EconomyCodes.CAPACITY_EXCEEDED, "ResourceNodes.open_if_needed: o estoque cheio do nó '%s' (%d de '%s') não cabe na capacidade %d do tipo '%s'." % [node.id, node.max_stock, node.good_id, kind.weight_capacity, kind.id])
	return Result.success()


func _kind_def() -> OwnerKindDef:
	for kind: OwnerKindDef in _state.definitions.kinds:
		if kind.id == ResourceNodeBook.KIND_NODE:
			return kind
	return null


func _unknown(operation: String, node_id: String) -> Result:
	return Result.failure(EconomyCodes.UNKNOWN_NODE, "%s: o nó '%s' não existe em resource_nodes.json." % [operation, node_id])
