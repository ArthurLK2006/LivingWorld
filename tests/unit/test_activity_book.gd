extends GutTest
## LW-160c1 (docs/modules/economy.md, 18.10): o livro da atividade do jogador SOZINHO (sem módulo): uma atividade por dono (`begin` que não troca, `end` que não inventa), o `serialize` (virgem `{}`, formato exato, ordem de ID, ida e volta pelo JSON), o `load_from` TUDO OU NADA que recusa o dado ruim apontando o dono e aceita as fronteiras, e o `validate` do próprio livro. Um nó e um patamar reais (data/economy).

const WOOD: String = ResourceRig.WOOD
const ORE: String = ResourceRig.ORE
const TIER: String = ResourceRig.TIER
const GATHER: String = ActivityBook.ACTIVITY_GATHER


func _row(changes: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"kind": GATHER, "target_id": WOOD, "started_minute": 100, "ends_minute": 110, "tier_id": TIER, "quantity": 5}
	row.merge(changes, true)
	return row


func _without(field: String) -> Dictionary:
	var row: Dictionary = _row()
	row.erase(field)
	return row


## Um livro com os donos 12 e 7, nesta ordem de partida (o de ID menor não é o primeiro).
func _book() -> ActivityBook:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(12, GATHER, WOOD, 100, 110, TIER, 5))
	assert_true(book.begin(7, GATHER, ORE, 0, 20, "master", 30))
	return book


func test_begin_keeps_one_activity_per_owner_and_end_erases_it() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.is_pristine(), "nasce virgem")
	assert_null(book.row_of(7), "sem atividade a linha é nula")
	assert_false(book.has_activity(7))
	assert_false(book.end(7), "não há o que apagar")
	assert_true(book.begin(7, GATHER, WOOD, 100, 110, TIER, 5))
	assert_false(book.is_pristine())
	assert_true(book.has_activity(7))
	var row: ActivityBook.ActivityRow = book.row_of(7)
	assert_eq([row.kind, row.target_id, row.started_minute, row.ends_minute, row.tier_id, row.quantity], [GATHER, WOOD, 100, 110, TIER, 5])
	var before: Dictionary = book.serialize()
	assert_false(book.begin(7, GATHER, ORE, 200, 300, "master", 9), "o mesmo dono não troca a atividade")
	assert_eq(book.serialize(), before, "e nada mudou")
	assert_true(book.begin(3, GATHER, ORE, 0, 0, TIER, 1), "outro dono pode")
	assert_eq(book.owner_ids(), [3, 7], "por ID crescente")
	assert_true(book.end(7))
	assert_false(book.end(7), "a segunda não acha nada")
	assert_false(book.has_activity(7))
	assert_eq(book.owner_ids(), [3])
	assert_true(book.end(3))
	assert_true(book.is_pristine(), "sem atividade, virgem de novo")


func test_the_live_row_does_not_leak_through_serialize() -> void:
	var book: ActivityBook = _book()
	var saved: Dictionary = book.serialize()
	(saved["7"] as Dictionary)["quantity"] = 999
	saved.erase("12")
	assert_eq(book.row_of(7).quantity, 30, "mudar o serialize não muda a linha")
	assert_eq(book.owner_ids(), [7, 12], "nem apaga atividade")


func test_serialize_is_empty_when_pristine_and_has_the_exact_format_in_id_order() -> void:
	assert_eq(ActivityBook.new().serialize(), {}, "o livro virgem salva `{}`")
	var saved: Dictionary = _book().serialize()
	assert_eq(saved.keys(), ["7", "12"], "o ID em texto, por ID crescente (7 antes de 12), embora o 12 tenha partido primeiro")
	assert_eq(saved["7"], {"kind": GATHER, "target_id": ORE, "started_minute": 0, "ends_minute": 20, "tier_id": "master", "quantity": 30})
	assert_eq(saved["12"], _row())
	for field: String in ["started_minute", "ends_minute", "quantity"]:
		assert_eq(typeof((saved["7"] as Dictionary)[field]), TYPE_INT, "'%s' é inteiro" % field)


func test_the_json_round_trip_keeps_the_serialization_and_the_order() -> void:
	var book: ActivityBook = _book()
	var text: String = JSON.stringify(book.serialize())
	# Variant: o JSON devolve qualquer tipo; aqui o formato é conhecido (um objeto).
	var parsed: Variant = JSON.parse_string(text)
	assert_eq(typeof(parsed), TYPE_DICTIONARY)
	var copy: Dictionary = parsed
	var loaded: ActivityBook = ActivityBook.new()
	var result: Result = loaded.load_from(copy)
	assert_true(result.ok, result.message)
	assert_eq(loaded.serialize(), book.serialize(), "o mesmo serialize")
	assert_eq(JSON.stringify(loaded.serialize()), text, "e os mesmos bytes")
	assert_eq(loaded.owner_ids(), [7, 12])
	assert_eq(typeof(loaded.row_of(7).quantity), TYPE_INT, "os números voltam inteiros, não decimais do JSON")


func test_load_from_refuses_bad_data_pointing_at_the_owner_and_keeps_the_book() -> void:
	var book: ActivityBook = ActivityBook.new()
	assert_true(book.begin(3, GATHER, WOOD, 1, 2, TIER, 1))
	var before: Dictionary = book.serialize()
	var max_units: int = ResourceNodeLoader.MAX_UNITS
	# [objeto ruim, trecho que a mensagem tem de ter]
	var cases: Array[Array] = [
		[{}, "vazio"],
		[{"07": _row()}, "'07'"],
		[{"+7": _row()}, "'+7'"],
		[{"7.0": _row()}, "'7.0'"],
		[{"x": _row()}, "'x'"],
		[{str(IdGenerator.FIRST_ID - 1): _row()}, "'%d'" % (IdGenerator.FIRST_ID - 1)],
		[{str(IdGenerator.MAX_ID + 1): _row()}, "'%d'" % (IdGenerator.MAX_ID + 1)],
		[{"7": 5}, "o dono 7: esperado um objeto"],
		[{"7": []}, "o dono 7: esperado um objeto"],
		[{"7": _row({"extra": 1})}, "o dono 7: o campo 'extra'"],
		[{"7": _without("kind")}, "o dono 7: falta o campo 'kind'"],
		[{"7": _without("quantity")}, "o dono 7: falta o campo 'quantity'"],
		[{"7": _row({"kind": 5})}, "o dono 7: 'kind' deve ser um texto"],
		[{"7": _row({"target_id": 5})}, "o dono 7: 'target_id' deve ser um texto"],
		[{"7": _row({"tier_id": 5})}, "o dono 7: 'tier_id' deve ser um texto"],
		[{"7": _row({"started_minute": "1"})}, "o dono 7: 'started_minute' deve ser um inteiro"],
		[{"7": _row({"ends_minute": 1.5})}, "o dono 7: 'ends_minute' deve ser um inteiro"],
		[{"7": _row({"quantity": "5"})}, "o dono 7: 'quantity' deve ser um inteiro"],
		[{"7": _row({"kind": "craft"})}, "o dono 7: 'kind' é 'craft'"],
		[{"7": _row({"target_id": ""})}, "o dono 7: 'target_id' está vazio"],
		[{"7": _row({"tier_id": ""})}, "o dono 7: 'tier_id' está vazio"],
		[{"7": _row({"started_minute": -1})}, "o dono 7: 'started_minute' é -1"],
		[{"7": _row({"started_minute": 100, "ends_minute": 99})}, "o dono 7: 'ends_minute' é 99"],
		[{"7": _row({"quantity": 0})}, "o dono 7: 'quantity' é 0"],
		[{"7": _row({"quantity": max_units + 1})}, "o dono 7: 'quantity' é %d" % (max_units + 1)],
		# Dois donos ruins: o primeiro problema é o do MENOR ID, não o da ordem do objeto.
		[{"12": _row({"quantity": 0}), "7": _row({"kind": "craft"})}, "o dono 7: 'kind'"],
	]
	for entry: Array in cases:
		var bad: Dictionary = entry[0]
		var needle: String = entry[1]
		var refused: Result = book.load_from(bad)
		assert_false(refused.ok, "recusa: %s" % needle)
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE, needle)
		assert_string_contains(refused.message, needle)
		assert_eq(book.serialize(), before, "o livro ficou intacto (%s)" % needle)


func test_the_load_accepts_the_boundary_values() -> void:
	var edge: Dictionary = {
		str(IdGenerator.FIRST_ID): _row({"started_minute": 0, "ends_minute": 0, "quantity": 1}),
		str(IdGenerator.MAX_ID): _row({"quantity": ResourceNodeLoader.MAX_UNITS}),
	}
	var book: ActivityBook = ActivityBook.new()
	var accepted: Result = book.load_from(edge)
	assert_true(accepted.ok, accepted.message)
	assert_eq(book.serialize(), edge, "dono de FIRST_ID a MAX_ID, relógio 0, fim igual ao começo, quantidade 1 e o teto")


func test_the_load_is_all_or_nothing() -> void:
	var book: ActivityBook = ActivityBook.new()
	# O dono 3 (lido primeiro, por ID) é válido e o 5, no meio da leitura, não: nada do que já foi lido pode ficar.
	var bad: Dictionary = {"3": _row(), "5": _row({"kind": "x"})}
	assert_false(book.load_from(bad).ok)
	assert_true(book.is_pristine(), "o livro virgem continua virgem")
	assert_true(book.begin(7, GATHER, WOOD, 1, 2, TIER, 1))
	var before: Dictionary = book.serialize()
	assert_false(book.load_from(bad).ok)
	assert_eq(book.serialize(), before, "o livro ficou como estava")
	assert_eq(book.owner_ids(), [7])
	assert_null(book.row_of(3), "e a linha válida lida antes do erro não entrou")


func test_validate_alone_repeats_the_load_checks() -> void:
	assert_eq(ActivityBook.new().validate(), [] as Array[String], "virgem: nada")
	var book: ActivityBook = _book()
	assert_eq(book.validate(), [] as Array[String], "sem os livros de fora, só o que o livro sabe sozinho")
	assert_true(book.end(12))
	# O `begin` não confere o dado (é do comando da 160c2); o `validate` confere.
	assert_true(book.begin(12, "craft", WOOD, 5, 4, TIER, 0))
	var problems: Array[String] = book.validate()
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "o dono 12: 'kind' é 'craft'")
