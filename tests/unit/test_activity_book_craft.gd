extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.11): o `ActivityBook` com a atividade `craft`. A linha `craft` grava e lê IGUAL, com `good_id` e `item_def_id` SÓ nela; as recusas são por tipo (a `craft` exige `good_id`, `item_def_id`, `target_id` = `recipe_id` e `quantity` de 1 ou mais; `tier_id` VAZIO só passa na `craft`); a linha `gather` fica IDÊNTICA byte a byte (sem campo novo) e um save antigo com coleta carrega; no máximo UMA atividade por dono, de qualquer tipo.


func _craft(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "craft", "target_id": "recipe_x", "started_minute": 10, "ends_minute": 40, "tier_id": "", "quantity": 3, "good_id": "metal", "item_def_id": "item_x"}
	row.merge(overrides, true)
	return row


func _gather(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "gather", "target_id": "node_wood_a", "started_minute": 1000, "ends_minute": 1010, "tier_id": "apprentice", "quantity": 3}
	row.merge(overrides, true)
	return row


func _without(row: Dictionary, key: String) -> Dictionary:
	var copy: Dictionary = row.duplicate()
	copy.erase(key)
	return copy


func test_craft_row_writes_and_reads_back_equal() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, ActivityBook.ACTIVITY_CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x"))
	var saved: Dictionary = book.serialize()
	assert_eq(saved, {"7": _craft()}, "os oito campos, os dois novos só na craft")
	var loaded: ActivityBook = ActivityBook.new()
	assert_true(loaded.load_from(saved).ok)
	assert_eq(loaded.serialize(), saved)
	var row: ActivityBook.ActivityRow = loaded.row_of(7)
	assert_eq([row.kind, row.target_id, row.tier_id, row.quantity, row.good_id, row.item_def_id], ["craft", "recipe_x", "", 3, "metal", "item_x"])
	assert_true(ActivityBook.ACTIVITY_KINDS.has("craft") and ActivityBook.ACTIVITY_KINDS.has("gather"))


func test_craft_row_refusals_by_kind_name_the_field() -> void:
	var cases: Array = [
		[{"7": _without(_craft(), "good_id")}, "o dono 7: falta o campo 'good_id'"],
		[{"7": _without(_craft(), "item_def_id")}, "o dono 7: falta o campo 'item_def_id'"],
		[{"7": _craft({"target_id": ""})}, "o dono 7: 'target_id' está vazio"],
		[{"7": _craft({"good_id": ""})}, "o dono 7: 'good_id' está vazio"],
		[{"7": _craft({"item_def_id": ""})}, "o dono 7: 'item_def_id' está vazio"],
		[{"7": _craft({"quantity": 0})}, "o dono 7: 'quantity' é 0; esperado 1 ou mais"],
		[{"7": _craft({"ends_minute": 5})}, "o dono 7: 'ends_minute' é 5"],
		[{"7": _craft({"extra": 1})}, "o dono 7: o campo 'extra' não existe"],
		[{"7": _craft({"good_id": 5})}, "o dono 7: 'good_id' deve ser um texto"],
	]
	for entry: Array in cases:
		var refused: Result = ActivityBook.new().load_from(entry[0])
		assert_false(refused.ok, str(entry[1]))
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE)
		assert_true(refused.message.contains(str(entry[1])), "esperado '%s' em: %s" % [entry[1], refused.message])


func test_empty_tier_id_passes_only_on_craft() -> void:
	assert_true(ActivityBook.new().load_from({"7": _craft({"tier_id": ""})}).ok, "a craft aceita o tier_id vazio")
	var refused: Result = ActivityBook.new().load_from({"7": _gather({"tier_id": ""})})
	assert_false(refused.ok, "a gather continua recusando")
	assert_true(refused.message.contains("o dono 7: 'tier_id' está vazio"), refused.message)
	var foreign: Result = ActivityBook.new().load_from({"7": _gather({"good_id": "metal"})})
	assert_false(foreign.ok, "a gather não aceita os campos da craft")
	assert_true(foreign.message.contains("o dono 7: o campo 'good_id' não existe"), foreign.message)


func test_gather_line_stays_identical_byte_for_byte() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, ActivityBook.ACTIVITY_GATHER, "node_wood_a", 1000, 1010, "apprentice", 3), "a chamada antiga, de 7 argumentos, segue valendo")
	assert_eq(JSON.stringify(book.serialize(), "", true, true), JSON.stringify({"7": _gather()}, "", true, true), "os mesmos bytes de antes da T2b")
	assert_eq(book.serialize()["7"].keys(), ActivityBook.FIELDS, "sem nenhum campo novo, nem vazio")
	var loaded: ActivityBook = ActivityBook.new()
	assert_true(loaded.load_from({"7": _gather()}).ok, "um save antigo com coleta carrega")
	assert_eq(JSON.stringify(loaded.serialize(), "", true, true), JSON.stringify({"7": _gather()}, "", true, true))
	assert_eq([loaded.row_of(7).good_id, loaded.row_of(7).item_def_id], ["", ""])


func test_one_activity_per_owner_across_kinds_and_non_canonical_duplicate_keys() -> void:
	var craft_first: ActivityBook = ActivityBook.new()
	assert_true(craft_first.begin(7, ActivityBook.ACTIVITY_CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x"))
	assert_false(craft_first.begin(7, ActivityBook.ACTIVITY_GATHER, "node_wood_a", 10, 20, "apprentice", 3), "uma gather contra a craft")
	assert_eq(craft_first.row_of(7).kind, "craft", "a primeira fica")
	var gather_first: ActivityBook = ActivityBook.new()
	assert_true(gather_first.begin(7, ActivityBook.ACTIVITY_GATHER, "node_wood_a", 10, 20, "apprentice", 3))
	assert_false(gather_first.begin(7, ActivityBook.ACTIVITY_CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x"), "uma craft contra a gather")
	assert_eq(gather_first.row_of(7).kind, "gather")
	var twice: Result = ActivityBook.new().load_from({"7": _craft(), "07": _craft()})
	assert_false(twice.ok, "o mesmo dono por duas chaves não carrega")
	assert_true(twice.message.contains("a chave '07' deve ser o ID inteiro canônico"), twice.message)
