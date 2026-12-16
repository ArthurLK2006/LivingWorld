extends GutTest
## A tabela item -> peças (CharacterEquipmentTable; só dados, sem driver e sem janela): o arquivo REAL carrega e responde às consultas; todo caminho citado existe e carrega; toda roupa citada existe em conjuntos.json e é do gênero do personagem; todo item citado existe em data/character/items.json, no encaixe certo; cada regra do leitor tem um caso inválido que vira UMA falha tratada com código, arquivo, item, campo e mensagem (inclusive o gênero da roupa-base, do cabelo e da sobrancelha contra o do corpo); item sem linha devolve vazio; e ler a tabela NÃO muda o catálogo público (a aparência dos NPCs segue a mesma). A montagem de verdade (três fichas e a espada) prova que as linhas servem ao CharacterAssembler.

const DATA: String = "res://data/presentation/character_equipment.json"
const CATALOG: String = "res://data/presentation/character_catalog.json"
const ARMOR_SETS: String = "res://assets/characters/lwae/armaduras/conjuntos.json"
const ITEMS: String = "res://data/character/items.json"
const BASE: String = "res://assets/characters/lwae/guerreira/"
const RES_PREFIX: String = "res://"
const LABEL: String = "tabela_de_teste.json"
const CHARACTER: String = "guerreira"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SWORD: String = "item_sword"
const SLOT_WEAPON: String = "weapon"
const SLOT_ARMOR: String = "armor"
## Os caminhos do dado (corpo, cabelo, sobrancelha, três peças da roupa, cena e encaixe da espada), os NPCs do mundo (como em test_character_real_data.gd) e as malhas da guerreira montada (cabeça, cabelo, sobrancelha, tronco e braços, pernas e botas).
const PATHS_IN_DATA: int = 8
const NPC_COUNT: int = 138
const PIECE_MESHES: int = 6
const ERASE: String = "__apagar__"
const MISSING: String = "res://nao_existe/peca.glb"
## Os pedaços das mensagens do leitor (CharacterDataReader e a tabela).
const UNKNOWN: String = "campo desconhecido"
const ABSENT: String = "campo obrigatório ausente"
const EMPTY_TEXT: String = "o texto está vazio"
const EMPTY_LIST: String = "a lista está vazia"
const NO_FILE: String = "não existe em res://"
const NOT_ACCEPTED: String = "não é um dos valores aceitos"
const REPEATED: String = "repetido"
const NOT_OBJECT: String = "esperado um objeto"
## Os gêneros aceitos de cada peça (a mensagem lista os valores): o corpo, os dois; a roupa-base e a sobrancelha, o do corpo; o cabelo, o do corpo ou `any`.
const BODY_OR: String = "aceitos (male, female)"
const SAME_AS_BODY: String = "aceitos (female)"
const SAME_OR_ANY: String = "aceitos (female, any)"
const BODY_ITEM: String = CHARACTER + ".body"
const HAIR_ITEM: String = CHARACTER + ".hair"
const EYEBROW_ITEM: String = CHARACTER + ".eyebrow"
const OUTFIT_ITEM: String = CHARACTER + ".unarmored"
## Cada caso (uma recusa por regra do leitor): [caminho do valor no JSON, valor novo (ERASE apaga a chave), item esperado na falha, campo esperado, pedaço da mensagem].
const BAD_CASES: Array = [
	[["version"], 2, "", "version", "esperado um inteiro"],
	[["extra"], 1, "", "extra", UNKNOWN],
	[["characters"], [], "", "characters", EMPTY_LIST],
	[["weapons"], [], "", "weapons", EMPTY_LIST],
	[["characters", 0, "id"], ERASE, "characters[0]", "id", ABSENT],
	[["characters", 0, "extra"], 1, CHARACTER, "extra", UNKNOWN],
	[["characters", 0, "body"], ERASE, CHARACTER, "body", ABSENT],
	[["characters", 0, "body", "gender"], "any", BODY_ITEM, "gender", BODY_OR],
	[["characters", 0, "body", "head_scene"], "user://peca.glb", BODY_ITEM, "head_scene", NO_FILE],
	[["characters", 0, "body", "extra"], 1, BODY_ITEM, "extra", UNKNOWN],
	[["characters", 0, "hair", "id"], ERASE, HAIR_ITEM, "id", ABSENT],
	[["characters", 0, "hair", "gender"], "robot", HAIR_ITEM, "gender", SAME_OR_ANY],
	[["characters", 0, "hair", "gender"], "male", HAIR_ITEM, "gender", SAME_OR_ANY],
	[["characters", 0, "eyebrow", "gender"], "any", EYEBROW_ITEM, "gender", SAME_AS_BODY],
	[["characters", 0, "eyebrow", "gender"], "robot", EYEBROW_ITEM, "gender", SAME_AS_BODY],
	[["characters", 0, "eyebrow", "gender"], "male", EYEBROW_ITEM, "gender", SAME_AS_BODY],
	[["characters", 0, "unarmored", "extra"], 1, OUTFIT_ITEM, "extra", UNKNOWN],
	[["characters", 0, "unarmored", "id"], ERASE, OUTFIT_ITEM, "id", ABSENT],
	[["characters", 0, "unarmored", "gender"], "male", OUTFIT_ITEM, "gender", SAME_AS_BODY],
	[["characters", 0, "unarmored", "parts", "legs"], ERASE, OUTFIT_ITEM, "legs", ABSENT],
	[["characters", 0, "unarmored", "parts", "extras"], [MISSING], OUTFIT_ITEM, "extras", NO_FILE],
	[["characters", 0, "unarmored", "parts", "cape"], MISSING, OUTFIT_ITEM, "cape", UNKNOWN],
	[["characters", 0, "armors"], [], CHARACTER, "armors", EMPTY_LIST],
	[["characters", 0, "armors", 0, "extra"], 1, LIGHT, "extra", UNKNOWN],
	[["characters", 0, "armors", 1, "id"], LIGHT, LIGHT, "id", REPEATED],
	[["characters", 0, "armors", 0, "outfit"], "", LIGHT, "outfit", EMPTY_TEXT],
	[["characters", 0, "armors", 1, "hides"], ERASE, HEAVY, "hides", ABSENT],
	[["characters", 0, "armors", 1, "hides"], ["head"], HEAVY, "hides", NOT_ACCEPTED],
	[["characters", 0, "armors", 1, "hides"], ["hair", "hair"], HEAVY, "hides", REPEATED],
	[["weapons", 0, "scene"], ERASE, SWORD, "scene", ABSENT],
	[["weapons", 0, "attach"], "", SWORD, "attach", EMPTY_TEXT],
	[["weapons", 0, "bone"], "hand_r", SWORD, "bone", UNKNOWN],
	[["weapons", 0, "id"], LIGHT, LIGHT, "id", "já tem linha"],
	[["weapons", 0], 5, "weapons[0]", "", NOT_OBJECT],
]


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))  # Variant: fronteira com o JSON


func _real_table() -> CharacterEquipmentTable:
	var loaded: CharacterEquipmentTable.LoadResult = CharacterEquipmentTable.load_file(DATA)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.table


## O texto do arquivo real com UM valor trocado (ERASE apaga a chave).
func _text_with(path: Array, value: Variant) -> String:
	var data: Dictionary = _json(DATA)
	var node: Variant = data
	for step: Variant in path.slice(0, path.size() - 1):
		node = node[step]
	var last: Variant = path[path.size() - 1]
	if typeof(value) == TYPE_STRING and value == ERASE:
		node.erase(last)
	else:
		node[last] = value
	return JSON.stringify(data)


## Todo texto res:// do JSON, em qualquer profundidade.
func _res_paths(node: Variant) -> PackedStringArray:  # Variant: percorre o JSON
	var found: PackedStringArray = PackedStringArray()
	if node is Dictionary:
		for key: Variant in (node as Dictionary):
			found.append_array(_res_paths((node as Dictionary)[key]))
	elif node is Array:
		for entry: Variant in (node as Array):
			found.append_array(_res_paths(entry))
	elif node is String and (node as String).begins_with(RES_PREFIX):
		found.append(node as String)
	return found


## O catálogo EM MEMÓRIA: o público mais as linhas da tabela e as roupas de conjuntos.json (como test_character_armor_sets.gd e test_character_pieces_guerreira.gd).
func _merged_catalog(table: CharacterEquipmentTable) -> CharacterCatalog:
	var data: Dictionary = _json(CATALOG)
	var sets: Dictionary = _json(ARMOR_SETS)
	for source: Dictionary in [table.catalog_rows(CHARACTER), sets]:
		for table_name: String in source:
			(data[table_name] as Array).append_array(source[table_name] as Array)
	var loaded: CharacterCatalog.LoadResult = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + tabela + conjuntos")
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.catalog


func _npc_looks(catalog: CharacterCatalog, palettes: CharacterPalettes) -> PackedStringArray:
	var looks: PackedStringArray = PackedStringArray()
	for npc_id: int in range(1, NPC_COUNT + 1):
		looks.append(CharacterAppearance.of(npc_id, catalog, palettes).fingerprint())
	return looks


## O que o catálogo público oferece, em todas as consultas.
func _public_rows(catalog: CharacterCatalog) -> Array:
	var rows: Array = [catalog.bodies(), catalog.eyebrows()]
	for gender: String in [CharacterCatalog.MALE, CharacterCatalog.FEMALE]:
		rows.append_array([catalog.outfits_for(gender), catalog.hair_for(gender), catalog.beards_for(gender), catalog.eyebrows_for(gender)])
	return rows


func test_the_real_file_loads_and_answers_the_queries() -> void:
	var table: CharacterEquipmentTable = _real_table()
	assert_eq(table.known_characters(), PackedStringArray([CHARACTER]))
	assert_eq(table.known_items(), PackedStringArray([HEAVY, LIGHT, SWORD]), "as armaduras e a espada, em ordem alfabética")
	assert_eq(table.unarmored_outfit(CHARACTER), CHARACTER, "o estado sem armadura é a roupa-base da guerreira")
	assert_eq(table.armor_outfit(CHARACTER, LIGHT), "armadura_bronze_leve_mulher")
	assert_eq(table.armor_outfit(CHARACTER, HEAVY), "armadura_bronze_mulher")
	assert_eq(table.armor_hides(CHARACTER, LIGHT), PackedStringArray(), "a leve não cobre nada: leva o cabelo")
	assert_eq(table.armor_hides(CHARACTER, HEAVY), PackedStringArray(["hair"]), "a pesada cobre o cabelo (o elmo)")
	assert_eq(table.fixed_parts(CHARACTER), {"body": "lwae_guerreira", "hair": "guerreira_cabelo", "eyebrow": "guerreira_sobrancelhas"})
	assert_eq(table.weapon(SWORD), {"scene": BASE + "espada_larga.glb", "attach": BASE + "espada_larga.attach.json"})
	assert_eq(CharacterEquipmentTable.HIDEABLE, PackedStringArray([CharacterAssembler.SLOT_HAIR, CharacterAssembler.SLOT_EYEBROW]), "os nomes dos encaixes do montador")
	assert_eq(table.catalog_rows(CHARACTER), {"bodies": [{"id": "lwae_guerreira", "gender": "female", "head_scene": BASE + "head.glb"}], "outfits": [{"id": CHARACTER, "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}}], "hair": [{"id": "guerreira_cabelo", "gender": "female", "scene": BASE + "hair.glb"}], "eyebrows": [{"id": "guerreira_sobrancelhas", "gender": "female", "scene": BASE + "eyebrow.glb"}]}, "as linhas que test_character_pieces_guerreira.gd põe na memória")


func test_every_path_the_table_cites_exists_and_loads_and_the_attach_file_is_valid() -> void:
	var paths: PackedStringArray = _res_paths(_json(DATA))
	assert_eq(paths.size(), PATHS_IN_DATA, "a varredura achou os caminhos do dado")
	for path: String in paths:
		assert_true(ResourceLoader.exists(path) or FileAccess.file_exists(path), "existe: " + path)
		if path.ends_with(".glb"):
			var scene: Node = CharacterSceneLoader.instantiate(path)
			assert_not_null(scene, "carrega: " + path)
			if scene != null:
				scene.free()
	var attach: WeaponAttach.LoadResult = WeaponAttach.load_file(str(_real_table().weapon(SWORD)["attach"]))
	assert_true(attach.result.ok, attach.result.message)


func test_every_outfit_the_table_cites_exists_in_the_armor_sets_with_the_gender_of_the_character() -> void:
	var table: CharacterEquipmentTable = _real_table()
	var genders: Dictionary = {}
	for row: Dictionary in (_json(ARMOR_SETS) as Dictionary)["outfits"]:
		genders[row["id"]] = row["gender"]
	var checked: int = 0
	for character_id: String in table.known_characters():
		var body: Dictionary = (table.catalog_rows(character_id)[CharacterEquipmentTable.CATALOG_BODIES] as Array)[0]
		for item_id: String in table.known_items():
			var outfit: String = table.armor_outfit(character_id, item_id)
			if outfit.is_empty():
				continue
			checked += 1
			assert_true(genders.has(outfit), "%s: a roupa %s existe em conjuntos.json" % [item_id, outfit])
			assert_eq(genders.get(outfit), body["gender"], "%s: a roupa é do gênero do personagem" % item_id)
	assert_eq(checked, 2, "as duas armaduras da guerreira")


func test_every_item_the_table_cites_exists_in_the_item_data_in_the_right_slot() -> void:
	var slots: Dictionary = {}
	for row: Dictionary in (_json(ITEMS) as Array):
		slots[row["id"]] = row["slot"]
	var table: CharacterEquipmentTable = _real_table()
	assert_eq(table.known_items().size(), 3, "a espada e as duas armaduras")
	for item_id: String in table.known_items():
		assert_true(slots.has(item_id), item_id + " existe em items.json")
		assert_eq(slots.get(item_id), SLOT_ARMOR if table.weapon(item_id).is_empty() else SLOT_WEAPON, item_id + ": o encaixe do item")


func test_each_invalid_table_is_one_handled_failure_with_code_file_item_field_and_message() -> void:
	assert_true(CharacterEquipmentTable.from_json(JSON.stringify(_json(DATA)), LABEL).result.ok, "a base de todos os casos é válida")
	assert_true(CharacterEquipmentTable.from_json(_text_with(["characters", 0, "hair", "gender"], "any"), LABEL).result.ok, "cabelo `any` serve a qualquer corpo, como no catálogo")
	assert_eq(CharacterEquipmentTable.from_json(_text_with(["characters", 0, "body", "gender"], "any"), LABEL).result.message.count("\n"), 0, "o gênero inválido do corpo é UMA falha: as outras linhas não falham por tabela")
	for index: int in BAD_CASES.size():
		var spec: Array = BAD_CASES[index]
		var loaded: CharacterEquipmentTable.LoadResult = CharacterEquipmentTable.from_json(_text_with(spec[0], spec[1]), LABEL)
		var message: String = loaded.result.message
		var shown: String = "caso %d: %s" % [index, message]
		assert_false(loaded.result.ok, "caso %d deveria falhar" % index)
		assert_eq(loaded.result.code, CharacterEquipmentTable.CODE_INVALID, shown)
		assert_true(message.begins_with(LABEL), shown)
		assert_true(spec[2] == "" or message.contains("item '%s'" % spec[2]), shown)
		assert_true(spec[3] == "" or message.contains("campo '%s'" % spec[3]), shown)
		assert_true(message.contains(str(spec[4])), shown)
		assert_true(loaded.table.known_characters().is_empty() and loaded.table.known_items().is_empty(), "caso %d: a tabela da falha é vazia" % index)


func test_a_missing_file_bad_json_and_repeated_ids_are_handled_failures() -> void:
	var missing: String = "res://data/presentation/nao_existe.json"
	var absent: CharacterEquipmentTable.LoadResult = CharacterEquipmentTable.load_file(missing)
	assert_false(absent.result.ok)
	assert_eq(absent.result.code, CharacterEquipmentTable.CODE_INVALID)
	assert_string_contains(absent.result.message, missing)
	assert_string_contains(absent.result.message, "arquivo não encontrado")
	for broken: String in ["{ isso nao e json", "[]", ""]:
		var loaded: CharacterEquipmentTable.LoadResult = CharacterEquipmentTable.from_json(broken, LABEL)
		assert_false(loaded.result.ok, broken)
		assert_string_contains(loaded.result.message, LABEL)
	var data: Dictionary = _json(DATA)
	for table_name: String in [CharacterEquipmentTable.TABLE_CHARACTERS, CharacterEquipmentTable.TABLE_WEAPONS]:
		var row: Dictionary = (data[table_name] as Array)[0]
		var repeated: CharacterEquipmentTable.LoadResult = CharacterEquipmentTable.from_json(_text_with([table_name], [row, row]), LABEL)
		assert_false(repeated.result.ok, table_name)
		assert_string_contains(repeated.result.message, "id repetido na tabela '%s'" % table_name)


func test_an_item_without_a_row_answers_empty_and_the_queries_return_copies() -> void:
	var table: CharacterEquipmentTable = _real_table()
	assert_eq([table.armor_outfit(CHARACTER, "item_nao_existe"), table.armor_outfit(CHARACTER, SWORD), table.armor_outfit("ninguem", LIGHT), table.armor_outfit("", "")], ["", "", "", ""], "item sem linha: roupa vazia (uma arma não tem roupa)")
	assert_eq([table.weapon("item_nao_existe"), table.weapon(LIGHT), table.weapon("")], [{}, {}, {}], "sem linha de arma: vazio (uma armadura não é arma)")
	assert_eq(table.armor_hides(CHARACTER, "item_nao_existe"), PackedStringArray())
	assert_eq([table.unarmored_outfit("ninguem"), table.fixed_parts("ninguem"), table.catalog_rows("ninguem")], ["", {}, {}], "personagem sem linha: vazio")
	var fresh: CharacterEquipmentTable = _real_table()
	var rows: Dictionary = table.catalog_rows(CHARACTER)
	(rows[CharacterEquipmentTable.CATALOG_HAIR] as Array)[0]["id"] = "alterado"
	rows.erase(CharacterEquipmentTable.CATALOG_BODIES)
	var sword: Dictionary = table.weapon(SWORD)
	sword["scene"] = "alterado"
	var hides: PackedStringArray = table.armor_hides(CHARACTER, HEAVY)
	hides.append("alterado")
	assert_eq(table.catalog_rows(CHARACTER), fresh.catalog_rows(CHARACTER), "mexer na cópia das linhas não mexe na tabela")
	assert_eq(table.weapon(SWORD), fresh.weapon(SWORD), "nem na da arma")
	assert_eq(table.armor_hides(CHARACTER, HEAVY), fresh.armor_hides(CHARACTER, HEAVY), "nem na dos encaixes cobertos")


func test_reading_and_using_the_table_leaves_the_public_catalog_and_the_npc_looks_untouched() -> void:
	var catalog: CharacterCatalog = CharacterCatalog.from_file().catalog
	var palettes: CharacterPalettes = CharacterPalettes.from_file().palettes
	var looks_before: PackedStringArray = _npc_looks(catalog, palettes)
	var rows_before: Array = _public_rows(catalog)
	assert_eq(looks_before.size(), NPC_COUNT)
	var table: CharacterEquipmentTable = _real_table()
	var merged: CharacterCatalog = _merged_catalog(table)
	assert_eq(_npc_looks(catalog, palettes), looks_before, "as fichas dos 138 NPCs seguem as mesmas")
	assert_eq(_public_rows(catalog), rows_before, "o catálogo público segue o mesmo")
	var fresh: CharacterCatalog = CharacterCatalog.from_file().catalog
	assert_eq(_public_rows(fresh), rows_before, "e um catálogo lido de novo também")
	assert_eq(_npc_looks(fresh, palettes), looks_before)
	# Nenhum id da tabela existe no catálogo público, e nenhum NPC os veste.
	var ids: PackedStringArray = PackedStringArray(table.fixed_parts(CHARACTER).values())
	ids.append_array([table.unarmored_outfit(CHARACTER), table.armor_outfit(CHARACTER, LIGHT), table.armor_outfit(CHARACTER, HEAVY)])
	var worn: PackedStringArray = PackedStringArray()
	for look: String in looks_before:
		for piece_id: String in ids:
			if look.split("|").has(piece_id):
				worn.append(piece_id)
	assert_eq(worn, PackedStringArray(), "nenhum NPC veste uma peça da tabela")
	# Controle negativo: juntar as linhas AO catálogo público (e não a uma cópia em memória) mudaria a roupa sorteada dos NPCs.
	assert_ne(_npc_looks(merged, palettes), looks_before, "o catálogo em memória sorteia diferente: por isso ele é separado")


func test_every_row_assembles_on_the_in_memory_catalog_and_the_sword_attaches_and_detaches() -> void:
	var table: CharacterEquipmentTable = _real_table()
	var catalog: CharacterCatalog = _merged_catalog(table)
	var fixed: Dictionary = table.fixed_parts(CHARACTER)
	var outfits: Dictionary = {"": table.unarmored_outfit(CHARACTER), LIGHT: table.armor_outfit(CHARACTER, LIGHT), HEAVY: table.armor_outfit(CHARACTER, HEAVY)}
	var assembler: CharacterAssembler = null
	for item_id: String in outfits:
		var hides: PackedStringArray = table.armor_hides(CHARACTER, item_id)
		var look: CharacterAppearance = CharacterAppearance.new()
		look.body_id = fixed[CharacterEquipmentTable.FIELD_BODY]
		look.outfit_id = outfits[item_id]
		look.eyebrow_id = fixed[CharacterEquipmentTable.FIELD_EYEBROW]
		if not hides.has(CharacterAssembler.SLOT_HAIR):
			look.hair_id = fixed[CharacterEquipmentTable.FIELD_HAIR]
		assembler = add_child_autofree(CharacterAssembler.new())
		assert_true(assembler.build(look, catalog), "monta a ficha do item '%s'" % item_id)
		assert_eq(CharacterSceneLoader.meshes_of(assembler).size(), PIECE_MESHES - hides.size(), "as malhas do item '%s' (o que a armadura cobre sai)" % item_id)
	var sword: Dictionary = table.weapon(SWORD)
	var attach: WeaponAttach.LoadResult = WeaponAttach.load_file(str(sword["attach"]))
	assert_true(attach.result.ok, attach.result.message)
	assert_true(assembler.attach_weapon(str(sword["scene"]), attach.attach), "a espada prende")
	assert_true(assembler.has_weapon())
	assembler.detach_weapon()
	assert_false(assembler.has_weapon(), "e solta")
