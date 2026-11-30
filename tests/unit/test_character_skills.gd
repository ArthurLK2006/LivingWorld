extends GutTest
## LW-147b: estado, comandos, evento e save das habilidades por uso no `CharacterModule` (docs/modules/character.md, E6, E7 e E9). Usa os DADOS REAIS de `data/character` (as quatro habilidades de partida) e, onde precisa de outros números, um catálogo montado por `SkillDefsLoader.from_tables`. As contas esperadas vêm da `SkillRule` (LW-147a, já testada em `test_skill_rule.gd`): aqui se confere a LIGAÇÃO (o uso grava, sobe, publica, salva e volta) e o jogo novo SEM uso, que não pode mudar.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const DATA_DIR: String = "res://data/character"
const SKILL: String = "melee"
const OTHER_SKILL: String = "bow"
const SAVED_POSITION: Array = [1.0, 2.0, 3.0]
const SAVED_YAW: float = 0.5

var _catalog: SkillDefsLoader.LoadResult
var _module: CharacterModule
var _world: World
var _bus: EventBus
var _improved: Array[SkillImproved] = []
var _extra_worlds: Array[World] = []


## O módulo de ANTES da LW-147b, só no que importa ao hash: devolve o dicionário antigo escrito à mão.
class LegacyCharacter:
	extends SimModule

	func serialize() -> Dictionary:
		return {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}


func _load_terrain() -> TerrainData:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.terrain


func before_each() -> void:
	_catalog = SkillDefsLoader.load_dir()
	assert_true(_catalog.result.ok, _catalog.result.message)
	_module = CharacterModule.new(_load_terrain(), _catalog)
	var clock: SimClock = SimClock.new()
	_bus = EventBus.new(clock)
	_world = World.new(SimContext.new(clock, _bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(_world.register_module("character", _module).ok)
	_world.setup()
	_bus.subscribe("SkillImproved", func(event: SimEvent) -> void: _improved.append(event as SkillImproved))
	_improved.clear()
	_extra_worlds.clear()


func after_each() -> void:
	_world.teardown()
	for extra: World in _extra_worlds:
		extra.teardown()


## Mundo de teste (sem os eventos do `_bus`) com o módulo registrado e já em setup(); o teardown é do after_each.
func _world_with(module: CharacterModule) -> World:
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_extra_worlds.append(world)
	return world


func _spawn() -> int:
	var spawned: SpawnResult = _module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _def(skill_id: String) -> SkillDef:
	for def: SkillDef in _catalog.skills:
		if def.id == skill_id:
			return def
	assert_true(false, "A habilidade '%s' deveria constar nos dados." % skill_id)
	return null


## Um catálogo a partir de linhas prontas (cada uma pode ser a de `SkillDef.to_record()` com colunas trocadas).
func _catalog_from(records: Array[Dictionary], starting_level: int) -> SkillDefsLoader.LoadResult:
	var tables: Dictionary[String, Array] = {}
	tables[SkillDefsLoader.SKILLS_TABLE] = records
	tables[SkillDefsLoader.PARAMS_TABLE] = [{"id": "character", "starting_skill_level": starting_level}]
	var loaded: SkillDefsLoader.LoadResult = SkillDefsLoader.from_tables(tables, DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## Entrega os eventos e devolve os `SkillImproved` que chegaram desde a última chamada.
func _flush_improved() -> Array[SkillImproved]:
	_bus.dispatch()
	var arrived: Array[SkillImproved] = _improved.duplicate()
	_improved.clear()
	return arrived


## O que a habilidade deve valer depois de usada com cada dificuldade da lista, em ordem: a `SkillRule` aplicada à mão.
func _fold(def: SkillDef, difficulties: Array[int]) -> SkillRule.Outcome:
	var folded: SkillRule.Outcome = SkillRule.Outcome.new()
	folded.level = _catalog.starting_level
	for difficulty: int in difficulties:
		folded = SkillRule.apply_use(def, folded.level, folded.points, difficulty)
	return folded


func _use_many(actor_id: int, skill_id: String, difficulties: Array[int]) -> void:
	for difficulty: int in difficulties:
		var used: SkillUseResult = _module.request_use_skill(actor_id, skill_id, difficulty)
		assert_true(used.result.ok, used.result.message)


func _numbers(query: SkillQuery) -> Array[int]:
	return [query.level, query.points]


func _save_with(skills: Variant) -> Dictionary:
	return {"characters": {"1": {"position": SAVED_POSITION, "yaw": SAVED_YAW, "skills": skills}}}


func _saved_entry(skills: Variant) -> Dictionary:
	return {"position": SAVED_POSITION, "yaw": SAVED_YAW, "skills": skills}


func test_each_use_applies_the_rule_and_the_progress_is_kept_between_uses() -> void:
	var actor: int = _spawn()
	var def: SkillDef = _def(SKILL)
	var first: SkillUseResult = _module.request_use_skill(actor, SKILL, _catalog.starting_level)
	assert_true(first.result.ok, first.result.message)
	assert_eq(first.points, def.gain_base, "Dificuldade igual ao nível: o ganho cheio dos dados.")
	var level: int = first.level
	var points: int = first.points
	var level_ups: int = 0
	for use_index: int in range(40):
		var expected: SkillRule.Outcome = SkillRule.apply_use(def, level, points, level)
		var used: SkillUseResult = _module.request_use_skill(actor, SKILL, level)
		assert_true(used.result.ok, used.result.message)
		assert_eq([used.level, used.points, used.leveled_up], [expected.level, expected.points, expected.levels_gained > 0], "Uso %d." % use_index)
		assert_eq(_numbers(_module.peek_skill(actor, SKILL)), [used.level, used.points], "A consulta vê o que o comando gravou.")
		level = used.level
		points = used.points
		level_ups += 1 if used.leveled_up else 0
	assert_gt(level_ups, 0, "Com os dados reais, 40 usos sobem a habilidade de nível.")
	assert_gt(level, _catalog.starting_level)


func test_two_actors_and_two_skills_progress_independently() -> void:
	var player: int = _spawn()
	var npc: int = _spawn()
	var player_melee: Array[int] = [0, 0, 0, 0, 0]
	var player_bow: Array[int] = [30]
	var npc_melee: Array[int] = [50, 50, 50]
	_use_many(player, SKILL, player_melee)
	_use_many(npc, SKILL, npc_melee)
	_use_many(player, OTHER_SKILL, player_bow)
	var expectations: Array[Array] = [[player, SKILL, player_melee], [player, OTHER_SKILL, player_bow], [npc, SKILL, npc_melee], [npc, OTHER_SKILL, [] as Array[int]], [player, "stealth", [] as Array[int]]]
	for expectation: Array in expectations:
		var folded: SkillRule.Outcome = _fold(_def(expectation[1]), expectation[2])
		var query: SkillQuery = _module.peek_skill(expectation[0], expectation[1])
		assert_true(query.result.ok, query.result.message)
		assert_eq(_numbers(query), [folded.level, folded.points], "Ator %d, habilidade %s." % [expectation[0], expectation[1]])


func test_peek_of_a_never_used_skill_gives_the_starting_level_zero_points_and_tier_without_writing() -> void:
	var actor: int = _spawn()
	var before: Dictionary = _module.serialize()
	for def: SkillDef in _catalog.skills:
		var query: SkillQuery = _module.peek_skill(actor, def.id)
		assert_true(query.result.ok, query.result.message)
		assert_eq([query.level, query.points, query.tier], [_catalog.starting_level, 0, SkillRule.tier_of(def, _catalog.starting_level)], def.id)
	assert_eq(_module.serialize(), before, "Consultar não grava: nenhuma linha nova no estado.")
	# Um nível inicial alto vem dos dados (não é 0 fixo no código) e já cai no patamar certo.
	var records: Array[Dictionary] = [_def(SKILL).to_record()]
	var advanced: CharacterModule = CharacterModule.new(_load_terrain(), _catalog_from(records, _def(SKILL).professional_level))
	_world_with(advanced)
	var advanced_actor: int = advanced.request_spawn().actor_id
	var started: SkillQuery = advanced.peek_skill(advanced_actor, SKILL)
	assert_eq([started.level, started.points, started.tier], [_def(SKILL).professional_level, 0, SkillRule.TIER_PROFESSIONAL])


func test_peek_returns_a_copy_that_does_not_follow_later_uses() -> void:
	var actor: int = _spawn()
	_use_many(actor, SKILL, [0] as Array[int])
	var old: SkillQuery = _module.peek_skill(actor, SKILL)
	var old_numbers: Array[int] = _numbers(old)
	var more: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	_use_many(actor, SKILL, more)
	assert_eq(_numbers(old), old_numbers, "A consulta antiga não segue os usos novos.")
	assert_ne(_numbers(_module.peek_skill(actor, SKILL)), old_numbers, "O uso novo aparece numa consulta nova.")


func test_use_refuses_bad_requests_with_the_right_code_and_changes_nothing() -> void:
	var actor: int = _spawn()
	_use_many(actor, SKILL, [0, 0] as Array[int])
	var before: Dictionary = _module.serialize()
	var cases: Array[Dictionary] = [
		{"actor": 99, "skill": SKILL, "difficulty": 0, "code": CharacterModule.CODE_UNKNOWN_ACTOR, "cite": "99"},
		{"actor": 0, "skill": SKILL, "difficulty": 0, "code": CharacterModule.CODE_UNKNOWN_ACTOR, "cite": "0"},
		{"actor": actor, "skill": "alchemy", "difficulty": 0, "code": CharacterModule.CODE_INVALID_VALUE, "cite": "alchemy"},
		{"actor": actor, "skill": "", "difficulty": 0, "code": CharacterModule.CODE_INVALID_VALUE, "cite": "desconhecida"},
		{"actor": actor, "skill": SKILL, "difficulty": -1, "code": CharacterModule.CODE_INVALID_VALUE, "cite": "negativa"},
	]
	for refused: Dictionary in cases:
		var used: SkillUseResult = _module.request_use_skill(refused["actor"], refused["skill"], refused["difficulty"])
		assert_false(used.result.ok, "Deveria recusar %s." % [refused])
		assert_eq(used.result.code, refused["code"], str(refused))
		assert_string_contains(used.result.message, refused["cite"])
	assert_eq(_module.peek_skill(99, SKILL).result.code, CharacterModule.CODE_UNKNOWN_ACTOR)
	assert_eq(_module.peek_skill(actor, "alchemy").result.code, CharacterModule.CODE_INVALID_VALUE)
	assert_eq(_module.serialize(), before, "Recusa não altera o estado.")
	assert_eq(_flush_improved().size(), 0, "Recusa não publica evento.")


func test_a_module_without_a_usable_catalog_refuses_skill_commands_and_still_serves_the_rest() -> void:
	var failed_load: SkillDefsLoader.LoadResult = SkillDefsLoader.from_tables({}, DATA_DIR)
	assert_false(failed_load.result.ok, "O catálogo vazio é inválido (arquivo não encontrado).")
	for catalog: SkillDefsLoader.LoadResult in [null, failed_load]:
		var plain: CharacterModule = CharacterModule.new(_load_terrain(), catalog)
		_world_with(plain)
		var actor: int = plain.request_spawn().actor_id
		var used: SkillUseResult = plain.request_use_skill(actor, SKILL, 0)
		assert_eq(used.result.code, CharacterModule.CODE_INVALID_VALUE)
		assert_string_contains(used.result.message, "catálogo")
		assert_eq(plain.peek_skill(actor, SKILL).result.code, CharacterModule.CODE_INVALID_VALUE)
		assert_true(plain.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok, "O resto do módulo segue como antes.")
		assert_false(plain.serialize()["characters"][str(actor)].has("skills"))


func test_use_fails_when_the_module_is_not_ready() -> void:
	var without_setup: CharacterModule = CharacterModule.new(_load_terrain(), _catalog)
	var used: SkillUseResult = without_setup.request_use_skill(1, SKILL, 0)
	assert_eq(used.result.code, CharacterModule.CODE_NOT_READY)
	assert_eq(without_setup.serialize(), {"characters": {}})


func test_skill_improved_is_published_once_per_level_up_with_the_payload_and_never_for_points_only() -> void:
	var actor: int = _spawn()
	var def: SkillDef = _def(SKILL)
	var level: int = _catalog.starting_level
	var points: int = 0
	var published: int = 0
	for use_index: int in range(40):
		var expected: SkillRule.Outcome = SkillRule.apply_use(def, level, points, level)
		assert_true(_module.request_use_skill(actor, SKILL, level).result.ok)
		var arrived: Array[SkillImproved] = _flush_improved()
		if expected.levels_gained == 0:
			assert_eq(arrived.size(), 0, "Uso %d só rendeu pontos: nenhum evento." % use_index)
		else:
			assert_eq(arrived.size(), 1, "Uso %d subiu o nível: um evento." % use_index)
			assert_eq([arrived[0].type, arrived[0].actor_id, arrived[0].skill_id, arrived[0].previous_level, arrived[0].level], ["SkillImproved", actor, SKILL, level, expected.level])
			published += 1
		level = expected.level
		points = expected.points
	assert_gt(published, 0)
	assert_gt(_module.peek_skill(actor, SKILL).level, 1, "A habilidade subiu mais de um nível (um evento por subida).")


func test_one_use_that_pays_several_levels_is_one_event_and_the_cap_ends_the_events() -> void:
	var record: Dictionary = _def(SKILL).to_record()
	record["max_level"] = 5
	record["professional_level"] = 2
	record["master_level"] = 4
	record["gain_base"] = 100
	record["cost_base"] = 10
	record["cost_step"] = 1
	var records: Array[Dictionary] = [record]
	var module: CharacterModule = CharacterModule.new(_load_terrain(), _catalog_from(records, 0))
	var clock: SimClock = SimClock.new()
	var bus: EventBus = EventBus.new(clock)
	var world: World = World.new(SimContext.new(clock, bus, WorldRng.new(3), IdGenerator.new()))
	assert_true(world.register_module("character", module).ok)
	world.setup()
	_extra_worlds.append(world)
	var arrived: Array[SkillImproved] = []
	bus.subscribe("SkillImproved", func(event: SimEvent) -> void: arrived.append(event as SkillImproved))
	var actor: int = module.request_spawn().actor_id
	var used: SkillUseResult = module.request_use_skill(actor, SKILL, 0)
	bus.dispatch()
	assert_true(used.result.ok, used.result.message)
	assert_true(used.leveled_up)
	assert_eq([used.level, used.points], [5, 0], "Cem pontos pagam os cinco níveis de uma vez; no teto os pontos zeram.")
	assert_eq(arrived.size(), 1, "Subir vários níveis num uso é UM evento.")
	assert_eq([arrived[0].previous_level, arrived[0].level], [0, 5], "Com o nível anterior e o novo.")
	var again: SkillUseResult = module.request_use_skill(actor, SKILL, 5)
	bus.dispatch()
	assert_true(again.result.ok, "No teto o uso é aceito, só não rende.")
	assert_eq([again.level, again.points, again.leveled_up], [5, 0, false])
	assert_eq(arrived.size(), 1, "No teto não há subida: nenhum evento novo.")


func test_save_round_trip_through_json_keeps_peeks_hash_and_the_sorted_order() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	_use_many(first, SKILL, [0, 0, 0, 5] as Array[int])
	_use_many(first, OTHER_SKILL, [3] as Array[int])
	_use_many(second, "trade", [0, 0, 0, 0, 0] as Array[int])
	var skills_of_first: Dictionary = _module.serialize()["characters"][str(first)]["skills"]
	assert_eq(skills_of_first.keys(), [OTHER_SKILL, SKILL], "Em ordem crescente do id, não na ordem dos usos.")
	var saved: Variant = JSON.parse_string(JSON.stringify(_world.serialize(), "", true, true))
	var other_module: CharacterModule = CharacterModule.new(_load_terrain(), _catalog)
	var other: World = _world_with(other_module)
	var loaded: Result = other.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	for actor_id: int in [first, second]:
		for def: SkillDef in _catalog.skills:
			var before: SkillQuery = _module.peek_skill(actor_id, def.id)
			var after: SkillQuery = other_module.peek_skill(actor_id, def.id)
			assert_true(after.result.ok, after.result.message)
			assert_eq([after.level, after.points, after.tier], [before.level, before.points, before.tier], "Ator %d, %s." % [actor_id, def.id])
	assert_eq(other.state_hash(), _world.state_hash(), "O hash deve ser igual antes e depois de salvar e carregar.")


func test_a_new_game_without_use_serializes_and_hashes_exactly_as_before() -> void:
	var actor: int = _spawn()
	assert_true(_module.report_position(actor, Vector3(2.0, 3.0, 4.0), 0.75).ok)
	var legacy: Dictionary = {"characters": {"1": {"position": [2.0, 3.0, 4.0], "yaw": 0.75}}}
	# Consultas e pedidos recusados não deixam rastro: o dicionário continua o de antes.
	assert_true(_module.peek_skill(actor, SKILL).result.ok)
	assert_false(_module.request_use_skill(actor, "alchemy", 0).result.ok)
	assert_false(_module.request_use_skill(actor, SKILL, -1).result.ok)
	assert_eq(_module.serialize(), legacy, "O dicionário de antes da LW-147b, escrito à mão.")
	assert_eq(JSON.stringify(_module.serialize(), "", true, true), JSON.stringify(legacy, "", true, true), "Byte a byte.")
	var clock: SimClock = SimClock.new()
	var ids: IdGenerator = IdGenerator.new()
	ids.next_id()
	var legacy_world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(3), ids))
	assert_true(legacy_world.register_module("character", LegacyCharacter.new()).ok)
	legacy_world.setup()
	_extra_worlds.append(legacy_world)
	assert_eq(_world.state_hash(), legacy_world.state_hash(), "O hash do mundo é o de um módulo que ainda grava só o formato antigo.")
	_use_many(actor, SKILL, [0] as Array[int])
	assert_ne(_world.state_hash(), legacy_world.state_hash(), "Depois de um uso o hash muda (o progresso é estado).")


func test_a_save_from_before_the_skills_loads_and_serializes_back_unchanged() -> void:
	var old_save: Dictionary = {"characters": {"1": {"position": SAVED_POSITION, "yaw": SAVED_YAW}, "2": {"position": [4.0, 5.0, 6.0], "yaw": 1.0}}}
	var loaded: Result = _module.on_load(old_save)
	assert_true(loaded.ok, loaded.message)
	assert_eq(_module.serialize(), old_save, "Sem a chave, volta sem a chave.")
	assert_eq([_module.peek_skill(2, SKILL).level, _module.peek_skill(2, SKILL).points], [_catalog.starting_level, 0])
	assert_true(_module.request_use_skill(1, SKILL, 0).result.ok, "O ator carregado já pode usar habilidade.")


func test_on_load_rejects_invalid_skills_and_keeps_the_state() -> void:
	var actor: int = _spawn()
	_use_many(actor, SKILL, [0, 0, 0, 0, 0] as Array[int])
	var before: Dictionary = _module.serialize()
	var def: SkillDef = _def(SKILL)
	var cost: int = SkillRule.cost_to_next(def, 0)
	var cases: Array[Dictionary] = [
		{"skills": 5, "cite": "skills"}, {"skills": [], "cite": "skills"}, {"skills": "melee", "cite": "skills"},
		{"skills": {"alchemy": {"level": 1, "points": 0}}, "cite": "alchemy"},
		{"skills": {SKILL: 5}, "cite": SKILL}, {"skills": {SKILL: null}, "cite": SKILL},
		{"skills": {SKILL: {"level": "1", "points": 0}}, "cite": SKILL},
		{"skills": {SKILL: {"level": 1.5, "points": 0}}, "cite": SKILL},
		{"skills": {SKILL: {"level": 1, "points": 0.5}}, "cite": SKILL},
		{"skills": {SKILL: {"level": 1}}, "cite": SKILL}, {"skills": {SKILL: {"points": 0}}, "cite": SKILL},
		{"skills": {SKILL: {"level": NAN, "points": 0}}, "cite": SKILL},
		{"skills": {SKILL: {"level": 1.0e300, "points": 0}}, "cite": SKILL},
		{"skills": {SKILL: {"level": def.max_level + 1, "points": 0}}, "cite": "nível"},
		{"skills": {SKILL: {"level": -1, "points": 0}}, "cite": "nível"},
		{"skills": {SKILL: {"level": 0, "points": cost}}, "cite": "pontos"},
		{"skills": {SKILL: {"level": 0, "points": -1}}, "cite": "pontos"},
		{"skills": {SKILL: {"level": def.max_level, "points": 1}}, "cite": "pontos"},
		{"skills": {OTHER_SKILL: {"level": 0, "points": 0}, SKILL: {"level": def.max_level + 1, "points": 0}}, "cite": "nível"},
	]
	for invalid: Dictionary in cases:
		var result: Result = _module.on_load(_save_with(invalid["skills"]))
		assert_false(result.ok, "Deveria recusar %s." % [invalid])
		assert_eq(result.code, CharacterModule.CODE_INVALID_SAVE, str(invalid))
		assert_string_contains(result.message, "ator 1", "A mensagem aponta o ator.")
		assert_string_contains(result.message, invalid["cite"], "A mensagem aponta o problema: %s." % [invalid])
	assert_eq(_module.serialize(), before, "Carga recusada não altera o estado.")
	var bare: CharacterModule = CharacterModule.new(_load_terrain())
	_world_with(bare)
	assert_eq(bare.on_load(_save_with({SKILL: {"level": 1, "points": 0}})).code, CharacterModule.CODE_INVALID_SAVE, "Sem catálogo não há como conferir: recusa.")


func test_on_load_accepts_the_exact_limits_and_peek_gives_the_tier_of_the_loaded_level() -> void:
	var def: SkillDef = _def(SKILL)
	var limits: Array[Array] = [
		[0, 0, SkillRule.TIER_APPRENTICE], [0, SkillRule.cost_to_next(def, 0) - 1, SkillRule.TIER_APPRENTICE],
		[def.professional_level - 1, 0, SkillRule.TIER_APPRENTICE], [def.professional_level, 0, SkillRule.TIER_PROFESSIONAL],
		[def.master_level - 1, 0, SkillRule.TIER_PROFESSIONAL], [def.master_level, 0, SkillRule.TIER_MASTER],
		[def.max_level - 1, SkillRule.cost_to_next(def, def.max_level - 1) - 1, SkillRule.TIER_MASTER], [def.max_level, 0, SkillRule.TIER_MASTER],
	]
	for limit: Array in limits:
		var loaded: Result = _module.on_load(_save_with({SKILL: {"level": limit[0], "points": limit[1]}}))
		assert_true(loaded.ok, "%s: %s" % [limit, loaded.message])
		var query: SkillQuery = _module.peek_skill(1, SKILL)
		assert_eq([query.level, query.points, query.tier], limit, "O que foi carregado e o patamar do nível.")
		assert_eq(_module.validate().size(), 0, str(_module.validate()))


func test_validate_points_out_the_same_skill_problems_the_load_refuses() -> void:
	var actor: int = _spawn()
	assert_eq(_module.validate().size(), 0, "Jogo novo: nada a apontar.")
	_use_many(actor, SKILL, [0, 0, 0, 0, 0] as Array[int])
	assert_eq(_module.validate().size(), 0, "Progresso legítimo: nada a apontar.")
	var def: SkillDef = _def(SKILL)
	var cost: int = SkillRule.cost_to_next(def, 0)
	var pairs: Array[Array] = [
		[def.max_level + 1, 0, false], [-1, 0, false], [0, cost, false], [0, -1, false], [def.max_level, 1, false],
		[0, cost - 1, true], [def.max_level, 0, true],
	]
	for pair: Array in pairs:
		# A mesma dupla pelo save e, depois, posta à força no estado: os dois veredictos têm de coincidir.
		var accepted: bool = _module.on_load(_save_with({SKILL: {"level": pair[0], "points": pair[1]}})).ok
		assert_eq(accepted, pair[2], "Save com %s." % [pair])
		_module._characters[actor].skills[SKILL] = SkillProgress.new(pair[0], pair[1])
		var problems: Array[String] = _module.validate()
		assert_eq(problems.is_empty(), pair[2], "validate() com %s: %s" % [pair, problems])
		if not pair[2] and not problems.is_empty():
			assert_string_contains(problems[0], "personagem %d" % actor)
			assert_string_contains(problems[0], SKILL)
	# Acesso direto ao Dictionary interno só aqui, para simular estado corrompido que on_load nunca aceita.
	_module._characters[actor].skills.clear()
	_module._characters[actor].skills["alchemy"] = SkillProgress.new(1, 0)
	var unknown: String = str(_module.validate())
	assert_string_contains(unknown, "alchemy")
	assert_string_contains(unknown, "desconhecida")


func test_on_load_names_the_wrong_actor_and_the_first_wrong_skill_in_sorted_order() -> void:
	var def: SkillDef = _def(SKILL)
	var too_high: Dictionary = {"level": def.max_level + 1, "points": 0}
	# Dois atores no save e o erro só no ator 2: a mensagem aponta o 2 e não cita o 1.
	var save: Dictionary = {"characters": {"1": _saved_entry({SKILL: {"level": 1, "points": 0}}), "2": _saved_entry({SKILL: too_high})}}
	var refused: Result = _module.on_load(save)
	assert_false(refused.ok, "O ator 2 tem nível acima do teto.")
	assert_string_contains(refused.message, "ator 2")
	assert_false(refused.message.contains("ator 1"), "O ator 1 está certo e não é citado: %s" % refused.message)
	# Duas habilidades erradas no mesmo ator, escritas na ordem inversa do alfabeto (melee, bow): vale a primeira em ordem crescente.
	var both: Result = _module.on_load({"characters": {"1": _saved_entry({SKILL: too_high, OTHER_SKILL: too_high})}})
	assert_false(both.ok)
	assert_string_contains(both.message, OTHER_SKILL, "A mensagem cita `bow`, a primeira em ordem crescente: %s" % both.message)


func test_validate_covers_every_actor_and_lists_problems_by_actor_then_skill_in_order() -> void:
	var first: int = _spawn()
	var second: int = _spawn()
	var def: SkillDef = _def(SKILL)
	# Estado corrompido à força (o on_load nunca o aceitaria); as habilidades do ator 2 entram na ordem inversa do alfabeto de propósito.
	_module._characters[second].skills[SKILL] = SkillProgress.new(def.max_level + 1, 0)
	_module._characters[second].skills[OTHER_SKILL] = SkillProgress.new(def.max_level + 1, 0)
	_module._characters[first].skills[SKILL] = SkillProgress.new(-1, 0)
	var problems: Array[String] = _module.validate()
	assert_eq(problems.size(), 3, str(problems))
	if problems.size() == 3:
		assert_string_contains(problems[0], "personagem %d" % first)
		assert_string_contains(problems[1], "personagem %d" % second)
		assert_string_contains(problems[1], OTHER_SKILL, "Do ator 2, `bow` vem antes de `melee`.")
		assert_string_contains(problems[2], "personagem %d" % second)
		assert_string_contains(problems[2], SKILL)


func test_debug_summary_does_not_change_with_skills() -> void:
	var actor: int = _spawn()
	_use_many(actor, SKILL, [0, 0, 0] as Array[int])
	var summary: Dictionary = _module.debug_summary()
	assert_eq(summary.keys(), ["count", "actor_ids", "terrain_ready"])
	assert_eq([summary["count"], summary["actor_ids"].size(), summary["terrain_ready"]], [1, 1, true])
