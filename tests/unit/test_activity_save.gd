extends GutTest
## LW-160c1 (docs/modules/economy.md, 18.10): a atividade do jogador no módulo `economy`. A chave `activities` do save só existe com atividade (um jogo novo salva e entra no hash como antes: DEC-175), a ida e volta pelo JSON, o `on_load` que recusa o bloco ruim SEM mexer no estado (mensagem apontando o dono), o `validate` (dono desconhecido, fechado e de outro tipo; nó e patamar fora dos dados), o resumo de depuração e a consulta `peek_activity` (cópia, só leitura, tempo restante nunca negativo). Como a coleta ainda não tem comando público (160c2), a atividade entra no módulo pelo save: o estado é montado à mão (`ResourceRig`) e carregado por `on_load`. Economia REAL (data/economy).

const START: int = 1000
const WOOD: String = ResourceRig.WOOD
const ORE: String = ResourceRig.ORE
const TIER: String = ResourceRig.TIER
const GATHER: String = ActivityBook.ACTIVITY_GATHER
const KEY: String = EconomyPersistence.KEY_ACTIVITIES
## Os donos do cenário: dois jogadores (o de ID maior parte primeiro) e um `npc`, sem atividade, para os testes de recusa.
const BIG: int = 12
const SMALL: int = 7
const NPC: int = 50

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


## O estado montado à mão com duas atividades (a do jogador 12, de 100 a 110, e a do 7, de 90 a 190) e um `npc`.
func _scenario() -> ResourceRig:
	var rig: ResourceRig = ResourceRig.build()
	for owner_id: int in [BIG, SMALL]:
		assert_true(rig.state.book.open_owner(owner_id, ActivityBook.KIND_PLAYER).ok)
	assert_true(rig.state.book.open_owner(NPC, "npc").ok)
	assert_true(rig.state.activities.begin(BIG, GATHER, WOOD, 100, 110, TIER, 5))
	assert_true(rig.state.activities.begin(SMALL, GATHER, ORE, 90, 190, "master", 30))
	return rig


## O bloco `economy` do estado montado à mão, como o JSON do save o devolve.
func _block(rig: ResourceRig) -> Dictionary:
	return _through_json(EconomyPersistence.serialize(rig.state))


func _with_activities(block: Dictionary, activities: Variant) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	copy[KEY] = activities
	return copy


func _row(block: Dictionary, owner_id: int, changes: Dictionary) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	((copy[KEY] as Dictionary)[str(owner_id)] as Dictionary).merge(changes, true)
	return copy


func _renamed(block: Dictionary, owner_id: int, new_id: int) -> Dictionary:
	var copy: Dictionary = block.duplicate(true)
	var rows: Dictionary = copy[KEY]
	rows[str(new_id)] = rows[str(owner_id)]
	rows.erase(str(owner_id))
	return copy


func _problems(rig: ResourceRig) -> String:
	return " | ".join(EconomyPersistence.validation_problems(rig.state))


## Os problemas do `validate` para UMA atividade do dono `owner_id` (aberto como `owner_kind`, e fechado se `close`; vazio = nunca aberto).
func _problems_with(owner_id: int, owner_kind: String, close: bool, node_id: String, tier_id: String) -> String:
	var rig: ResourceRig = ResourceRig.build()
	if not owner_kind.is_empty():
		assert_true(rig.state.book.open_owner(owner_id, owner_kind).ok)
		if close:
			assert_true(rig.state.book.close_owner(owner_id).ok)
	assert_true(rig.state.activities.begin(owner_id, GATHER, node_id, 100, 110, tier_id, 5))
	return _problems(rig)


func test_a_new_game_saves_as_before_and_the_key_appears_only_with_an_activity() -> void:
	var fresh: ResourceRig = _track(ResourceRig.with_module(START))
	assert_false(fresh.module.serialize().has(KEY), "um jogo novo não tem a chave")
	var fresh_bytes: String = _bytes(fresh.module)
	var fresh_hash: String = fresh.runner.world.state_hash()
	assert_false(fresh.module.peek_activity(SMALL).active)
	assert_eq([_bytes(fresh.module), fresh.runner.world.state_hash()], [fresh_bytes, fresh_hash], "a consulta não grava nada")
	var in_use: ResourceRig = ResourceRig.build()
	in_use.player()
	var before: String = in_use.bytes()
	assert_false(EconomyPersistence.serialize(in_use.state).has(KEY), "com a economia em uso e sem atividade, a chave não existe")
	var plain: ResourceRig = _track(ResourceRig.with_module(START, _block(in_use)))
	assert_false(plain.module.serialize().has(KEY), "o bloco sem a chave carrega e o livro nasce virgem (e atribuído)")
	assert_false(plain.module.peek_activity(in_use.player()).active)
	assert_true(in_use.begin_gather(WOOD, START, START + 10))
	assert_true(EconomyPersistence.serialize(in_use.state).has(KEY), "com atividade a chave aparece")
	assert_ne(in_use.bytes(), before)
	assert_true(in_use.state.activities.end(in_use.player()))
	assert_eq(in_use.bytes(), before, "sem atividade, os mesmos bytes de antes: o livro virgem não deixa rastro")
	var loaded: ResourceRig = _track(ResourceRig.with_module(START, _block(_scenario())))
	assert_true(loaded.module.serialize().has(KEY))
	assert_ne(loaded.runner.world.state_hash(), fresh_hash, "e o hash passa a refletir a atividade")


func test_the_save_round_trip_keeps_hash_rows_and_order() -> void:
	var source: ResourceRig = _scenario()
	var rig: ResourceRig = _track(ResourceRig.with_module(START, _block(source)))
	var saved: Dictionary = rig.module.serialize()
	assert_eq((saved[KEY] as Dictionary).keys(), ["7", "12"], "o ID do dono em texto, por ID crescente")
	assert_eq(saved[KEY], EconomyPersistence.serialize(source.state)[KEY], "as mesmas atividades que foram salvas")
	var again: ResourceRig = _track(ResourceRig.with_module(START, _through_json(saved)))
	assert_eq(_bytes(again.module), _bytes(rig.module), "ida e volta pelo JSON: os mesmos bytes")
	assert_eq(again.runner.world.state_hash(), rig.runner.world.state_hash(), "e o mesmo hash")
	var big: ActivityReplies.ActivityQuery = again.module.peek_activity(BIG)
	assert_eq([big.active, big.kind, big.target_id, big.started_minute, big.ends_minute, big.tier_id, big.quantity], [true, GATHER, WOOD, 100, 110, TIER, 5])
	assert_eq([again.module.peek_activity(SMALL).target_id, again.module.peek_activity(SMALL).tier_id, again.module.peek_activity(SMALL).quantity], [ORE, "master", 30])
	assert_eq(again.module.validate(), [] as Array[String], "o módulo carregado confere")


func test_on_load_refuses_a_bad_block_and_keeps_the_state() -> void:
	var good: Dictionary = _block(_scenario())
	var rig: ResourceRig = _track(ResourceRig.with_module(START, good))
	var saved: String = _bytes(rig.module)
	var hash_before: String = rig.runner.world.state_hash()
	var closed: Dictionary = good.duplicate(true)
	((closed["owners"] as Dictionary)[str(BIG)] as Dictionary)["closed"] = true
	# [bloco ruim, trecho que a mensagem tem de ter]
	var cases: Array[Array] = [
		[_with_activities(good, {}), "vazio"],
		[_with_activities(good, []), "objeto"],
		[_with_activities(good, {str(BIG): 5}), "o dono 12: esperado um objeto"],
		[_renamed(good, BIG, 9999), "o dono 9999 não existe"],
		[_renamed(good, BIG, NPC), "o dono 50 é do tipo 'npc'; esperado 'player'"],
		[closed, "o dono 12 está fechado"],
		[_row(good, BIG, {"target_id": "node_zzz"}), "o dono 12: o nó 'node_zzz'"],
		[_row(good, BIG, {"tier_id": "tier_zzz"}), "o dono 12: o patamar 'tier_zzz'"],
		[_row(good, BIG, {"quantity": 0}), "o dono 12: 'quantity' é 0"],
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
		assert_true(rig.module.peek_activity(BIG).active, "e a atividade também (%s)" % needle)
	assert_string_contains(rig.module.on_load(_renamed(good, BIG, 9999)).message, KEY, "a mensagem das conferências cruzadas aponta a chave do bloco")
	var unknown: Dictionary = good.duplicate(true)
	unknown["zzz"] = {}
	assert_string_contains(rig.module.on_load(unknown).message, "'resource_nodes', 'activities', 'contracts', 'caravans' e 'trade_flow'", "a chave nova vem logo depois de `resource_nodes` e antes de `contracts` na mensagem")


func test_validate_points_at_the_activity_when_the_state_is_broken() -> void:
	assert_eq(_problems_with(7, "player", false, WOOD, TIER), "", "dono do tipo certo, nó e patamar reais: sem problema")
	assert_eq(_problems(ResourceRig.build()), "", "livro virgem: sem problema")
	assert_string_contains(_problems_with(9999, "", false, WOOD, TIER), "[activity] o dono 9999 não existe")
	assert_string_contains(_problems_with(7, "player", true, WOOD, TIER), "[activity] o dono 7 está fechado")
	assert_string_contains(_problems_with(7, "npc", false, WOOD, TIER), "[activity] o dono 7 é do tipo 'npc'; esperado 'player'")
	assert_string_contains(_problems_with(7, "player", false, "node_zzz", TIER), "[activity] o dono 7: o nó 'node_zzz'")
	assert_string_contains(_problems_with(7, "player", false, WOOD, "tier_zzz"), "[activity] o dono 7: o patamar 'tier_zzz'")
	var bare: ResourceRig = _track(ResourceRig.with_module(START, {}, false))
	var refused: Result = bare.module.on_load(_block(_scenario()))
	assert_false(refused.ok, "um build sem os nós nem os patamares nos dados recusa a atividade que aponta um deles")
	assert_string_contains(refused.message, "não existe em resource_nodes.json")


func test_the_debug_summary_gains_the_activity_count_only_when_the_book_is_not_pristine() -> void:
	var rig: ResourceRig = ResourceRig.build()
	assert_false(EconomyPersistence.summary(rig.state).has("activities"), "livro virgem: o resumo é o de sempre (AGENTS 4.15)")
	assert_true(rig.begin_gather(WOOD, START, START + 10))
	assert_eq(EconomyPersistence.summary(rig.state)["activities"], 1)
	var loaded: ResourceRig = _track(ResourceRig.with_module(START, _block(_scenario())))
	assert_eq(loaded.module.debug_summary()["activities"], 2, "o módulo mostra o mesmo")
	var fresh: ResourceRig = _track(ResourceRig.with_module(START))
	assert_false(fresh.module.debug_summary().has("activities"), "jogo novo: sem a chave")


func test_peek_activity_is_empty_and_ok_without_activity_or_owner() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(START, _block(_scenario())))
	for owner_id: int in [NPC, 9999, IdGenerator.NO_ID]:
		var reply: ActivityReplies.ActivityQuery = rig.module.peek_activity(owner_id)
		assert_true(reply.result.ok, "nunca erro (dono %d)" % owner_id)
		assert_false(reply.active)
		assert_eq([reply.kind, reply.target_id, reply.tier_id], ["", "", ""])
		assert_eq([reply.started_minute, reply.ends_minute, reply.remaining_minutes, reply.quantity], [0, 0, 0, 0])


func test_peek_activity_counts_the_remaining_minutes_and_never_goes_negative() -> void:
	var block: Dictionary = _block(_scenario())
	# [agora, minutos que faltam ao jogador 12 (de 100 a 110)]
	for entry: Array in [[100, 10], [105, 5], [109, 1], [110, 0], [111, 0], [5000, 0]]:
		var now: int = entry[0]
		var rig: ResourceRig = _track(ResourceRig.with_module(now, block))
		var reply: ActivityReplies.ActivityQuery = rig.module.peek_activity(BIG)
		assert_true(reply.active)
		assert_eq(reply.remaining_minutes, entry[1], "agora %d" % now)
		assert_eq([reply.started_minute, reply.ends_minute], [100, 110], "a linha não depende do relógio")


func test_peek_activity_is_a_copy_and_writes_nothing() -> void:
	var rig: ResourceRig = _track(ResourceRig.with_module(105, _block(_scenario())))
	var saved: String = _bytes(rig.module)
	var hash_before: String = rig.runner.world.state_hash()
	var reply: ActivityReplies.ActivityQuery = rig.module.peek_activity(BIG)
	reply.quantity = 999
	reply.target_id = "x"
	reply.ends_minute = 1
	var again: ActivityReplies.ActivityQuery = rig.module.peek_activity(BIG)
	assert_eq([again.quantity, again.target_id, again.ends_minute], [5, WOOD, 110], "mudar a resposta não muda o livro")
	assert_eq(_bytes(rig.module), saved, "a consulta não escreve")
	assert_eq(rig.runner.world.state_hash(), hash_before)
