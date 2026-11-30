extends GutTest
## LW-147 e LW-148 (ligação, 29/11/2026): o jogo MONTADO pelo `GameModules.register` (a função que o host do app chama) com o `CharacterSetup` real recebe o catálogo de habilidades, o de itens e a capacidade de carga do jogador. Aqui se prova que um jogo novo com o setup é IGUAL ao jogo sem ele (`serialize`, `state_hash` em 2 dias e IDs: nenhum valor de referência muda, DEC-175); que os
## comandos funcionam com os dados reais (e o save os recarrega); que a capacidade é a `weight_capacity` do tipo de dono do jogador (o limite exato passa, um a mais não; sem a economia, -1: o módulo não confere); que dado ausente ou inválido é UMA falha tratada e o jogo não monta; que o `register` sem o setup deixa os comandos recusando como antes; e que o boot do `GameApp` liga tudo isso no jogo real.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 147
const START_MINUTE: int = 1000
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const HEAVY: String = "item_armor_heavy"
const SKILL: String = "melee"
const MAX_USES: int = 30

var _terrain: TerrainData
var _settlements: Array[Settlement] = []
var _runners: Array[SimulationRunner] = []
var _nodes: Array[Node] = []
var _temp_dirs: Array[DirAccess] = []


class Rig:
	extends RefCounted

	var runner: SimulationRunner
	var modules: GameModules
	var character: CharacterModule
	var actors: Array[int] = []


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_terrain = terrain.terrain
	var loaded: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(loaded.result.ok, loaded.result.message)
	_settlements = loaded.settlements


## Encerra os mundos (os ouvintes do `EventBus` seguram o `Rig`, que segura o mundo), libera os nós do boot e apaga as pastas temporárias que o teste criou.
func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()
	for node: Node in _nodes:
		node.free()
	_nodes.clear()
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _character_setup() -> CharacterSetup:
	var setup: CharacterSetup = CharacterSetup.from_dir()
	assert_true(setup.result.ok, setup.result.message)
	return setup


## As definições reais da economia, em build de desenvolvimento (a mesma montagem dos testes de fiação vizinhos).
func _economy() -> EconomySetup:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(setup.result.ok, setup.result.message)
	return setup


func _player_kind(economy: EconomySetup) -> OwnerKindDef:
	for kind: OwnerKindDef in economy.definitions.kinds:
		if kind.id == ContractTemplateLoader.KIND_PLAYER:
			return kind
	return null


## A economia real com a capacidade do jogador trocada em memória (só esse número): prova que o módulo segue o TIPO DO JOGADOR e não outro tipo nem um valor fixo.
func _economy_with_player_capacity(capacity: int) -> EconomySetup:
	var economy: EconomySetup = _economy()
	_player_kind(economy).weight_capacity = capacity
	return economy


func _item_def(setup: CharacterSetup, def_id: String) -> ItemDef:
	for def: ItemDef in setup.items.items:
		if def.id == def_id:
			return def
	return null


## O jogo no minuto 1000, montado como o host do app o monta (`GameModules.register`, sem NPCs) e iniciado. `setup` nulo: o jogo de antes da ligação. `economy` nula: o jogo sem a economia (e sem o `world`, que só serve a ela). `spawn` cria DOIS personagens (as consultas e o save provam o que é de cada um).
func _mount(setup: CharacterSetup, economy: EconomySetup, spawn: bool = true) -> Rig:
	var rig: Rig = Rig.new()
	rig.runner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(rig.runner)
	var world_setup: WorldSetup = null
	if economy != null:
		world_setup = WorldSetup.from_dir(WORLD_DIR, _settlements, true)
		assert_true(world_setup.result.ok, world_setup.result.message)
	rig.modules = GameModules.register(rig.runner, _terrain, [], null, economy, world_setup, setup)
	assert_true(rig.modules.result.ok, rig.modules.result.message)
	rig.character = rig.modules.character
	rig.runner.start_new_game()
	for index: int in (2 if spawn else 0):
		var spawned: SpawnResult = rig.character.request_spawn()
		assert_true(spawned.result.ok, spawned.result.message)
		rig.actors.append(spawned.actor_id)
	return rig


func test_a_new_game_with_the_character_setup_equals_the_game_without_it() -> void:
	var wired: Rig = _mount(_character_setup(), _economy())
	var plain: Rig = _mount(null, _economy())
	for rig: Rig in [wired, plain]:
		rig.runner.run_days(2)
	assert_eq(wired.actors, plain.actors, "Os dois personagens nascem com os mesmos IDs.")
	assert_true(wired.character.serialize() == plain.character.serialize(), "O `serialize()` do `character` é idêntico ao do jogo sem o setup: nenhuma chave de habilidade nem de item.")
	assert_eq(wired.runner.world.state_hash(), plain.runner.world.state_hash(), "O `state_hash` do mundo inteiro é idêntico em 2 dias.")
	assert_eq(wired.runner.world.context.ids.serialize(), plain.runner.world.context.ids.serialize(), "Nenhum ID é gasto: os IDs são os do jogo sem o setup.")
	var inventories: Array = wired.actors.map(func(actor: int) -> Array: return [wired.character.peek_inventory(actor).result.ok, wired.character.peek_inventory(actor).items.size()])
	assert_eq([inventories, wired.character.validate()], [[[true, 0], [true, 0]], [] as Array[String]], "Sem item e sem uso de habilidade o inventário está vazio e o `validate` limpo.")


func test_the_wired_game_raises_a_skill_and_keeps_item_instances_per_actor_and_reloads_them() -> void:
	var setup: CharacterSetup = _character_setup()
	var economy: EconomySetup = _economy()
	var rig: Rig = _mount(setup, economy)
	var actor: int = rig.actors[0]
	var other: int = rig.actors[1]
	var start: int = setup.skills.starting_level
	var used: SkillUseResult = rig.character.request_use_skill(actor, SKILL, start)
	assert_true(used.result.ok, used.result.message)
	assert_gt(used.points, 0, "O primeiro uso soma pontos (o ganho vem dos dados reais).")
	var uses: int = 1
	while not used.leveled_up and uses < MAX_USES:
		used = rig.character.request_use_skill(actor, SKILL, start)
		uses += 1
	assert_true(used.leveled_up, "Alguns usos pagam o primeiro nível (custo e ganho dos dados reais).")
	assert_eq(used.level, start + 1)
	var query: SkillQuery = rig.character.peek_skill(actor, SKILL)
	assert_eq([query.result.ok, query.level, query.points], [true, used.level, used.points], "A consulta vê o que o comando gravou.")
	var untouched: SkillQuery = rig.character.peek_skill(other, SKILL)
	assert_eq([untouched.result.ok, untouched.level, untouched.points], [true, start, 0], "O outro personagem não ganhou nada.")
	var sword: ItemDef = _item_def(setup, SWORD)
	var created: ItemCreateResult = rig.character.request_create_item(actor, SWORD, 60)
	assert_true(created.result.ok, created.result.message)
	var mine: CharacterInventoryQuery = rig.character.peek_inventory(actor)
	assert_eq(mine.items.size(), 1)
	var view: ItemView = mine.items[0]
	assert_eq([view.item_id, view.def_id, view.quality, view.durability, view.weight, view.rarity], [created.item_id, SWORD, 60, sword.durability_max, sword.weight, sword.rarity], "A espada nasce com a qualidade pedida e a durabilidade, o peso e a raridade da definição real.")
	assert_eq([mine.total_weight, mine.capacity], [sword.weight, _player_kind(economy).weight_capacity], "Peso carregado e capacidade do tipo do jogador.")
	var theirs: CharacterInventoryQuery = rig.character.peek_inventory(other)
	assert_eq([theirs.result.ok, theirs.items.size(), theirs.total_weight], [true, 0, 0], "O outro personagem não carrega nada.")
	assert_eq(rig.character.validate(), [] as Array[String], "O `validate` do jogo montado com o catálogo está limpo.")
	var saved: Dictionary = rig.character.serialize()
	var restored: Rig = _mount(setup, _economy(), false)
	var loaded: Result = restored.character.on_load(saved)
	assert_true(loaded.ok, loaded.message)
	assert_true(restored.character.serialize() == saved, "Salvar e carregar devolve o mesmo bloco, com a habilidade e a espada.")
	assert_eq([restored.character.peek_skill(actor, SKILL).level, restored.character.peek_inventory(actor).total_weight, restored.character.peek_inventory(other).items.size(), restored.character.validate()], [used.level, sword.weight, 0, [] as Array[String]], "O jogo carregado, montado com os mesmos dados, vê o mesmo de cada personagem.")


func test_the_carry_capacity_is_the_player_kind_and_the_exact_limit_passes_but_one_more_does_not() -> void:
	var setup: CharacterSetup = _character_setup()
	var heavy: ItemDef = _item_def(setup, HEAVY)
	var light: ItemDef = _item_def(setup, LIGHT)
	var sword: ItemDef = _item_def(setup, SWORD)
	var exact: int = heavy.weight + light.weight + sword.weight
	var at_limit: Rig = _mount(setup, _economy_with_player_capacity(exact))
	var actor: int = at_limit.actors[0]
	for def_id: String in [HEAVY, LIGHT, SWORD]:
		var created: ItemCreateResult = at_limit.character.request_create_item(actor, def_id, 50)
		assert_true(created.result.ok, "%s: o limite exato (%d) passa: %s" % [def_id, exact, created.result.message])
	assert_eq([at_limit.character.peek_inventory(actor).total_weight, at_limit.character.peek_inventory(actor).capacity], [exact, exact], "Carrega exatamente a capacidade do tipo do jogador.")
	var ids_before: Dictionary = at_limit.runner.world.context.ids.serialize()
	var over: ItemCreateResult = at_limit.character.request_create_item(actor, SWORD, 50)
	assert_eq(over.result.code, CharacterModule.CODE_TOO_HEAVY, "Já no limite, mais uma espada não cabe.")
	assert_eq([over.item_id, at_limit.character.peek_inventory(actor).items.size(), at_limit.runner.world.context.ids.serialize() == ids_before], [IdGenerator.NO_ID, 3, true], "A recusa não deixa item nem gasta ID.")
	assert_true(at_limit.character.request_create_item(at_limit.actors[1], HEAVY, 50).result.ok, "A capacidade é de cada personagem: o outro ainda carrega a sua carga.")
	var under: Rig = _mount(setup, _economy_with_player_capacity(exact - 1))
	assert_true(under.character.request_create_item(under.actors[0], HEAVY, 50).result.ok)
	assert_true(under.character.request_create_item(under.actors[0], LIGHT, 50).result.ok)
	assert_eq(under.character.request_create_item(under.actors[0], SWORD, 50).result.code, CharacterModule.CODE_TOO_HEAVY, "Um a mais que a capacidade (%d contra %d) é recusado." % [exact, exact - 1])


func test_a_player_capacity_of_zero_is_a_real_limit_and_not_the_absence_of_one() -> void:
	var rig: Rig = _mount(_character_setup(), _economy_with_player_capacity(0))
	var actor: int = rig.actors[0]
	assert_eq(rig.character.peek_inventory(actor).capacity, 0, "A capacidade 0 do tipo do jogador chega ao módulo como 0, não como -1.")
	var refused: ItemCreateResult = rig.character.request_create_item(actor, SWORD, 50)
	assert_eq(refused.result.code, CharacterModule.CODE_TOO_HEAVY, "Com capacidade 0 nem a espada cabe.")
	assert_eq(rig.character.peek_inventory(actor).items.size(), 0, "A recusa não deixa item.")


func test_an_invalid_economy_with_a_valid_character_setup_fails_the_mount_without_crashing() -> void:
	var broken: EconomySetup = EconomySetup.from_dir("res://tests/fixtures/world/pasta_que_nao_existe", true)
	assert_false(broken.result.ok, "A economia de uma pasta que não existe falha.")
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(runner)
	var modules: GameModules = GameModules.register(runner, _terrain, [], null, broken, null, _character_setup())
	assert_false(modules.result.ok, "A montagem falha de forma tratada.")
	assert_eq(modules.result.code, EconomySetup.CODE_INVALID, "A falha é a da economia, e o personagem válido não a esconde nem a derruba.")


func test_the_real_capacity_is_the_players_and_the_game_without_the_economy_has_none() -> void:
	var setup: CharacterSetup = _character_setup()
	var economy: EconomySetup = _economy()
	var real: Rig = _mount(setup, economy)
	assert_eq(real.character.peek_inventory(real.actors[0]).capacity, _player_kind(economy).weight_capacity, "Com a economia real a capacidade é a `weight_capacity` do tipo `player`.")
	var no_player: EconomySetup = _economy()
	var kept: Array[OwnerKindDef] = []
	for kind: OwnerKindDef in no_player.definitions.kinds:
		if kind.id != ContractTemplateLoader.KIND_PLAYER:
			kept.append(kind)
	no_player.definitions.kinds = kept
	var without_kind: Rig = _mount(setup, no_player)
	assert_eq(without_kind.character.peek_inventory(without_kind.actors[0]).capacity, CharacterModule.NO_CAPACITY, "Sem o tipo do jogador nas definições: sem conferência.")
	var bare: Rig = _mount(setup, null)
	var carrier: int = bare.actors[0]
	assert_eq(bare.character.peek_inventory(carrier).capacity, CharacterModule.NO_CAPACITY, "Sem a economia a capacidade é -1.")
	var loads: int = floori(float(_player_kind(economy).weight_capacity) / float(_item_def(setup, HEAVY).weight)) + 1
	for index: int in loads:
		assert_true(bare.character.request_create_item(carrier, HEAVY, 50).result.ok, "Sem a economia o peso não é conferido (carga %d)." % (index + 1))
	assert_gt(bare.character.peek_inventory(carrier).total_weight, _player_kind(economy).weight_capacity, "A carga passou do que a economia permitiria ao jogador.")


func test_a_missing_or_invalid_character_file_is_one_handled_failure_and_the_game_does_not_mount() -> void:
	var real_items: String = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(ItemDefsLoader.ITEMS_FILE))
	var real_skills: String = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(SkillDefsLoader.SKILLS_FILE))
	var cases: Array[Dictionary] = [
		{"label": "itens ausentes", "file": ItemDefsLoader.ITEMS_FILE, "text": null, "expect": ["itens", "items.json"]},
		{"label": "item sem peso", "file": ItemDefsLoader.ITEMS_FILE, "text": real_items.replace("\"weight\": 4, ", ""), "expect": ["itens", "items.json", "weight"]},
		{"label": "habilidades ausentes", "file": SkillDefsLoader.SKILLS_FILE, "text": null, "expect": ["habilidades", "skills.json"]},
		{"label": "habilidade sem custo base", "file": SkillDefsLoader.SKILLS_FILE, "text": real_skills.replace("\"cost_base\": 10, ", ""), "expect": ["habilidades", "skills.json", "cost_base"]},
		{"label": "pasta copiada com os arquivos reais", "file": ItemDefsLoader.ITEMS_FILE, "text": real_items, "expect": []},
	]
	for test_case: Dictionary in cases:
		var label: String = test_case["label"]
		var setup: CharacterSetup = CharacterSetup.from_dir(_character_dir_with(test_case["file"], test_case["text"]))
		var runner: SimulationRunner = SimulationRunner.new(SEED)
		_runners.append(runner)
		var modules: GameModules = GameModules.register(runner, _terrain, [], null, null, null, setup)
		if test_case["expect"].is_empty():
			assert_true(setup.result.ok, "%s: %s" % [label, setup.result.message])
			assert_true(modules.result.ok, "%s: o jogo monta: %s" % [label, modules.result.message])
			continue
		assert_eq(setup.result.code, CharacterSetup.CODE_INVALID, label)
		for fragment: String in test_case["expect"]:
			assert_string_contains(setup.result.message, fragment, label)
		assert_eq(modules.result.code, CharacterSetup.CODE_INVALID, "%s: o jogo não monta com o personagem inválido." % label)
		assert_null(modules.character, "%s: nenhum módulo ficou montado." % label)
		assert_true(runner.register_module(GameModules.CHARACTER_NAME, CharacterModule.new(_terrain)).ok, "%s: o nome `character` segue livre no mundo (a falha vem antes de registrar)." % label)


func test_the_game_registered_without_the_character_setup_keeps_refusing_as_before() -> void:
	var rig: Rig = _mount(null, _economy())
	var actor: int = rig.actors[0]
	var skill: SkillUseResult = rig.character.request_use_skill(actor, SKILL, 0)
	assert_eq(skill.result.code, CharacterModule.CODE_INVALID_VALUE)
	assert_string_contains(skill.result.message, "habilidades indisponíveis")
	var item: ItemCreateResult = rig.character.request_create_item(actor, SWORD, 60)
	assert_eq([item.result.code, item.item_id], [CharacterModule.CODE_INVALID_VALUE, IdGenerator.NO_ID])
	assert_string_contains(item.result.message, "itens indisponíveis")
	assert_eq(rig.character.peek_inventory(actor).result.code, CharacterModule.CODE_INVALID_VALUE, "Sem o catálogo de itens a consulta recusa.")


func test_the_game_app_boot_gives_the_real_game_the_catalogs_and_the_player_capacity() -> void:
	var host: SimulationHostNode = SimulationHostNode.new()
	var app: GameAppNode = GameAppNode.new()
	_nodes.append(host)
	_nodes.append(app)
	app.bind_host(host)
	app.start_default_game(host)
	_runners.append(host.runner)
	assert_not_null(host.npc, "É o jogo de verdade: com o terreno e os NPCs.")
	var spawned: SpawnResult = host.character.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	var kit_items: int = host.character.peek_inventory(spawned.actor_id).items.size()
	assert_true(host.character.request_use_skill(spawned.actor_id, SKILL, 0).result.ok, "O jogo real aceita o uso de habilidade.")
	assert_true(host.character.request_create_item(spawned.actor_id, SWORD, 60).result.ok, "O jogo real cria a espada.")
	var query: CharacterInventoryQuery = host.character.peek_inventory(spawned.actor_id)
	assert_eq([query.result.ok, query.items.size(), query.capacity], [true, kit_items + 1, _player_kind(_economy()).weight_capacity], "O inventário do jogo real tem o kit inicial (LW-149b: `kit_items`, derivado do nascimento) mais a espada e a capacidade do tipo `player`.")


## Pasta temporária com cópias dos arquivos de `data/character`; `text` é o texto novo de `file_name` (nulo: o arquivo não existe na cópia).
func _character_dir_with(file_name: String, text: Variant) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw147")
	_temp_dirs.append(dir)
	var files: Dictionary[String, String] = {}
	for entry: String in DirAccess.get_files_at(CharacterSetup.DEFAULT_DIR):
		if entry.ends_with(".json") and entry != file_name:
			files[entry] = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(entry))
	if text != null:
		files[file_name] = str(text)
	for entry: String in files:
		var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(entry), FileAccess.WRITE)
		file.store_string(files[entry])
		file.close()
	return dir.get_current_dir()
