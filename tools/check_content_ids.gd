extends SceneTree
## LW-093a (DEC-137): o verificador de ids de conteúdo. (1) Cada id de conteúdo escrito como CONSTANTE no código (`FLEE_ACTION_ID = "flee"`, `HELP_MEMORY_KIND`, `KIND_SITE`...) existe na tabela de `data/` que é dona dele; um id
## trocado ou removido em `data/` deixa de quebrar o código sem aviso. (2) Cada coluna que as tabelas da economia, o `population.json`, o `routine_blocks.json` e o `food_stub.json` (auditoria de 30/11/2026) usam para citar o id de OUTRA tabela, de outro módulo ou do próprio `npc`, existe na tabela do dono (`need_id`, `occupation_id`, `yield_occupation_id`, `action_id`,
## `settlement_id`, `place_id`, `work_place_id`, o `start_place_id` das origens e o `item_def_id` do kit inicial do personagem (LW-149a, contra os locais do `world` e os itens do `character`), o `poi_id`, o `good_id` e o `tool_good_id` dos nós de recurso (LW-160b1, contra os pontos do `world` e os bens da economia), as colunas das receitas de forja (LW-148 T1: o `item_def_id` contra os itens do `character`, o `good_id` contra os bens, o `station_kind` contra o `kind` dos pontos do `world`, o `milestone_tier` e o `id` dos patamares contra os três patamares da habilidade e o `instructor_occupation_id` contra os ofícios do `npc`; as duas colunas de marco e de instrutor aceitam vazio), o `owner_kind` do ofício do comerciante contra os tipos de dono da economia e o `occupation_id` das horas de serviço dos postos (`economy/service_hours.json`, pacote econômico de 09/12/2026) contra os ofícios, esse arquivo OPCIONAL (ausente não é problema); a economia não importa o `npc` nem o `world`, então o esquema dela deixa essas colunas como texto livre, D1); e cada local de produção ocupa um local `work` do próprio povoado, sem
## repetir, com `workers_wanted` até a capacidade do local. Nenhum comportamento de jogo muda: só lê. Uso: tools/check_content_ids [raiz-do-projeto]. Código 0 (tudo existe) ou 1 (problemas, cada um com o arquivo e o id).

const ID_FIELD: String = "id"
const CONSTANT_LINE: String = "^const ([A-Z][A-Z0-9_]*): String = \"([^\"]*)\""
## Nome da constante (expressão regular) -> tabela dona dos ids. `scope`: só conta nos arquivos desta pasta (vazio = todos). Nomes com `KEY_` (chave de save) e `CODE_` (código de erro) não são ids de conteúdo.
const CONSTANT_RULES: Array[Dictionary] = [
	{"name": "^(?!KEY_|CODE_)([A-Z0-9_]+_ACTION_ID|GO_TO_PLACE_ID)$", "table": "actions.json", "scope": ""},
	{"name": "^(?!KEY_|CODE_)[A-Z0-9_]*NEED_ID$", "table": "needs.json", "scope": ""},
	{"name": "^(?!KEY_|CODE_)[A-Z0-9_]+_MEMORY_KIND$", "table": "memory_kinds.json", "scope": ""},
	{"name": "^KIND_", "table": "economy/owner_kinds.json", "scope": "src/sim/economy/"},
]
## Colunas que citam o id de outra tabela: `file` (em `data/`), `column`, tabela dona. Coluna ausente na linha é pulada (`need_id` só existe nos bens de comida; `work_place_id` entra com a LW-097; `owner_kind` só existe no ofício do comerciante, LW-098f1).
## Os patamares da habilidade (as constantes `SkillRule.TIER_*` do `character`): vocabulário fixo, sem tabela própria; citado por `milestone_tier` e pelo `id` dos patamares da forja (referência com `"tiers": true`).
const SKILL_TIERS: Array[String] = ["apprentice", "professional", "master"]
## Chaves opcionais de uma referência (LW-148 T1): `owner_column` (a coluna da tabela dona que guarda os valores; padrão `id`, o `kind` dos pontos de interesse é outra), `allow_empty` (a coluna pode ficar vazia), `tiers` (o dono é o conjunto fixo `SKILL_TIERS`, não uma tabela) e `optional` (o ARQUIVO é opcional, como `economy/service_hours.json`: sem ele em `data/` a referência é pulada, sem conferência nem problema; presente, vale como as outras e o arquivo inválido continua sendo problema).
const REFERENCES: Array[Dictionary] = [
	{"file": "economy/goods.json", "column": "need_id", "owner": "needs.json"},
	{"file": "economy/recipes.json", "column": "occupation_id", "owner": "occupations.json"},
	{"file": "economy/market_targets.json", "column": "settlement_id", "owner": "world/settlements.json"},
	{"file": "economy/production_sites.json", "column": "settlement_id", "owner": "world/settlements.json"},
	{"file": "economy/production_sites.json", "column": "place_id", "owner": "world/places.json"},
	{"file": "population.json", "column": "work_place_id", "owner": "world/places.json"},
	{"file": "occupations.json", "column": "owner_kind", "owner": "economy/owner_kinds.json"},
	{"file": "character/origins.json", "column": "start_place_id", "owner": "world/places.json"},
	{"file": "character/starting_kit.json", "column": "item_def_id", "owner": "character/items.json"},
	{"file": "economy/service_posts.json", "column": "settlement_id", "owner": "world/settlements.json"},
	{"file": "economy/service_posts.json", "column": "place_id", "owner": "world/places.json"},
	{"file": "economy/service_posts.json", "column": "occupation_id", "owner": "occupations.json"},
	{"file": "economy/service_hours.json", "column": "occupation_id", "owner": "occupations.json", "optional": true},
	{"file": "population.json", "column": "occupation_id", "owner": "occupations.json"},
	{"file": "population.json", "column": "settlement_id", "owner": "world/settlements.json"},
	{"file": "routine_blocks.json", "column": "occupation_id", "owner": "occupations.json"},
	{"file": "routine_blocks.json", "column": "action_id", "owner": "actions.json"},
	{"file": "food_stub.json", "column": "settlement_id", "owner": "world/settlements.json"},
	{"file": "food_stub.json", "column": "yield_occupation_id", "owner": "occupations.json"},
	{"file": "economy/resource_nodes.json", "column": "poi_id", "owner": "world/pois.json"},
	{"file": "economy/resource_nodes.json", "column": "good_id", "owner": "economy/goods.json"},
	{"file": "economy/resource_nodes.json", "column": "tool_good_id", "owner": "economy/goods.json"},
	{"file": "economy/forgeable_goods.json", "column": "good_id", "owner": "economy/goods.json"},
	{"file": "economy/forgeable_goods.json", "column": "owner_kind_id", "owner": "economy/owner_kinds.json"},
	{"file": "character/forge_recipes.json", "column": "item_def_id", "owner": "character/items.json"},
	{"file": "character/forge_recipes.json", "column": "good_id", "owner": "economy/goods.json"},
	{"file": "character/forge_recipes.json", "column": "station_kind", "owner": "world/pois.json", "owner_column": "kind"},
	{"file": "character/forge_recipes.json", "column": "milestone_tier", "tiers": true, "allow_empty": true},
	{"file": "character/forge_recipes.json", "column": "instructor_occupation_id", "owner": "occupations.json", "allow_empty": true},
	{"file": "character/forge_tiers.json", "column": "id", "tiers": true},
]
const SITES_FILE: String = "economy/production_sites.json"
const PLACES_FILE: String = "world/places.json"
const WORK_PLACE_KIND: String = "work"

var _root: String = ""
var _problems: Array[String] = []
var _checks: int = 0
var _tables: Dictionary[String, Array] = {}


func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	_root = (arguments[0] if not arguments.is_empty() else ProjectSettings.globalize_path("res://")).rstrip("/")
	_check_constants()
	_check_references()
	_check_sites()
	if _problems.is_empty():
		print("IDS DE CONTEÚDO: tudo existe (%d conferências) em %s" % [_checks, _root])
		quit(0)
		return
	print("IDS DE CONTEÚDO: %d problema(s) em %s\n%s" % [_problems.size(), _root, "\n".join(_problems)])
	quit(1)


func _check_constants() -> void:
	var line_pattern: RegEx = RegEx.create_from_string(CONSTANT_LINE)
	var name_patterns: Array[RegEx] = []
	for rule: Dictionary in CONSTANT_RULES:
		name_patterns.append(RegEx.create_from_string(str(rule["name"])))
	for path: String in _script_files(_root + "/src"):
		var relative: String = path.trim_prefix(_root + "/")
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			var found: RegExMatch = line_pattern.search(lines[index])
			if found == null:
				continue
			for rule_index: int in CONSTANT_RULES.size():
				var rule: Dictionary = CONSTANT_RULES[rule_index]
				if name_patterns[rule_index].search(found.get_string(1)) == null or not relative.begins_with(str(rule["scope"])):
					continue
				_checks += 1
				if not _ids_of(str(rule["table"])).has(found.get_string(2)):
					_problems.append("%s:%d: a constante %s = \"%s\" não existe em data/%s" % [relative, index + 1, found.get_string(1), found.get_string(2), rule["table"]])


func _check_references() -> void:
	for reference: Dictionary in REFERENCES:
		if bool(reference.get("optional", false)) and not FileAccess.file_exists("%s/data/%s" % [_root, reference["file"]]):
			continue
		var known: Dictionary[String, bool] = _known_values(reference)
		for row: Dictionary in _rows(str(reference["file"])):
			if not row.has(reference["column"]):
				continue
			var cited: String = str(row[reference["column"]])
			if cited.is_empty() and bool(reference.get("allow_empty", false)):
				continue
			_checks += 1
			if not known.has(cited):
				_problems.append("data/%s: item '%s', campo '%s': o id '%s' %s" % [reference["file"], row.get(ID_FIELD, "?"), reference["column"], cited, _missing_message(reference)])


## Os valores que a referência aceita: o conjunto fixo dos patamares (`"tiers": true`) ou a coluna `owner_column` (padrão `id`) da tabela dona.
func _known_values(reference: Dictionary) -> Dictionary[String, bool]:
	if bool(reference.get("tiers", false)):
		var tiers: Dictionary[String, bool] = {}
		for tier: String in SKILL_TIERS:
			tiers[tier] = true
		return tiers
	return _ids_of(str(reference["owner"]), str(reference.get("owner_column", ID_FIELD)))


## O fim da mensagem de um id que não existe: onde ele deveria estar.
func _missing_message(reference: Dictionary) -> String:
	if bool(reference.get("tiers", false)):
		return "não é um dos patamares da habilidade (%s)" % ", ".join(SKILL_TIERS)
	var column: String = str(reference.get("owner_column", ID_FIELD))
	return "não existe em data/%s%s" % [reference["owner"], "" if column == ID_FIELD else " (coluna '%s')" % column]


## Cada local de produção ocupa um local `work` do próprio povoado, que nenhum outro local de produção ocupa, e a equipe desejada cabe no local. Id que não existe já foi apontado por `_check_references`.
func _check_sites() -> void:
	var places: Dictionary[String, Dictionary] = {}
	for place: Dictionary in _rows(PLACES_FILE):
		places[str(place.get(ID_FIELD, ""))] = place
	var occupied: Dictionary[String, String] = {}
	for site: Dictionary in _rows(SITES_FILE):
		var site_id: String = str(site.get(ID_FIELD, "?"))
		var place_id: String = str(site.get("place_id", ""))
		if not places.has(place_id):
			continue
		_checks += 1
		var place: Dictionary = places[place_id]
		if str(place.get("kind", "")) != WORK_PLACE_KIND:
			_problems.append("data/%s: item '%s', campo 'place_id': o local '%s' é do tipo '%s'; esperado '%s'" % [SITES_FILE, site_id, place_id, place.get("kind", ""), WORK_PLACE_KIND])
		if str(place.get("settlement_id", "")) != str(site.get("settlement_id", "")):
			_problems.append("data/%s: item '%s', campo 'place_id': o local '%s' é do povoado '%s', não de '%s'" % [SITES_FILE, site_id, place_id, place.get("settlement_id", ""), site.get("settlement_id", "")])
		if occupied.has(place_id):
			_problems.append("data/%s: item '%s', campo 'place_id': o local '%s' já é de '%s'; um local de produção por local" % [SITES_FILE, site_id, place_id, occupied[place_id]])
		occupied[place_id] = site_id
		if int(site.get("workers_wanted", 0)) > int(place.get("capacity", 0)):
			_problems.append("data/%s: item '%s', campo 'workers_wanted': %d passa da capacidade (%d) do local '%s'" % [SITES_FILE, site_id, int(site.get("workers_wanted", 0)), int(place.get("capacity", 0)), place_id])


## Os valores da coluna `column` (padrão: o `id`) da tabela (arquivo em `data/`), em um conjunto.
func _ids_of(table: String, column: String = ID_FIELD) -> Dictionary[String, bool]:
	var ids: Dictionary[String, bool] = {}
	for row: Dictionary in _rows(table):
		ids[str(row.get(column, ""))] = true
	return ids


## As linhas da tabela (um arquivo JSON com uma lista de objetos), lidas uma vez. Arquivo ausente ou ilegível vira UM problema.
func _rows(table: String) -> Array:
	if _tables.has(table):
		return _tables[table]
	var rows: Array[Dictionary] = []
	var path: String = "%s/data/%s" % [_root, table]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_ARRAY:
		_problems.append("data/%s: arquivo ausente ou não é uma lista de objetos" % table)
	else:
		for item: Variant in parsed:
			if typeof(item) == TYPE_DICTIONARY:
				rows.append(item)
	_tables[table] = rows
	return rows


func _script_files(directory: String) -> Array[String]:
	var files: Array[String] = []
	for name: String in DirAccess.get_files_at(directory):
		if name.ends_with(".gd"):
			files.append("%s/%s" % [directory, name])
	for name: String in DirAccess.get_directories_at(directory):
		files.append_array(_script_files("%s/%s" % [directory, name]))
	return files
