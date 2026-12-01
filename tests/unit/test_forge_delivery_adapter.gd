extends GutTest
## LW-148 T5b1 (docs/modules/app.md, A7, segundo formato de adaptador; docs/modules/economy.md, 18.11; docs/modules/character.md, E10): o `ForgeDeliveryAdapter` cumpre os QUATRO métodos da porta chamando, SEM regra de jogo, os comandos públicos do `character` REAL (dados reais, jogo montado como o do app: `CraftGame`). Aqui: cada método sozinho (sucesso, recusa repassada como veio, o `item_id` da instância criada, o `undo_deliver` que apaga SÓ ela, o `record_use` que registra UM uso), a falha fechada sem personagem ou com resposta nula, a ligação pelo `GameModules.register` e a leitura dos dados da forja pelos dois setups (erro de dado = o jogo não sobe). O ciclo inteiro com a economia está em `tests/integration/test_craft_cycle.gd`.

const OWNER_UNKNOWN: int = 987654
const NO_SUCH_ITEM: String = "item_nothing"
## Peso que NÃO cabe: o jogador carrega até 60 e a espada pesa 4.
const HUGE_WEIGHT: int = 1000
## O metal que sobra na mochila depois de gastar 3 dos 6 (peso 5 por unidade).
const WEIGHT_AFTER: int = 15
const FORGE_SUBJECT: String = "fabricação"
const FORGEABLE_SUBJECT: String = "bens forjáveis"

var _games: Array[CraftGame] = []
var _dirs: Array[String] = []


## O `character` com todos os quatro comandos devolvendo NULO (um erro de execução dentro dele devolveria isso): o adaptador nunca pode deixar o nulo passar.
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


func after_each() -> void:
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
	var refused: ForgeDeliveryPort.DeliverResult = adapter.deliver(game.player, NO_SUCH_ITEM)
	assert_false(refused.result.ok, "item sem receita: recusa do character")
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


func test_without_a_character_or_with_a_null_answer_every_method_fails_never_null() -> void:
	var adapters: Array[ForgeDeliveryAdapter] = [ForgeDeliveryAdapter.new(null), ForgeDeliveryAdapter.new(SilentCharacter.new()), ForgeDeliveryAdapter.new(HollowCharacter.new())]
	var codes: Array[String] = [ForgeDeliveryAdapter.CODE_NO_CHARACTER, ForgeDeliveryAdapter.CODE_NO_ANSWER, ForgeDeliveryAdapter.CODE_NO_ANSWER]
	for index: int in adapters.size():
		var adapter: ForgeDeliveryAdapter = adapters[index]
		var label: String = ["sem personagem", "character que devolve nulo", "resultado sem Result"][index]
		var made: ForgeDeliveryPort.DeliverResult = adapter.deliver(1, CraftGame.ITEM)
		assert_not_null(made, "deliver nunca nulo: %s" % label)
		assert_false(made.result.ok, "deliver falha: %s" % label)
		assert_eq(made.result.code, codes[index], "deliver, o código: %s" % label)
		assert_eq(made.item_id, IdGenerator.NO_ID, "ninguém criou nada: %s" % label)
		if index == 2:
			continue
		var results: Array[Result] = [adapter.can_deliver(1, CraftGame.ITEM, 0), adapter.undo_deliver(1, 7), adapter.record_use(1, CraftGame.ITEM)]
		for result: Result in results:
			assert_not_null(result, "nunca nulo: %s" % label)
			assert_false(result.ok, "falha fechada: %s" % label)
			assert_eq(result.code, codes[index], "o código: %s" % label)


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
	assert_eq(forgeable, ["player/metal"] as Array[String], "forgeable_goods.json: o metal do jogador entrou nas definições")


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
