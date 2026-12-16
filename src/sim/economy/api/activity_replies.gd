class_name ActivityReplies
extends RefCounted
## O tipo de resposta da atividade do jogador (LW-160c1; docs/modules/economy.md, 18.10): a porta (`peek_activity`) devolve uma CÓPIA deste tipo, só com campos simples (inteiros, textos e booleano), nunca a linha do livro: mudar a resposta nunca muda o estado. Arquivo à parte, como `resource_node_replies.gd`. Os campos são preenchidos pelo `EconomyQueries`.


## A atividade de um dono, para o minuto da consulta. `active` é falso para o dono sem atividade (e para o dono que nem existe): a resposta vem vazia e ok, com os outros campos nos valores iniciais. `remaining_minutes` é o que falta até `ends_minute` (nunca negativo: 0 quando já pode terminar). `tool_good_id` é a ferramenta que a coleta por tipo e nível usou (contrato 18.14, R11 e R19; vazio se a coleta não guardou nenhuma). `result` é sempre ok hoje; o tipo guarda o lugar de uma falha futura.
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
	var tool_good_id: String = ""
	## A saída em BEM da sessão `craft` de uma receita de bem (18.14, R16 e R19): o bem e quantas unidades; vazios e 0 na fabricação de item e na coleta.
	var output_good_id: String = ""
	var output_quantity: int = 0

	func _init(query_result: Result) -> void:
		result = query_result


## A resposta do cancelamento (`request_cancel_activity`; 18.10, emenda de 14/12): um `Result` de sucesso que também diz quanto ENTROU na parada da coleta (`good_id` vazio quando não havia coleta a entregar: fabricação ou nada).
class CancelResult:
	extends Result

	var quantity: int = 0
	var good_id: String = ""

	func _init(delivered: int = 0, delivered_good_id: String = "") -> void:
		super(true, "", "")
		quantity = delivered
		good_id = delivered_good_id


## O resultado de PARTIR a coleta (`request_start_gather`; LW-160c2): `result` (ok ou o código da recusa) e `ends_minute`, o minuto de simulação em que ela termina (0 na recusa).
class ActivityResult:
	extends RefCounted

	var result: Result
	var ends_minute: int = 0

	func _init(command_result: Result, end_minute: int = 0) -> void:
		result = command_result
		ends_minute = end_minute


## O resultado de TERMINAR a coleta (`request_finish_gather`; LW-160c2): `quantity` é o TOTAL que a coleta pôs na mochila, durante a atividade e neste pedido (0 se nada entrou e na falha), e `delivered_now` só o que entrou neste pedido; `node_id`, `good_id` e `difficulty` do nó (vazios e 0 nos erros). Só campos simples.
class GatherResult:
	extends RefCounted

	var result: Result
	var quantity: int = 0
	var node_id: String = ""
	var good_id: String = ""
	var difficulty: int = 0
	var delivered_now: int = 0

	func _init(command_result: Result, total: int = 0, gathered_node_id: String = "", gathered_good_id: String = "", gather_difficulty: int = 0, last_delivered: int = 0) -> void:
		result = command_result
		quantity = total
		node_id = gathered_node_id
		good_id = gathered_good_id
		difficulty = gather_difficulty
		delivered_now = last_delivered


## O resultado de TERMINAR a produção (`request_finish_craft`; LW-148 T2b; 18.11): `result` (ok ou o código da recusa) e, SÓ no sucesso, `recipe_id`, `good_id` e `quantity` (o bem destruído com o motivo `forged`) e `item_def_id` (o item que a porta entregou); vazios e 0 na falha. Só campos simples. O `item_id` da instância não vem aqui: é opaco para a economia.
## Na conclusão de uma receita de BEM (18.14), `output_good_id` e `output_quantity` dizem o bem criado (motivo `produced`) e quanto, e `item_def_id` fica vazio; na de item os dois ficam vazios e 0.
class CraftResult:
	extends RefCounted

	var result: Result
	var recipe_id: String = ""
	var good_id: String = ""
	var quantity: int = 0
	var item_def_id: String = ""
	var output_good_id: String = ""
	var output_quantity: int = 0

	func _init(command_result: Result, crafted_recipe_id: String = "", crafted_good_id: String = "", crafted_quantity: int = 0, crafted_item_def_id: String = "", crafted_output_good_id: String = "", crafted_output_quantity: int = 0) -> void:
		result = command_result
		recipe_id = crafted_recipe_id
		good_id = crafted_good_id
		quantity = crafted_quantity
		item_def_id = crafted_item_def_id
		output_good_id = crafted_output_good_id
		output_quantity = crafted_output_quantity
