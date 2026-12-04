extends GutTest
## LW-148 T2a (docs/modules/economy.md, 18.3 e 18.11; DEC-156 e DEC-193): `EconomyModule.request_forge_goods`, o passo interno da DESTRUIÇÃO do bem da forja (não é comando da ponte). Destrói EXATAMENTE `quantity` com o motivo
## `forged`, tudo ou nada, SEM evento algum (o `GoodsForged` é do `finish`, T2b). Falha não muda nada (nem o save, nem o hash): bem fora de `forgeable_goods`, dono de tipo que não forja, quantidade 0 ou negativa, saldo curto, dono
## desconhecido ou fechado; a ORDEM das conferências é fixa. A conservação fecha com `forged`, o save e a carga mantêm o total destruído, uma linha nova só por JSON basta, e a economia NÃO cita o `character`. Dados e módulo REAIS.

const START: int = 1000
const DATA_DIR: String = "res://data/economy"
const ECONOMY_DIR: String = "res://src/sim/economy"
const CHARACTER_DIR: String = "res://src/sim/character"
const METAL: String = "metal"
const BREAD: String = "bread"
## O metal que o jogador e o NPC recebem do mercado A (estoque inicial 10: 6 + 4; o tipo `player` carrega 60 de peso e o `npc`, 40, com o metal pesando 5).
const HELD: int = 6
const NPC_HELD: int = 4

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


## O módulo REAL com a lista real de bens forjáveis (a fiação do `EconomySetup` é da T5; aqui o teste a põe nas definições, que o módulo lê a cada chamada).
func _rig(block: Dictionary = {}) -> ResourceRig:
	var rig: ResourceRig = ResourceRig.with_module(START, block)
	_rigs.append(rig)
	rig.definitions.forgeable_goods = _real_list(rig)
	return rig


func _real_list(rig: ResourceRig) -> Array[ForgeableGoodDef]:
	var loaded: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(DATA_DIR, rig.definitions.goods, rig.definitions.kinds)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.entries


func _player(rig: ResourceRig) -> int:
	var owner_id: int = rig.open_player(0)
	assert_true(rig.move(rig.market_id(), owner_id, METAL, HELD).ok)
	assert_true(rig.move(rig.market_id(), owner_id, BREAD, 2).ok, "O jogador também tem pão: a recusa de pão não pode ser por saldo.")
	return owner_id


func _npc(rig: ResourceRig) -> int:
	var owner_id: int = rig.runner.world.context.ids.next_id()
	assert_true(rig.module.request_open_owner(owner_id, "npc").ok)
	assert_true(rig.move(rig.market_id(), owner_id, METAL, NPC_HELD).ok)
	return owner_id


func _destroyed_of(rig: ResourceRig, good_id: String) -> Dictionary:
	var block: Dictionary = rig.module.serialize()
	var goods: Dictionary = block.get("goods", {})
	var destroyed: Dictionary = goods.get("destroyed", {})
	return destroyed.get(good_id, {})


func _row_of(rig: ResourceRig, good_id: String) -> Dictionary:
	for row: Dictionary in rig.module.peek_goods_conservation().rows:
		if row["good_id"] == good_id:
			return row
	return {}


func test_it_destroys_exactly_quantity_with_the_forged_reason() -> void:
	var rig: ResourceRig = _rig()
	var player: int = _player(rig)
	var market_before: int = rig.held(rig.market_id(), METAL)
	assert_eq(_destroyed_of(rig, METAL), {}, "Antes da forja nada de metal foi destruído.")
	var steps: Array[Dictionary] = [{"quantity": 1, "left": HELD - 1}, {"quantity": 3, "left": HELD - 4}, {"quantity": HELD - 4, "left": 0}]
	var total: int = 0
	for step: Dictionary in steps:
		var result: Result = rig.module.request_forge_goods(player, METAL, step["quantity"])
		assert_true(result.ok, result.message)
		total += step["quantity"]
		assert_eq(rig.held(player, METAL), step["left"], "Saiu exatamente %d (sobrou %d)." % [step["quantity"], step["left"]])
		assert_eq(_destroyed_of(rig, METAL), {"forged": total}, "O motivo gravado é `forged`, e só ele, no total certo.")
	assert_eq(rig.held(rig.market_id(), METAL), market_before, "Nada do mercado foi tocado.")
	assert_eq(rig.held(player, BREAD), 2, "Os outros bens do jogador seguem iguais.")
	assert_eq(rig.module.request_forge_goods(player, METAL, 1).code, EconomyCodes.INSUFFICIENT_GOODS, "Tudo foi destruído: o saldo acabou.")


func test_it_publishes_no_event_at_all() -> void:
	var rig: ResourceRig = _rig()
	var player: int = _player(rig)
	var bus: EventBus = rig.runner.world.context.events
	bus.dispatch()
	var bus_before: Dictionary = bus.serialize()
	assert_true(rig.module.request_forge_goods(player, METAL, 3).ok)
	assert_eq(bus.dispatch(), 0, "A fila de eventos está vazia: a destruição não publica nada (o GoodsForged é do finish).")
	assert_eq(bus.serialize(), bus_before, "Nem um ID de evento foi gasto.")
	assert_false(rig.module.request_forge_goods(player, BREAD, 1).ok)
	assert_false(rig.module.request_forge_goods(player, METAL, 0).ok)
	assert_eq(bus.dispatch(), 0, "A recusa também não publica.")
	assert_eq(bus.serialize(), bus_before)


func test_a_refusal_changes_nothing_not_even_the_hash_and_the_check_order_is_fixed() -> void:
	var rig: ResourceRig = _rig()
	var player: int = _player(rig)
	var npc: int = _npc(rig)
	var market: int = rig.market_id()
	var cases: Array[Dictionary] = [
		{"label": "bem fora de forgeable_goods (o jogador tem pão)", "args": [player, BREAD, 1], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "bem que nem existe", "args": [player, "gold", 1], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "dono de tipo que não forja (npc com metal)", "args": [npc, METAL, 1], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "dono de tipo que não forja (mercado com metal)", "args": [market, METAL, 1], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "quantidade zero", "args": [player, METAL, 0], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "quantidade negativa", "args": [player, METAL, -3], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "quantidade acima do teto", "args": [player, METAL, EconomyJson.MAX_SAFE_INTEGER + 1], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "saldo curto", "args": [player, METAL, HELD + 1], "code": EconomyCodes.INSUFFICIENT_GOODS},
		{"label": "dono desconhecido", "args": [9999, METAL, 1], "code": EconomyCodes.UNKNOWN_OWNER},
		{"label": "ordem: o dono existir vem antes de tudo", "args": [9999, BREAD, 0], "code": EconomyCodes.UNKNOWN_OWNER},
		{"label": "ordem: tipo que não forja vem antes da quantidade", "args": [npc, METAL, 0], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "ordem: bem fora da lista vem antes da quantidade", "args": [player, BREAD, 0], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "ordem: bem fora da lista vem antes do saldo", "args": [player, "stone", HELD + 100], "code": EconomyCodes.NOT_FORGEABLE},
		{"label": "ordem: a quantidade vem antes do saldo", "args": [player, METAL, -1], "code": EconomyCodes.BAD_QUANTITY},
	]
	var bytes_before: String = rig.module_bytes()
	var hash_before: String = rig.runner.world.state_hash()
	for test_case: Dictionary in cases:
		var args: Array = test_case["args"]
		var result: Result = rig.module.request_forge_goods(args[0], args[1], args[2])
		assert_false(result.ok, "%s: deveria falhar." % test_case["label"])
		assert_eq(result.code, test_case["code"], test_case["label"])
		assert_eq(rig.module_bytes(), bytes_before, "%s: a falha não pode mudar o save." % test_case["label"])
		assert_eq(rig.runner.world.state_hash(), hash_before, "%s: nem o hash do mundo." % test_case["label"])
	var refused: Result = rig.module.request_forge_goods(player, BREAD, 1)
	for fragment: String in ["request_forge_goods", "'bread'", "'player'"]:
		assert_string_contains(refused.message, fragment, "A mensagem diz o que falhou, onde e o esperado: cita %s." % fragment)
	assert_string_contains(rig.module.request_forge_goods(npc, METAL, 1).message, "'npc'", "A do tipo que não forja cita o tipo.")
	assert_eq(rig.held(player, METAL), HELD, "O saldo do jogador não mudou.")
	assert_eq(rig.held(npc, METAL), NPC_HELD, "Nem o do NPC.")


func test_a_new_row_only_by_json_lets_another_kind_forge_and_without_the_list_nobody_forges() -> void:
	var rig: ResourceRig = _rig()
	var player: int = _player(rig)
	var npc: int = _npc(rig)
	assert_eq(rig.module.request_forge_goods(npc, METAL, 1).code, EconomyCodes.NOT_FORGEABLE, "Antes da linha nova o NPC não forja.")
	var rows: Array[Dictionary] = [
		{"id": "forge_metal__player", "good_id": METAL, "owner_kind_id": "player"},
		{"id": "forge_metal__npc", "good_id": METAL, "owner_kind_id": "npc"},
		{"id": "forge_bread__player", "good_id": BREAD, "owner_kind_id": "player"},
	]
	var tables: Dictionary[String, Array] = {}
	tables[ForgeableGoodLoader.FORGEABLE_TABLE] = rows
	var loaded: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.from_tables(tables, DATA_DIR, rig.definitions.goods, rig.definitions.kinds)
	assert_true(loaded.result.ok, loaded.result.message)
	rig.definitions.forgeable_goods = loaded.entries
	assert_true(rig.module.request_forge_goods(npc, METAL, 1).ok, "Com a linha nova o NPC forja: só dados, nenhuma linha de código mudou.")
	assert_true(rig.module.request_forge_goods(player, BREAD, 2).ok, "E o jogador forja o outro bem.")
	assert_eq(_destroyed_of(rig, METAL), {"forged": 1})
	assert_eq(_destroyed_of(rig, BREAD), {"forged": 2})
	assert_eq(rig.module.request_forge_goods(npc, BREAD, 1).code, EconomyCodes.NOT_FORGEABLE, "A linha vale para o par (bem, tipo): o NPC não forja pão.")
	assert_true(rig.module.request_forge_goods(player, METAL, 1).ok, "As linhas antigas seguem valendo.")
	rig.definitions.forgeable_goods = [] as Array[ForgeableGoodDef]
	assert_eq(rig.module.request_forge_goods(player, METAL, 1).code, EconomyCodes.NOT_FORGEABLE, "Sem a lista ninguém forja.")
	assert_eq(EconomyDefinitions.new().forgeable_goods.size(), 0, "A lista nasce vazia nas definições novas.")


func test_a_dead_owner_of_a_kind_that_forges_is_refused_by_the_goods_failure() -> void:
	var rig: ResourceRig = _rig()
	var npc: int = _npc(rig)
	var tables: Dictionary[String, Array] = {}
	var rows: Array[Dictionary] = [{"id": "forge_metal__npc", "good_id": METAL, "owner_kind_id": "npc"}]
	tables[ForgeableGoodLoader.FORGEABLE_TABLE] = rows
	rig.definitions.forgeable_goods = ForgeableGoodLoader.from_tables(tables, DATA_DIR, rig.definitions.goods, rig.definitions.kinds).entries
	assert_true(rig.module.request_forge_goods(npc, METAL, 1).ok, "Vivo, o NPC forja.")
	rig.runner.world.context.events.publish(NpcDied.new(npc, "test", 0))
	rig.runner.world.context.events.dispatch()
	var bytes_before: String = rig.module_bytes()
	var result: Result = rig.module.request_forge_goods(npc, METAL, 1)
	assert_eq(result.code, EconomyCodes.OWNER_CLOSED, "Morto, o dono é recusado pela falha de bens (a conferência do GoodsStore).")
	assert_eq(rig.module_bytes(), bytes_before, "E nada mudou.")


func test_the_conservation_closes_with_forged_and_the_save_and_load_keep_the_destroyed_total() -> void:
	var rig: ResourceRig = _rig()
	var player: int = _player(rig)
	assert_true(rig.module.request_forge_goods(player, METAL, 3).ok)
	assert_true(rig.module.peek_goods_conservation().ok, "A conservação de bens fecha com o destruído `forged`.")
	var row: Dictionary = _row_of(rig, METAL)
	assert_eq(row["destroyed"], 3, "O forjado entra em `destruído` do bem.")
	assert_eq(row["in_stock"], row["created"] - 3, "Em estoque = criado − destruído.")
	assert_true(row["ok"])
	var bytes: String = rig.module_bytes()
	var loaded_rig: ResourceRig = _rig(rig.module.serialize())
	assert_eq(loaded_rig.module_bytes(), bytes, "A carga devolve os mesmos bytes.")
	assert_eq(_destroyed_of(loaded_rig, METAL), {"forged": 3}, "O total destruído volta do save.")
	assert_true(loaded_rig.module.peek_goods_conservation().ok)
	assert_true(loaded_rig.module.request_forge_goods(player, METAL, 2).ok, "O jogador carregado segue forjando.")
	assert_eq(_destroyed_of(loaded_rig, METAL), {"forged": 5}, "O total soma ao que veio do save.")
	assert_eq(_row_of(loaded_rig, METAL)["destroyed"], 5)
	assert_true(loaded_rig.module.peek_goods_conservation().ok)


func test_the_economy_does_not_cite_the_character() -> void:
	var names: Array[String] = []
	for path: String in _gd_files(CHARACTER_DIR):
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("class_name "):
				names.append(line.substr("class_name ".length()).strip_edges().split(" ")[0])
	assert_gt(names.size(), 5, "Achou as classes do `character` (para a conferência abaixo não ser vazia).")
	var patterns: Dictionary[String, RegEx] = {}
	for class_name_text: String in names:
		patterns[class_name_text] = RegEx.create_from_string("\\b%s\\b" % class_name_text)
	var economy_files: Array[String] = _gd_files(ECONOMY_DIR)
	assert_gt(economy_files.size(), 50, "Achou os arquivos da economia.")
	var violations: Array[String] = []
	for path: String in economy_files:
		var number: int = 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			if line.strip_edges().begins_with("#"):
				continue
			if line.to_lower().contains("character"):
				violations.append("%s:%d cita 'character'" % [path, number])
			for class_name_text: String in names:
				if patterns[class_name_text].search(line) != null:
					violations.append("%s:%d cita a classe %s do character" % [path, number, class_name_text])
	assert_eq(violations, [] as Array[String], "Nenhuma linha de código da economia cita o `character` (DEC-193; regra 4.17).")


func _gd_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return files
	for sub: String in dir.get_directories():
		files.append_array(_gd_files(dir_path.path_join(sub)))
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			files.append(dir_path.path_join(file_name))
	return files
