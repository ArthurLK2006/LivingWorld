extends GutTest
## LW-148 T5b1 (docs/modules/app.md, A7, segundo formato de adaptador; docs/modules/economy.md, 18.11; docs/modules/character.md, E10): o `ForgeDeliveryAdapter` cumpre os QUATRO métodos da porta chamando, SEM regra de jogo, os comandos públicos do `character` REAL (dados reais, jogo montado como o do app: `CraftGame`). Aqui: cada método sozinho (sucesso, recusa repassada como veio, o `item_id` da instância criada, o `undo_deliver` que apaga SÓ ela, o `record_use` que registra UM uso), o espião (`SpyCharacter`) que prova UM comando do `character` por chamada, com o `owner_id` como `actor_id`, e nenhum outro (A7), a falha fechada sem personagem ou com resposta nula (com a EXCEÇÃO do `deliver`, que REPASSA o nulo à economia como falha de integridade, 18.11, provada ponta a ponta com a economia REAL), a ligação pelo `GameModules.register` e a leitura dos dados da forja pelos dois setups (erro de dado = o jogo não sobe). O ciclo inteiro com a economia está em `tests/integration/test_craft_cycle.gd`.

const OWNER_UNKNOWN: int = 987654
const NO_SUCH_ITEM: String = "item_nothing"
## Peso que NÃO cabe: o jogador carrega até 60 e a espada pesa 4.
const HUGE_WEIGHT: int = 1000
## O metal que sobra na mochila depois de gastar 2 dos 4 (peso 5 por unidade).
const WEIGHT_AFTER: int = 10
## O `weight_capacity` do tipo `player` em `owner_kinds.json` (a do jogo real).
const PLAYER_CAPACITY: int = 60
## Um `item_id` que nenhuma instância tem.
const NO_SUCH_INSTANCE: int = 123456789
const FORGE_SUBJECT: String = "fabricação"
const FORGEABLE_SUBJECT: String = "bens forjáveis"

var _games: Array[CraftGame] = []
var _dirs: Array[String] = []
var _runners: Array[SimulationRunner] = []


## O `character` com todos os quatro comandos devolvendo NULO (um erro de execução dentro dele devolveria isso): `can_deliver`, `undo_deliver` e `record_use` nunca deixam o nulo passar (falha); o `deliver` o REPASSA como nulo (a economia o lê como falha de integridade, 18.11).
class SilentCharacter:
	extends CharacterModule

	func _init() -> void:
		super(null)

	func peek_can_create_forged_item(_actor_id: int, _item_def_id: String, _goods_weight_after: int) -> Result:
		return null

	func request_create_forged_item(_actor_id: int, _item_def_id: String) -> ForgedItemResult:
		return null

	func request_retract_forged_item(_actor_id: int, _item_id: int) -> Result:
		return null

	func request_record_forging_use(_actor_id: int, _item_def_id: String) -> Result:
		return null


## O `character` cujo `request_create_forged_item` devolve um resultado SEM o `Result` (campo nulo).
class HollowCharacter:
	extends CharacterModule

	func _init() -> void:
		super(null)

	func request_create_forged_item(_actor_id: int, _item_def_id: String) -> ForgedItemResult:
		return ForgedItemResult.new(null)


## O `character` do jogo (o REAL, por dentro) cujo `request_create_forged_item` CRIA o item forjado DE VERDADE e DEPOIS devolve NULO: é o defeito que a revisão da C5-T4 achou (um erro de execução depois de a instância existir também devolve nulo). Os outros comandos delegam como vieram.
class NullAfterCreateCharacter:
	extends CharacterModule

	var real: CharacterModule

	func _init(real_module: CharacterModule) -> void:
		super(null)
		real = real_module

	func peek_can_create_forged_item(actor_id: int, item_def_id: String, goods_weight_after: int) -> Result:
		return real.peek_can_create_forged_item(actor_id, item_def_id, goods_weight_after)

	func request_create_forged_item(actor_id: int, item_def_id: String) -> ForgedItemResult:
		real.request_create_forged_item(actor_id, item_def_id)
		return null

	func request_retract_forged_item(actor_id: int, item_id: int) -> Result:
		return real.request_retract_forged_item(actor_id, item_id)

	func request_record_forging_use(actor_id: int, item_def_id: String) -> Result:
		return real.request_record_forging_use(actor_id, item_def_id)


## O `character` REAL (dados reais) que ANOTA cada comando chamado de FORA (o nome, o `actor_id` e os outros argumentos, na ordem) e delega ao comando de verdade: prova que cada método do adaptador chama UM comando, uma vez, com o `owner_id` como `actor_id`, e nenhum outro (A7). Uma chamada de DENTRO do próprio `character` (o `request_record_forging_use` chama o `request_use_skill`) não conta: só vale a mais externa.
class SpyCharacter:
	extends CharacterModule

	var calls: Array = []
	var spawned_id: int = IdGenerator.NO_ID
	var _depth: int = 0

	func _init(terrain: TerrainData, loaded: CharacterSetup, capacity: int) -> void:
		super(terrain, loaded.skills, loaded.items, capacity, null, null, loaded.forge.recipes, loaded.forge.tiers)

	func _note(entry: Array) -> void:
		if _depth == 0:
			calls.append(entry)
		_depth += 1

	func peek_can_create_forged_item(actor_id: int, item_def_id: String, goods_weight_after: int) -> Result:
		_note(["peek_can_create_forged_item", actor_id, item_def_id, goods_weight_after])
		var answer: Result = super(actor_id, item_def_id, goods_weight_after)
		_depth -= 1
		return answer

	func request_create_forged_item(actor_id: int, item_def_id: String) -> ForgedItemResult:
		_note(["request_create_forged_item", actor_id, item_def_id])
		var answer: ForgedItemResult = super(actor_id, item_def_id)
		_depth -= 1
		return answer

	func request_retract_forged_item(actor_id: int, item_id: int) -> Result:
		_note(["request_retract_forged_item", actor_id, item_id])
		var answer: Result = super(actor_id, item_id)
		_depth -= 1
		return answer

	func request_record_forging_use(actor_id: int, item_def_id: String) -> Result:
		_note(["request_record_forging_use", actor_id, item_def_id])
		var answer: Result = super(actor_id, item_def_id)
		_depth -= 1
		return answer

	## Os outros comandos que o adaptador poderia chamar por engano: também anotados (o adaptador não pode usar nenhum).
	func request_use_skill(actor_id: int, skill_id: String, difficulty: int) -> SkillUseResult:
		_note(["request_use_skill", actor_id, skill_id, difficulty])
		var answer: SkillUseResult = super(actor_id, skill_id, difficulty)
		_depth -= 1
		return answer

	func request_create_item(actor_id: int, def_id: String, quality: int) -> ItemCreateResult:
		_note(["request_create_item", actor_id, def_id, quality])
		var answer: ItemCreateResult = super(actor_id, def_id, quality)
		_depth -= 1
		return answer

	func peek_inventory(actor_id: int) -> CharacterInventoryQuery:
		_note(["peek_inventory", actor_id])
		var answer: CharacterInventoryQuery = super(actor_id)
		_depth -= 1
		return answer

	func peek_craft_plan(actor_id: int, recipe_id: String) -> CraftPlanQuery:
		_note(["peek_craft_plan", actor_id, recipe_id])
		var answer: CraftPlanQuery = super(actor_id, recipe_id)
		_depth -= 1
		return answer


func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()
	for game: CraftGame in _games:
		game.release()
	_games.clear()
	for dir_path: String in _dirs:
		for file_name: String in DirAccess.get_files_at(dir_path):
			DirAccess.remove_absolute(dir_path.path_join(file_name))
		DirAccess.remove_absolute(dir_path)
	_dirs.clear()


func _game() -> CraftGame:
	var game: CraftGame = CraftGame.mount()
	_games.append(game)
	assert_eq(game.problems, [] as Array[String], "o jogo real da forja montou")
	return game


## O `character` espião (dados reais, a capacidade do jogador) registrado num mundo iniciado, com o jogador nascido (`spawned_id`) e a lista de chamadas vazia.
func _spy() -> SpyCharacter:
	var loaded: CharacterSetup = CharacterSetup.from_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(CraftGame.WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	var spy: SpyCharacter = SpyCharacter.new(terrain.terrain, loaded, PLAYER_CAPACITY)
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(runner)
	assert_true(runner.register_module(GameModules.CHARACTER_NAME, spy).ok)
	runner.start_new_game()
	var spawned: SpawnResult = spy.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	spy.spawned_id = spawned.actor_id
	spy.calls.clear()
	return spy


## Copia os `.json` de `source` para uma pasta de `user://`, sem os de `skip` e com os de `overrides` (nome -> texto) no lugar; devolve a pasta (apagada no fim do teste).
func _copy_data(source: String, tag: String, skip: Array[String], overrides: Dictionary) -> String:
	var target: String = "user://lw148_t5b1_%s" % tag
	DirAccess.make_dir_recursive_absolute(target)
	_dirs.append(target)
	for file_name: String in DirAccess.get_files_at(source):
		if file_name.ends_with(".json") and not skip.has(file_name) and not overrides.has(file_name):
			DirAccess.copy_absolute(source.path_join(file_name), target.path_join(file_name))
	for file_name: String in overrides:
		var handle: FileAccess = FileAccess.open(target.path_join(file_name), FileAccess.WRITE)
		handle.store_string(String(overrides[file_name]))
		handle.close()
	return target


func test_can_deliver_only_checks_and_repasses_every_refusal_as_it_came() -> void:
	var game: CraftGame = _game()
	var adapter: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(game.character())
	var hash_before: String = game.runner().world.state_hash()
	var checked: Result = adapter.can_deliver(game.player, CraftGame.ITEM, WEIGHT_AFTER)
	assert_not_null(checked, "nunca nulo")
	assert_true(checked.ok, checked.message if checked != null else "")
	assert_eq(game.runner().world.state_hash(), hash_before, "só confere: nenhum byte do mundo muda")
	for refusal: Array in [[game.player, CraftGame.ITEM, HUGE_WEIGHT], [OWNER_UNKNOWN, CraftGame.ITEM, WEIGHT_AFTER], [game.player, NO_SUCH_ITEM, WEIGHT_AFTER]]:
		var mine: Result = adapter.can_deliver(refusal[0], refusal[1], refusal[2])
		var theirs: Result = game.character().peek_can_create_forged_item(refusal[0], refusal[1], refusal[2])
		assert_false(theirs.ok, "o character recusa (%s)" % str(refusal))
		assert_eq([mine.ok, mine.code, mine.message], [theirs.ok, theirs.code, theirs.message], "a recusa do character passa SEM ser reescrita (%s)" % str(refusal))


func test_deliver_creates_exactly_the_instance_it_returns_and_registers_no_use() -> void:
	var game: CraftGame = _game()
	var adapter: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(game.character())
	var made: ForgeDeliveryPort.DeliverResult = adapter.deliver(game.player, CraftGame.ITEM)
	assert_not_null(made, "nunca nulo")
	assert_true(made.result.ok, made.result.message)
	assert_ne(made.item_id, IdGenerator.NO_ID, "devolve o item_id da instância criada")
	var swords: Array[ItemView] = game.swords()
	assert_eq(swords.size(), 1, "UMA instância na mochila do character")
	assert_eq(swords[0].item_id, made.item_id, "e é a que o deliver devolveu")
	assert_eq([swords[0].quality, swords[0].quality_tier], [CraftGame.QUALITY, CraftGame.QUALITY_TIER], "qualidade 30 (Comum, Aprendiz)")
	assert_eq(game.skill(), game.expected_skill(0), "o deliver NÃO registra uso de forging (é o record_use, depois da destruição)")
	var theirs: Result = game.character().request_create_forged_item(game.player, NO_SUCH_ITEM).result
	var refused: ForgeDeliveryPort.DeliverResult = adapter.deliver(game.player, NO_SUCH_ITEM)
	assert_false(refused.result.ok, "item sem receita: recusa do character")
	assert_eq([refused.result.code, refused.result.message], [theirs.code, theirs.message], "a recusa do character passa SEM ser reescrita (código e mensagem)")
	assert_eq(refused.item_id, IdGenerator.NO_ID, "na recusa ninguém criou nada")
	assert_eq(game.item_ids(), [made.item_id] as Array[int], "e a recusa não criou instância")


func test_undo_deliver_erases_only_the_instance_it_is_given() -> void:
	var game: CraftGame = _game()
	var adapter: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(game.character())
	var first: ForgeDeliveryPort.DeliverResult = adapter.deliver(game.player, CraftGame.ITEM)
	var second: ForgeDeliveryPort.DeliverResult = adapter.deliver(game.player, CraftGame.ITEM)
	assert_true(first.result.ok and second.result.ok, "duas instâncias, para provar QUAL é apagada")
	var theirs: Result = game.character().request_retract_forged_item(game.player, first.item_id)
	var older: Result = adapter.undo_deliver(game.player, first.item_id)
	assert_false(older.ok, "a mais antiga não é a recém-criada: o character recusa")
	assert_eq([older.code, older.message], [theirs.code, theirs.message], "a recusa passa como veio")
	assert_eq(game.item_ids(), [first.item_id, second.item_id] as Array[int], "recusa não apaga nada")
	var undone: Result = adapter.undo_deliver(game.player, second.item_id)
	assert_not_null(undone, "nunca nulo")
	assert_true(undone.ok, undone.message if undone != null else "")
	assert_eq(game.item_ids(), [first.item_id] as Array[int], "apaga SÓ a instância dada; a outra continua")


func test_record_use_registers_exactly_one_use_per_call_with_the_recipe_difficulty() -> void:
	var game: CraftGame = _game()
	var adapter: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(game.character())
	assert_ne(game.expected_skill(1), game.expected_skill(0), "um uso da espada rende pontos (a conta à mão)")
	var first: Result = adapter.record_use(game.player, CraftGame.ITEM)
	assert_not_null(first, "nunca nulo")
	assert_true(first.ok, first.message if first != null else "")
	assert_eq(game.skill(), game.expected_skill(1), "UM uso, com a dificuldade da receita")
	assert_true(adapter.record_use(game.player, CraftGame.ITEM).ok)
	assert_eq(game.skill(), game.expected_skill(2), "cada chamada, um uso")
	var theirs: Result = game.character().request_record_forging_use(game.player, NO_SUCH_ITEM)
	var refused: Result = adapter.record_use(game.player, NO_SUCH_ITEM)
	assert_false(refused.ok, "item sem receita")
	assert_eq([refused.code, refused.message], [theirs.code, theirs.message], "recusa repassada como veio")
	assert_eq(game.skill(), game.expected_skill(2), "e a recusa não registrou uso")
	assert_eq(game.item_ids(), [] as Array[int], "o record_use não cria instância")


func test_each_method_calls_exactly_one_character_command_once_with_the_owner_as_actor_and_nothing_else() -> void:
	var spy: SpyCharacter = _spy()
	var actor: int = spy.spawned_id
	var adapter: ForgeDeliveryAdapter = ForgeDeliveryAdapter.new(spy)
	assert_eq(spy.calls, [], "o adaptador não chama nada sem pedido")
	assert_true(adapter.can_deliver(actor, CraftGame.ITEM, WEIGHT_AFTER).ok)
	assert_eq(spy.calls, [["peek_can_create_forged_item", actor, CraftGame.ITEM, WEIGHT_AFTER]], "can_deliver: UM comando, UMA vez, com o owner_id como actor_id e os argumentos como vieram")
	spy.calls.clear()
	var made: ForgeDeliveryPort.DeliverResult = adapter.deliver(actor, CraftGame.ITEM)
	assert_true(made.result.ok, made.result.message)
	assert_eq(spy.calls, [["request_create_forged_item", actor, CraftGame.ITEM]], "deliver: só o request_create_forged_item (NÃO pré-confere pelo peek)")
	spy.calls.clear()
	assert_true(adapter.undo_deliver(actor, made.item_id).ok)
	assert_eq(spy.calls, [["request_retract_forged_item", actor, made.item_id]], "undo_deliver: só o request_retract_forged_item, com o item_id recebido")
	spy.calls.clear()
	assert_true(adapter.record_use(actor, CraftGame.ITEM).ok)
	assert_eq(spy.calls, [["request_record_forging_use", actor, CraftGame.ITEM]], "record_use: só o request_record_forging_use (o request_use_skill que ele dispara é de dentro do character)")
	spy.calls.clear()
	assert_false(adapter.can_deliver(OWNER_UNKNOWN, CraftGame.ITEM, WEIGHT_AFTER).ok, "dono desconhecido")
	assert_eq(spy.calls, [["peek_can_create_forged_item", OWNER_UNKNOWN, CraftGame.ITEM, WEIGHT_AFTER]], "a recusa do can_deliver volta como a falha do método e NÃO chega ao request_create_forged_item")
	spy.calls.clear()
	assert_false(adapter.deliver(actor, NO_SUCH_ITEM).result.ok, "item sem receita")
	assert_eq(spy.calls, [["request_create_forged_item", actor, NO_SUCH_ITEM]], "a recusa do deliver não chama outro comando")
	spy.calls.clear()
	assert_false(adapter.undo_deliver(actor, NO_SUCH_INSTANCE).ok, "instância que não existe")
	assert_eq(spy.calls, [["request_retract_forged_item", actor, NO_SUCH_INSTANCE]], "a recusa do undo_deliver não chama outro comando")
	spy.calls.clear()
	assert_false(adapter.record_use(actor, NO_SUCH_ITEM).ok, "item sem receita")
	assert_eq(spy.calls, [["request_record_forging_use", actor, NO_SUCH_ITEM]], "a recusa do record_use não chama outro comando")


func test_without_a_character_every_method_fails_and_a_null_answer_fails_the_three_others_but_the_deliver_passes_it_through() -> void:
	var adapters: Array[ForgeDeliveryAdapter] = [ForgeDeliveryAdapter.new(null), ForgeDeliveryAdapter.new(SilentCharacter.new()), ForgeDeliveryAdapter.new(HollowCharacter.new())]
	var codes: Array[String] = [ForgeDeliveryAdapter.CODE_NO_CHARACTER, ForgeDeliveryAdapter.CODE_NO_ANSWER, ForgeDeliveryAdapter.CODE_NO_ANSWER]
	for index: int in adapters.size():
		var adapter: ForgeDeliveryAdapter = adapters[index]
		var label: String = ["sem personagem", "character que devolve nulo", "resultado sem Result"][index]
		var made: ForgeDeliveryPort.DeliverResult = adapter.deliver(1, CraftGame.ITEM)
		if index == 1:
			assert_null(made, "deliver REPASSA o nulo do character: a economia o lê como falha de integridade (18.11): %s" % label)
		else:
			assert_not_null(made, "deliver devolve o resultado: %s" % label)
			assert_eq(made.item_id, IdGenerator.NO_ID, "ninguém criou nada: %s" % label)
			if index == 2:
				assert_null(made.result, "deliver REPASSA o resultado sem Result: a economia o lê como falha de integridade (18.11): %s" % label)
			else:
				assert_false(made.result.ok, "deliver falha: %s" % label)
				assert_eq(made.result.code, codes[index], "deliver, o código: %s" % label)
		if index == 2:
			continue
		var results: Array[Result] = [adapter.can_deliver(1, CraftGame.ITEM, 0), adapter.undo_deliver(1, 7), adapter.record_use(1, CraftGame.ITEM)]
		for result: Result in results:
			assert_not_null(result, "nunca nulo: %s" % label)
			assert_false(result.ok, "falha fechada: %s" % label)
			assert_eq(result.code, codes[index], "o código: %s" % label)


## O defeito que a revisão da C5-T4 achou no mesmo padrão do `take` (18.11), pela porta REAL e pela economia REAL: o `character` CRIA o item (a instância existe, o material ainda está inteiro) e DEPOIS devolve nulo. O nulo chega à economia, que o lê como FALHA DE INTEGRIDADE; transformado em falha comum (o adaptador antigo) ela creria que nada foi criado, o jogador ficaria com o item DE GRAÇA e o jogo salvaria a corrupção.
func test_a_null_deliver_after_the_item_was_created_is_an_integrity_fault_with_the_material_kept_through_the_real_economy() -> void:
	var game: CraftGame = _game()
	game.economy().set_forge_delivery_port(ForgeDeliveryAdapter.new(NullAfterCreateCharacter.new(game.character())))
	assert_true(game.start().result.ok, "a sessão partiu")
	game.wait(CraftGame.MINUTES)
	var metal_before: int = game.held()
	assert_eq(metal_before, CraftGame.HELD, "o material está inteiro antes de terminar")
	var market: int = game.economy().peek_market_of(CraftGame.SETTLEMENT).market_id
	var balance_before: int = game.economy().peek_balance(game.player).balance
	var done: ActivityReplies.CraftResult = game.finish()
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq([done.result.ok, done.result.code], [false, EconomyCodes.INTEGRITY_FAULT], "o nulo do deliver chega à economia: ela não sabe se o item foi criado")
	assert_eq(game.held(), metal_before, "o material NÃO foi destruído: o estoque igual ao de antes")
	assert_eq(game.forged_total(), 0, "e nada foi registrado como forjado")
	assert_eq(game.swords().size(), 1, "a instância foi realmente criada (é o defeito que o teste simula)")
	assert_string_contains(game.economy().peek_integrity_fault(), "o deliver da porta devolveu nulo")
	assert_false(game.economy().validate().is_empty(), "o validate() acusa a falha (é por ele que a trava de salvar enxerga)")
	assert_eq(game.start().result.code, EconomyCodes.INTEGRITY_FAULT, "enquanto a falha existir, nenhuma fabricação nova")
	assert_eq(game.finish().result.code, EconomyCodes.INTEGRITY_FAULT, "e nenhuma conclusão repetida: a entrega não se repete")
	assert_eq(game.swords().size(), 1, "a recusa não criou outra instância")
	var sold: SaleReplies.SellResult = game.economy().request_sell_item(market, game.player, game.item_ids()[0])
	assert_eq(sold.result.code, EconomyCodes.INTEGRITY_FAULT, "enquanto a falha existir, nenhuma venda")
	assert_eq(game.economy().peek_balance(game.player).balance, balance_before, "e as recusas não mudam dinheiro nenhum")
	assert_eq(game.held(), metal_before, "nem material")


func test_register_creates_the_adapter_after_character_and_economy_and_a_failed_registration_creates_none() -> void:
	var game: CraftGame = _game()
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	var modules: GameModules = GameModules.register(runner, game.terrain, [], null, game.economy_setup, game.world_setup, game.character_setup)
	assert_true(modules.result.ok, modules.result.message)
	assert_not_null(modules.forge_delivery_adapter, "o register cria o adaptador da forja")
	assert_not_null(modules.gather_skill_adapter, "e o da coleta continua")
	runner.finish()
	var no_terrain: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	var failed: GameModules = GameModules.register(no_terrain, null)
	assert_false(failed.result.ok, "sem terreno o jogo não monta")
	assert_null(failed.forge_delivery_adapter, "e nenhum adaptador da forja é criado")
	no_terrain.finish()
	var broken: CharacterSetup = CharacterSetup.new()
	broken.result = Result.failure(CharacterSetup.CODE_INVALID, "setup quebrado de propósito")
	var stopped_runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	var stopped: GameModules = GameModules.register(stopped_runner, game.terrain, [], null, game.economy_setup, game.world_setup, broken)
	assert_false(stopped.result.ok, "setup do character de falha: o jogo não sobe")
	assert_null(stopped.forge_delivery_adapter, "e nenhum adaptador da forja é criado")
	stopped_runner.finish()


func test_the_setups_read_the_forge_files_into_the_game_definitions() -> void:
	var character_setup: CharacterSetup = CharacterSetup.from_dir()
	assert_true(character_setup.result.ok, character_setup.result.message)
	assert_not_null(character_setup.forge, "o CharacterSetup guarda o par da forja")
	var recipe_ids: Array[String] = []
	for recipe: ForgeRecipeDef in character_setup.forge.recipes.recipes:
		recipe_ids.append(recipe.id)
	assert_true(recipe_ids.has(CraftGame.RECIPE), "a receita da espada veio do forge_recipes.json")
	assert_eq(character_setup.forge.tiers.tiers.size(), 3, "os três patamares de forge_tiers.json")
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	var forgeable: Array[String] = []
	for entry: ForgeableGoodDef in economy_setup.definitions.forgeable_goods:
		forgeable.append("%s/%s" % [entry.owner_kind_id, entry.good_id])
	assert_eq(forgeable, ["player/metal", "player/ore", "player/iron_ore", "player/iron_bar", "player/steel_bar"] as Array[String], "forgeable_goods.json: o metal e o minério do jogador (a fundição do bronze), o minério e a barra de ferro (a do ferro, S5b) e a barra de aço (a do aço, S6) entraram nas definições")


func test_a_forge_data_error_makes_the_setup_fail_and_the_game_does_not_start() -> void:
	var tiers_missing: String = _copy_data(CharacterSetup.DEFAULT_DIR, "character", ["forge_tiers.json"] as Array[String], {})
	var no_pair: CharacterSetup = CharacterSetup.from_dir(tiers_missing)
	assert_false(no_pair.result.ok, "receitas sem patamares: o par é inválido")
	assert_eq(no_pair.result.code, CharacterSetup.CODE_INVALID)
	assert_true(no_pair.result.message.contains(FORGE_SUBJECT), "a mensagem diz o assunto: %s" % no_pair.result.message)
	var bad_good: String = '[{"id": "forge_nothing__player", "good_id": "no_such_good", "owner_kind_id": "player"}]'
	var bad_economy: String = _copy_data(EconomySetup.DEFAULT_DIR, "economy", [] as Array[String], {"forgeable_goods.json": bad_good})
	var no_good: EconomySetup = EconomySetup.from_dir(bad_economy, true)
	assert_false(no_good.result.ok, "bem forjável que não existe: dado inválido")
	assert_eq(no_good.result.code, EconomySetup.CODE_INVALID)
	assert_true(no_good.result.message.contains(FORGEABLE_SUBJECT), "a mensagem diz o assunto: %s" % no_good.result.message)
	var game: CraftGame = _game()
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	var stopped: GameModules = GameModules.register(runner, game.terrain, [], null, no_good, game.world_setup, game.character_setup)
	assert_false(stopped.result.ok, "setup da economia de falha: o jogo não sobe")
	runner.finish()
	var without_files: String = _copy_data(CharacterSetup.DEFAULT_DIR, "character_none", ["forge_tiers.json", "forge_recipes.json"] as Array[String], {})
	var plain: CharacterSetup = CharacterSetup.from_dir(without_files)
	assert_true(plain.result.ok, "nenhum dos dois arquivos: o jogo segue sem fabricação")
	assert_eq(plain.forge.recipes.recipes.size(), 0, "sem receitas")
