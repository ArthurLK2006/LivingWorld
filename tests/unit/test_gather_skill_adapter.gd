extends GutTest
## LW-160d1 (docs/modules/economy.md, 18.10; docs/modules/app.md, A7; DEC-246): o `GatherSkillAdapter` do `app` liga o `GoodsGathered` da economia ao `CharacterModule.request_use_skill` sem que um cite o outro. Aqui: UM uso por evento (no ator `owner_id`, com a dificuldade do evento), nada sem evento, dois eventos e dois usos, evento de OUTRA classe com o mesmo nome de tipo (ignorado), ator desconhecido e módulo sem catálogo (a recusa do `character` é ignorada e nada quebra), o adaptador que ninguém guarda (a assinatura o segura), `release()`, e a ligação no `GameModules.register` com uma coleta de VERDADE no jogo montado (os pontos de `gathering` sobem uma vez; sem coleta, nada muda).
## As contas esperadas vêm da `SkillRule` (testada em `test_skill_rule.gd`): aqui se confere a LIGAÇÃO. Dados REAIS: `data/character` (a `gathering` é a quinta habilidade) e `data/economy`.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1601
const START_MINUTE: int = 1000
const SKILL: String = "gathering"
const NODE: String = ResourceRig.WOOD
const GOOD: String = "wood"
const SETTLEMENT_A: String = "test_settlement_a"
const GOODS_GATHERED_TYPE: String = "GoodsGathered"
const OTHER_TYPE: String = "GoodsForged"
## Números DIFERENTES entre si, para o teste distinguir de onde o adaptador tira cada um (dificuldade do evento, quantidade, ator).
const DIFFICULTY: int = 5
const OTHER_DIFFICULTY: int = 2
const QUANTITY: int = 3
const UNKNOWN_ACTOR: int = 987654
## Madeira (`resource_nodes.json`): 5 minutos e dificuldade 5.
const WOOD_MINUTES: int = 5
const WOOD_DIFFICULTY: int = 5
const IDLE_STEPS: int = 30
const FEW_STEPS: int = 5

var _terrain: TerrainData
var _settlements: Array[Settlement] = []
var _runners: Array[SimulationRunner] = []


## Um mundo só com o `character` (dois personagens) e, se `attach`, o adaptador ligado ao barramento dele.
class Rig:
	extends RefCounted

	var runner: SimulationRunner
	var character: CharacterModule
	var adapter: GatherSkillAdapter
	var actors: Array[int] = []


## O jogo montado pelo `GameModules.register`, como o `SimulationHost` o monta: o `GameModules` NÃO é guardado (o host só copia os módulos), então só a assinatura mantém o adaptador vivo.
class FullGame:
	extends RefCounted

	var runner: SimulationRunner
	var setup: CharacterSetup
	var definitions: EconomyDefinitions
	var character: CharacterModule
	var economy: EconomyModule
	var player: int = IdGenerator.NO_ID


## Um evento de OUTRA classe (não é um `GoodsGathered`) com os mesmos nomes de campo e o tipo que o chamador escolher: o adaptador só aceita a classe tipada.
class LookAlikeEvent:
	extends SimEvent

	var owner_id: int
	var difficulty: int

	func _init(actor_id: int, level: int, type_name: String) -> void:
		super(type_name)
		owner_id = actor_id
		difficulty = level


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_terrain = terrain.terrain
	var loaded: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(loaded.result.ok, loaded.result.message)
	_settlements = loaded.settlements


## Encerra os mundos (o barramento solta as assinaturas e, com elas, o adaptador).
func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()


func _setup() -> CharacterSetup:
	var setup: CharacterSetup = CharacterSetup.from_dir()
	assert_true(setup.result.ok, setup.result.message)
	return setup


func _def(setup: CharacterSetup) -> SkillDef:
	for def: SkillDef in setup.skills.skills:
		if def.id == SKILL:
			return def
	return null


## `setup` nulo: o `character` SEM catálogo de habilidades. `attach` falso: sem adaptador (o teste o liga).
func _mount(setup: CharacterSetup, attach: bool = true) -> Rig:
	var rig: Rig = Rig.new()
	rig.runner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(rig.runner)
	rig.character = CharacterModule.new(_terrain) if setup == null else CharacterModule.new(_terrain, setup.skills, setup.items)
	assert_true(rig.runner.register_module(GameModules.CHARACTER_NAME, rig.character).ok)
	rig.runner.start_new_game()
	for index: int in 2:
		var spawned: SpawnResult = rig.character.request_spawn()
		assert_true(spawned.result.ok, spawned.result.message)
		rig.actors.append(spawned.actor_id)
	if attach:
		rig.adapter = GatherSkillAdapter.new(rig.runner.world.context.events, rig.character)
	return rig


## O jogo real no minuto 1000 (dados reais, economia, `world`), o jogador nascido no `character`, com conta aberta na economia sob o MESMO id e uma ferramenta na mochila.
func _mount_full_game() -> FullGame:
	var game: FullGame = FullGame.new()
	game.setup = _setup()
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	game.definitions = economy_setup.definitions
	var world_setup: WorldSetup = WorldSetup.from_dir(WORLD_DIR, _settlements, true)
	assert_true(world_setup.result.ok, world_setup.result.message)
	game.runner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(game.runner)
	var modules: GameModules = GameModules.register(game.runner, _terrain, [], null, economy_setup, world_setup, game.setup)
	assert_true(modules.result.ok, modules.result.message)
	assert_not_null(modules.gather_skill_adapter, "o `register` liga o adaptador da coleta")
	game.character = modules.character
	game.economy = modules.economy
	game.runner.start_new_game()
	var spawned: SpawnResult = game.character.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	game.player = spawned.actor_id
	assert_true(game.economy.request_open_owner(game.player, ResourceRig.KIND_PLAYER).ok, "a conta do jogador na economia tem o MESMO id do ator")
	# O nó da madeira pede machado nível 1 (`tool_kind` e `min_tool_level`, S6b), não um bem exato: o bem é o desse tipo e desse nível.
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(game.definitions, NODE)
	var tool_good: String = node.tool_good_id
	for good: GoodDef in game.definitions.goods:
		if tool_good.is_empty() and good.tool_kind == node.tool_kind and good.tool_level == node.min_tool_level:
			tool_good = good.id
	var market_id: int = game.economy.peek_market_of(SETTLEMENT_A).market_id
	assert_true(game.economy.request_transfer_goods(market_id, game.player, tool_good, 1).ok, "a ferramenta vai para a mochila")
	return game


func _gathered(owner_id: int, difficulty: int) -> GoodsGathered:
	return GoodsGathered.new(owner_id, NODE, GOOD, QUANTITY, difficulty)


func _publish(rig: Rig, event: SimEvent) -> void:
	rig.runner.world.context.events.publish(event)


## Liga um adaptador e NÃO guarda a referência: só a assinatura o mantém vivo.
func _attach_and_forget(rig: Rig) -> void:
	GatherSkillAdapter.new(rig.runner.world.context.events, rig.character)


func _subscriptions(rig: Rig) -> int:
	var summary: Dictionary = rig.runner.world.context.events.debug_summary()
	var count: int = summary["subscriptions"]
	return count


## Nível e pontos de `gathering` do ator, pela consulta pública.
func _progress(rig: Rig, actor_id: int) -> Array:
	var query: SkillQuery = rig.character.peek_skill(actor_id, SKILL)
	assert_true(query.result.ok, query.result.message)
	return [query.level, query.points]


func _save_bytes(character: CharacterModule) -> String:
	return JSON.stringify(character.serialize(), "", true, true)


func _has_skills_key(character: CharacterModule) -> bool:
	return _save_bytes(character).contains("\"%s\"" % CharacterModule.KEY_SKILLS)


func test_one_gathered_event_makes_exactly_one_use_for_its_owner_with_its_difficulty() -> void:
	var setup: CharacterSetup = _setup()
	var rig: Rig = _mount(setup)
	var def: SkillDef = _def(setup)
	assert_not_null(def, "a habilidade `gathering` é a quinta linha de skills.json")
	var expected: SkillRule.Outcome = SkillRule.apply_use(def, 0, 0, DIFFICULTY)
	assert_ne(expected.points, SkillRule.apply_use(def, 0, 0, 0).points, "nos dados reais a dificuldade muda o ganho: o teste distingue a do evento de uma fixa")
	assert_ne(expected.points, SkillRule.apply_use(def, 0, 0, QUANTITY).points, "e a quantidade entregue não faz o papel da dificuldade")
	_publish(rig, _gathered(rig.actors[1], DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, rig.actors[1]), [expected.level, expected.points], "UM uso, com a dificuldade do evento, no ator `owner_id`")
	assert_eq(_progress(rig, rig.actors[0]), [0, 0], "o outro personagem não ganha nada")
	rig.runner.run_steps(FEW_STEPS)
	assert_eq(_progress(rig, rig.actors[1]), [expected.level, expected.points], "o mesmo evento não conta de novo nos passos seguintes")


func test_without_an_event_nothing_changes() -> void:
	var rig: Rig = _mount(_setup())
	var bytes: String = _save_bytes(rig.character)
	rig.runner.run_steps(FEW_STEPS)
	assert_eq(_progress(rig, rig.actors[0]), [0, 0], "sem evento, sem uso")
	assert_eq(_save_bytes(rig.character), bytes, "e o save do `character` é o mesmo")
	assert_false(_has_skills_key(rig.character), "sem uso, o save não tem a chave das habilidades")


func test_two_events_make_two_uses_each_with_its_own_difficulty() -> void:
	var setup: CharacterSetup = _setup()
	var rig: Rig = _mount(setup)
	var first: SkillRule.Outcome = SkillRule.apply_use(_def(setup), 0, 0, DIFFICULTY)
	var second: SkillRule.Outcome = SkillRule.apply_use(_def(setup), first.level, first.points, OTHER_DIFFICULTY)
	assert_ne([second.level, second.points], [first.level, first.points], "dois usos rendem mais que um")
	_publish(rig, _gathered(rig.actors[0], DIFFICULTY))
	_publish(rig, _gathered(rig.actors[0], OTHER_DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, rig.actors[0]), [second.level, second.points], "dois eventos, dois usos, cada um com a sua dificuldade")


func test_an_event_of_another_class_is_ignored_even_with_the_same_type_name_and_field_names() -> void:
	var setup: CharacterSetup = _setup()
	var rig: Rig = _mount(setup)
	var owner_id: int = rig.actors[0]
	_publish(rig, LookAlikeEvent.new(owner_id, DIFFICULTY, GOODS_GATHERED_TYPE))
	_publish(rig, LookAlikeEvent.new(owner_id, DIFFICULTY, OTHER_TYPE))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, owner_id), [0, 0], "nem a classe errada com o nome certo nem outro nome chamam o comando")
	var expected: SkillRule.Outcome = SkillRule.apply_use(_def(setup), 0, 0, DIFFICULTY)
	_publish(rig, _gathered(owner_id, DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, owner_id), [expected.level, expected.points], "o `GoodsGathered` de verdade ainda conta: o adaptador segue ouvindo")


func test_an_unknown_actor_or_a_module_without_catalog_is_refused_and_nothing_breaks() -> void:
	var rig: Rig = _mount(_setup())
	var bytes: String = _save_bytes(rig.character)
	_publish(rig, _gathered(UNKNOWN_ACTOR, DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_save_bytes(rig.character), bytes, "ator desconhecido: o `character` recusa e o estado não muda")
	assert_false(rig.character.peek_skill(UNKNOWN_ACTOR, SKILL).result.ok, "o ator segue desconhecido")
	var bare: Rig = _mount(null)
	var bare_bytes: String = _save_bytes(bare.character)
	_publish(bare, _gathered(bare.actors[0], DIFFICULTY))
	bare.runner.run_steps(1)
	assert_eq(_save_bytes(bare.character), bare_bytes, "módulo sem catálogo: o `character` recusa e o estado não muda")
	assert_false(bare.character.peek_skill(bare.actors[0], SKILL).result.ok, "e segue sem catálogo")


func test_release_cancels_the_subscription_and_a_second_release_does_nothing() -> void:
	var setup: CharacterSetup = _setup()
	var rig: Rig = _mount(setup)
	var owner_id: int = rig.actors[0]
	var expected: SkillRule.Outcome = SkillRule.apply_use(_def(setup), 0, 0, DIFFICULTY)
	_publish(rig, _gathered(owner_id, DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, owner_id), [expected.level, expected.points], "antes do `release`, o evento conta")
	var listening: int = _subscriptions(rig)
	rig.adapter.release()
	assert_eq(_subscriptions(rig), listening - 1, "o `release` cancela a assinatura do adaptador")
	_publish(rig, _gathered(owner_id, DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, owner_id), [expected.level, expected.points], "depois do `release`, o evento não chama mais o comando")
	rig.adapter.release()
	assert_eq(_subscriptions(rig), listening - 1, "um segundo `release` não faz nada")


func test_an_adapter_nobody_holds_keeps_listening_because_the_subscription_holds_it() -> void:
	var setup: CharacterSetup = _setup()
	var rig: Rig = _mount(setup, false)
	var before: int = _subscriptions(rig)
	_attach_and_forget(rig)
	assert_eq(_subscriptions(rig), before + 1, "uma assinatura nova")
	var expected: SkillRule.Outcome = SkillRule.apply_use(_def(setup), 0, 0, DIFFICULTY)
	_publish(rig, _gathered(rig.actors[0], DIFFICULTY))
	rig.runner.run_steps(1)
	assert_eq(_progress(rig, rig.actors[0]), [expected.level, expected.points], "sem ninguém segurando o adaptador, o evento ainda conta uma vez")


func test_a_real_gather_in_the_registered_game_raises_the_skill_exactly_once() -> void:
	var game: FullGame = _mount_full_game()
	var started: ActivityReplies.ActivityResult = game.economy.request_start_gather(game.player, NODE, ResourceRig.TIER)
	assert_true(started.result.ok, started.result.message)
	game.runner.run_steps(WOOD_MINUTES)
	var done: ActivityReplies.GatherResult = game.economy.request_finish_gather(game.player)
	assert_true(done.result.ok, done.result.message)
	assert_eq(done.difficulty, WOOD_DIFFICULTY, "a dificuldade do nó de madeira (resource_nodes.json)")
	game.runner.run_steps(1)
	var expected: SkillRule.Outcome = SkillRule.apply_use(_def(game.setup), 0, 0, done.difficulty)
	var skill: SkillQuery = game.character.peek_skill(game.player, SKILL)
	assert_true(skill.result.ok, skill.result.message)
	assert_eq([skill.level, skill.points], [expected.level, expected.points], "UMA coleta, UM uso, com a dificuldade do nó")
	assert_true(_has_skills_key(game.character), "e agora o save do `character` guarda a habilidade")
	game.runner.run_steps(IDLE_STEPS)
	var later: SkillQuery = game.character.peek_skill(game.player, SKILL)
	assert_eq([later.level, later.points], [expected.level, expected.points], "o evento não conta de novo depois")


func test_a_game_without_a_gather_never_touches_the_skill_and_the_save_stays_as_before() -> void:
	var game: FullGame = _mount_full_game()
	game.runner.run_steps(IDLE_STEPS)
	var skill: SkillQuery = game.character.peek_skill(game.player, SKILL)
	assert_true(skill.result.ok, skill.result.message)
	assert_eq([skill.level, skill.points], [0, 0], "sem coleta, a habilidade segue em 0 pontos")
	assert_false(_has_skills_key(game.character), "e o save do `character` não tem a chave das habilidades, como hoje")


func test_a_failed_registration_creates_no_adapter() -> void:
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(runner)
	var modules: GameModules = GameModules.register(runner, null)
	assert_false(modules.result.ok, "sem terreno o jogo não monta")
	assert_null(modules.gather_skill_adapter, "e nenhum adaptador é criado")
