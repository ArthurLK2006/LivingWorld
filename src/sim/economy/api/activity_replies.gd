class_name ActivityReplies
extends RefCounted
## O tipo de resposta da atividade do jogador (LW-160c1; docs/modules/economy.md, 18.10): a porta (`peek_activity`) devolve uma CÓPIA deste tipo, só com campos simples (inteiros, textos e booleano), nunca a linha do livro: mudar a resposta nunca muda o estado. Arquivo à parte, como `resource_node_replies.gd`. Os campos são preenchidos pelo `EconomyQueries`.


## A atividade de um dono, para o minuto da consulta. `active` é falso para o dono sem atividade (e para o dono que nem existe): a resposta vem vazia e ok, com os outros campos nos valores iniciais. `remaining_minutes` é o que falta até `ends_minute` (nunca negativo: 0 quando já pode terminar). `result` é sempre ok hoje; o tipo guarda o lugar de uma falha futura.
class ActivityQuery:
	extends RefCounted

	var result: Result
	var active: bool = false
	var kind: String = ""
	var target_id: String = ""
	var started_minute: int = 0
	var ends_minute: int = 0
	var remaining_minutes: int = 0
	var tier_id: String = ""
	var quantity: int = 0

	func _init(query_result: Result) -> void:
		result = query_result
