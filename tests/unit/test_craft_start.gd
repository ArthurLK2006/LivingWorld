extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.11): PARTIR a sessão de produção. A ordem das conferências e dos códigos (cada caso junta a falha que vale com TODAS as que vêm depois dela), uma atividade por vez (inclusive contra `gather`, nos dois sentidos), `ends_minute` por conta e o bem que NÃO sai do inventário no `start`. Recusa não muda nada.

var _rigs: Array[CraftRig] = []


func after_each() -> void:
	for rig: CraftRig in _rigs:
		rig.release()
	_rigs.clear()


func _rig() -> CraftRig:
	var rig: CraftRig = CraftRig.build()
	_rigs.append(rig)
	return rig


func test_start_checks_in_the_contract_order_and_a_refusal_changes_nothing() -> void:
	var rig: CraftRig = _rig()
	var module: EconomyModule = rig.module
	var npc: int = rig.res.runner.world.context.ids.next_id()
	assert_true(module.request_open_owner(npc, "npc").ok)
	var before: String = rig.world_hash()
	var metal: String = CraftRig.METAL
	# [dono, bem, quantidade, duração, receita, item, código esperado]
	var cases: Array = [
		[999, metal, 0, 0, "", "", EconomyCodes.UNKNOWN_OWNER],
		[npc, metal, 0, 0, "", "", EconomyCodes.NOT_FORGEABLE],
		[rig.player, "wood", 0, 0, "", "", EconomyCodes.NOT_FORGEABLE],
		[rig.player, metal, 0, 0, "", "", EconomyCodes.BAD_QUANTITY],
		[rig.player, metal, 1, 0, "", "", EconomyCodes.BAD_DURATION],
		[rig.player, metal, 1, 5, "", CraftRig.ITEM, EconomyCodes.DATA_INVALID],
		[rig.player, metal, 1, 5, CraftRig.RECIPE, "", EconomyCodes.DATA_INVALID],
		[rig.player, metal, CraftRig.HELD + 1, 5, CraftRig.RECIPE, CraftRig.ITEM, EconomyCodes.INSUFFICIENT_GOODS],
	]
	for entry: Array in cases:
		var refused: ActivityReplies.ActivityResult = module.request_start_craft(entry[0], entry[4], entry[1], entry[2], entry[5], entry[3])
		assert_eq([refused.result.code, refused.ends_minute], [entry[6], 0], "dono %s, bem %s, qtd %s, duração %s" % [entry[0], entry[1], entry[2], entry[3]])
		assert_eq(rig.world_hash(), before, "recusa não muda nada")
		assert_false(module.peek_activity(rig.player).active)
	assert_true(rig.state().activities.begin(rig.player, ActivityBook.ACTIVITY_GATHER, ResourceRig.WOOD, CraftRig.START, CraftRig.START + 10, ResourceRig.TIER, 3))
	var busy: String = rig.world_hash()
	var blocked: ActivityReplies.ActivityResult = module.request_start_craft(rig.player, CraftRig.RECIPE, metal, CraftRig.HELD + 1, CraftRig.ITEM, 5)
	assert_eq(blocked.result.code, EconomyCodes.ACTIVITY_BUSY, "uma atividade por vez, de qualquer tipo, antes de conferir os bens")
	assert_eq(rig.world_hash(), busy)


func test_start_computes_ends_minute_keeps_the_goods_and_allows_one_session_at_a_time() -> void:
	var rig: CraftRig = _rig()
	var started: ActivityReplies.ActivityResult = rig.module.request_start_craft(rig.player, CraftRig.RECIPE, CraftRig.METAL, CraftRig.QUANTITY, CraftRig.ITEM, 45)
	assert_true(started.result.ok, started.result.message)
	assert_eq(started.ends_minute, CraftRig.START + 45, "ends_minute = agora + duration_minutes")
	var row: ActivityReplies.ActivityQuery = rig.module.peek_activity(rig.player)
	assert_eq([row.active, row.kind, row.target_id, row.started_minute, row.ends_minute, row.remaining_minutes, row.tier_id, row.quantity], [true, "craft", CraftRig.RECIPE, CraftRig.START, CraftRig.START + 45, 45, "", CraftRig.QUANTITY])
	assert_eq(rig.held(), CraftRig.HELD, "o bem NÃO sai do inventário no start (só no finish)")
	assert_eq(rig.forged_total(), 0)
	assert_true(rig.port.calls.is_empty(), "a porta não é chamada no start")
	var before: String = rig.world_hash()
	assert_eq(rig.start().result.code, EconomyCodes.ACTIVITY_BUSY, "uma craft contra a craft")
	assert_eq(rig.module.request_start_gather(rig.player, ResourceRig.WOOD, ResourceRig.TIER).result.code, EconomyCodes.ACTIVITY_BUSY, "uma gather contra a craft")
	assert_eq(rig.world_hash(), before, "e nada mudou")
