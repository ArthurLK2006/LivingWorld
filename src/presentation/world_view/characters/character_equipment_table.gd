class_name CharacterEquipmentTable
extends RefCounted
## A tabela ITEM -> PEÇAS dos personagens fixos (só apresentação e só dados: o driver que a usa vem depois), lida de data/presentation/character_equipment.json e VALIDADA ao carregar, no molde de `WeaponAttach` (leitor estrito, AGENTS 12.6). Versão 1, FECHADA (campo desconhecido é erro em qualquer nível). Raiz: `version` (inteiro, 1), `characters` e `weapons` (listas não vazias). Cada personagem fixo (hoje só a guerreira): `id`; `body`, `hair`, `eyebrow` e `unarmored` (a roupa SEM armadura), que são LINHAS DO CATÁLOGO na forma de character_catalog.json, para quem monta juntá-las a um catálogo EM MEMÓRIA (`catalog_rows`; o catálogo público e a roupa sorteada dos NPCs não mudam), com o `gender` da roupa-base e o da sobrancelha iguais ao do corpo (`male` ou `female`) e o do cabelo igual ao do corpo ou `any`, como o catálogo exige; e `armors` (lista não vazia: `id` = o id do item em data/character/items.json, `outfit` = o id da roupa em assets/characters/lwae/armaduras/conjuntos.json e `hides` = os encaixes do montador que a armadura cobre, hoje o cabelo sob o elmo da pesada, que test_character_armor_sets.gd monta sem cabelo). Cada arma (`weapons`): `id` = o id do item, `scene` = a cena e `attach` = o arquivo de encaixe `<arma>.attach.json`. De `scene` e `attach` este leitor só confere o prefixo `res://` e a EXISTÊNCIA do arquivo: o conteúdo do encaixe é validado pelo `WeaponAttach` (quem prende a arma) e, aqui, pelo teste do arquivo real, que lê o encaixe da espada. Todo caminho da tabela é `res://` e existe. Item sem linha: as consultas devolvem vazio e QUEM CHAMA avisa (este código nunca escreve no log). Falha tratada, nunca erro: todo problema vira UMA falha com arquivo, item e campo e a tabela devolvida fica VAZIA (nunca pela metade). Não há aqui, de propósito: ferramentas, contato de chão por conjunto (hoje todos usam a mesma bota) nem estado: lida a tabela, ela só responde, e toda consulta devolve cópia.

const DEFAULT_PATH: String = "res://data/presentation/character_equipment.json"
const DEFAULT_LABEL: String = "tabela de equipamento"
const CODE_INVALID: String = "CHARACTER_EQUIPMENT_INVALID"
const SUPPORTED_VERSION: int = 1
const FIELD_VERSION: String = "version"
const FIELD_ID: String = "id"
const FIELD_GENDER: String = "gender"
const FIELD_SCENE: String = "scene"
const FIELD_HEAD_SCENE: String = "head_scene"
const FIELD_PARTS: String = "parts"
const FIELD_EXTRAS: String = "extras"
const FIELD_BODY: String = "body"
const FIELD_HAIR: String = "hair"
const FIELD_EYEBROW: String = "eyebrow"
const FIELD_UNARMORED: String = "unarmored"
const FIELD_OUTFIT: String = "outfit"
const FIELD_HIDES: String = "hides"
const FIELD_ATTACH: String = "attach"
const TABLE_CHARACTERS: String = "characters"
const TABLE_ARMORS: String = "armors"
const TABLE_WEAPONS: String = "weapons"
## As tabelas do catálogo (character_catalog.json) em que cada linha do personagem entra.
const CATALOG_BODIES: String = "bodies"
const CATALOG_OUTFITS: String = "outfits"
const CATALOG_HAIR: String = "hair"
const CATALOG_EYEBROWS: String = "eyebrows"
const ROOT_FIELDS: PackedStringArray = [FIELD_VERSION, TABLE_CHARACTERS, TABLE_WEAPONS]
const CHARACTER_FIELDS: PackedStringArray = [FIELD_ID, FIELD_BODY, FIELD_HAIR, FIELD_EYEBROW, FIELD_UNARMORED, TABLE_ARMORS]
const OUTFIT_FIELDS: PackedStringArray = [FIELD_ID, FIELD_GENDER, FIELD_PARTS]
const ARMOR_FIELDS: PackedStringArray = [FIELD_ID, FIELD_OUTFIT, FIELD_HIDES]
const WEAPON_FIELDS: PackedStringArray = [FIELD_ID, FIELD_SCENE, FIELD_ATTACH]
## Os encaixes do montador que uma armadura pode cobrir (os nomes de `CharacterAssembler.SLOT_HAIR` e `SLOT_EYEBROW`: um teste confere, para não acoplar os dois arquivos).
const HIDEABLE: PackedStringArray = [FIELD_HAIR, FIELD_EYEBROW]
const KEY_ROWS: String = "rows"

## personagem -> {KEY_ROWS: {tabela do catálogo: [linha]}, TABLE_ARMORS: {id do item: {FIELD_OUTFIT, FIELD_HIDES}}}; item da arma -> {FIELD_SCENE, FIELD_ATTACH}. Vazios até o dado carregar (confira `LoadResult.result.ok`).
var _characters: Dictionary[String, Dictionary] = {}
var _weapons: Dictionary[String, Dictionary] = {}


## Lê e valida o arquivo.
static func load_file(path: String = DEFAULT_PATH) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(path)
	return _finish(reader, reader.parse_file())


## Igual a `load_file`, para um texto JSON já lido; `label` é o nome do arquivo nas falhas.
static func from_json(text: String, label: String = DEFAULT_LABEL) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(label)
	return _finish(reader, reader.parse_json(text))


## Os personagens fixos da tabela.
func known_characters() -> PackedStringArray:
	return PackedStringArray(_characters.keys())


## Os ids de item que têm linha (armadura de algum personagem ou arma), em ordem alfabética.
func known_items() -> PackedStringArray:
	var items: PackedStringArray = _armor_items()
	items.append_array(PackedStringArray(_weapons.keys()))
	items.sort()
	return items


## As linhas do catálogo do personagem, por tabela (`bodies`, `outfits`, `hair`, `eyebrows`), para juntar a um catálogo em memória; {} se o personagem não existe.
func catalog_rows(character_id: String) -> Dictionary:
	var rows: Dictionary = _character(character_id).get(KEY_ROWS, {})
	return rows.duplicate(true)


## Os ids das peças fixas do personagem (`body`, `hair`, `eyebrow`), os que vão na ficha de aparência; {} se ele não existe.
func fixed_parts(character_id: String) -> Dictionary:
	var rows: Dictionary = _character(character_id).get(KEY_ROWS, {})
	if rows.is_empty():
		return {}
	return {FIELD_BODY: _first_id(rows, CATALOG_BODIES), FIELD_HAIR: _first_id(rows, CATALOG_HAIR), FIELD_EYEBROW: _first_id(rows, CATALOG_EYEBROWS)}


## O id da roupa do estado SEM armadura; "" se o personagem não existe.
func unarmored_outfit(character_id: String) -> String:
	var rows: Dictionary = _character(character_id).get(KEY_ROWS, {})
	return _first_id(rows, CATALOG_OUTFITS)


## O id da roupa (em conjuntos.json) que o item de armadura veste no personagem; "" se o item não tem linha nele.
func armor_outfit(character_id: String, item_id: String) -> String:
	return str(_armor(character_id, item_id).get(FIELD_OUTFIT, ""))


## Os encaixes que a armadura cobre (a lista vazia vale: não cobre nenhum); vazio também se o item não tem linha.
func armor_hides(character_id: String, item_id: String) -> PackedStringArray:
	var hides: PackedStringArray = _armor(character_id, item_id).get(FIELD_HIDES, PackedStringArray())
	return hides.duplicate()


## {`scene`, `attach`} da arma do item; {} se o item não tem linha de arma.
func weapon(item_id: String) -> Dictionary:
	var row: Dictionary = _weapons.get(item_id, {})
	return row.duplicate()


static func _finish(reader: CharacterDataReader, root: Dictionary) -> LoadResult:
	var loaded: CharacterEquipmentTable = CharacterEquipmentTable.new()
	if reader.bundle.is_valid():
		loaded._read(reader, root)
	if reader.bundle.is_valid():
		return LoadResult.new(Result.success(), loaded)
	return LoadResult.new(Result.failure(CODE_INVALID, reader.bundle.describe_issues()), CharacterEquipmentTable.new())


func _read(reader: CharacterDataReader, root: Dictionary) -> void:
	_close(reader, root, ROOT_FIELDS, "")
	reader.whole(root, FIELD_VERSION, "", SUPPORTED_VERSION, SUPPORTED_VERSION)
	var seen: Dictionary = {}
	var list: Array[Dictionary] = reader.rows(root, TABLE_CHARACTERS, "")
	for index: int in list.size():
		var id: String = reader.identify(list[index], TABLE_CHARACTERS, index, seen)
		_close(reader, list[index], CHARACTER_FIELDS, id)
		_characters[id] = {KEY_ROWS: _read_rows(reader, list[index], id), TABLE_ARMORS: _read_armors(reader, list[index], id)}
	_read_weapons(reader, root)


func _read_weapons(reader: CharacterDataReader, root: Dictionary) -> void:
	var seen: Dictionary = {}
	var list: Array[Dictionary] = reader.rows(root, TABLE_WEAPONS, "")
	for index: int in list.size():
		var id: String = reader.identify(list[index], TABLE_WEAPONS, index, seen)
		_close(reader, list[index], WEAPON_FIELDS, id)
		_weapons[id] = {FIELD_SCENE: reader.resource(list[index], FIELD_SCENE, id), FIELD_ATTACH: reader.resource(list[index], FIELD_ATTACH, id)}
		if _armor_items().has(id):
			reader.fail(id, FIELD_ID, "o item já tem linha em '%s'; um item é arma ou armadura, não os dois" % TABLE_ARMORS)


## Os ids de item com linha de armadura em algum personagem.
func _armor_items() -> PackedStringArray:
	var items: PackedStringArray = PackedStringArray()
	for character: Dictionary in _characters.values():
		for item_id: String in (character[TABLE_ARMORS] as Dictionary):
			if not items.has(item_id):
				items.append(item_id)
	return items


func _character(character_id: String) -> Dictionary:
	var found: Dictionary = _characters.get(character_id, {})
	return found


func _armor(character_id: String, item_id: String) -> Dictionary:
	var armors: Dictionary = _character(character_id).get(TABLE_ARMORS, {})
	var found: Dictionary = armors.get(item_id, {})
	return found


static func _first_id(rows: Dictionary, table: String) -> String:
	var list: Array = rows.get(table, [])
	if list.is_empty():
		return ""
	var row: Dictionary = list[0]
	return str(row.get(FIELD_ID, ""))


## Campo desconhecido é erro (a versão 1 é fechada).
static func _close(reader: CharacterDataReader, entry: Dictionary, allowed: PackedStringArray, item: String) -> void:
	for field: String in entry:
		if not allowed.has(field):
			reader.fail(item, field, "campo desconhecido")


## As quatro linhas do catálogo do personagem, cada uma numa lista de uma linha só (a forma que se junta ao catálogo). O gênero da roupa-base e o da sobrancelha têm de ser o do corpo (`male` ou `female`, como o catálogo aceita nas duas tabelas) e o do cabelo é o do corpo ou `any` (o que o catálogo aceita no cabelo): senão o catálogo em memória recusa a linha ou o montador não a acha. Com o gênero do corpo inválido (já registrado), as outras linhas valem contra os dois gêneros, sem repetir o erro.
static func _read_rows(reader: CharacterDataReader, character: Dictionary, owner_id: String) -> Dictionary:
	var body: Dictionary = _read_piece(reader, character, FIELD_BODY, FIELD_HEAD_SCENE, CharacterCatalog.BODY_GENDERS, owner_id)
	var served: String = str(body.get(FIELD_GENDER, ""))
	var fits: PackedStringArray = PackedStringArray([served]) if CharacterCatalog.BODY_GENDERS.has(served) else CharacterCatalog.BODY_GENDERS
	var hair_fits: PackedStringArray = fits.duplicate()
	hair_fits.append(CharacterCatalog.ANY_GENDER)
	return {
		CATALOG_BODIES: [body],
		CATALOG_OUTFITS: [_read_outfit(reader, character, owner_id, fits)],
		CATALOG_HAIR: [_read_piece(reader, character, FIELD_HAIR, FIELD_SCENE, hair_fits, owner_id)],
		CATALOG_EYEBROWS: [_read_piece(reader, character, FIELD_EYEBROW, FIELD_SCENE, fits, owner_id)],
	}


## Uma linha de corpo, cabelo ou sobrancelha (`id`, `gender` e UM caminho de cena, `scene_field`); devolve a cópia dela.
static func _read_piece(reader: CharacterDataReader, character: Dictionary, field: String, scene_field: String, genders: PackedStringArray, owner_id: String) -> Dictionary:
	var item: String = "%s.%s" % [owner_id, field]
	var row: Dictionary = reader.object(character, field, owner_id)
	_close(reader, row, PackedStringArray([FIELD_ID, FIELD_GENDER, scene_field]), item)
	reader.text(row, FIELD_ID, item)
	reader.choice(row, FIELD_GENDER, item, genders)
	reader.resource(row, scene_field, item)
	return row.duplicate(true)


## A roupa do estado sem armadura: `id`, `gender` (um dos `genders`, os que servem ao corpo) e `parts` (as três peças e a lista `extras`, como as roupas do catálogo).
static func _read_outfit(reader: CharacterDataReader, character: Dictionary, owner_id: String, genders: PackedStringArray) -> Dictionary:
	var item: String = "%s.%s" % [owner_id, FIELD_UNARMORED]
	var row: Dictionary = reader.object(character, FIELD_UNARMORED, owner_id)
	_close(reader, row, OUTFIT_FIELDS, item)
	reader.text(row, FIELD_ID, item)
	reader.choice(row, FIELD_GENDER, item, genders)
	var parts: Dictionary = reader.object(row, FIELD_PARTS, item)
	var allowed: PackedStringArray = CharacterCatalog.OUTFIT_PARTS.duplicate()
	allowed.append(FIELD_EXTRAS)
	_close(reader, parts, allowed, item)
	for part: String in CharacterCatalog.OUTFIT_PARTS:
		reader.resource(parts, part, item)
	reader.paths(parts, FIELD_EXTRAS, item)
	return row.duplicate(true)


static func _read_armors(reader: CharacterDataReader, character: Dictionary, owner_id: String) -> Dictionary:
	var armors: Dictionary = {}
	var seen: Dictionary = {}
	var list: Array[Dictionary] = reader.rows(character, TABLE_ARMORS, owner_id)
	for index: int in list.size():
		var id: String = reader.identify(list[index], "%s.%s" % [owner_id, TABLE_ARMORS], index, seen)
		_close(reader, list[index], ARMOR_FIELDS, id)
		armors[id] = {FIELD_OUTFIT: reader.text(list[index], FIELD_OUTFIT, id), FIELD_HIDES: _read_hides(reader, list[index], id)}
	return armors


## A lista `hides`: obrigatória (pode ser vazia), só encaixes de `HIDEABLE` e sem repetição.
static func _read_hides(reader: CharacterDataReader, armor: Dictionary, item: String) -> PackedStringArray:
	var hides: PackedStringArray = PackedStringArray()
	var value: Variant = armor.get(FIELD_HIDES)  # Variant: fronteira com o JSON, conferido logo abaixo
	if typeof(value) != TYPE_ARRAY:
		reader.fail(item, FIELD_HIDES, "campo obrigatório ausente" if typeof(value) == TYPE_NIL else "tipo inválido: esperado uma lista")
		return hides
	for entry: Variant in (value as Array):
		var slot: String = str(entry)
		if typeof(entry) != TYPE_STRING or not HIDEABLE.has(slot):
			reader.fail(item, FIELD_HIDES, "'%s' não é um dos valores aceitos (%s)" % [slot, ", ".join(HIDEABLE)])
		elif hides.has(slot):
			reader.fail(item, FIELD_HIDES, "'%s' repetido na lista" % slot)
		else:
			hides.append(slot)
	return hides


## Resultado da leitura: `table` só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var table: CharacterEquipmentTable

	func _init(load_result: Result, loaded: CharacterEquipmentTable) -> void:
		result = load_result
		table = loaded
