class_name ResourceNodeDef
extends RefCounted
## Definição de um nó de recurso do jogador (LW-160b1; docs/modules/economy.md, 18.10, e docs/fase-5/dados.md): conteúdo de `data/economy/resource_nodes.json`, SÓ LEITURA depois de montado (o `ResourceNodeLoader` valida e cria). O nó é o lugar onde o jogador coleta UM bem bruto (`good_id`,
## matéria-prima), num ponto de interesse do `world` (`poi_id`; a economia NÃO importa o `world`, então é só texto, conferido pelo verificador de ids), com a ferramenta exigida (`tool_good_id`). `max_stock` é o estoque cheio; a cada `regrow_minutes` minutos voltam `regrow_units` unidades; uma coleta rende
## `yield_units` antes do patamar e dura `duration_minutes` minutos simulados; `difficulty` (0 a 100) é a dificuldade que o `app` passa à habilidade. Valores [HIP], só em dados. Nada usa a definição ainda: o estado dos nós é da LW-160b2.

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


func _init(node_id: String, node_good_id: String, node_poi_id: String, stock_limit: int, units_regrown: int, minutes_to_regrow: int, units_per_gather: int, minutes_per_gather: int, node_difficulty: int, node_tool_good_id: String) -> void:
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
