class_name ResourceNodeDef
extends RefCounted
## Definição de um nó de recurso do jogador (LW-160b1; docs/modules/economy.md, 18.10, e docs/fase-5/dados.md): conteúdo de `data/economy/resource_nodes.json`, SÓ LEITURA depois de montado (o `ResourceNodeLoader` valida e cria). O nó é o lugar onde o jogador coleta UM bem bruto (`good_id`,
## matéria-prima), num ponto de interesse do `world` (`poi_id`; a economia NÃO importa o `world`, então é só texto, conferido pelo verificador de ids), com a ferramenta exigida (`tool_good_id`). `max_stock` é o estoque cheio; a cada `regrow_minutes` minutos voltam `regrow_units` unidades; uma coleta rende
## `yield_units` antes do patamar e dura `duration_minutes` minutos simulados; `difficulty` (0 a 100) é a dificuldade que o `app` passa à habilidade. Valores [HIP], só em dados. Nada usa a definição ainda: o estado dos nós é da LW-160b2. Contrato 18.14 (R5): o requisito de ferramenta tem DUAS formas, exclusivas: `tool_good_id` (um bem exato, a forma antiga) OU o par
## `tool_kind` + `min_tool_level` (um tipo e um nível mínimo); a forma que o dado não usa fica vazia (texto) ou em 0 (nível).

var id: String
var good_id: String
var poi_id: String
var max_stock: int
var regrow_units: int
var regrow_minutes: int
var yield_units: int
var duration_minutes: int
var difficulty: int
var tool_good_id: String
## Requisito por tipo e nível (R5, opcional): o tipo de ferramenta pedido e o nível mínimo (1 a 9). Vazio e 0 = o nó usa `tool_good_id`.
var tool_kind: String = ""
var min_tool_level: int = 0


func _init(node_id: String, node_good_id: String, node_poi_id: String, stock_limit: int, units_regrown: int, minutes_to_regrow: int, units_per_gather: int, minutes_per_gather: int, node_difficulty: int, node_tool_good_id: String, node_tool_kind: String = "", node_min_tool_level: int = 0) -> void:
	id = node_id
	good_id = node_good_id
	poi_id = node_poi_id
	max_stock = stock_limit
	regrow_units = units_regrown
	regrow_minutes = minutes_to_regrow
	yield_units = units_per_gather
	duration_minutes = minutes_per_gather
	difficulty = node_difficulty
	tool_good_id = node_tool_good_id
	tool_kind = node_tool_kind
	min_tool_level = node_min_tool_level
