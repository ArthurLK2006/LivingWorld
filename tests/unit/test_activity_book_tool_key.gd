extends GutTest
## E4-1 (contrato 18.14, R11 e R13): a chave NOVA e OPCIONAL `tool_good_id` da linha da coleta no `ActivityBook`. Só a coleta de um nó por tipo e nível a leva: sem ferramenta, a linha salva com as SEIS chaves de hoje (byte a byte igual) e o save antigo carrega; a fabricação nunca aceita a chave; a chave presente e vazia, ou que não é texto, é save inválido (tudo ou nada); um bem desconhecido na chave NÃO recusa o carregamento (um build novo pode ter tirado o bem; quem lê é o `Gathering`).

const GATHER: String = ActivityBook.ACTIVITY_GATHER
const KEY_TOOL: String = "tool_good_id"
const TOOL: String = "pickaxe_lv2"


func _gather(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "gather", "target_id": "node_wood_a", "started_minute": 1000, "ends_minute": 1008, "tier_id": "apprentice", "quantity": 3}
	row.merge(overrides, true)
	return row


func _craft(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "craft", "target_id": "recipe_x", "started_minute": 10, "ends_minute": 40, "tier_id": "", "quantity": 3, "good_id": "metal", "item_def_id": "item_x"}
	row.merge(overrides, true)
	return row


func _bytes(data: Dictionary) -> String:
	return JSON.stringify(data, "", true, true)


func test_a_gather_row_with_a_tool_writes_and_reads_back_equal() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, GATHER, "node_wood_a", 1000, 1008, "apprentice", 3, "", "", TOOL))
	var saved: Dictionary = book.serialize()
	assert_eq(saved, {"7": _gather({KEY_TOOL: TOOL})}, "as seis chaves de sempre e a da ferramenta")
	var entry: Dictionary = saved["7"]
	assert_eq(entry.size(), ActivityBook.FIELDS.size() + 1, "uma chave a mais, só nesta linha")
	var loaded: ActivityBook = ActivityBook.new()
	var result: Result = loaded.load_from(saved)
	assert_true(result.ok, result.message)
	assert_eq(loaded.row_of(7).tool_good_id, TOOL, "a ferramenta volta na linha")
	assert_eq(_bytes(loaded.serialize()), _bytes(saved), "ida e volta: os mesmos bytes")
	assert_eq(loaded.validate(), [] as Array[String], "o livro carregado se confere sozinho")


func test_a_gather_row_without_a_tool_has_exactly_the_six_keys_of_today() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, GATHER, "node_wood_a", 1000, 1008, "apprentice", 3))
	var entry: Dictionary = book.serialize()["7"]
	assert_eq(entry.keys(), ActivityBook.FIELDS, "as seis chaves, na ordem de sempre")
	assert_false(entry.has(KEY_TOOL), "sem ferramenta guardada, sem a chave")
	assert_eq(book.row_of(7).tool_good_id, "", "a linha começa sem ferramenta")
	assert_eq(_bytes(book.serialize()), _bytes({"7": _gather()}), "os mesmos bytes do save de antes da E4-1")


func test_a_row_begun_with_the_old_arguments_still_works_and_a_craft_row_never_writes_the_key() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, ActivityBook.ACTIVITY_CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x"))
	assert_eq(book.serialize(), {"7": _craft()}, "a fabricação salva os oito campos de sempre, sem a chave da ferramenta")
	var forged: ActivityBook = ActivityBook.new()
	assert_true(forged.begin(8, ActivityBook.ACTIVITY_CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x", TOOL))
	assert_false((forged.serialize()["8"] as Dictionary).has(KEY_TOOL), "nem se a chamada trouxer uma ferramenta: a chave é só da coleta")


func test_an_old_save_with_six_keys_loads_without_a_tool() -> void:
	var saved: Dictionary = {"7": _gather(), "9": _craft()}
	var book: ActivityBook = ActivityBook.new()
	var result: Result = book.load_from(saved)
	assert_true(result.ok, result.message)
	assert_eq(book.row_of(7).tool_good_id, "", "a coleta antiga carrega sem ferramenta")
	assert_eq(book.row_of(9).tool_good_id, "", "a fabricação também")
	assert_eq(_bytes(book.serialize()), _bytes(saved), "e salva de volta os mesmos bytes")


func test_the_tool_key_refusals_name_the_field_and_change_nothing() -> void:
	var cases: Array = [
		[{"7": _gather({KEY_TOOL: ""})}, "o dono 7: 'tool_good_id' está vazio"],
		[{"7": _gather({KEY_TOOL: 5})}, "o dono 7: 'tool_good_id' deve ser um texto"],
		[{"7": _gather({KEY_TOOL: null})}, "o dono 7: 'tool_good_id' deve ser um texto"],
		[{"7": _gather({KEY_TOOL: ["pickaxe_lv2"]})}, "o dono 7: 'tool_good_id' deve ser um texto"],
		[{"7": _craft({KEY_TOOL: TOOL})}, "o dono 7: o campo 'tool_good_id' não existe"],
		[{"7": _gather({"kind": "dig", KEY_TOOL: TOOL})}, "o dono 7: 'kind' é 'dig'"],
		[{"7": _gather({KEY_TOOL: TOOL, "extra": 1})}, "o dono 7: o campo 'extra' não existe"],
	]
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.load_from({"3": _gather({KEY_TOOL: TOOL})}).ok)
	var before: String = _bytes(book.serialize())
	for entry: Array in cases:
		var refused: Result = book.load_from(entry[0])
		assert_false(refused.ok, str(entry[1]))
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE, str(entry[1]))
		assert_string_contains(refused.message, str(entry[1]))
		assert_eq(_bytes(book.serialize()), before, "recusa não muda o livro (tudo ou nada): %s" % str(entry[1]))


func test_an_unknown_good_in_the_key_does_not_refuse_the_load_or_the_validation() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var player: int = rig.player()
	var saved: Dictionary = {str(player): _gather({KEY_TOOL: "good_that_a_new_build_removed"})}
	var result: Result = rig.state.activities.load_from(saved)
	assert_true(result.ok, result.message)
	assert_eq(rig.state.activities.row_of(player).tool_good_id, "good_that_a_new_build_removed", "o bem fica guardado como veio")
	assert_eq(rig.state.activities.validate(), [] as Array[String], "o `validate` contra os dados também aceita: dado mudado entre dois builds não invalida o save")
