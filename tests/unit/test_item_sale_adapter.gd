extends GutTest
## LW-148c C5-T4 (docs/modules/app.md, A7, terceiro formato de adaptador; docs/modules/economy.md, 18.12; docs/modules/character.md, E11): o `ItemSaleAdapter` cumpre os DOIS métodos da `ItemSalePort` chamando, SEM regra de jogo, os comandos do `character` REAL (dados reais): o `can_take` repassa o `peek_item_value` (o valor pela qualidade) e o `take` repassa o `request_transfer_item` com a causa `sale`, cada um UM comando por chamada, com a recusa do `character` voltando por código e mensagem. Sem personagem ou com resposta nula, falha (nunca nulo).
## E a FIAÇÃO: o `GameModules.register` cria o adaptador depois do `character` e da economia e o liga à economia (a porta volta ligada a cada `register`, que é como o load real refaz o mundo); o `EconomySetup` lê o `buyback_params.json` (dado inválido = o setup falha; ausente = o jogo sobe sem venda). Só `--headless`.

const TERRAIN_DIR: String = "res://tests/fixtures/world/terrain_ok"
const WORLD_DIR: String = "res://data/world"
const SEED: int = 1481
const START_MINUTE: int = 1000
const SETTLEMENT: String = "test_settlement_a"
const SWORD: String = "item_sword"
const ARMOR: String = "item_armor_light"
## O `market_id` é um número opaco para o `character`: nenhum ator tem este id.
const MARKET: int = 777
const NO_SUCH_ITEM: int = 999999
const NO_SUCH_ACTOR: int = 888888
## Os números dos dados reais: a espada vale 100 de base; Comum (30) 100%, Bem-feito (50) 200% e Excelente (80) 250%; a armadura leve vale 70.
const QUALITY_COMMON: int = 30
const QUALITY_WELL_MADE: int = 50
const QUALITY_EXCELLENT: int = 80
const VALUE_COMMON: int = 100
const VALUE_WELL_MADE: int = 200
const VALUE_EXCELLENT: int = 250
const VALUE_ARMOR: int = 70
const PAID_COMMON: int = 50
const PAID_WELL_MADE: int = 100
const SETUP_SUBJECT: String = "parâmetros da recompra"

var _runners: Array[SimulationRunner] = []
var _games: Array[CraftGame] = []
var _dirs: Array[String] = []
var _sold: Array[Array] = []


## O `character` com os DOIS comandos devolvendo NULO (um erro de execução dentro dele devolveria isso): no `can_take` o nulo vira falha limpa; no `take` o nulo PASSA como veio (a economia o trata como falha de integridade, 18.12).
class SilentCharacter:
	extends CharacterModule

	func _init() -> void:
		super(null)

	func peek_item_value(_actor_id: int, _item_id: int) -> ItemValue:
		return null

	func request_transfer_item(_from_id: int, _to_id: int, _item_id: int, _cause: String) -> Result:
		return null


## O `character` que REMOVE a peça de verdade (delega ao `character` real) e DEPOIS devolve NULO: o erro de execução que a 18.12 teme (a peça saiu e o resultado não chegou). A economia não pode estornar.
class NullAfterTakeCharacter:
	extends CharacterModule

	var real: CharacterModule

	func _init(real_module: CharacterModule) -> void:
		super(null)
		real = real_module

	func peek_item_value(actor_id: int, item_id: int) -> ItemValue:
		return real.peek_item_value(actor_id, item_id)

	func request_transfer_item(from_id: int, to_id: int, item_id: int, cause: String) -> Result:
		real.request_transfer_item(from_id, to_id, item_id, cause)
		return null


## O `character` cujo `peek_item_value` devolve um resultado SEM o `Result` (campo nulo).
class HollowCharacter:
	extends CharacterModule

	func _init() -> void:
		super(null)

	func peek_item_value(_actor_id: int, _item_id: int) -> ItemValue:
		return ItemValue.new(null)


## O `character` REAL (dados reais) que ANOTA cada comando chamado de FORA (o nome e os argumentos, na ordem) e delega ao comando de verdade: prova que cada método do adaptador chama UM comando, uma vez, e nenhum outro (A7). Uma chamada de DENTRO do `character` (o `request_transfer_item` consulta o próprio catálogo) não conta: só a de profundidade zero.
class SpyCharacter:
	extends CharacterModule

	var calls: Array = []
	var _depth: int = 0

	func _init(terrain: TerrainData, loaded: CharacterSetup) -> void:
		super(terrain, loaded.skills, loaded.items)

	func _note(entry: Array) -> void:
		if _depth == 0:
			calls.append(entry)
		_depth += 1

	func peek_item_value(actor_id: int, item_id: int) -> ItemValue:
		_note(["peek_item_value", actor_id, item_id])
		var answer: ItemValue = super(actor_id, item_id)
		_depth -= 1
		return answer

	func request_transfer_item(from_id: int, to_id: int, item_id: int, cause: String) -> Result:
		_note(["request_transfer_item", from_id, to_id, item_id, cause])
		var answer: Result = super(from_id, to_id, item_id, cause)
		_depth -= 1
		return answer

	## Os outros comandos que o adaptador poderia chamar por engano: também anotados (o adaptador não pode usar nenhum).
	func peek_inventory(actor_id: int) -> CharacterInventoryQuery:
		_note(["peek_inventory", actor_id])
		var answer: CharacterInventoryQuery = super(actor_id)
		_depth -= 1
		return answer

	func peek_character(actor_id: int) -> CharacterQuery:
		_note(["peek_character", actor_id])
		var answer: CharacterQuery = super(actor_id)
		_depth -= 1
		return answer

	func request_equip(actor_id: int, item_id: int) -> Result:
		_note(["request_equip", actor_id, item_id])
		var answer: Result = super(actor_id, item_id)
		_depth -= 1
		return answer

	func request_unequip(actor_id: int, slot: String) -> Result:
		_note(["request_unequip", actor_id, slot])
		var answer: Result = super(actor_id, slot)
		_depth -= 1
		return answer

	func request_create_item(actor_id: int, def_id: String, quality: int) -> ItemCreateResult:
		_note(["request_create_item", actor_id, def_id, quality])
		var answer: ItemCreateResult = super(actor_id, def_id, quality)
		_depth -= 1
		return answer


func before_each() -> void:
	_sold.clear()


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


func _on_item_sold(event: SimEvent) -> void:
	var sold: ItemSold = event as ItemSold
	_sold.append([sold.item_id, sold.def_id, sold.seller_id, sold.market_id])


func _game() -> CraftGame:
	var game: CraftGame = CraftGame.mount()
	_games.append(game)
	assert_eq(game.problems, [] as Array[String], "o jogo real montou")
	return game


## Um mundo iniciado com o `character` dado (o `ItemSold` assinado), e o jogador nascido.
func _world_with(module: CharacterModule) -> SimulationRunner:
	var runner: SimulationRunner = SimulationRunner.new(SEED, START_MINUTE)
	_runners.append(runner)
	assert_true(runner.register_module(GameModules.CHARACTER_NAME, module).ok)
	runner.start_new_game()
	runner.world.context.events.subscribe("ItemSold", _on_item_sold)
	return runner


func _terrain() -> TerrainData:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(TERRAIN_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	return terrain.terrain


func _setup() -> CharacterSetup:
	var loaded: CharacterSetup = CharacterSetup.from_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## O `character` real, num mundo iniciado.
func _real() -> CharacterModule:
	var module: CharacterModule = CharacterModule.new(_terrain(), _setup().skills, _setup().items)
	_world_with(module)
	return module


func _spawn(module: CharacterModule) -> int:
	var spawned: SpawnResult = module.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	return spawned.actor_id


func _create(module: CharacterModule, actor_id: int, def_id: String, quality: int) -> int:
	var created: ItemCreateResult = module.request_create_item(actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _item_ids(module: CharacterModule, actor_id: int) -> Array[int]:
	var ids: Array[int] = []
	for view: ItemView in module.peek_inventory(actor_id).items:
		ids.append(view.item_id)
	return ids


## Copia os `.json` de `source` para uma pasta de `user://`, sem os de `skip` e com os de `overrides` (nome -> texto) no lugar; devolve a pasta (apagada no fim do teste).
func _copy_data(source: String, tag: String, skip: Array[String], overrides: Dictionary) -> String:
	var target: String = "user://lw148c_t4_%s" % tag
	DirAccess.make_dir_recursive_absolute(target)
	if not _dirs.has(target):
		_dirs.append(target)
	for file_name: String in DirAccess.get_files_at(source):
		if file_name.ends_with(".json") and not skip.has(file_name) and not overrides.has(file_name):
			DirAccess.copy_absolute(source.path_join(file_name), target.path_join(file_name))
	for file_name: String in overrides:
		var handle: FileAccess = FileAccess.open(target.path_join(file_name), FileAccess.WRITE)
		handle.store_string(String(overrides[file_name]))
		handle.close()
	return target


func test_can_take_gives_the_value_by_quality_in_the_format_the_economy_port_expects() -> void:
	var module: CharacterModule = _real()
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var actor: int = _spawn(module)
	var cases: Array[Array] = [[SWORD, QUALITY_COMMON, VALUE_COMMON], [SWORD, QUALITY_WELL_MADE, VALUE_WELL_MADE], [SWORD, QUALITY_EXCELLENT, VALUE_EXCELLENT], [ARMOR, QUALITY_COMMON, VALUE_ARMOR]]
	for row: Array in cases:
		var item: int = _create(module, actor, row[0], row[1])
		var answer: ItemSalePort.CanTakeResult = adapter.can_take(actor, item)
		assert_true(answer.result.ok, "%s qualidade %d: %s" % [row[0], row[1], answer.result.message])
		assert_eq(answer.item_value, row[2], "%s qualidade %d: o valor é o do `character` (a conta é dele)" % [row[0], row[1]])
		assert_eq(answer.item_value, module.peek_item_value(actor, item).value, "e é o mesmo que o `peek_item_value` dá")
	assert_true(adapter is ItemSalePort, "o adaptador CUMPRE a porta da economia")


func test_can_take_only_checks_and_repasses_every_refusal_of_the_character_by_code_and_message() -> void:
	var module: CharacterModule = _real()
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var actor: int = _spawn(module)
	var other: int = _spawn(module)
	var worn: int = _create(module, actor, SWORD, QUALITY_COMMON)
	assert_true(module.request_equip(actor, worn).ok)
	var theirs: int = _create(module, other, SWORD, QUALITY_COMMON)
	var before: Array[int] = _item_ids(module, actor)
	var cases: Array[Array] = [["peça equipada", actor, worn], ["peça inexistente", actor, NO_SUCH_ITEM], ["peça de outro ator", actor, theirs], ["ator desconhecido", NO_SUCH_ACTOR, worn]]
	for row: Array in cases:
		var direct: ItemValue = module.peek_item_value(row[1], row[2])
		assert_false(direct.result.ok, "%s: o `character` recusa" % row[0])
		var answer: ItemSalePort.CanTakeResult = adapter.can_take(row[1], row[2])
		assert_eq([answer.result.ok, answer.result.code, answer.result.message, answer.item_value], [false, direct.result.code, direct.result.message, 0], "%s: a recusa dele volta COMO VEIO (código e mensagem) e sem valor" % row[0])
	assert_eq(module.peek_item_value(actor, worn).result.code, CharacterModule.CODE_ITEM_IN_USE, "a peça equipada é recusada pelo `character` (a ponte e a economia não decidem isso)")
	assert_eq(_item_ids(module, actor), before, "SÓ CONFERE: nenhuma peça saiu")
	assert_eq(_sold, [] as Array[Array], "e nenhum `ItemSold` foi publicado")


func test_take_removes_only_that_piece_with_the_sale_cause_and_the_character_tells_who_sold_what_to_which_market() -> void:
	var module: CharacterModule = _real()
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var runner: SimulationRunner = _runners[0]
	var actor: int = _spawn(module)
	var sword: int = _create(module, actor, SWORD, QUALITY_COMMON)
	var armor: int = _create(module, actor, ARMOR, QUALITY_COMMON)
	var taken: Result = adapter.take(actor, MARKET, sword)
	assert_true(taken.ok, taken.message)
	assert_eq(_item_ids(module, actor), [armor] as Array[int], "SÓ a peça pedida saiu; a outra ficou")
	runner.run_steps(1)
	assert_eq(_sold, [[sword, SWORD, actor, MARKET]] as Array[Array], "o `character` publicou UM `ItemSold` com o vendedor, a peça e o mercado repassado como veio")
	assert_eq(ItemSaleAdapter.CAUSE_SALE, ItemSaleRule.CAUSE_SALE, "a causa que o adaptador usa é a que o `character` aceita")
	var again: Result = adapter.take(actor, MARKET, sword)
	assert_eq([again.ok, again.code], [false, module.request_transfer_item(actor, MARKET, sword, ItemSaleAdapter.CAUSE_SALE).code], "tirar a mesma peça de novo é recusado pelo `character`, com o código dele")


func test_take_repasses_every_refusal_of_the_character_and_changes_nothing() -> void:
	var module: CharacterModule = _real()
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var runner: SimulationRunner = _runners[0]
	var actor: int = _spawn(module)
	var other: int = _spawn(module)
	var worn: int = _create(module, actor, SWORD, QUALITY_COMMON)
	assert_true(module.request_equip(actor, worn).ok)
	var theirs: int = _create(module, other, SWORD, QUALITY_COMMON)
	var before_actor: Array[int] = _item_ids(module, actor)
	var before_other: Array[int] = _item_ids(module, other)
	var cases: Array[Array] = [["peça equipada", actor, worn], ["peça inexistente", actor, NO_SUCH_ITEM], ["peça de outro ator", actor, theirs], ["ator desconhecido", NO_SUCH_ACTOR, worn]]
	for row: Array in cases:
		var direct: Result = module.request_transfer_item(row[1], MARKET, row[2], ItemSaleAdapter.CAUSE_SALE)
		assert_false(direct.ok, "%s: o `character` recusa" % row[0])
		var taken: Result = adapter.take(row[1], MARKET, row[2])
		assert_eq([taken.ok, taken.code, taken.message], [false, direct.code, direct.message], "%s: a recusa dele volta COMO VEIO" % row[0])
	assert_eq(_item_ids(module, actor), before_actor, "nada saiu do ator")
	assert_eq(_item_ids(module, other), before_other, "nem do outro")
	runner.run_steps(1)
	assert_eq(_sold, [] as Array[Array], "nenhum `ItemSold` saiu")
	var foreign: Result = module.request_transfer_item(actor, MARKET, theirs, "gift")
	assert_eq(foreign.code, CharacterModule.CODE_INVALID_VALUE, "outra causa que não `sale` o `character` recusa (o adaptador só usa a `sale`)")


func test_each_method_calls_exactly_one_character_command_once_and_nothing_else() -> void:
	var spy: SpyCharacter = SpyCharacter.new(_terrain(), _setup())
	_world_with(spy)
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(spy)
	var actor: int = _spawn(spy)
	var sword: int = _create(spy, actor, SWORD, QUALITY_COMMON)
	spy.calls.clear()
	assert_true(adapter.can_take(actor, sword).result.ok)
	assert_eq(spy.calls, [["peek_item_value", actor, sword]], "can_take: UM comando, UMA vez, com o owner_id como actor_id (NÃO pré-confere por outro)")
	spy.calls.clear()
	assert_true(adapter.take(actor, MARKET, sword).ok)
	assert_eq(spy.calls, [["request_transfer_item", actor, MARKET, sword, "sale"]], "take: só o request_transfer_item, com o market_id repassado e a causa `sale` (NÃO pré-confere pelo peek)")
	spy.calls.clear()
	assert_false(adapter.can_take(NO_SUCH_ACTOR, sword).result.ok)
	assert_eq(spy.calls, [["peek_item_value", NO_SUCH_ACTOR, sword]], "a recusa do can_take não chama outro comando")
	spy.calls.clear()
	assert_false(adapter.take(actor, MARKET, NO_SUCH_ITEM).ok)
	assert_eq(spy.calls, [["request_transfer_item", actor, MARKET, NO_SUCH_ITEM, "sale"]], "a recusa do take não chama outro comando")


func test_without_a_character_both_methods_fail_and_a_null_answer_fails_the_can_take_but_passes_through_the_take() -> void:
	var without: ItemSaleAdapter = ItemSaleAdapter.new(null)
	var no_value: ItemSalePort.CanTakeResult = without.can_take(1, 2)
	assert_not_null(no_value, "sem personagem o can_take não devolve nulo")
	assert_eq([no_value.result.ok, no_value.result.code, no_value.item_value], [false, ItemSaleAdapter.CODE_NO_CHARACTER, 0])
	var no_take: Result = without.take(1, MARKET, 2)
	assert_not_null(no_take, "sem personagem o take não devolve nulo")
	assert_eq([no_take.ok, no_take.code], [false, ItemSaleAdapter.CODE_NO_CHARACTER])
	var silent: ItemSaleAdapter = ItemSaleAdapter.new(SilentCharacter.new())
	var silent_value: ItemSalePort.CanTakeResult = silent.can_take(1, 2)
	assert_eq([silent_value.result.ok, silent_value.result.code, silent_value.item_value], [false, ItemSaleAdapter.CODE_NO_ANSWER, 0], "resposta nula do character no can_take vira falha")
	var silent_take: Result = silent.take(1, MARKET, 2)
	assert_null(silent_take, "resposta nula do character no take PASSA como veio: a economia a trata como falha de integridade (sem estorno), e uma falha comum a faria estornar uma peça que talvez já tenha saído")
	var hollow: ItemSaleAdapter = ItemSaleAdapter.new(HollowCharacter.new())
	var hollow_value: ItemSalePort.CanTakeResult = hollow.can_take(1, 2)
	assert_eq([hollow_value.result.ok, hollow_value.result.code], [false, ItemSaleAdapter.CODE_NO_ANSWER], "um ItemValue sem Result também vira falha")
	for message: String in [no_value.result.message, no_take.message, silent_value.result.message]:
		assert_true(message.contains("ItemSaleAdapter"), "a mensagem diz de quem é: %s" % message)


func test_register_creates_the_adapter_after_character_and_economy_ties_the_port_and_a_failed_registration_creates_none() -> void:
	var game: CraftGame = _game()
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(runner)
	var modules: GameModules = GameModules.register(runner, game.terrain, [], null, game.economy_setup, game.world_setup, game.character_setup)
	assert_true(modules.result.ok, modules.result.message)
	assert_not_null(modules.item_sale_adapter, "o register cria o adaptador da venda")
	assert_not_null(modules.forge_delivery_adapter, "e o da forja continua")
	assert_not_null(modules.gather_skill_adapter, "e o da coleta continua")
	runner.start_new_game()
	var spawned: SpawnResult = modules.character.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	assert_true(modules.economy.request_open_owner(spawned.actor_id, BridgePlayerEconomy.OWNER_KIND).ok)
	var sword: int = _create(modules.character, spawned.actor_id, SWORD, QUALITY_WELL_MADE)
	var market: int = modules.economy.peek_market_of(CraftGame.SETTLEMENT).market_id
	var quote: SaleReplies.SaleQuote = modules.economy.peek_sale_quote(market, spawned.actor_id, sword)
	assert_true(quote.result.ok, "a porta está LIGADA pelo register: a economia cota pela porta (sem ela seria ECON_NO_SALE_PORT): %s" % quote.result.message)
	assert_eq([quote.item_value, quote.paid], [VALUE_WELL_MADE, PAID_WELL_MADE], "Bem-feito: o valor do `character` (200) e metade dele (100) no mercado")
	var no_terrain: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(no_terrain)
	var failed: GameModules = GameModules.register(no_terrain, null)
	assert_false(failed.result.ok, "sem terreno o jogo não monta")
	assert_null(failed.item_sale_adapter, "e nenhum adaptador da venda é criado")
	var broken: CharacterSetup = CharacterSetup.new()
	broken.result = Result.failure(CharacterSetup.CODE_INVALID, "setup quebrado de propósito")
	var stopped_runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(stopped_runner)
	var stopped: GameModules = GameModules.register(stopped_runner, game.terrain, [], null, game.economy_setup, game.world_setup, broken)
	assert_false(stopped.result.ok, "setup do character de falha: o jogo não sobe")
	assert_null(stopped.item_sale_adapter, "e nenhum adaptador da venda é criado")


func test_each_register_ties_a_port_again_the_way_the_real_load_rebuilds_the_modules() -> void:
	var game: CraftGame = _game()
	var first_runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(first_runner)
	var first: GameModules = GameModules.register(first_runner, game.terrain, [], null, game.economy_setup, game.world_setup, game.character_setup)
	var second_runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(second_runner)
	var second: GameModules = GameModules.register(second_runner, game.terrain, [], null, game.economy_setup, game.world_setup, game.character_setup)
	assert_true(first.result.ok and second.result.ok)
	assert_not_same(first.item_sale_adapter, second.item_sale_adapter, "cada register cria o SEU adaptador (um por mundo)")
	for modules: GameModules in [first, second]:
		var runner: SimulationRunner = first_runner if modules == first else second_runner
		runner.start_new_game()
		var spawned: SpawnResult = modules.character.request_spawn()
		assert_true(modules.economy.request_open_owner(spawned.actor_id, BridgePlayerEconomy.OWNER_KIND).ok)
		var sword: int = _create(modules.character, spawned.actor_id, SWORD, QUALITY_COMMON)
		var market: int = modules.economy.peek_market_of(CraftGame.SETTLEMENT).market_id
		var sold: SaleReplies.SellResult = modules.economy.request_sell_item(market, spawned.actor_id, sword)
		assert_true(sold.result.ok, "cada mundo vende pela PRÓPRIA porta: %s" % sold.result.message)
		assert_eq([sold.item_value, sold.paid], [VALUE_COMMON, PAID_COMMON], "Comum: 100 e 50")
		assert_false(_item_ids(modules.character, spawned.actor_id).has(sword), "a peça saiu do `character` do mundo dela (o kit inicial fica)")


func test_the_economy_setup_reads_the_buyback_params_and_fails_on_invalid_data_and_goes_without_when_the_file_is_absent() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(setup.result.ok, setup.result.message)
	assert_not_null(setup.definitions.buyback_params, "buyback_params.json entrou nas definições")
	assert_eq(setup.definitions.buyback_params.buyback_bp, 5000, "o valor vigente (até a resposta ao P13b) é 5000")
	for bad: String in ['[{"id": "buyback", "buyback_bp": 0}]', '[{"id": "buyback", "buyback_bp": 10001}]', '[{"id": "buyback", "buyback_bp": "metade"}]', '[{"id": "outro", "buyback_bp": 5000}]', '[{"id": "buyback", "buyback_bp": 5000}, {"id": "buyback", "buyback_bp": 4000}]']:
		var dir_path: String = _copy_data(EconomySetup.DEFAULT_DIR, "bad_buyback", [] as Array[String], {"buyback_params.json": bad})
		var failed: EconomySetup = EconomySetup.from_dir(dir_path, true)
		assert_false(failed.result.ok, "dado inválido faz o setup FALHAR: %s" % bad)
		assert_eq(failed.result.code, EconomySetup.CODE_INVALID)
		assert_true(failed.result.message.contains(SETUP_SUBJECT), "a mensagem diz o assunto: %s" % failed.result.message)
	var without: String = _copy_data(EconomySetup.DEFAULT_DIR, "no_buyback", ["buyback_params.json"] as Array[String], {})
	var plain: EconomySetup = EconomySetup.from_dir(without, true)
	assert_true(plain.result.ok, "sem o arquivo o jogo continua (sem venda): %s" % plain.result.message)
	assert_null(plain.definitions.buyback_params, "e as definições ficam sem o parâmetro")


func test_a_game_without_the_buyback_file_boots_but_the_sale_is_refused_with_data_invalid() -> void:
	var game: CraftGame = _game()
	var without: String = _copy_data(EconomySetup.DEFAULT_DIR, "no_buyback_game", ["buyback_params.json"] as Array[String], {})
	var plain: EconomySetup = EconomySetup.from_dir(without, true)
	assert_true(plain.result.ok, plain.result.message)
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(runner)
	var modules: GameModules = GameModules.register(runner, game.terrain, [], null, plain, game.world_setup, game.character_setup)
	assert_true(modules.result.ok, "o jogo sobe sem o arquivo")
	runner.start_new_game()
	var spawned: SpawnResult = modules.character.request_spawn()
	assert_true(modules.economy.request_open_owner(spawned.actor_id, BridgePlayerEconomy.OWNER_KIND).ok)
	var sword: int = _create(modules.character, spawned.actor_id, SWORD, QUALITY_COMMON)
	var market: int = modules.economy.peek_market_of(CraftGame.SETTLEMENT).market_id
	var sold: SaleReplies.SellResult = modules.economy.request_sell_item(market, spawned.actor_id, sword)
	assert_eq([sold.result.ok, sold.result.code], [false, EconomyCodes.DATA_INVALID], "sem o parâmetro o mercado não sabe quanto pagar")
	assert_true(_item_ids(modules.character, spawned.actor_id).has(sword), "e a peça fica com o jogador")


## O ponto que a 18.12 mais teme: o `character` JÁ tirou a peça e só então o resultado se perde (nulo). O adaptador repassa o nulo e a economia declara a FALHA DE INTEGRIDADE sem estornar: o jogador fica com o dinheiro (e sem a peça), o mercado perdeu o mesmo valor (a soma não muda), a venda e a fabricação ficam bloqueadas e o `validate()` acusa. Se o adaptador transformasse o nulo em falha comum, a economia ESTORNARIA e o jogador perderia a peça E o dinheiro.
func test_a_null_take_after_the_piece_left_is_an_integrity_fault_with_no_refund_through_the_real_economy() -> void:
	var game: CraftGame = _game()
	var runner: SimulationRunner = SimulationRunner.new(CraftGame.SEED, CraftGame.START_MINUTE)
	_runners.append(runner)
	var modules: GameModules = GameModules.register(runner, game.terrain, [], null, game.economy_setup, game.world_setup, game.character_setup)
	assert_true(modules.result.ok, modules.result.message)
	runner.start_new_game()
	var spawned: SpawnResult = modules.character.request_spawn()
	assert_true(spawned.result.ok, spawned.result.message)
	var actor: int = spawned.actor_id
	assert_true(modules.economy.request_open_owner(actor, BridgePlayerEconomy.OWNER_KIND).ok)
	var sword: int = _create(modules.character, actor, SWORD, QUALITY_WELL_MADE)
	var market: int = modules.economy.peek_market_of(CraftGame.SETTLEMENT).market_id
	modules.economy.set_item_sale_port(ItemSaleAdapter.new(NullAfterTakeCharacter.new(modules.character)))
	var player_before: int = modules.economy.peek_balance(actor).balance
	var market_before: int = modules.economy.peek_balance(market).balance
	var sold: SaleReplies.SellResult = modules.economy.request_sell_item(market, actor, sword)
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq([sold.result.ok, sold.result.code], [false, EconomyCodes.INTEGRITY_FAULT], "o nulo do take chega à economia: ela não sabe se a peça saiu")
	assert_eq(modules.economy.peek_balance(actor).balance, player_before + PAID_WELL_MADE, "SEM estorno: o pagamento ficou com o jogador")
	assert_eq(modules.economy.peek_balance(market).balance, market_before - PAID_WELL_MADE, "e o mercado perdeu o mesmo valor: o dinheiro total não mudou")
	assert_false(_item_ids(modules.character, actor).has(sword), "a peça realmente saiu (é o defeito que o teste simula)")
	assert_string_contains(modules.economy.peek_integrity_fault(), "NÃO houve estorno")
	assert_false(modules.economy.validate().is_empty(), "o validate() acusa a falha (é por ele que a trava de salvar enxerga)")
	var again: SaleReplies.SellResult = modules.economy.request_sell_item(market, actor, _create(modules.character, actor, SWORD, QUALITY_COMMON))
	assert_eq(again.result.code, EconomyCodes.INTEGRITY_FAULT, "enquanto a falha existir, nenhuma venda nova")
	assert_eq(modules.economy.peek_balance(actor).balance, player_before + PAID_WELL_MADE, "e a recusa não muda dinheiro nenhum")


## E1-3: o tipo da peça chega à economia (o mercado que renova cota cada tipo por si), também num save de personagem gravado pelo `main` (9aed46d7, antes desta fatia) com `JsonSaveCodec`: uma espada e uma armadura leve na mochila.
const MAIN_SAVE_BASE64: String = "H4sIAAAAAAAAE5VR0W7jIBB872fw7EbY2I6TX4kqtIFNgopNCzhuFPnfu2zU3l2le6gfYJnZmVnDXZgLmtc0j2Iv6s50ppU7hdtmGMyxPfaNld2Apt2CHZRR2CupYNcM2JiuN0q1nTrJGpXsGguiEqcQR8jk5ZcEVyTkDCPqK8bkwkT4CG563gHatrdbot/g5gNYfbxlTGLfybYSRflH0qxPd5FoTDt7jGJ/F2MoZSqluUAEkx+4h5R1nElTSykrMeFH1nZGPtfrulZiCdFbFoaIvPtgXkuRQwavRzfNPEhxoH684pQ5yVne2NORRV3sfoItYXE6FyzliDAW+itWJ0RbrlkU6f9+4vvAVM3RGYvR4S4snjiHIZ3I1tId2jnC0XmXbzx39WBLX1OJEN3ZTTosE0bGiH+f4dGt6LCgO18yz/4zAOIYovbM/xsz/J2ifpHSry/06CG5zI97UBtZ1S0tzUYSc4OFtBu58vcJ4kR9uZ4CAAA="
const MAIN_SAVE_ACTOR: int = 1
const MAIN_SAVE_SWORD: int = 2
const MAIN_SAVE_ARMOR: int = 3


func test_the_adapter_tells_the_economy_which_piece_it_is() -> void:
	var module: CharacterModule = _real()
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var actor: int = _spawn(module)
	for def_id: String in [SWORD, ARMOR]:
		assert_eq(adapter.can_take(actor, _create(module, actor, def_id, QUALITY_COMMON)).item_def_id, def_id)


func test_a_save_recorded_by_main_loads_and_each_piece_keeps_its_type() -> void:
	var module: CharacterModule = CharacterModule.new(_terrain(), _setup().skills, _setup().items)
	var runner: SimulationRunner = SimulationRunner.new(SEED)
	_runners.append(runner)
	assert_true(runner.register_module(GameModules.CHARACTER_NAME, module).ok)
	var decoded: DecodedSave = JsonSaveCodec.new().decode(Marshalls.base64_to_raw(MAIN_SAVE_BASE64))
	assert_true(decoded.result.ok, decoded.result.message)
	var loaded: Result = runner.load_game(decoded.payload)
	assert_true(loaded.ok, loaded.message)
	var adapter: ItemSaleAdapter = ItemSaleAdapter.new(module)
	var sword: ItemSalePort.CanTakeResult = adapter.can_take(MAIN_SAVE_ACTOR, MAIN_SAVE_SWORD)
	var armor: ItemSalePort.CanTakeResult = adapter.can_take(MAIN_SAVE_ACTOR, MAIN_SAVE_ARMOR)
	assert_eq([sword.result.ok, sword.item_value, sword.item_def_id], [true, VALUE_COMMON, SWORD])
	assert_eq([armor.result.ok, armor.item_value, armor.item_def_id], [true, VALUE_ARMOR, ARMOR])
