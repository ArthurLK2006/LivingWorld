extends GutTest
## ART-14c-2a: o leitor da receita das posturas armadas (`ArmedStance`) sobre o arquivo REAL `armed_states.json`: os valores entregues, o determinismo e uma recusa por regra, com o texto do JSON montado a partir da receita real por troca de UM campo (então todo problema vem do campo trocado). Sem janela e sem o ativo `UAL1_Armed_Subset.glb`: o leitor só confere o prefixo `res://` e a extensão; quem cruza receita e ativo é a 14c-2c.

const RECIPE_FILE: String = "res://assets/characters/quaternius/animations/armed_states.json"
const SWORD: String = "sword"
## Marcas do `_with`: tirar o campo (GONE) e pôr um literal cru no texto (RAW; o JSON do Godot só dá NaN e infinito por `0e999` e `1e999`).
const GONE: String = "@gone"
const RAW: String = "@raw"
## Quantos casos a tabela de recusas tem (conferir ao acrescentar ou tirar um).
const CASE_COUNT: int = 141
## ART-14e: o ativo do salto e quantas recusas a tabela dele tem.
const JUMP_FILE: String = "res://assets/characters/quaternius/animations/UAL1_Jump_Subset.glb"
const JUMP_CASE_COUNT: int = 34


## A receita real como dicionário (novo a cada chamada: os casos o alteram à vontade) e a postura `sword` dela.
func _recipe() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RECIPE_FILE))


func _stance() -> Dictionary:
	return (_recipe()["stances"] as Dictionary)[SWORD]


## O texto da receita real com UM campo trocado: `path` desce pelos objetos e GONE tira o campo.
func _with(path: Array, value: Variant) -> String:  # Variant: o valor entra no JSON como veio (número, texto, lista ou nulo)
	var data: Dictionary = _recipe()
	var holder: Dictionary = data
	for key: String in path.slice(0, -1):
		holder = holder[key]
	if typeof(value) == TYPE_STRING and value == GONE:
		holder.erase(path[-1])
	else:
		holder[path[-1]] = value
	return JSON.stringify(data)


## O mesmo dentro da postura `sword`: o `field` e, se vier, a `key` dentro dele (speeds e blends).
func _s(field: String, value: Variant, key: String = "") -> String:  # Variant: idem
	return _with(["stances", SWORD, field] if key.is_empty() else ["stances", SWORD, field, key], value)


## O mesmo com um literal cru no lugar do valor (NaN e infinito).
func _raw(literal: String, field: String, key: String = "") -> String:
	return _s(field, RAW, key).replace("\"%s\"" % RAW, literal)


## A postura real com vários campos trocados de uma vez (`changes`: campo -> valor).
func _stance_with(changes: Dictionary) -> String:
	var stance: Dictionary = _stance()
	stance.merge(changes, true)
	return _with(["stances"], {SWORD: stance})


func _snapshot(stance: ArmedStance) -> Array:
	return [stance.id, stance.file, stance.idle_clip, stance.attack_clip, stance.contact_s, stance.hold_bones, stance.hold_time_s, stance.compose, stance.speeds, stance.blend_move_s, stance.blend_draw_s, stance.blend_strike_s]


## O que cada regra recusa: [campo, chave dentro dele ("" se não há; speeds e blends), valores]. Tipos errados (número, `null`, `true`, lista, objeto), texto vazio, faixa, repetição, itens que não são walk ou jog e o idle igual ao attack.
func _bad_values() -> Array:
	return [
		["file", "", [5, null, true, [], {}, "", " ", "user://x.glb", "/x.glb", "x.glb", "res://x.gltf", "res://x"]],
		["idle", "", [5, null, true, [], {}, "", " ", "Sword_Attack"]],
		["attack", "", [5, null, true, [], {}, "", " ", "Sword_Idle"]],
		["contact_s", "", ["0.4", null, true, [], {}, 0, -1, 10.5]],
		["hold_time_s", "", ["0", null, true, [], {}, -0.1, 10.5]],
		["hold_bones", "", ["hand_r", null, true, {}, [], [5], [""], [" "], [null], [true], ["hand_r", "hand_r"]]],
		["compose", "", ["walk", null, true, {}, [], [5], [""], [" "], [null], ["walk", "walk"], ["idle"], ["walk", "run"]]],
		["speeds", "", [[], null, 5, "walk", {}]],
		["speeds", "walk", ["0.99", null, true, [], {}, 0, -1, 100.5]],
		["speeds", "jog", [0, 100.5]],
		["blends", "", [[], null, 5, "move", {}]],
		["blends", "move", ["0.2", null, true, [], {}, -0.1, 5.5]],
		["blends", "draw", [-0.1, 5.5]],
		["blends", "strike", [-0.1, 5.5]],
	]


## O que o leitor tem de recusar: nome do caso -> [texto do arquivo, pedaço da mensagem, (opcional) a postura pedida].
func _refusals() -> Dictionary[String, Array]:
	var real: String = FileAccess.get_file_as_string(RECIPE_FILE)
	var cases: Dictionary[String, Array] = {
		"versão 0": [_with(["version"], 0), "version"],
		"versão 2": [_with(["version"], 2), "version"],
		"versão em texto": [_with(["version"], "1"), "version"],
		"versão verdadeira": [_with(["version"], true), "version"],
		"versão fracionária": [_with(["version"], 1.5), "version"],
		"versão ausente": [_with(["version"], GONE), "version"],
		"chave desconhecida na raiz": [_with(["extra"], 1), "extra"],
		"stances ausente": [_with(["stances"], GONE), "stances"],
		"stances nulo": [_with(["stances"], null), "stances"],
		"stances que é lista": [_with(["stances"], []), "stances"],
		"stances vazio": [_with(["stances"], {}), "stances"],
		"postura que não é objeto": [_with(["stances"], {SWORD: 5}), "objeto"],
		"postura inexistente": [real, "postura não encontrada", "axe"],
		"postura pedida vazia": [real, "postura não encontrada", ""],
		"chave desconhecida na postura": [_s("extra", 1), "extra"],
		"chave desconhecida em speeds": [_s("speeds", 1.0, "run"), "run"],
		"chave desconhecida em blends": [_s("blends", 0.1, "fade"), "fade"],
		"idle igual a attack": [_s("idle", "Sword_Attack"), "repete"],
		"speeds com jog, compose só com walk": [_stance_with({"compose": ["walk"]}), "jog"],
		"raiz que não é objeto": ["[1, 2]", "objeto"],
		"JSON quebrado": ["{\"version\": 1,", "JSON inválido"],
		"texto vazio": ["", "JSON inválido"],
	}
	for field: String in ArmedStance.STANCE_FIELDS:
		cases["campo ausente: " + field] = [_s(field, GONE), field]
	for clip: String in ["walk", "jog"]:
		cases["speeds sem " + clip] = [_s("speeds", GONE, clip), clip]
	for key: String in ArmedStance.BLEND_KEYS:
		cases["blends sem " + key] = [_s("blends", GONE, key), key]
	for bad_id: String in ["Sword", "1sword", "_sword", "sword-2", "sword x", "sword\n", "espadão", ""]:
		cases["id da postura inválido: '%s'" % bad_id.c_escape()] = [_with(["stances"], {bad_id: _stance()}), "id da postura", bad_id]
	for spec: Array in _bad_values():
		var field: String = spec[0]
		var key: String = spec[1]
		var values: Array = spec[2]
		for value: Variant in values:  # Variant: idem
			cases["%s%s = %s" % [field, "" if key.is_empty() else "." + key, JSON.stringify(value)]] = [_s(field, value, key), field if key.is_empty() else key]
	return cases


func test_the_delivered_recipe_loads_with_every_value_and_is_deterministic() -> void:
	var loaded: ArmedStance.LoadResult = ArmedStance.load_file(RECIPE_FILE, SWORD)
	assert_true(loaded.result.ok, loaded.result.message)
	var stance: ArmedStance = loaded.stance
	var bones: PackedStringArray = PackedStringArray(["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"])
	var expected: Array = [SWORD, "res://assets/characters/quaternius/animations/UAL1_Armed_Subset.glb", "Sword_Idle", "Sword_Attack", 0.4333, bones, 0.0, PackedStringArray(["walk", "jog"]), {"walk": 0.99, "jog": 5.87}, 0.2, 0.25, 0.1]
	assert_eq(_snapshot(stance), expected, "todos os valores da receita")
	assert_eq([stance.key_of("idle"), stance.key_of("walk"), stance.key_of("jog"), stance.key_of("attack")], ["sword_idle", "sword_walk", "sword_jog", "sword_attack"], "as chaves do montador")
	assert_eq(stance.speeds.keys(), ["walk", "jog"], "speeds na ordem de compose")
	var again: ArmedStance.LoadResult = ArmedStance.load_file(RECIPE_FILE, SWORD)
	assert_true(again.result.ok, again.result.message)
	assert_eq(_snapshot(again.stance), _snapshot(stance), "determinismo: a segunda leitura devolve o mesmo")
	var from_text: ArmedStance.LoadResult = ArmedStance.from_json(JSON.stringify(_recipe()), SWORD)
	assert_true(from_text.result.ok, "a base de todos os casos de recusa é válida")
	assert_true(JSON.stringify(_recipe()).find("\"jog\":5.87") < JSON.stringify(_recipe()).find("\"walk\":0.99"), "controle: o texto traz jog antes de walk (o stringify ordena as chaves)")
	assert_eq(from_text.stance.speeds.keys(), ["walk", "jog"], "speeds na ordem de compose, não na do texto")
	assert_eq(_snapshot(ArmedStance.new()), ["", "", "", "", 0.0, PackedStringArray(), 0.0, PackedStringArray(), {}, 0.0, 0.0, 0.0], "a postura vazia")


func test_every_refusal_fails_naming_the_field_and_leaves_an_empty_stance() -> void:
	var cases: Dictionary[String, Array] = _refusals()
	for label: String in cases:
		var row: Array = cases[label]
		var loaded: ArmedStance.LoadResult = ArmedStance.from_json(row[0], row[2] if row.size() > 2 else SWORD)
		assert_false(loaded.result.ok, "recusa: " + label)
		assert_eq(loaded.result.code, ArmedStance.CODE_INVALID, label)
		assert_string_contains(loaded.result.message, row[1])
		assert_eq(_snapshot(loaded.stance), _snapshot(ArmedStance.new()), "a postura da falha é vazia: " + label)
	assert_eq(cases.size(), CASE_COUNT, "a tabela inteira foi percorrida")


## No JSON do Godot `0e999` vira NaN e `1e999` e `-1e999` viram infinito; o motor avisa "Exponent too high" em cada literal, e o GUT trata aviso do motor como falha se o teste não o declarar.
func test_non_finite_numbers_are_refused_in_every_numeric_field() -> void:
	var spots: Array = [["contact_s", ""], ["hold_time_s", ""], ["speeds", "walk"], ["blends", "move"]]
	var literals: Array[String] = ["0e999", "1e999", "-1e999"]
	for spot: Array in spots:
		var field: String = spot[0]
		var key: String = spot[1]
		for literal: String in literals:
			var loaded: ArmedStance.LoadResult = ArmedStance.from_json(_raw(literal, field, key), SWORD)
			assert_false(loaded.result.ok, "recusa: %s %s %s" % [field, key, literal])
			assert_string_contains(loaded.result.message, field if key.is_empty() else key)
			assert_eq(loaded.stance.id, "", "a postura da falha é vazia")
	assert_engine_error_count(spots.size() * literals.size(), "um aviso do motor por literal fora da faixa")


func test_the_edges_of_every_range_and_other_valid_shapes_are_accepted() -> void:
	var accepted: Dictionary[String, String] = {
		"contact_s no teto": _s("contact_s", 10),
		"contact_s minúsculo": _s("contact_s", 0.0001),
		"hold_time_s no teto": _s("hold_time_s", 10),
		"hold_time_s zero": _s("hold_time_s", 0),
		"speeds no teto": _s("speeds", 100, "walk"),
		"blends zero": _s("blends", 0, "move"),
		"blends no teto": _s("blends", 5, "strike"),
		"jog antes de walk": _stance_with({"compose": ["jog", "walk"]}),
		"só walk em compose e em speeds": _stance_with({"compose": ["walk"], "speeds": {"walk": 0.99}}),
		"outro id válido": _with(["stances"], {"sword_2h": _stance()}),
	}
	for label: String in accepted:
		var loaded: ArmedStance.LoadResult = ArmedStance.from_json(accepted[label], "sword_2h" if label == "outro id válido" else SWORD)
		assert_true(loaded.result.ok, "%s: %s" % [label, loaded.result.message])
	assert_eq(ArmedStance.from_json(accepted["jog antes de walk"], SWORD).stance.speeds.keys(), ["jog", "walk"], "speeds segue a ordem de compose")
	assert_eq(ArmedStance.from_json(accepted["outro id válido"], "sword_2h").stance.key_of("attack"), "sword_2h_attack", "o id vira o prefixo das chaves")
	assert_true(ArmedStance.from_json(_with(["stances"], {"a": _stance()}), "a").result.ok, "um id de uma letra vale")


## Todas as posturas do arquivo são validadas: a ruim falha o arquivo inteiro, até para quem pede a boa; as boas carregam cada uma a sua.
func test_every_stance_in_the_file_is_validated_and_each_loads_on_its_own() -> void:
	var other: Dictionary = _stance()
	other.merge({"contact_s": 0.7, "compose": ["walk"], "speeds": {"walk": 1.5}}, true)
	var both: String = _with(["stances"], {SWORD: _stance(), "bow_2": other})
	var wanted: Dictionary[String, Array] = {SWORD: [0.4333, 2], "bow_2": [0.7, 1]}
	for asked: String in wanted:
		var loaded: ArmedStance.LoadResult = ArmedStance.from_json(both, asked)
		assert_true(loaded.result.ok, loaded.result.message)
		assert_eq([loaded.stance.id, loaded.stance.contact_s, loaded.stance.compose.size()], [asked, wanted[asked][0], wanted[asked][1]], "cada pedido traz a sua postura")
	other["contact_s"] = 0.0
	var mixed: String = _with(["stances"], {SWORD: _stance(), "bow_2": other})
	for asked: String in wanted:
		var failed: ArmedStance.LoadResult = ArmedStance.from_json(mixed, asked)
		assert_false(failed.result.ok, "uma postura ruim falha o arquivo todo, pedida ou não: " + asked)
		assert_string_contains(failed.result.message, "bow_2")
		assert_string_contains(failed.result.message, "contact_s")
		assert_eq(_snapshot(failed.stance), _snapshot(ArmedStance.new()), "a postura da falha é vazia")


func test_a_missing_file_and_the_label_are_reported() -> void:
	var missing: ArmedStance.LoadResult = ArmedStance.load_file("res://assets/characters/quaternius/animations/nao_existe.json", SWORD)
	assert_false(missing.result.ok)
	assert_string_contains(missing.result.message, "arquivo não encontrado")
	assert_eq(_snapshot(missing.stance), _snapshot(ArmedStance.new()), "a postura da falha é vazia")
	assert_string_contains(ArmedStance.from_json("{", SWORD, "meu_arquivo.json").result.message, "meu_arquivo.json")


func test_the_delivered_jump_loads_with_every_value_and_is_optional() -> void:
	var jump: ArmedStance.Jump = ArmedStance.load_file(RECIPE_FILE, SWORD).stance.jump
	assert_not_null(jump, "a receita real traz o salto")
	if jump == null:
		return
	assert_eq([jump.file, jump.start_clip, jump.air_clip, jump.land_clip, jump.start_s, jump.land_s, jump.land_moving_s, jump.blend_s], [JUMP_FILE, "Jump_Start", "Jump", "Jump_Land", 0.07, 0.8, 0.06, 0.1], "todos os valores do salto")
	var without: ArmedStance.LoadResult = ArmedStance.from_json(_with(["jump"], GONE), SWORD)
	assert_true(without.result.ok, without.result.message)
	assert_null(without.stance.jump, "sem 'jump' a receita carrega sem salto")
	for edge: Array in [["start_s", 0], ["land_moving_s", 0], ["blend_s", 0], ["blend_s", 5], ["land_s", 10]]:
		assert_true(ArmedStance.from_json(_with(["jump", edge[0]], edge[1]), SWORD).result.ok, "na borda: %s" % [edge])


func test_every_jump_refusal_names_the_field_and_leaves_an_empty_stance() -> void:
	var cases: Array = [[_with(["jump"], null), "jump"], [_with(["jump"], []), "jump"], [_with(["jump", "extra"], 1), "extra"], [_with(["jump", "air"], "Jump_Start"), "repete"], [_with(["jump", "land"], "Jump"), "repete"]]
	for field: String in ArmedStance.JUMP_FIELDS:
		cases.append([_with(["jump", field], GONE), field])
	var bad: Dictionary = {"file": [5, "", "x.glb", "res://x.gltf"], "start": [5, "", " "], "air": [null, ""], "land": [[], ""], "start_s": ["0", -0.1, 10.5], "land_s": [0, -1, 10.5], "land_moving_s": [-0.1, 10.5], "blend_s": [-0.1, 5.5]}
	for field: String in bad:
		for value: Variant in bad[field]:  # Variant: o valor entra no JSON como veio
			cases.append([_with(["jump", field], value), field])
	for row: Array in cases:
		var loaded: ArmedStance.LoadResult = ArmedStance.from_json(row[0], SWORD)
		assert_false(loaded.result.ok, "recusa: %s" % row[1])
		assert_eq(loaded.result.code, ArmedStance.CODE_INVALID)
		assert_string_contains(loaded.result.message, row[1])
		assert_null(loaded.stance.jump, "a postura da falha não traz salto")
		assert_eq(_snapshot(loaded.stance), _snapshot(ArmedStance.new()), "a postura da falha é vazia")
	assert_eq(cases.size(), JUMP_CASE_COUNT, "a tabela inteira foi percorrida")
