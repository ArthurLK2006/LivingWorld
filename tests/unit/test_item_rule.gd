extends GutTest
## LW-148 (parte 1): a regra pura dos itens (`ItemRule`): o nível de qualidade (faixas de partida [HIP]: Comum 1, Bem-feito 50 e Excelente 80), o limite duro da carga e o desgaste da durabilidade. Tudo em inteiros e com contas à mão; a regra não tem estado: nada aqui precisa de jogo, relógio nem sorteio.


func _tier(tier_id: String, min_quality: int) -> ItemDef.QualityTier:
	return ItemDef.QualityTier.new({"id": tier_id, "name_key": "quality_tier.%s.name" % tier_id, "min_quality": min_quality, "value_bp": 10000})


func _tiers() -> Array[ItemDef.QualityTier]:
	return [_tier("common", 1), _tier("well_made", 50), _tier("excellent", 80)]


## O desgaste como `[durabilidade nova, acabou de quebrar]`.
func _wear(durability: int, amount: int) -> Array:
	var outcome: ItemRule.WearOutcome = ItemRule.wear(durability, amount)
	return [outcome.durability, outcome.just_broke]


func test_the_tier_changes_exactly_at_the_limits() -> void:
	var tiers: Array[ItemDef.QualityTier] = _tiers()
	for pair: Array in [[1, "common"], [2, "common"], [49, "common"], [50, "well_made"], [51, "well_made"], [79, "well_made"], [80, "excellent"], [81, "excellent"], [100, "excellent"]]:
		assert_eq(ItemRule.tier_of_quality(tiers, pair[0]), pair[1], "Qualidade %d: 49 e 50, 79 e 80 são os limites." % pair[0])


func test_a_quality_outside_one_to_one_hundred_has_no_tier() -> void:
	var tiers: Array[ItemDef.QualityTier] = _tiers()
	for quality: int in [0, -1, -50, 101, 1000]:
		assert_eq(ItemRule.tier_of_quality(tiers, quality), "", "Qualidade %d é inválida: devolve vazio." % quality)


func test_the_tier_comes_from_the_data_and_not_from_the_order_of_the_list() -> void:
	var custom: Array[ItemDef.QualityTier] = [_tier("top", 90), _tier("low", 1), _tier("mid", 30), _tier("high", 60)]
	for pair: Array in [[1, "low"], [29, "low"], [30, "mid"], [59, "mid"], [60, "high"], [89, "high"], [90, "top"], [100, "top"]]:
		assert_eq(ItemRule.tier_of_quality(custom, pair[0]), pair[1], "Faixas 90, 1, 30 e 60 fora de ordem: qualidade %d." % pair[0])
	var only: Array[ItemDef.QualityTier] = [_tier("only", 1)]
	assert_eq(ItemRule.tier_of_quality(only, 100), "only", "Uma faixa só cobre de 1 a 100.")
	var none: Array[ItemDef.QualityTier] = []
	assert_eq(ItemRule.tier_of_quality(none, 50), "", "Sem faixas não há nível.")
	var late: Array[ItemDef.QualityTier] = [_tier("late", 10)]
	assert_eq(ItemRule.tier_of_quality(late, 9), "", "Nenhuma faixa chega à qualidade 9 (o carregador impede; a regra não inventa nível).")
	assert_eq(ItemRule.tier_of_quality(late, 10), "late")


func test_the_exact_load_limit_passes_and_one_more_is_refused() -> void:
	assert_true(ItemRule.fits_capacity(46, 4, 50), "46 + 4 = 50: o limite exato passa.")
	assert_false(ItemRule.fits_capacity(46, 5, 50), "46 + 5 = 51: um a mais é recusado.")
	assert_true(ItemRule.fits_capacity(0, 50, 50), "Vazio, um peso de 50 em 50.")
	assert_false(ItemRule.fits_capacity(0, 51, 50), "Vazio, um peso de 51 em 50.")
	assert_true(ItemRule.fits_capacity(50, 0, 50), "Cheio, um peso 0 ainda cabe (peso 0 é permitido).")
	assert_false(ItemRule.fits_capacity(51, 0, 50), "A conta é a soma: 51 passa de 50.")
	assert_true(ItemRule.fits_capacity(0, 0, 0), "Capacidade zero comporta peso zero.")
	assert_false(ItemRule.fits_capacity(0, 1, 0), "E nada além.")
	assert_true(ItemRule.fits_capacity(999999, 1, 1000000))
	assert_false(ItemRule.fits_capacity(999999, 2, 1000000))


func test_negative_numbers_are_invalid_and_refused() -> void:
	assert_false(ItemRule.fits_capacity(-5, 10, 50), "Peso carregado negativo: recusado (a soma, 5, caberia).")
	assert_false(ItemRule.fits_capacity(5, -1, 50), "Peso a acrescentar negativo: recusado (a soma, 4, caberia).")
	assert_false(ItemRule.fits_capacity(-3, 0, -1), "Peso carregado negativo: recusado (a soma, -3, ficaria abaixo da capacidade).")
	assert_false(ItemRule.fits_capacity(0, 0, -1), "Capacidade negativa não comporta nada, nem peso 0.")


func test_zero_durability_is_inoperative_and_one_is_not() -> void:
	assert_false(ItemRule.is_operational(0), "Zero = inoperante.")
	assert_true(ItemRule.is_operational(1), "Um ainda opera.")
	assert_true(ItemRule.is_operational(100))
	assert_false(ItemRule.is_operational(-1), "Negativa não existe e conta como inoperante.")
	assert_false(ItemRule.is_operational(ItemRule.wear(5, 5).durability), "O item que chegou a zero deixa de operar.")
	assert_true(ItemRule.is_operational(ItemRule.wear(5, 4).durability), "Com 1 sobrando ainda opera.")


func test_a_wear_never_goes_below_zero_and_reports_the_break() -> void:
	for row: Array in [[100, 30, 70, false], [70, 69, 1, false], [1, 1, 0, true], [10, 10, 0, true], [10, 15, 0, true], [100, 100, 0, true], [100, 1000, 0, true], [5, 0, 5, false]]:
		assert_eq(_wear(row[0], row[1]), [row[2], row[3]] as Array, "Durabilidade %d, desgaste %d." % [row[0], row[1]])


func test_a_broken_item_reports_the_break_only_once() -> void:
	var durability: int = 100
	var trail: Array[int] = []
	var breaks: int = 0
	for _step: int in 5:
		var outcome: ItemRule.WearOutcome = ItemRule.wear(durability, 40)
		durability = outcome.durability
		trail.append(durability)
		if outcome.just_broke:
			breaks += 1
	assert_eq(trail, [60, 20, 0, 0, 0] as Array[int], "100, 60, 20, 0 e fica em zero: nunca negativo.")
	assert_eq(breaks, 1, "O item 'quebra' uma só vez: a base do `ItemBroken` uma vez.")
	assert_eq(_wear(0, 5), [0, false] as Array, "Já em zero: continua zero e não quebra de novo.")
	assert_eq(_wear(0, 0), [0, false] as Array)


func test_a_negative_wear_does_nothing_because_there_is_no_repair() -> void:
	assert_eq(_wear(50, -5), [50, false] as Array, "Desgaste negativo seria reparo, que não existe no v0.1 (Expansão D).")
	assert_eq(_wear(0, -5), [0, false] as Array)
	assert_eq(_wear(-3, 1), [0, false] as Array, "Durabilidade negativa não existe: vira zero e não conta como quebra.")


func test_the_rule_is_pure_and_repeatable() -> void:
	var tiers: Array[ItemDef.QualityTier] = _tiers()
	var before: Array[Dictionary] = []
	for tier: ItemDef.QualityTier in tiers:
		before.append(tier.to_record())
	for _round: int in 2:
		assert_eq(ItemRule.tier_of_quality(tiers, 79), "well_made", "Mesma entrada, mesmo resultado.")
		assert_eq(_wear(30, 7), [23, false] as Array)
		assert_true(ItemRule.fits_capacity(10, 5, 15))
	var after: Array[Dictionary] = []
	for tier: ItemDef.QualityTier in tiers:
		after.append(tier.to_record())
	assert_eq(after, before, "A regra não altera as faixas.")


func test_the_real_file_numbers_drive_the_rule() -> void:
	var loaded: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir()
	assert_true(loaded.result.ok, loaded.result.message)
	for pair: Array in [[1, "common"], [49, "common"], [50, "well_made"], [79, "well_made"], [80, "excellent"], [100, "excellent"]]:
		assert_eq(ItemRule.tier_of_quality(loaded.tiers, pair[0]), pair[1], "Os limites do arquivo real: qualidade %d." % pair[0])
	for quality: int in range(1, 101):
		assert_ne(ItemRule.tier_of_quality(loaded.tiers, quality), "", "Toda qualidade de 1 a 100 tem faixa (qualidade %d)." % quality)
	var weights: Dictionary[String, int] = {}
	for def: ItemDef in loaded.items:
		weights[def.id] = def.weight
		assert_true(ItemRule.fits_capacity(22 - def.weight, def.weight, 22), "%s: o peso (%d) completa 22 exatos." % [def.id, def.weight])
		assert_false(ItemRule.fits_capacity(23 - def.weight, def.weight, 22), "%s: um a mais passa de 22." % def.id)
		assert_eq(_wear(def.durability_max, def.durability_max - 1), [1, false] as Array, "%s: com 1 de durabilidade sobrando opera." % def.id)
		assert_eq(_wear(def.durability_max, def.durability_max), [0, true] as Array, "%s: gastar a durabilidade toda quebra." % def.id)
	for pair: Array in [["item_sword", 4], ["item_armor_light", 6], ["item_armor_heavy", 12]]:
		assert_eq(weights.get(pair[0], -1), pair[1], "Peso de partida de %s (dados.md)." % pair[0])
