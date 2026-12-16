extends GutTest
## LW-160b2 (docs/modules/economy.md, 18.10): os nós de recurso no módulo `economy`. A chave `resource_nodes` do save só existe depois do primeiro uso (um jogo novo salva e entra no hash como antes: DEC-175), a ida e volta pelo JSON com nós abertos em momentos diferentes, o `on_load` que recusa o bloco ruim SEM mexer no estado (mensagem apontando o nó), o `validate` e as consultas `peek_resource_node` e `peek_resource_nodes` (projetam sem escrever, em cópias e em ordem). Como a coleta ainda não tem comando
## público (160c), os nós entram no módulo pelo save: o estado é montado à mão (`ResourceRig`) e carregado por `on_load`. Economia REAL (data/economy).

const START: int = 1000
const LATER: int = 1400
const WOOD: String = ResourceRig.WOOD
const ORE: String = ResourceRig.ORE
## S5b: o terceiro nó dos dados reais (o minério de ferro), que vem antes do minério na ordem crescente de `node_id`.
const IRON: String = "node_iron_c"
const KEY: String = EconomyPersistence.KEY_RESOURCE_NODES

var _rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: ResourceRig in _rigs:
		rig.release()
	_rigs.clear()


func _track(rig: ResourceRig) -> ResourceRig:
	_rigs.append(rig)
	return rig


func _through_json(data: Dictionary) -> Dictionary:
	# Variant: o JSON devolve qualquer tipo; aqui o formato é conhecido (um objeto).
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	var copy: Dictionary = parsed
	return copy


func _bytes(module: EconomyModule) -> String:
	return JSON.stringify(module.serialize(), "", true, true)


## O jogo com os dois nós abertos em momentos diferentes: a madeira às 1000 (30 levados: 10 sobram, relógio 1000) e o minério às 1300 (10 levados às 1305: 20 sobram, relógio 1305), mais um dono `player` (de outro tipo, para os testes de recusa).
func _scenario() -> ResourceRig:
	var rig: ResourceRig = ResourceRig.build()
	assert_true(rig.open(WOOD, 1000).ok)
	assert_true(rig.take(WOOD, 30, 1000).ok)
	assert_true(rig.open(ORE, 1300).ok)
	assert_true(rig.take(ORE, 10, 1305).ok)
	rig.player()
	return rig


## O bloco `economy` do estado montado à mão, como o JSON do save o devolve.
func _block(rig: ResourceRig) -> Dictionary:
	return _through_json(EconomyPersistence.serialize(rig.state))


func _with_nodes(block: Dictionary, nodes: Variant) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	copy[KEY] = nodes
	return copy


func _row(block: Dictionary, node_id: String, changes: Dictionary) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	((copy[KEY] as Dictionary)[node_id] as Dictionary).merge(changes, true)
	return copy


func _without(block: Dictionary, node_id: String, field: String) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	((copy[KEY] as Dictionary)[node_id] as Dictionary).erase(field)
	return copy


func _renamed(block: Dictionary, node_id: String, new_id: String) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	var rows: Dictionary = copy[KEY]
	rows[new_id] = rows[node_id]
	rows.erase(node_id)
	return copy


func _problems(rig: ResourceRig) -> String:
	return " | ".join(EconomyPersistence.validation_problems(rig.state))


func test_a_new_game_saves_and_hashes_as_before_and_the_key_appears_only_after_the_first_use() -> void:
	var with_nodes: ResourceRig = _track(ResourceRig.with_module(START))
	var without: ResourceRig = _track(ResourceRig.with_module(START, {}, false))
	assert_false(with_nodes.module.serialize().has(KEY), "um jogo novo não tem a chave")
	assert_eq(_bytes(with_nodes.module), _bytes(without.module), "as definições dos nós não mudam o estado: os mesmos bytes do jogo sem elas")
	assert_eq(with_nodes.runner.world.state_hash(), without.runner.world.state_hash(), "e o mesmo hash")
	assert_false(with_nodes.module.peek_resource_node(WOOD).opened, "a consulta não abre o nó")
	assert_false(with_nodes.module.serialize().has(KEY), "nem grava nada")
	assert_eq(without.module.peek_resource_node(WOOD).result.code, EconomyCodes.UNKNOWN_NODE, "sem as definições dos nós, o nó é desconhecido")
	var in_use: ResourceRig = ResourceRig.build()
	in_use.player()
	assert_false(EconomyPersistence.serialize(in_use.state).has(KEY), "com a economia em uso e nenhum nó aberto, a chave não existe")
	assert_true(in_use.open(WOOD, START).ok)
	assert_true(EconomyPersistence.serialize(in_use.state).has(KEY), "depois do primeiro uso, a chave aparece")
	var loaded: ResourceRig = _track(ResourceRig.with_module(START, _block(_scenario())))
	assert_true(loaded.module.serialize().has(KEY))
	assert_ne(loaded.runner.world.state_hash(), with_nodes.runner.world.state_hash(), "e o hash passa a refletir os nós")


func test_the_save_round_trip_keeps_hash_stock_clock_and_order() -> void:
	var source: ResourceRig = _scenario()
	var block: Dictionary = _block(source)
	var nodes: Dictionary = block[KEY]
	assert_eq(Array(nodes.keys()), [ORE, WOOD], "por node_id crescente")
	var first: ResourceRig = _track(ResourceRig.with_module(LATER, block))
	var saved: Dictionary = first.module.serialize()
	assert_eq(JSON.stringify(saved, "", true, true), JSON.stringify(EconomyPersistence.serialize(source.state), "", true, true), "o módulo guarda os mesmos bytes do estado montado")
	var second: ResourceRig = _track(ResourceRig.with_module(LATER, _through_json(saved)))
	assert_eq(_bytes(second.module), _bytes(first.module), "ida e volta pelo JSON: os mesmos bytes")
	assert_eq(second.runner.world.state_hash(), first.runner.world.state_hash(), "e o mesmo hash")
	var rows: Dictionary = second.module.serialize()[KEY]
	assert_eq((rows[WOOD] as Dictionary)["last_regrow_minute"], 1000, "o relógio da madeira, aberta às 1000")
	assert_eq((rows[ORE] as Dictionary)["last_regrow_minute"], 1305, "o relógio do minério, aberto às 1300 e mexido às 1305")
	var held: Dictionary = {}
	for row: Dictionary in second.module.peek_inventory(int((rows[WOOD] as Dictionary)["owner_id"])).rows:
		held[row["good_id"]] = row["quantity"]
	assert_eq(held, {"wood": 10}, "o estoque do nó é o inventário do dono")
	for node_id: String in [WOOD, ORE]:
		assert_eq(second.module.peek_resource_node(node_id).stock, first.module.peek_resource_node(node_id).stock, node_id)
	assert_true(second.module.peek_goods_conservation().ok, "os bens fecham, com o `regrowth` do save")
	for problem: String in second.module.validate():
		assert_false(problem.begins_with("[resource_node]"), problem)


func test_on_load_refuses_a_bad_block_and_keeps_the_state() -> void:
	var source: ResourceRig = _scenario()
	var good: Dictionary = _block(source)
	var rig: ResourceRig = _track(ResourceRig.with_module(LATER, good))
	var saved: String = _bytes(rig.module)
	var hash_before: String = rig.runner.world.state_hash()
	var ore_row: Dictionary = (good[KEY] as Dictionary)[ORE]
	# [bloco ruim, trecho que a mensagem tem de ter]
	var cases: Array[Array] = [
		[_renamed(good, ORE, "node_zzz"), "node_zzz"],
		[_row(good, ORE, {"owner_id": 9999}), "9999"],
		[_row(good, ORE, {"owner_id": source.player()}), "'player'"],
		[_row(good, ORE, {"owner_id": source.owner_of(WOOD)}), "já é do nó"],
		[_row(good, ORE, {"owner_id": 0}), "owner_id"],
		[_row(good, ORE, {"owner_id": "x"}), "owner_id"],
		[_row(good, ORE, {"owner_id": 1.5}), "owner_id"],
		[_row(good, ORE, {"last_regrow_minute": -5}), "last_regrow_minute"],
		[_row(good, ORE, {"last_regrow_minute": "1305"}), "last_regrow_minute"],
		[_without(good, ORE, "last_regrow_minute"), "last_regrow_minute"],
		[_row(good, ORE, {"extra": 1}), "extra"],
		[_with_nodes(good, {"": ore_row}), "chave"],
		[_with_nodes(good, {}), "vazio"],
		[_with_nodes(good, []), "objeto"],
		[_with_nodes(good, {ORE: 5}), "objeto"],
	]
	for entry: Array in cases:
		var bad: Dictionary = entry[0]
		var needle: String = entry[1]
		var refused: Result = rig.module.on_load(bad)
		assert_false(refused.ok, "recusa: %s" % needle)
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE, needle)
		assert_string_contains(refused.message, needle)
		assert_eq(_bytes(rig.module), saved, "o estado ficou intacto (%s)" % needle)
		assert_eq(rig.runner.world.state_hash(), hash_before, "e o hash também (%s)" % needle)
	assert_string_contains(rig.module.on_load(_renamed(good, ORE, "node_zzz")).message, KEY, "a mensagem aponta a chave do bloco")


func test_validate_points_at_the_node_when_the_state_is_broken() -> void:
	var over: ResourceRig = ResourceRig.build()
	assert_true(over.open(WOOD, START).ok)
	assert_true(over.state.goods.create(over.owner_of(WOOD), "wood", 1, GoodsStore.REASON_PRODUCED).ok, "alguém pôs mais um no dono do nó")
	var text: String = _problems(over)
	for needle: String in ["[resource_node]", WOOD, "41", "max_stock"]:
		assert_string_contains(text, needle)
	var fresh: EconomyState = EconomyState.new(over.definitions, NeutralTradeRules.new(), true)
	var refused: Result = EconomyPersistence.load_into(fresh, _block(over))
	assert_false(refused.ok, "o mesmo estado, como save, não carrega")
	assert_eq(refused.code, EconomyCodes.INVALID_SAVE)
	assert_string_contains(refused.message, WOOD)
	var wrong_kind: ResourceRig = ResourceRig.build()
	assert_true(wrong_kind.state.nodes.add(ORE, wrong_kind.player(), START))
	assert_string_contains(_problems(wrong_kind), "'player'")
	var no_owner: ResourceRig = ResourceRig.build()
	assert_true(no_owner.state.nodes.add(ORE, 9999, START))
	assert_string_contains(_problems(no_owner), "9999")
	var negative: ResourceRig = ResourceRig.build()
	assert_true(negative.open(WOOD, START).ok)
	assert_true(negative.state.nodes.set_last_regrow_minute(WOOD, -5))
	assert_string_contains(_problems(negative), "last_regrow_minute")
	var unknown: ResourceRig = ResourceRig.build()
	assert_true(unknown.state.nodes.add("node_zzz", unknown.player(), START))
	assert_string_contains(_problems(unknown), "node_zzz")
	var healthy: ResourceRig = _scenario()
	assert_eq(_problems(healthy), "", "o estado são não tem problema")


func test_the_peeks_project_without_writing_and_come_in_copies_in_order() -> void:
	var source: ResourceRig = _scenario()
	var rig: ResourceRig = _track(ResourceRig.with_module(LATER, _block(source)))
	var saved: String = _bytes(rig.module)
	var hash_before: String = rig.runner.world.state_hash()
	var wood: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node(WOOD)
	var ore: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node(ORE)
	assert_true(wood.result.ok)
	# Madeira: 10 em estoque e relógio 1000; em 1400 são 6 períodos (+12): 22, e a próxima em 1360 + 60.
	assert_eq([wood.node_id, wood.opened, wood.good_id, wood.stock, wood.max_stock, wood.next_regrow_minute], [WOOD, true, "wood", 22, 40, 1420])
	# Minério: 20 em estoque e relógio 1305; em 1400 é 1 período (+1): 21, e a próxima em 1365 + 60.
	assert_eq([ore.node_id, ore.opened, ore.good_id, ore.stock, ore.max_stock, ore.next_regrow_minute], [ORE, true, "ore", 21, 30, 1425])
	assert_eq(_bytes(rig.module), saved, "projetar não escreve")
	assert_eq(rig.runner.world.state_hash(), hash_before, "nem muda o hash")
	assert_eq(((rig.module.serialize()[KEY] as Dictionary)[WOOD] as Dictionary)["last_regrow_minute"], 1000, "o relógio do nó continua o gravado")
	assert_true(source.materialize(WOOD, LATER).ok)
	assert_true(source.materialize(ORE, LATER).ok)
	assert_eq([source.stock_of(WOOD), source.last_of(WOOD) + 60], [wood.stock, wood.next_regrow_minute], "o número projetado é o que a materialização depois cria")
	assert_eq([source.stock_of(ORE), source.last_of(ORE) + 60], [ore.stock, ore.next_regrow_minute])
	var all: ResourceNodeReplies.ResourceNodesQuery = rig.module.peek_resource_nodes()
	assert_true(all.result.ok)
	var order: Array[String] = []
	for row: ResourceNodeReplies.ResourceNodeQuery in all.rows:
		order.append(row.node_id)
	assert_eq(order, [IRON, ORE, WOOD], "por node_id crescente")
	wood.stock = 999
	all.rows[1].stock = 999
	all.rows.clear()
	assert_eq(rig.module.peek_resource_node(WOOD).stock, 22, "mexer na resposta não mexe no estado")
	assert_eq(rig.module.peek_resource_node(ORE).stock, 21)
	assert_eq(rig.module.peek_resource_nodes().rows.size(), 3)
	assert_eq(_bytes(rig.module), saved)
	var unknown: ResourceNodeReplies.ResourceNodeQuery = rig.module.peek_resource_node("node_nope")
	assert_false(unknown.result.ok)
	assert_eq(unknown.result.code, EconomyCodes.UNKNOWN_NODE)


func test_unopened_nodes_show_full_stock_and_a_bare_module_refuses_unknown_nodes() -> void:
	var source: ResourceRig = ResourceRig.build()
	assert_true(source.open(WOOD, START).ok)
	var rig: ResourceRig = _track(ResourceRig.with_module(LATER, _block(source)))
	var rows: Array[ResourceNodeReplies.ResourceNodeQuery] = rig.module.peek_resource_nodes().rows
	assert_eq([rows[0].node_id, rows[0].opened, rows[0].stock, rows[0].max_stock, rows[0].next_regrow_minute], [IRON, false, 30, 30, RegrowthRule.NONE], "o minério de ferro ainda não abriu: cheio e sem próxima")
	assert_eq([rows[1].node_id, rows[1].opened, rows[1].stock, rows[1].max_stock, rows[1].next_regrow_minute], [ORE, false, 30, 30, RegrowthRule.NONE], "o minério ainda não abriu: cheio e sem próxima")
	assert_eq([rows[2].node_id, rows[2].opened, rows[2].stock, rows[2].next_regrow_minute], [WOOD, true, 40, RegrowthRule.NONE], "a madeira abriu e segue cheia")
	var bare: EconomyModule = EconomyModule.new()
	var refused: ResourceNodeReplies.ResourceNodeQuery = bare.peek_resource_node(WOOD)
	assert_false(refused.result.ok)
	assert_eq(refused.result.code, EconomyCodes.UNKNOWN_NODE, "sem definições, o nó é desconhecido")
	assert_true(bare.peek_resource_nodes().result.ok)
	assert_eq(bare.peek_resource_nodes().rows.size(), 0)
	var no_clock: EconomyModule = EconomyModule.new(false, source.definitions)
	var view: ResourceNodeReplies.ResourceNodeQuery = no_clock.peek_resource_node(WOOD)
	assert_true(view.result.ok, "sem `setup` o relógio é 0 e a consulta ainda responde")
	assert_eq([view.opened, view.stock], [false, 40])


func test_the_debug_summary_gains_the_node_count_only_when_the_book_is_not_pristine() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_false(EconomyPersistence.summary(rig.state).has("resource_nodes"), "livro virgem: o resumo é o de sempre (AGENTS 4.15)")
	assert_true(rig.open(WOOD, START).ok)
	assert_eq(EconomyPersistence.summary(rig.state)["resource_nodes"], 1)
	assert_true(rig.open(ORE, START).ok)
	assert_eq(EconomyPersistence.summary(rig.state)["resource_nodes"], 2)
	var loaded: ResourceRig = _track(ResourceRig.with_module(LATER, _block(rig)))
	assert_eq(loaded.module.debug_summary()["resource_nodes"], 2, "o módulo mostra o mesmo")
	var fresh: ResourceRig = _track(ResourceRig.with_module(START))
	assert_false(fresh.module.debug_summary().has("resource_nodes"), "jogo novo: sem a chave")


func test_the_book_accepts_the_boundary_values_and_refuses_one_step_outside() -> void:
	var book: ResourceNodeBook = ResourceNodeBook.new()
	var edge: Dictionary = {WOOD: {"owner_id": IdGenerator.FIRST_ID, "last_regrow_minute": 0}, ORE: {"owner_id": IdGenerator.MAX_ID, "last_regrow_minute": 0}}
	var accepted: Result = book.load_from(edge)
	assert_true(accepted.ok, accepted.message)
	assert_eq(book.serialize(), edge, "os limites de dentro entram: dono de FIRST_ID a MAX_ID e relógio 0")
	for changes: Dictionary in [{"owner_id": IdGenerator.NO_ID}, {"owner_id": IdGenerator.MAX_ID + 1}, {"last_regrow_minute": -1}]:
		var bad: Dictionary = {WOOD: {"owner_id": IdGenerator.FIRST_ID, "last_regrow_minute": 0}}
		(bad[WOOD] as Dictionary).merge(changes, true)
		var refused: Result = ResourceNodeBook.new().load_from(bad)
		assert_false(refused.ok, "um passo para fora: %s" % str(changes))
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE)


func test_the_book_load_is_all_or_nothing() -> void:
	var book: ResourceNodeBook = ResourceNodeBook.new()
	assert_true(book.add(WOOD, 7, 5))
	var before: Dictionary = book.serialize()
	# O minério (lido primeiro, por ordem de id) é válido e a madeira, no meio da leitura, não: nada do que já foi lido pode ficar.
	var refused: Result = book.load_from({ORE: {"owner_id": 8, "last_regrow_minute": 9}, WOOD: {"owner_id": "x", "last_regrow_minute": 1}})
	assert_false(refused.ok)
	assert_eq(book.serialize(), before, "o livro ficou como estava")
	assert_eq(book.node_ids(), [WOOD])
	assert_null(book.row_of(ORE), "e a linha válida lida antes do erro não entrou")
