extends GutTest
## E3-1 / S2b (contrato 18.14, R15 e R16): as chaves NOVAS e OPCIONAIS `output_good_id` e `output_quantity` da linha `craft` no `ActivityBook`, SEMPRE JUNTAS e só na sessão com saída em bem. Sem elas, a fabricação de item salva com as OITO chaves de hoje (byte a byte igual) e o save antigo carrega; a linha com saída em bem tem o `item_def_id` VAZIO; uma chave sem a outra, vazia, de tipo errado, quantidade menor que 1 ou qualquer das duas numa linha de COLETA é save inválido (tudo ou nada); um bem desconhecido na chave NÃO recusa o carregamento (um build novo pode ter tirado o bem).

const CRAFT: String = ActivityBook.ACTIVITY_CRAFT
const GATHER: String = ActivityBook.ACTIVITY_GATHER
const KEY_OUTPUT_GOOD: String = "output_good_id"
const KEY_OUTPUT_QUANTITY: String = "output_quantity"
const KEY_ITEM_DEF: String = "item_def_id"


func _gather(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "gather", "target_id": "node_wood_a", "started_minute": 1000, "ends_minute": 1008, "tier_id": "apprentice", "quantity": 3}
	row.merge(overrides, true)
	return row


## A fabricação de ITEM, com as oito chaves de sempre.
func _craft(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "craft", "target_id": "recipe_x", "started_minute": 10, "ends_minute": 40, "tier_id": "", "quantity": 3, "good_id": "metal", "item_def_id": "item_x"}
	row.merge(overrides, true)
	return row


## A fabricação com SAÍDA EM BEM: as oito chaves (o `item_def_id` vazio) mais as duas novas.
func _craft_goods(overrides: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": "craft", "target_id": "recipe_ingot", "started_minute": 10, "ends_minute": 40, "tier_id": "", "quantity": 2, "good_id": "ore", "item_def_id": "", KEY_OUTPUT_GOOD: "metal", KEY_OUTPUT_QUANTITY: 3}
	row.merge(overrides, true)
	return row


func _without(row: Dictionary, key: String) -> Dictionary:
	var copy: Dictionary = row.duplicate()
	copy.erase(key)
	return copy


func _bytes(data: Dictionary) -> String:
	return JSON.stringify(data, "", true, true)


func test_a_goods_row_writes_and_reads_back_equal() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, CRAFT, "recipe_ingot", 10, 40, "", 2, "ore", "", "", "metal", 3))
	var saved: Dictionary = book.serialize()
	assert_eq(saved, {"7": _craft_goods()}, "as oito chaves de sempre (o item vazio) e as duas da saída em bem")
	var entry: Dictionary = saved["7"]
	assert_eq(entry.keys(), ActivityBook.CRAFT_OUTPUT_FIELDS, "as chaves, na ordem do contrato")
	assert_eq(entry.size(), ActivityBook.CRAFT_FIELDS.size() + 2, "duas chaves a mais, SEMPRE juntas")
	var loaded: ActivityBook = ActivityBook.new()
	var result: Result = loaded.load_from(saved)
	assert_true(result.ok, result.message)
	var row: ActivityBook.ActivityRow = loaded.row_of(7)
	assert_eq([row.output_good_id, row.output_quantity, row.item_def_id, row.good_id, row.quantity], ["metal", 3, "", "ore", 2], "a saída em bem volta na linha")
	assert_eq(_bytes(loaded.serialize()), _bytes(saved), "ida e volta: os mesmos bytes")
	assert_eq(loaded.validate(), [] as Array[String], "o livro carregado se confere sozinho")


func test_an_item_row_keeps_exactly_the_eight_keys_of_today() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, CRAFT, "recipe_x", 10, 40, "", 3, "metal", "item_x"))
	var entry: Dictionary = book.serialize()["7"]
	assert_eq(entry.keys(), ActivityBook.CRAFT_FIELDS, "as oito chaves, na ordem de sempre")
	assert_false(entry.has(KEY_OUTPUT_GOOD) or entry.has(KEY_OUTPUT_QUANTITY), "sem saída em bem, sem as chaves")
	assert_eq(_bytes(book.serialize()), _bytes({"7": _craft()}), "os mesmos bytes do save de antes da S2b")
	var row: ActivityBook.ActivityRow = book.row_of(7)
	assert_eq([row.output_good_id, row.output_quantity], ["", 0], "a linha começa sem saída em bem")
	assert_eq(book.validate(), [] as Array[String])


func test_a_gather_row_never_writes_the_keys_and_a_stray_output_is_flagged_by_validate() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(7, GATHER, "node_wood_a", 1000, 1008, "apprentice", 3))
	assert_eq(book.serialize(), {"7": _gather()}, "a coleta salva as seis chaves de sempre")
	var stray: ActivityBook = ActivityBook.new()
	assert_true(stray.begin(8, GATHER, "node_wood_a", 1000, 1008, "apprentice", 3, "", "", "", "metal", 3), "o livro só guarda o que o comando conferiu")
	var problems: Array[String] = stray.validate()
	assert_eq(problems.size(), 1, "o `validate` acusa a coleta que carrega saída em bem por engano")
	assert_string_contains(problems[0], "o campo 'output_good_id' não existe")


func test_an_old_save_without_the_keys_loads_with_no_output() -> void:
	var saved: Dictionary = {"7": _gather(), "9": _craft()}
	var book: ActivityBook = ActivityBook.new()
	var result: Result = book.load_from(saved)
	assert_true(result.ok, result.message)
	assert_eq([book.row_of(9).output_good_id, book.row_of(9).output_quantity], ["", 0], "a fabricação antiga carrega sem saída em bem")
	assert_eq([book.row_of(7).output_good_id, book.row_of(7).output_quantity], ["", 0], "a coleta também")
	assert_eq(_bytes(book.serialize()), _bytes(saved), "e salva de volta os mesmos bytes")


func test_the_output_key_refusals_name_the_field_and_change_nothing() -> void:
	var cases: Array = [
		[{"7": _craft_goods({KEY_OUTPUT_GOOD: ""})}, "o dono 7: 'output_good_id' está vazio"],
		[{"7": _craft_goods({KEY_OUTPUT_GOOD: 5})}, "o dono 7: 'output_good_id' deve ser um texto"],
		[{"7": _craft_goods({KEY_OUTPUT_GOOD: null})}, "o dono 7: 'output_good_id' deve ser um texto"],
		[{"7": _craft_goods({KEY_OUTPUT_QUANTITY: "3"})}, "o dono 7: 'output_quantity' deve ser um inteiro"],
		[{"7": _craft_goods({KEY_OUTPUT_QUANTITY: 2.5})}, "o dono 7: 'output_quantity' deve ser um inteiro"],
		[{"7": _craft_goods({KEY_OUTPUT_QUANTITY: 0})}, "o dono 7: 'output_quantity' é 0; esperado 1 ou mais"],
		[{"7": _craft_goods({KEY_OUTPUT_QUANTITY: -1})}, "o dono 7: 'output_quantity' é -1; esperado 1 ou mais"],
		[{"7": _without(_craft_goods(), KEY_OUTPUT_QUANTITY)}, "o dono 7: falta o campo 'output_quantity'"],
		[{"7": _without(_craft_goods(), KEY_OUTPUT_GOOD)}, "o dono 7: falta o campo 'output_good_id'"],
		[{"7": _craft_goods({KEY_ITEM_DEF: "item_x"})}, "o dono 7: 'item_def_id' é 'item_x' numa linha com saída em bem"],
		[{"7": _without(_craft_goods(), KEY_ITEM_DEF)}, "o dono 7: falta o campo 'item_def_id'"],
		[{"7": _craft({KEY_ITEM_DEF: ""})}, "o dono 7: 'item_def_id' está vazio"],
		[{"7": _craft_goods({"extra": 1})}, "o dono 7: o campo 'extra' não existe"],
		[{"7": _gather({KEY_OUTPUT_GOOD: "metal", KEY_OUTPUT_QUANTITY: 3})}, "o dono 7: o campo 'output_good_id' não existe"],
		[{"7": _gather({KEY_OUTPUT_QUANTITY: 3})}, "o dono 7: o campo 'output_quantity' não existe"],
		[{"7": _gather({KEY_OUTPUT_GOOD: "metal"})}, "o dono 7: o campo 'output_good_id' não existe"],
	]
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.load_from({"3": _craft_goods()}).ok)
	var before: String = _bytes(book.serialize())
	for entry: Array in cases:
		var refused: Result = book.load_from(entry[0])
		assert_false(refused.ok, str(entry[1]))
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE, str(entry[1]))
		assert_string_contains(refused.message, str(entry[1]))
		assert_eq(_bytes(book.serialize()), before, "recusa não muda o livro (tudo ou nada): %s" % str(entry[1]))


func test_an_unknown_good_in_the_key_does_not_refuse_the_load_or_the_validation() -> void:
	var rig: ResourceRig = ResourceRig.build()
	var entries: Array[ForgeableGoodDef] = [ForgeableGoodDef.new("forge_ore__player", "ore", ResourceRig.KIND_PLAYER)]
	rig.definitions.forgeable_goods = entries
	var player: int = rig.player()
	var saved: Dictionary = {str(player): _craft_goods({KEY_OUTPUT_GOOD: "good_that_a_new_build_removed"})}
	var result: Result = rig.state.activities.load_from(saved)
	assert_true(result.ok, result.message)
	assert_eq(rig.state.activities.row_of(player).output_good_id, "good_that_a_new_build_removed", "o bem fica guardado como veio")
	assert_eq(rig.state.activities.validate(), [] as Array[String], "o `validate` contra os dados também aceita: dado mudado entre dois builds não invalida o save")
