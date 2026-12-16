class_name ResourceNodeReplies
extends RefCounted
## Tipos de resposta dos nós de recurso (LW-160b2; docs/modules/economy.md, 18.10): a porta (`peek_resource_node` e `peek_resource_nodes`) devolve CÓPIAS destes tipos, só com campos simples (inteiros, textos e booleano), nunca a linha do livro nem a definição do nó: mudar a resposta nunca muda o estado. Arquivo à parte, como `flow_replies.gd`. Os campos são preenchidos pelo `ResourceNodes`.


## Um nó: o bem, o requisito de ferramenta (contrato 18.14, R19: `tool_good_id` na forma antiga, um bem exato; `tool_kind` + `min_tool_level` por tipo e nível; o que o nó não usa fica vazio ou 0), o ponto de interesse do `world` (`poi_id`, LW-160d2: a ponte o usa para achar o nó de um ponto e o ponto de um nó; a economia só o guarda como texto), o estoque PROJETADO para o minuto da consulta (o que a regeneração criaria; nada é gravado), `max_stock`, o minuto da próxima unidade (`RegrowthRule.NONE` com o estoque cheio) e `opened` (falso antes do primeiro uso: o nó ainda não existe no estado e mostra o estoque cheio). `result` falha com `ECON_UNKNOWN_NODE` se o nó não consta de `resource_nodes.json`; os outros campos só valem se `result.ok`.
class ResourceNodeQuery:
	extends RefCounted

	var result: Result
	var node_id: String = ""
	var good_id: String = ""
	var poi_id: String = ""
	var tool_good_id: String = ""
	var tool_kind: String = ""
	var min_tool_level: int = 0
	var stock: int = 0
	var max_stock: int = 0
	var next_regrow_minute: int = RegrowthRule.NONE
	var opened: bool = false

	## `node`: a definição de que se tira o que não muda (sem ela, os campos ficam nos valores iniciais).
	func _init(query_result: Result, node: ResourceNodeDef = null) -> void:
		result = query_result
		if node == null:
			return
		node_id = node.id
		good_id = node.good_id
		poi_id = node.poi_id
		tool_good_id = node.tool_good_id
		tool_kind = node.tool_kind
		min_tool_level = node.min_tool_level
		max_stock = node.max_stock


## `peek_resource_nodes`: todos os nós das definições (abertos ou não), por `node_id` crescente. `result` é sempre ok hoje; o tipo guarda o lugar de uma falha futura.
class ResourceNodesQuery:
	extends RefCounted

	var result: Result
	var rows: Array[ResourceNodeQuery]

	func _init(query_result: Result, node_rows: Array[ResourceNodeQuery] = []) -> void:
		result = query_result
		rows = node_rows
