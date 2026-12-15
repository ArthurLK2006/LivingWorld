extends GutTest
## S4a (E30): o save de uma versão com MENOS bens negociados do que os dados atuais (os dados ganharam bens depois dele) é recusado com o código próprio `ECON_SAVE_GOODS_CHANGED` e, na tela, com a frase fixa
## `ui.save.goods_changed`, sem alterar o módulo, o jogo em andamento nem o arquivo do slot. Qualquer outro desencontro de bens (a mais, chave desconhecida, valor que não é objeto) continua `ECON_INVALID_SAVE`.
## Usa os dados REAIS (data/economy e data/text) e uma pasta temporária; sem janela. Nada é fixo na quantidade de bens: os ids e a contagem vêm do módulo.

const SEED: int = 41
const MODULE_NAME: String = "economy"
const SETTLEMENT_A: String = "test_settlement_a"
const MARKET_A_KEY: String = "1"
const STEPS_BEFORE_SAVE: int = 60
const MIN_GOODS: int = 3
const UNKNOWN_GOOD: String = "good_from_nowhere"
## Termos que a frase do jogador não pode ter (comparados em minúsculas): marcador de valor, código do módulo e jargão do arquivo.
const FORBIDDEN_TERMS: Array[String] = ["{", "econ_", "payload", "slot"]

var _module: EconomyModule
var _world: World
var _dir: DirAccess
var _host: SimulationHostNode
var _app: GameAppNode


func before_each() -> void:
	_dir = DirAccess.create_temp("eco_e30_goods")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()


func after_each() -> void:
	if _world != null:
		_world.teardown()
		_world = null
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


## Um jogo novo só com a economia e os dados reais: `_module` e `_world` no estado inicial.
func _start_economy_world() -> void:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, false)
	assert_true(setup.result.ok, setup.result.message)
	_module = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	_world = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(SEED), IdGenerator.new()))
	assert_true(_world.register_module(MODULE_NAME, _module).ok)
	_world.setup()
	_world.post_setup()
	_world.on_new_game(SEED)


## O bloco REAL da economia como o JSON o devolve: é o que um save lido do disco entrega ao `on_load`.
func _economy_block() -> Dictionary:
	var saved: Dictionary = _world.serialize()
	var modules: Dictionary = saved["modules"]
	var block: Dictionary = modules[MODULE_NAME]
	# Variant: o JSON devolve qualquer tipo; aqui o formato é conhecido (um objeto).
	var parsed: Variant = JSON.parse_string(JSON.stringify(block))
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	var copy: Dictionary = parsed
	return copy


## Os bens negociados em `test_settlement_a`, em ordem alfabética, lidos do módulo.
func _good_ids_of_a() -> Array[String]:
	var ids: Array[String] = []
	for row: Dictionary in _module.peek_market_of(SETTLEMENT_A).rows:
		ids.append(str(row["good_id"]))
	ids.sort()
	assert_gte(ids.size(), MIN_GOODS, "O teste precisa de bens para tirar.")
	return ids


## O mercado de `test_settlement_a` dentro de um bloco da economia: é a mesma referência, mudá-lo muda o bloco.
func _market_a_of(block: Dictionary) -> Dictionary:
	var markets_block: Dictionary = block[EconomyPersistence.KEY_MARKETS]
	var markets: Dictionary = markets_block[MarketBook.KEY_MARKETS]
	var market: Dictionary = markets[MARKET_A_KEY]
	assert_eq(market[MarketBook.KEY_SETTLEMENT], SETTLEMENT_A, "O mercado 1 é o do povoado A.")
	return market


func _goods_of_a(block: Dictionary) -> Dictionary:
	var goods: Dictionary = _market_a_of(block)[MarketBook.KEY_GOODS]
	return goods


func _add_extra_good(data: Dictionary) -> void:
	var goods: Dictionary = _goods_of_a(data)
	var copy_of: Dictionary = goods[_good_ids_of_a()[0]]
	goods[UNKNOWN_GOOD] = copy_of.duplicate(true)


func _swap_last_good_for_unknown(data: Dictionary) -> void:
	var goods: Dictionary = _goods_of_a(data)
	var good_ids: Array[String] = _good_ids_of_a()
	var kept: Dictionary = goods[good_ids[good_ids.size() - 1]]
	goods.erase(good_ids[good_ids.size() - 1])
	goods[UNKNOWN_GOOD] = kept


func _drop_two_goods_and_add_unknown(data: Dictionary) -> void:
	var goods: Dictionary = _goods_of_a(data)
	var good_ids: Array[String] = _good_ids_of_a()
	var kept: Dictionary = goods[good_ids[0]]
	goods.erase(good_ids[0])
	goods.erase(good_ids[good_ids.size() - 1])
	goods[UNKNOWN_GOOD] = kept


func _make_goods_a_list(data: Dictionary) -> void:
	_market_a_of(data)[MarketBook.KEY_GOODS] = [1, 2, 3]


func _remove_goods_field(data: Dictionary) -> void:
	_market_a_of(data).erase(MarketBook.KEY_GOODS)


func _make_first_good_a_number(data: Dictionary) -> void:
	_goods_of_a(data)[_good_ids_of_a()[0]] = 5


## Tira de um save inteiro (`payload`) o primeiro bem, em ordem alfabética, do primeiro mercado: fica o save de uma versão sem esse bem. Devolve o id do bem tirado.
func _erase_first_good_of_first_market(payload: Dictionary) -> String:
	var world_data: Dictionary = payload["world"]
	var modules: Dictionary = world_data["modules"]
	var economy: Dictionary = modules[MODULE_NAME]
	var markets_block: Dictionary = economy[EconomyPersistence.KEY_MARKETS]
	var markets: Dictionary = markets_block[MarketBook.KEY_MARKETS]
	var market_keys: Array = markets.keys()
	market_keys.sort()
	var market: Dictionary = markets[market_keys[0]]
	var goods: Dictionary = market[MarketBook.KEY_GOODS]
	var good_ids: Array = goods.keys()
	good_ids.sort()
	var erased: String = str(good_ids[0])
	goods.erase(erased)
	return erased


## Cada arquivo da pasta do slot com o SHA-256 dos bytes: conteúdo mudado, arquivo novo ou backup girado aparecem na comparação.
func _files_state() -> Dictionary:
	var state: Dictionary = {}
	for file_name: String in _dir.get_files():
		state[file_name] = FileAccess.get_sha256(_dir.get_current_dir().path_join(file_name))
	return state


func test_a_save_without_some_goods_is_refused_with_the_own_code_and_the_module_stays_as_it_was() -> void:
	_start_economy_world()
	var block: Dictionary = _economy_block()
	assert_true(_module.on_load(block.duplicate(true)).ok, "O bloco real, inteiro, carrega.")
	var hash_before: String = _world.state_hash()
	var serialized_before: Dictionary = _module.serialize()
	var good_ids: Array[String] = _good_ids_of_a()
	var last: String = good_ids[good_ids.size() - 1]
	var one_less: Dictionary = block.duplicate(true)
	_goods_of_a(one_less).erase(good_ids[0])
	var refused: Result = _module.on_load(one_less)
	assert_false(refused.ok)
	assert_eq(refused.code, "ECON_SAVE_GOODS_CHANGED")
	assert_eq(refused.code, EconomyCodes.SAVE_GOODS_CHANGED)
	# A mensagem cita quantos bens o save tem, quantos os dados têm, o povoado e o bem que falta.
	assert_string_contains(refused.message, "o save tem %d dos %d bens negociados em '%s' (faltam: %s)" % [good_ids.size() - 1, good_ids.size(), SETTLEMENT_A, good_ids[0]])
	assert_eq(_world.state_hash(), hash_before, "Recusado: o módulo continua como estava (hash).")
	assert_eq(_module.serialize(), serialized_before, "Recusado: o módulo continua como estava (conteúdo).")
	var two_less: Dictionary = block.duplicate(true)
	_goods_of_a(two_less).erase(last)
	_goods_of_a(two_less).erase(good_ids[0])
	refused = _module.on_load(two_less)
	assert_eq(refused.code, EconomyCodes.SAVE_GOODS_CHANGED)
	assert_string_contains(refused.message, "o save tem %d dos %d bens" % [good_ids.size() - 2, good_ids.size()])
	# Os que faltam vêm em ordem alfabética, não na ordem em que foram tirados (o último foi tirado primeiro).
	assert_string_contains(refused.message, "(faltam: %s, %s)" % [good_ids[0], last])
	assert_eq(_world.state_hash(), hash_before, "Recusado de novo: o módulo continua como estava.")


func test_any_other_goods_mismatch_is_still_an_invalid_save_and_the_module_stays_as_it_was() -> void:
	_start_economy_world()
	var block: Dictionary = _economy_block()
	var hash_before: String = _world.state_hash()
	var good_ids: Array[String] = _good_ids_of_a()
	var cases: Array[Dictionary] = [
		{"label": "bem a mais", "mutate": _add_extra_good, "fragment": "esperados exatamente os %d bens negociados em '%s'" % [good_ids.size(), SETTLEMENT_A]},
		{"label": "chave desconhecida no lugar de um bem", "mutate": _swap_last_good_for_unknown, "fragment": "o bem '%s' não é negociado em '%s'" % [UNKNOWN_GOOD, SETTLEMENT_A]},
		{"label": "bens a menos e uma chave desconhecida", "mutate": _drop_two_goods_and_add_unknown, "fragment": "esperados exatamente os %d bens negociados em '%s'" % [good_ids.size(), SETTLEMENT_A]},
		{"label": "goods que não é objeto", "mutate": _make_goods_a_list, "fragment": "campo 'goods' ausente ou não é um objeto"},
		{"label": "goods ausente", "mutate": _remove_goods_field, "fragment": "campo 'goods' ausente ou não é um objeto"},
		{"label": "valor de um bem que não é objeto", "mutate": _make_first_good_a_number, "fragment": "o bem '%s' não é negociado em '%s'" % [good_ids[0], SETTLEMENT_A]},
	]
	for test_case: Dictionary in cases:
		var data: Dictionary = block.duplicate(true)
		var mutate: Callable = test_case["mutate"]
		mutate.call(data)
		var fragment: String = test_case["fragment"]
		var refused: Result = _module.on_load(data)
		assert_false(refused.ok, "%s: deveria falhar." % test_case["label"])
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE, test_case["label"])
		assert_true(refused.message.contains(fragment), "%s: a mensagem diz o desencontro ('%s'), mas veio: %s" % [test_case["label"], fragment, refused.message])
		assert_eq(_world.state_hash(), hash_before, "%s: o módulo continua como estava." % test_case["label"])


func test_the_quick_load_of_a_save_without_a_good_posts_the_fixed_phrase_and_changes_nothing() -> void:
	_app.start_default_game(_host)
	assert_not_null(_host.npc, "É o jogo de verdade, com os módulos.")
	_host.runner.run_steps(STEPS_BEFORE_SAVE)
	assert_true(_app.quick_save().ok, "Um slot válido para começar.")
	assert_eq(_app.take_dev_notice()["key"], DevQuickSave.KEY_SAVED)
	# O save "de uma versão antiga": o mesmo mundo, com um bem a menos num mercado, gravado pelo mesmo caminho do salvar (o checksum bate).
	var payload: Dictionary = _host.runner.capture_game().duplicate(true)
	var erased: String = _erase_first_good_of_first_market(payload)
	var store: SaveStore = SaveStore.new(_dir.get_current_dir(), JsonSaveCodec.new())
	assert_true(store.save(DevQuickSave.DEV_SLOT, payload, GameAppNode.GAME_VERSION).ok)
	var slot_path: String = store.final_path(DevQuickSave.DEV_SLOT)
	var bytes_before: PackedByteArray = FileAccess.get_file_as_bytes(slot_path)
	var files_before: Dictionary = _files_state()
	var old_runner: SimulationRunner = _host.runner
	var old_npc: NpcModule = _host.npc
	var old_bridge: SimBridge = _app.peek_bridge()
	var hash_before: String = _host.runner.world.state_hash()
	var outcome: Result = _app.quick_load()
	assert_false(outcome.ok)
	assert_eq(outcome.code, EconomyCodes.SAVE_GOODS_CHANGED, "O código próprio chega do módulo até o `GameApp`.")
	# O detalhe técnico (o bem que falta) fica só no resultado e no log: o aviso da tela é a frase fixa.
	assert_string_contains(outcome.message, "(faltam: %s)" % erased)
	assert_push_warning("é de uma versão sem esses bens")
	var notice: Dictionary = _app.take_dev_notice()
	assert_eq(notice, {"key": "ui.save.goods_changed", "values": {}}, "O aviso é a FRASE FIXA, sem valores.")
	assert_ne(notice["key"], DevQuickSave.KEY_LOAD_FAILED, "Não é o aviso genérico com a mensagem técnica.")
	assert_same(_host.runner, old_runner, "O runner vivo continua.")
	assert_same(_host.npc, old_npc, "Os módulos do host são os de antes.")
	assert_same(_app.peek_bridge(), old_bridge, "Recusado: a ponte não é recriada.")
	assert_eq(_host.runner.world.state_hash(), hash_before, "O mundo vivo ficou idêntico.")
	assert_eq(_host.runner.world.validate().size(), 0)
	assert_true(FileAccess.get_file_as_bytes(slot_path) == bytes_before, "Os bytes do arquivo do slot são os mesmos de antes da tentativa.")
	assert_eq(_files_state(), files_before, "Nenhum arquivo da pasta mudou nem apareceu (nem `.tmp`, nem backup girado).")


func test_the_fixed_phrase_exists_in_the_text_file_without_technical_terms() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(DevQuickSave.KEY_SAVE_GOODS_CHANGED, "ui.save.goods_changed")
	assert_true(loaded.texts.has_key("ui.save.goods_changed"), "Falta a chave em data/text/pt_br.json.")
	var phrase: String = loaded.texts.get_text("ui.save.goods_changed")
	assert_ne(phrase, "[ui.save.goods_changed]")
	for term: String in FORBIDDEN_TERMS:
		assert_false(phrase.to_lower().contains(term), "A frase do jogador não pode conter '%s'." % term)
