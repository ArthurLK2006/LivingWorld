extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.11): o `validate()` da economia acusa a sessão `craft` inválida (`good_id` fora de `forgeable_goods`, `quantity` menor que 1, `ends_minute` antes do início, texto vazio) e deixa passar a válida, inclusive a CARREGADA de um save; o save inválido é recusado ANTES de trocar o estado. "Duas atividades do mesmo dono" é impossível por construção no livro (um `Dictionary` por dono): o `begin` recusa a segunda (inclusive craft contra gather) e a chave duplicada não carrega (`test_activity_book_craft`).

var _rigs: Array[CraftRig] = []


func after_each() -> void:
	for rig: CraftRig in _rigs:
		rig.release()
	_rigs.clear()


func _rig() -> CraftRig:
	var rig: CraftRig = CraftRig.build()
	_rigs.append(rig)
	return rig


func test_validate_accuses_each_invalid_craft_session_and_passes_the_valid_one() -> void:
	var rig: CraftRig = _rig()
	assert_true(rig.start().result.ok)
	assert_eq(rig.module.validate(), [], "a sessão válida passa")
	var book: ActivityBook = rig.state().activities
	assert_false(book.begin(rig.player, ActivityBook.ACTIVITY_GATHER, ResourceRig.WOOD, 1, 2, ResourceRig.TIER, 1), "duas atividades do mesmo dono, inclusive craft e gather: recusada")
	# [bem, item, quantidade, início, fim, trecho esperado do problema]
	var cases: Array = [
		["wood", "item_x", 3, 10, 40, "o bem 'wood' da produção não consta de forgeable_goods.json"],
		[CraftRig.METAL, "item_x", 0, 10, 40, "'quantity' é 0; esperado 1 ou mais"],
		[CraftRig.METAL, "item_x", 3, 40, 10, "'ends_minute' é 10"],
		[CraftRig.METAL, "", 3, 10, 40, "'item_def_id' está vazio"],
	]
	for entry: Array in cases:
		assert_true(book.end(rig.player))
		assert_true(book.begin(rig.player, ActivityBook.ACTIVITY_CRAFT, "recipe_x", entry[3], entry[4], "", entry[2], entry[0], entry[1]))
		var problems: Array[String] = rig.module.validate()
		assert_false(problems.is_empty(), "acusa: %s" % str(entry))
		assert_true(problems[0].begins_with("[activity]") and problems[0].contains(str(entry[5])), "esperado '%s' em: %s" % [entry[5], str(problems)])


func test_a_valid_saved_session_loads_and_validates_and_an_invalid_one_is_refused_before_swapping() -> void:
	var rig: CraftRig = _rig()
	assert_true(rig.start().result.ok)
	var block: Dictionary = rig.module.serialize()
	var loaded_rig: CraftRig = CraftRig.build_from(block, CraftRig.START, rig.player)
	_rigs.append(loaded_rig)
	assert_eq(loaded_rig.module.validate(), [], "a sessão craft carregada de um save passa pela mesma validação")
	var key: String = str(rig.player)
	var tweaks: Array = [[{"good_id": "wood"}, "forgeable_goods.json"], [{"quantity": 0}, "'quantity' é 0"], [{"ends_minute": 1}, "'ends_minute' é 1"]]
	for entry: Array in tweaks:
		var bad: Dictionary = block.duplicate(true)
		var row: Dictionary = bad["activities"][key]
		row.merge(entry[0], true)
		var before: String = loaded_rig.res.module_bytes()
		var refused: Result = loaded_rig.module.on_load(bad)
		assert_false(refused.ok, str(entry[1]))
		assert_eq(refused.code, EconomyCodes.INVALID_SAVE)
		assert_true(refused.message.contains(str(entry[1])), refused.message)
		assert_eq(loaded_rig.res.module_bytes(), before, "tudo ou nada: o estado não trocou")
