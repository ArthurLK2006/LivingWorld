extends GutTest
## LW-148 T2a (docs/modules/economy.md, 18.3 e 18.11; DEC-156): o `GoodsStore.check_destroy` SÓ CONFERE (o `serialize` do inventário é igual antes e depois, aceite ou recuse) e recusa EXATAMENTE quando o `destroy` recusa, com os
## mesmos códigos e as mesmas mensagens (fonte ÚNICA da regra, como `check_transfer` e `transfer`). O motivo `forged` é aceito, entra em "destruído" e na conservação, e o save o relê. Usa os bens e os tipos de dono REAIS (data/economy).

const PLAYER: int = 1
const NPC: int = 2
const DEAD_NPC: int = 3
const MARKET: int = 4
const METAL: String = "metal"
const HELD: int = 6


func _loaded() -> GoodsLoader.LoadResult:
	var loaded: GoodsLoader.LoadResult = GoodsLoader.load_dir(GoodsLoader.DEFAULT_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded


## Os donos: o jogador, um NPC, um NPC que morreu (fechado, com bens) e um mercado.
func _book() -> OwnerBook:
	var book: OwnerBook = OwnerBook.new()
	assert_true(book.open_owner(PLAYER, "player").ok)
	assert_true(book.open_owner(NPC, "npc").ok)
	assert_true(book.open_owner(DEAD_NPC, "npc").ok)
	assert_true(book.open_owner(MARKET, "market").ok)
	return book


## Um inventário novo e idêntico a cada chamada: o jogador e o NPC morto com `HELD` de metal; o dono morto é fechado depois de receber.
func _store() -> GoodsStore:
	var book: OwnerBook = _book()
	var loaded: GoodsLoader.LoadResult = _loaded()
	var store: GoodsStore = GoodsStore.new(book, loaded.goods, loaded.kinds)
	assert_true(store.create(PLAYER, METAL, HELD, GoodsStore.REASON_GAME_START).ok)
	assert_true(store.create(DEAD_NPC, METAL, HELD, GoodsStore.REASON_GAME_START).ok)
	assert_true(store.create(MARKET, "bread", 10, GoodsStore.REASON_GAME_START).ok)
	assert_true(book.close_owner(DEAD_NPC).ok)
	return store


func _bytes(store: GoodsStore) -> String:
	return JSON.stringify(store.serialize(), "", true, true)


## Os casos: os que `destroy` recusa (com o código esperado) e os que aceita (`code` vazio).
func _cases() -> Array[Dictionary]:
	return [
		{"label": "dono desconhecido", "args": [99, METAL, 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.UNKNOWN_OWNER},
		{"label": "bem desconhecido", "args": [PLAYER, "gold", 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.UNKNOWN_GOOD},
		{"label": "dono fechado", "args": [DEAD_NPC, METAL, 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.OWNER_CLOSED},
		{"label": "saldo curto", "args": [PLAYER, METAL, HELD + 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.INSUFFICIENT_GOODS},
		{"label": "bem que o dono não tem", "args": [PLAYER, "bread", 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.INSUFFICIENT_GOODS},
		{"label": "motivo fora do conjunto", "args": [PLAYER, METAL, 1, "stolen"], "code": EconomyCodes.DATA_INVALID},
		{"label": "motivo de criação não destrói", "args": [PLAYER, METAL, 1, GoodsStore.REASON_PRODUCED], "code": EconomyCodes.DATA_INVALID},
		{"label": "motivo vazio", "args": [PLAYER, METAL, 1, ""], "code": EconomyCodes.DATA_INVALID},
		{"label": "quantidade zero", "args": [PLAYER, METAL, 0, GoodsStore.REASON_FORGED], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "quantidade negativa", "args": [PLAYER, METAL, -2, GoodsStore.REASON_FORGED], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "quantidade acima do teto", "args": [PLAYER, METAL, EconomyJson.MAX_SAFE_INTEGER + 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "ordem: bem desconhecido antes da quantidade", "args": [PLAYER, "gold", 0, "stolen"], "code": EconomyCodes.UNKNOWN_GOOD},
		{"label": "ordem: quantidade antes do motivo", "args": [PLAYER, METAL, 0, "stolen"], "code": EconomyCodes.BAD_QUANTITY},
		{"label": "ordem: motivo antes do dono", "args": [99, METAL, 1, "stolen"], "code": EconomyCodes.DATA_INVALID},
		{"label": "ordem: dono antes do saldo", "args": [DEAD_NPC, METAL, HELD + 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.OWNER_CLOSED},
		{"label": "ordem: dono desconhecido antes do saldo", "args": [99, METAL, HELD + 1, GoodsStore.REASON_FORGED], "code": EconomyCodes.UNKNOWN_OWNER},
		{"label": "aceita: forged, tudo que tem", "args": [PLAYER, METAL, HELD, GoodsStore.REASON_FORGED], "code": ""},
		{"label": "aceita: forged, uma unidade", "args": [PLAYER, METAL, 1, GoodsStore.REASON_FORGED], "code": ""},
		{"label": "aceita: consumed", "args": [PLAYER, METAL, 1, GoodsStore.REASON_CONSUMED], "code": ""},
		{"label": "aceita: maintenance", "args": [PLAYER, METAL, 1, GoodsStore.REASON_MAINTENANCE], "code": ""},
		{"label": "aceita: spoiled", "args": [PLAYER, METAL, 1, GoodsStore.REASON_SPOILED], "code": ""},
		{"label": "aceita: o mercado destrói o que tem", "args": [MARKET, "bread", 10, GoodsStore.REASON_FORGED], "code": ""},
	]


func test_check_destroy_never_writes_anything_accepting_or_refusing() -> void:
	var store: GoodsStore = _store()
	var before: String = _bytes(store)
	var hash_before: String = str(store.serialize().hash())
	for test_case: Dictionary in _cases():
		var args: Array = test_case["args"]
		var checked: Result = store.check_destroy(args[0], args[1], args[2], args[3])
		assert_eq(_bytes(store), before, "%s: o check_destroy não pode escrever (nem quando aceita)." % test_case["label"])
		assert_eq(checked.ok, test_case["code"] == "", "%s: aceita ou recusa como o esperado." % test_case["label"])
	assert_eq(str(store.serialize().hash()), hash_before, "O inventário inteiro segue igual.")
	assert_eq(store.total_by_reason(METAL, GoodsStore.REASON_FORGED), 0, "Nada foi destruído de fato.")
	assert_eq(store.quantity_of(PLAYER, METAL), HELD, "O saldo do jogador não mudou.")


func test_check_destroy_refuses_exactly_when_destroy_refuses_with_the_same_code_and_message() -> void:
	var checking: GoodsStore = _store()
	for test_case: Dictionary in _cases():
		var args: Array = test_case["args"]
		var checked: Result = checking.check_destroy(args[0], args[1], args[2], args[3])
		var destroyed: Result = _store().destroy(args[0], args[1], args[2], args[3])
		assert_eq(checked.ok, destroyed.ok, "%s: o check_destroy recusa exatamente quando o destroy recusa." % test_case["label"])
		assert_eq(checked.code, destroyed.code, "%s: o mesmo código." % test_case["label"])
		assert_eq(checked.message, destroyed.message, "%s: a mesma mensagem." % test_case["label"])
		assert_eq(checked.code, str(test_case["code"]), "%s: o código esperado (vazio quando aceita)." % test_case["label"])


func test_a_refused_destroy_changes_nothing_and_an_accepted_one_destroys_exactly_what_was_checked() -> void:
	var store: GoodsStore = _store()
	var before: String = _bytes(store)
	for test_case: Dictionary in _cases():
		var args: Array = test_case["args"]
		if test_case["code"] != "":
			assert_false(store.destroy(args[0], args[1], args[2], args[3]).ok, test_case["label"])
			assert_eq(_bytes(store), before, "%s: recusado não muda nada." % test_case["label"])
	assert_true(store.check_destroy(PLAYER, METAL, 4, GoodsStore.REASON_FORGED).ok)
	assert_true(store.destroy(PLAYER, METAL, 4, GoodsStore.REASON_FORGED).ok)
	assert_eq(store.quantity_of(PLAYER, METAL), HELD - 4, "Destruiu exatamente o que foi conferido.")
	assert_eq(store.total_by_reason(METAL, GoodsStore.REASON_FORGED), 4)
	assert_false(store.check_destroy(PLAYER, METAL, HELD - 3, GoodsStore.REASON_FORGED).ok, "Depois da destruição o saldo curto é recusado pelas duas.")


func test_forged_is_a_destroy_reason_that_counts_as_destroyed_in_the_conservation() -> void:
	assert_eq(GoodsStore.REASON_FORGED, "forged")
	assert_true(GoodsStore.DESTROY_REASONS.has(GoodsStore.REASON_FORGED), "O motivo entra no conjunto fechado de destruição.")
	assert_false(GoodsStore.CREATE_REASONS.has(GoodsStore.REASON_FORGED), "E não no de criação.")
	for kept: String in [GoodsStore.REASON_CONSUMED, GoodsStore.REASON_MAINTENANCE, GoodsStore.REASON_SPOILED]:
		assert_true(GoodsStore.DESTROY_REASONS.has(kept), "Os motivos de antes continuam: %s." % kept)
	var store: GoodsStore = _store()
	assert_true(store.destroy(PLAYER, METAL, 4, GoodsStore.REASON_FORGED).ok)
	assert_true(store.destroy(PLAYER, METAL, 1, GoodsStore.REASON_CONSUMED).ok)
	assert_eq(store.total_by_reason(METAL, GoodsStore.REASON_FORGED), 4)
	assert_eq(store.total_by_reason(METAL, GoodsStore.REASON_CONSUMED), 1)
	assert_true(store.is_conserved(), "A conservação fecha: criado − destruído = em estoque.")
	var rows: Array[Dictionary] = store.conservation_rows()
	var metal_row: Dictionary = {}
	for row: Dictionary in rows:
		if row["good_id"] == METAL:
			metal_row = row
	assert_eq(metal_row, {"good_id": METAL, "in_stock": 2 * HELD - 5, "created": 2 * HELD, "destroyed": 5, "ok": true}, "O forjado soma no destruído do bem.")


func test_the_save_keeps_the_forged_total_and_refuses_an_unknown_reason() -> void:
	var store: GoodsStore = _store()
	assert_true(store.destroy(PLAYER, METAL, 4, GoodsStore.REASON_FORGED).ok)
	var saved: Dictionary = store.serialize()
	assert_eq(saved["destroyed"][METAL], {GoodsStore.REASON_FORGED: 4}, "O save grava o destruído por motivo.")
	var loaded_store: GoodsStore = _store()
	assert_true(loaded_store.load_from(saved).ok, "O save com `forged` carrega.")
	assert_eq(loaded_store.total_by_reason(METAL, GoodsStore.REASON_FORGED), 4, "O total destruído volta do save.")
	assert_eq(_bytes(loaded_store), _bytes(store), "Os mesmos bytes depois da carga.")
	assert_true(loaded_store.is_conserved())
	var tampered: Dictionary = saved.duplicate(true)
	tampered["destroyed"][METAL] = {"forgedd": 4}
	var refused: Result = _store().load_from(tampered)
	assert_false(refused.ok, "Motivo fora do conjunto não carrega.")
	assert_eq(refused.code, EconomyCodes.INVALID_SAVE)
	var unbalanced: Dictionary = saved.duplicate(true)
	unbalanced["destroyed"][METAL] = {GoodsStore.REASON_FORGED: 3}
	assert_false(_store().load_from(unbalanced).ok, "Um total forjado que não fecha a conservação não carrega.")
