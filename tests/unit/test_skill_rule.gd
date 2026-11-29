extends GutTest
## LW-147a: a regra pura das habilidades por uso (`SkillRule`): custo de cada nível, ganho de um uso, subida de vários níveis, teto e patamares. Tudo em inteiros e com contas à mão sobre os valores de partida [HIP]: custo 10 + 2 × nível, ganho 4, mais 25% por ponto de dificuldade acima e menos 20% por ponto abaixo, piso 1, patamares em 25 e 60, teto 100. A regra não tem estado: nada aqui precisa de jogo, relógio nem sorteio.


func _def(changes: Dictionary = {}) -> SkillDef:
	var record: Dictionary = {"id": "melee", "name_key": "skill.melee.name", "max_level": 100, "cost_base": 10, "cost_step": 2, "gain_base": 4, "harder_bonus_pct": 25, "easier_penalty_pct": 20, "min_gain": 1, "professional_level": 25, "master_level": 60}
	record.merge(changes, true)
	return SkillDef.new(record)


func _gains(def: SkillDef, levels: Array[int], difficulty: int) -> Array[int]:
	var gains: Array[int] = []
	for level: int in levels:
		gains.append(SkillRule.gain_for_use(def, level, difficulty))
	return gains


func _state(outcome: SkillRule.Outcome) -> Array[int]:
	return [outcome.level, outcome.points, outcome.gain, outcome.levels_gained]


func test_the_cost_of_a_level_grows_with_the_level() -> void:
	var def: SkillDef = _def()
	for pair: Array in [[0, 10], [1, 12], [10, 30], [24, 58], [25, 60], [59, 128], [99, 208]]:
		assert_eq(SkillRule.cost_to_next(def, pair[0]), pair[1], "Nível %d: 10 + 2 × nível." % pair[0])
	for level: int in range(0, 99):
		assert_true(SkillRule.cost_to_next(def, level + 1) > SkillRule.cost_to_next(def, level), "Cada nível custa mais que o anterior (nível %d)." % level)
	assert_eq(SkillRule.cost_to_next(def, 100), 0, "No teto não há próximo nível.")
	assert_eq(SkillRule.cost_to_next(_def({"cost_step": 0}), 50), 10, "Sem custo por nível sobra só a base: a coluna `cost_step` conta.")


func test_the_same_difficulty_pays_the_base_and_a_harder_one_pays_more() -> void:
	var def: SkillDef = _def()
	assert_eq(SkillRule.gain_for_use(def, 10, 10), 4, "Dificuldade igual ao nível: o ganho base.")
	for pair: Array in [[11, 5], [12, 6], [13, 7], [14, 8]]:
		assert_eq(SkillRule.gain_for_use(def, 10, pair[0]), pair[1], "Nível 10, dificuldade %d: 4 × (100 + 25 por ponto) ÷ 100." % pair[0])
	assert_eq(SkillRule.gain_for_use(def, 0, 100), 104, "4 × (100 + 25 × 100) ÷ 100.")


func test_an_easier_difficulty_pays_less_but_never_below_min_gain() -> void:
	var def: SkillDef = _def()
	for pair: Array in [[9, 3], [8, 2], [7, 1], [6, 1], [5, 1], [0, 1]]:
		assert_eq(SkillRule.gain_for_use(def, 10, pair[0]), pair[1], "Nível 10, dificuldade %d: arredonda para baixo e o piso é 1." % pair[0])
	var floored: SkillDef = _def({"min_gain": 3})
	for pair: Array in [[9, 3], [8, 3], [0, 3]]:
		assert_eq(SkillRule.gain_for_use(floored, 10, pair[0]), pair[1], "O piso é a coluna `min_gain` (3), não o 1 de partida: dificuldade %d." % pair[0])
	var harsh: SkillDef = _def({"gain_base": 40, "easier_penalty_pct": 100, "min_gain": 2})
	assert_eq(SkillRule.gain_for_use(harsh, 10, 9), 2, "Penalidade de 100% por ponto zera o fator: vale o piso.")
	assert_eq(SkillRule.gain_for_use(harsh, 10, 0), 2, "Bem abaixo, o fator fica negativo e ainda assim vale o piso, nunca menos.")


func test_the_gain_falls_as_the_level_rises_for_the_same_difficulty() -> void:
	var def: SkillDef = _def()
	var levels: Array[int] = [0, 15, 30, 45, 60]
	var expected: Array[int] = [34, 19, 4, 1, 1]
	assert_eq(_gains(def, levels, 30), expected, "Dificuldade 30: 34, 19, 4 e depois o piso.")
	var previous: int = SkillRule.gain_for_use(def, 0, 50)
	for level: int in range(1, 100):
		var gain: int = SkillRule.gain_for_use(def, level, 50)
		assert_true(gain <= previous, "O ganho nunca sobe com o nível (nível %d)." % level)
		previous = gain
	assert_true(SkillRule.gain_for_use(def, 0, 50) > SkillRule.gain_for_use(def, 99, 50), "E cai de verdade ao longo da faixa.")


func test_the_difficulty_is_held_inside_the_level_scale() -> void:
	var def: SkillDef = _def()
	assert_eq(SkillRule.gain_for_use(def, 0, 500), SkillRule.gain_for_use(def, 0, 100), "Acima do teto vale o teto.")
	assert_eq(SkillRule.gain_for_use(def, 0, -5), 4, "Abaixo de zero vale zero (igual ao nível 0).")
	assert_eq(SkillRule.gain_for_use(def, 10, -5), SkillRule.gain_for_use(def, 10, 0))


func test_a_use_adds_points_and_carries_the_rest_to_the_next_level() -> void:
	var def: SkillDef = _def()
	var first: SkillRule.Outcome = SkillRule.apply_use(def, 0, 0, 0)
	assert_eq(_state(first), [0, 4, 4, 0] as Array[int], "Um uso: 4 pontos e nenhum nível (o nível 0 custa 10).")
	var second: SkillRule.Outcome = SkillRule.apply_use(def, first.level, first.points, 0)
	assert_eq(_state(second), [0, 8, 4, 0] as Array[int])
	var third: SkillRule.Outcome = SkillRule.apply_use(def, second.level, second.points, 0)
	assert_eq(_state(third), [1, 2, 4, 1] as Array[int], "12 pontos pagam os 10 do nível 0 e levam 2 para o nível 1.")


func test_points_that_exactly_pay_a_level_climb_it() -> void:
	var def: SkillDef = _def()
	assert_eq(_state(SkillRule.apply_use(def, 0, 6, 0)), [1, 0, 4, 1] as Array[int], "6 + 4 = 10 pagam EXATAMENTE os 10 do nível 0: sobe e não sobra nada.")
	assert_eq(_state(SkillRule.apply_use(def, 0, 5, 0)), [0, 9, 4, 0] as Array[int], "5 + 4 = 9 ainda não pagam os 10 do nível 0.")
	assert_eq(_state(SkillRule.apply_use(def, 24, 54, 24)), [25, 0, 4, 1] as Array[int], "54 + 4 = 58 pagam exatamente o nível 24 (10 + 2 × 24).")


func test_one_use_can_climb_several_levels() -> void:
	var outcome: SkillRule.Outcome = SkillRule.apply_use(_def(), 0, 0, 100)
	assert_eq(_state(outcome), [6, 14, 104, 6] as Array[int], "104 pontos: 10+12+14+16+18+20 = 90 pagam seis níveis e sobram 14 (o sétimo custa 22).")


func test_the_cap_stops_the_climb_and_the_points() -> void:
	var def: SkillDef = _def()
	assert_eq(_state(SkillRule.apply_use(def, 99, 207, 99)), [100, 0, 4, 1] as Array[int], "211 pontos pagam os 208 do nível 99; no teto não sobram pontos.")
	assert_eq(_state(SkillRule.apply_use(def, 100, 0, 100)), [100, 0, 0, 0] as Array[int], "No teto o uso não rende nada.")
	assert_eq(SkillRule.apply_use(def, 100, 50, 100).points, 0, "No teto os pontos zeram.")
	var short: SkillDef = _def({"max_level": 5, "professional_level": 2, "master_level": 4, "gain_base": 1000})
	assert_eq(_state(SkillRule.apply_use(short, 3, 0, 5)), [5, 0, 1500, 2] as Array[int], "Um ganho enorme não passa do teto: sobem só os 2 níveis que faltam.")


func test_the_tier_changes_exactly_at_the_limits() -> void:
	var def: SkillDef = _def()
	for pair: Array in [[0, "apprentice"], [24, "apprentice"], [25, "professional"], [59, "professional"], [60, "master"], [100, "master"]]:
		assert_eq(SkillRule.tier_of(def, pair[0]), pair[1], "Nível %d." % pair[0])
	var small: SkillDef = _def({"professional_level": 3, "master_level": 7})
	for pair: Array in [[2, "apprentice"], [3, "professional"], [6, "professional"], [7, "master"]]:
		assert_eq(SkillRule.tier_of(small, pair[0]), pair[1], "Os patamares vêm dos dados: nível %d." % pair[0])


func test_a_use_that_crosses_a_limit_changes_the_tier() -> void:
	var def: SkillDef = _def()
	assert_eq(SkillRule.tier_of(def, 24), "apprentice")
	var outcome: SkillRule.Outcome = SkillRule.apply_use(def, 24, 57, 24)
	assert_eq(_state(outcome), [25, 3, 4, 1] as Array[int], "57 + 4 = 61 pagam os 58 do nível 24 e sobram 3.")
	assert_eq(SkillRule.tier_of(def, outcome.level), "professional")


func test_the_rule_is_pure_and_repeatable() -> void:
	var def: SkillDef = _def()
	var before: Dictionary = def.to_record()
	var first: SkillRule.Outcome = SkillRule.apply_use(def, 40, 30, 55)
	var second: SkillRule.Outcome = SkillRule.apply_use(def, 40, 30, 55)
	assert_eq(_state(first), _state(second), "Mesma entrada, mesmo resultado.")
	assert_eq(def.to_record(), before, "A regra não altera a definição.")


func test_the_real_file_numbers_drive_the_rule() -> void:
	var loaded: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	for def: SkillDef in loaded.skills:
		assert_eq(SkillRule.cost_to_next(def, 0), 10, def.id)
		assert_eq(SkillRule.gain_for_use(def, 0, 0), 4, def.id)
		assert_eq([SkillRule.tier_of(def, 24), SkillRule.tier_of(def, 25), SkillRule.tier_of(def, 59), SkillRule.tier_of(def, 60)], ["apprentice", "professional", "professional", "master"], "%s: os limites 24, 25, 59 e 60 do arquivo real." % def.id)
