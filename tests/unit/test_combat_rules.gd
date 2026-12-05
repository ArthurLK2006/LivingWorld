extends GutTest
## LW-150 (tarefa C-2a2): as regras puras do combate. A prova principal é a igualdade com o SP6 (a luta que Arthur jogou): as mesmas entradas nos dois, comparadas a cada passo. Depois, o que o SP6 não tinha: recusas sem gasto, especial pela arma, automático ligável, alvo de treino, ida e volta do save no meio de um golpe e passo fixo. A leitura de dado inválido está em `test_combat_state.gd`.

const NEAR_CM: int = 200
const TARGET_DEF: String = "training_target_01"
const TARGET_ID: int = 7
## A ordem dos espaços e das armaduras do SP6.
const SP6_SKILLS: Array[String] = ["heavy_strike", "quick_strike", "piercing_strike"]
const SP6_ARMORS: Array[String] = ["armor_none", "armor_light", "armor_heavy"]
const ZONES: Array[String] = ["front", "side", "back"]
const SP6_FIGHT_MS: int = 60000
## [armadura do SP6, estamina inicial, fatia de tempo em ms]. Fatia 1 compara milissegundo a milissegundo; estamina 7 faz o automático esperar o fôlego.
const SP6_CASES: Array[Array] = [[0, 100, 50], [1, 100, 1], [2, 100, 50], [1, 7, 1], [1, 7, 50]]


class Rig:
	extends RefCounted

	var catalog: CombatCatalog
	var rules: CombatRules
	var clock: CombatClock = CombatClock.new()
	var me: CombatantState
	var foe: TrainingTargetState
	var distance_cm: int = NEAR_CM
	var angle_deg: int = 0

	func _init(loaded: CombatDefsLoader.LoadResult, weapon: String) -> void:
		catalog = CombatCatalog.new(loaded)
		rules = CombatRules.new(catalog)
		me = CombatantState.create(1, weapon, "", catalog.params)
		foe = TrainingTargetState.create(TARGET_ID, catalog.training_targets[TARGET_DEF])

	func select() -> Result:
		return rules.select_target(me, foe)

	func auto(is_on: bool = true) -> Result:
		return rules.set_auto_attack(me, foe, is_on)

	func skill(skill_id: String) -> CombatRules.AttackResult:
		return rules.request_skill(me, foe, skill_id, distance_cm, clock)

	func special() -> CombatRules.AttackResult:
		return rules.request_special(me, foe, distance_cm, clock)

	## Avança como o módulo vai chamar: o lutador com a geometria atual e a lista de todos os alvos.
	func advance(ms: int) -> Array[CombatRules.AttackResult]:
		return rules.advance(clock, ms, [CombatRules.Fighter.new(me, distance_cm, angle_deg)], [foe])

	## Avança e devolve os danos do que aconteceu (0 = errou ou não começou).
	func run(ms: int) -> Array[int]:
		var damages: Array[int] = []
		for outcome: CombatRules.AttackResult in advance(ms):
			damages.append(outcome.damage)
		return damages

	func state() -> Array:
		return [clock.to_dict(), me.to_dict(), foe.to_dict()]


func _skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		ids.append(def.id)
	return ids


func _rig(weapon: String = "weapon_sword") -> Rig:
	return Rig.new(CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), _skill_ids()), weapon)


## A recusa traz o motivo e não muda nada no combatente nem no alvo.
func _expect_refusal(rig: Rig, action: Callable, code: String) -> void:
	var before: Array = rig.state()
	var outcome: CombatRules.AttackResult = action.call()
	assert_false(outcome.result.ok, "%s: deveria recusar." % code)
	assert_eq(outcome.result.code, code)
	assert_eq(rig.state(), before, "%s: a recusa gastou ou mudou algo." % code)


func test_same_inputs_give_the_same_fight_as_sp6() -> void:
	var seen: Dictionary[String, bool] = {}
	for case: Array in SP6_CASES:
		assert_eq(_first_difference_from_sp6(case[0], case[1], case[2], seen), "", "caso %s" % str(case))
	for kind: String in ["hit", "miss", "dead", "queued", "back", CombatRules.CODE_NO_STAMINA, CombatRules.CODE_OUT_OF_RANGE, CombatRules.CODE_NO_TARGET]:
		assert_true(seen.has(kind), "o roteiro não exercitou '%s'" % kind)


## Roda o mesmo roteiro (alvo, soltar, habilidades, distância e ângulo mudando) no SP6 e nas regras; devolve a primeira diferença.
func _first_difference_from_sp6(armor: int, start_stamina: int, slice_ms: int, seen: Dictionary[String, bool]) -> String:
	var sp6: Sp6Rules = Sp6Rules.new(start_stamina)
	for _turn: int in armor:
		sp6.cycle_armor()
	var rig: Rig = _rig()
	rig.catalog.params.encounter_step_ms = slice_ms
	rig.catalog.training_targets[TARGET_DEF].armor_id = SP6_ARMORS[armor]
	rig.me.stamina_milli = start_stamina * CombatantState.MILLI_PER_POINT
	for at_ms: int in range(0, SP6_FIGHT_MS, slice_ms):
		rig.distance_cm = [200, 301, 250, 300, 200, 251][IntMath.floor_div(at_ms, 1850) % 6]
		rig.angle_deg = [0, 60, 61, 120, 121, 180][IntMath.floor_div(at_ms, 1150) % 6]
		sp6.set_geometry(rig.distance_cm, float(rig.angle_deg))
		var ours: Array[String] = []
		if at_ms % 1450 == 0:
			sp6.select_target()
			if rig.select().ok:
				rig.auto()
		if at_ms % 5050 == 2500:
			sp6.clear_target()
			rig.rules.clear_target(rig.me)
		if at_ms % 350 == 0:
			var slot: int = IntMath.floor_div(at_ms, 350) % SP6_SKILLS.size()
			sp6.request_skill(slot)
			var asked: CombatRules.AttackResult = rig.skill(SP6_SKILLS[slot])
			if not asked.result.ok and asked.result.code != CombatRules.CODE_BUSY:
				ours.append(asked.result.code)
			elif asked.result.ok and rig.me.phase == CombatantState.Phase.RECOVERING:
				seen["queued"] = true
		sp6.step(slice_ms)
		for outcome: CombatRules.AttackResult in rig.advance(slice_ms):
			if not outcome.result.ok:
				ours.append(outcome.result.code)
				continue
			ours.append("miss" if outcome.damage == 0 else "hit %d %d" % [outcome.damage, ZONES.find(outcome.position_zone)])
			if outcome.target_died:
				ours.append("dead")
		var theirs: Array[String] = _sp6_events(sp6)
		for entry: String in theirs:
			seen[entry.get_slice(" ", 0)] = true
			if entry.begins_with("hit") and entry.ends_with(" 2"):
				seen["back"] = true
		var mine: Array = [rig.foe.hp, rig.me.stamina_milli, rig.me.phase, rig.me.target_id != IdGenerator.NO_ID, ours]
		var reference: Array = [sp6.dummy_hp(), sp6.stamina_milli(), sp6.phase(), sp6.has_target(), theirs]
		if mine != reference:
			return "em %d ms [vida, estamina, fase, alvo, fatos]: regras %s, SP6 %s" % [at_ms + slice_ms, str(mine), str(reference)]
	return ""


func _sp6_events(sp6: Sp6Rules) -> Array[String]:
	var entries: Array[String] = []
	var codes: Dictionary[int, String] = {Sp6Rules.EventType.MISS: "miss", Sp6Rules.EventType.DEFEATED: "dead", Sp6Rules.EventType.NO_STAMINA: CombatRules.CODE_NO_STAMINA, Sp6Rules.EventType.TOO_FAR: CombatRules.CODE_OUT_OF_RANGE, Sp6Rules.EventType.NO_TARGET: CombatRules.CODE_NO_TARGET}
	for event: Sp6Rules.CombatEvent in sp6.take_events():
		if event.type == Sp6Rules.EventType.HIT:
			entries.append("hit %d %d" % [event.damage, event.group])
		elif codes.has(event.type):
			entries.append(codes[event.type])
	return entries


func test_damage_follows_weapon_zone_armor_pierce_and_minimum() -> void:
	var catalog: CombatCatalog = _rig().catalog
	# [dano base, arma, armadura, ângulo, perfuração, esperado]
	var cases: Array[Array] = [
		[30, "weapon_sword", "armor_heavy", 180, 0, 22], [30, "weapon_sword", "armor_light", 90, 0, 28],
		[16, "weapon_sword", "armor_heavy", 0, 50, 12], [16, "weapon_sword", "armor_light", 0, 50, 14],
		[6, "weapon_fists", "armor_none", 0, 0, 3], [1, "weapon_fists", "armor_none", 0, 0, 1], [1, "weapon_sword", "armor_heavy", 0, 0, 1],
	]
	for case: Array in cases:
		var zone: CombatDefs.Zone = CombatRules.zone_for(catalog.zones, case[3])
		var damage: int = CombatRules.resolve_hit(case[0], catalog.weapons[case[1]], catalog.armors[case[2]], zone, case[4])
		assert_eq(damage, case[5], str(case))
		assert_eq(CombatRules.resolve_hit(case[0], catalog.weapons[case[1]], catalog.armors[case[2]], zone, case[4]), damage, "mesmo golpe, mesmo resultado")
	var ids: Array[String] = []
	for angle: int in [0, 60, 61, 120, 121, 180]:
		ids.append(CombatRules.zone_for(catalog.zones, angle).id)
	assert_eq(ids, ["front", "front", "side", "side", "back", "back"])


func test_refusals_carry_the_reason_in_order_and_spend_nothing() -> void:
	var rig: Rig = _rig()
	rig.distance_cm = 251
	rig.me.stamina_milli = 29999
	_expect_refusal(rig, rig.skill.bind("heavy_strike"), CombatRules.CODE_NO_TARGET)
	assert_eq(rig.auto().code, CombatRules.CODE_NO_TARGET)
	assert_false(rig.me.auto_attack_on)
	assert_true(rig.select().ok)
	_expect_refusal(rig, rig.skill.bind("heavy_strike"), CombatRules.CODE_NO_STAMINA)
	rig.me.stamina_milli = 30000
	_expect_refusal(rig, rig.skill.bind("heavy_strike"), CombatRules.CODE_OUT_OF_RANGE)
	rig.distance_cm = 250
	_expect_refusal(rig, rig.skill.bind("no_such_strike"), CombatRules.CODE_UNKNOWN_SKILL)
	_expect_refusal(rig, rig.skill.bind("sword_power_strike"), CombatRules.CODE_UNKNOWN_SKILL)
	var accepted: CombatRules.AttackResult = rig.skill("heavy_strike")
	assert_true(accepted.result.ok)
	assert_eq([accepted.phase_ends_ms, rig.me.stamina_milli, rig.me.phase], [1600, 0, CombatantState.Phase.PREPARING])
	_expect_refusal(rig, rig.skill.bind("quick_strike"), CombatRules.CODE_BUSY)
	_expect_refusal(rig, rig.special, CombatRules.CODE_BUSY)


func test_special_comes_from_the_equipped_weapon() -> void:
	var sword: Rig = _rig()
	sword.select()
	var accepted: CombatRules.AttackResult = sword.special()
	assert_eq([accepted.result.ok, accepted.skill_id, accepted.phase_ends_ms], [true, "sword_power_strike", 2000])
	assert_eq(sword.me.stamina_milli, 60000)
	assert_eq(sword.run(850), [])
	assert_eq(sword.run(50), [30], "40 de frente contra armadura leve, no fim dos 900 ms de preparo")
	var fists: Rig = _rig("")
	assert_eq([fists.me.weapon_id, fists.me.armor_id], ["weapon_fists", "armor_none"], "vazio = sem arma e sem armadura")
	fists.select()
	_expect_refusal(fists, fists.special, CombatRules.CODE_NO_SPECIAL)
	fists.distance_cm = 151
	_expect_refusal(fists, fists.skill.bind("quick_strike"), CombatRules.CODE_OUT_OF_RANGE)


## Uma arma que só existe nos dados do teste usa a própria especial, sem mudar código.
func test_a_weapon_added_only_in_data_uses_its_own_special() -> void:
	var tables: Dictionary[String, Array] = {}
	for table: String in CombatDefsLoader.TABLES:
		tables[table] = JSON.parse_string(FileAccess.get_file_as_string(CombatDefsLoader.DEFAULT_DIR.path_join(table + ".json")))
	var strike: Dictionary = tables["combat_skills"][3].duplicate()
	strike.merge({"id": "test_special", "damage": 80, "prepare_ms": 100}, true)
	tables["combat_skills"].append(strike)
	var weapon: Dictionary = tables["weapons"][0].duplicate()
	weapon.merge({"id": "weapon_test", "special_skill_id": "test_special"}, true)
	tables["weapons"].append(weapon)
	var rig: Rig = Rig.new(CombatDefsLoader.from_tables(tables, CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), _skill_ids()), "weapon_test")
	rig.select()
	assert_eq(rig.special().skill_id, "test_special")
	assert_eq(rig.run(100), [60])


func test_auto_attack_is_switched_suspended_by_range_and_switched_off() -> void:
	var rig: Rig = _rig()
	rig.select()
	assert_eq(rig.run(3000), [], "selecionar não ataca")
	assert_true(rig.auto().ok)
	assert_eq(rig.run(50), [4])
	rig.distance_cm = 251
	assert_eq(rig.run(3000), [], "o automático não usa a tolerância")
	assert_true(rig.me.auto_attack_on, "fora do alcance suspende, não desliga")
	rig.distance_cm = 250
	assert_eq(rig.run(50), [4], "volta sozinho")
	rig.select()
	assert_true(rig.me.auto_attack_on, "selecionar o mesmo alvo não desliga")
	var other: TrainingTargetState = TrainingTargetState.create(TARGET_ID + 1, rig.catalog.training_targets[TARGET_DEF])
	rig.rules.select_target(rig.me, other)
	assert_false(rig.me.auto_attack_on, "trocar de alvo desliga")
	rig.select()
	rig.auto()
	rig.auto(false)
	assert_eq(rig.run(3000), [])
	rig.auto()
	rig.rules.clear_target(rig.me)
	assert_eq([rig.me.target_id, rig.me.auto_attack_on], [0, false])
	rig.select()
	rig.auto()
	rig.distance_cm = 4000
	rig.run(50)
	assert_true(rig.me.auto_attack_on, "no limite do encontro ainda não acabou")
	rig.distance_cm = 4001
	rig.run(50)
	assert_false(rig.me.auto_attack_on, "longe demais encerra o encontro")


func test_strike_stays_on_its_target_and_misses_beyond_the_tolerance() -> void:
	var rig: Rig = _rig()
	rig.select()
	rig.skill("quick_strike")
	rig.rules.clear_target(rig.me)
	assert_eq(rig.me.engaged_target_id(), TARGET_ID)
	rig.distance_cm = 300
	assert_eq(rig.run(200), [7], "soltar o alvo não desvia o golpe; 50 cm de tolerância")
	assert_eq(rig.me.engaged_target_id(), 0)
	rig.run(400)
	rig.distance_cm = NEAR_CM
	rig.select()
	rig.skill("quick_strike")
	rig.distance_cm = 301
	assert_eq(rig.run(200), [0])
	assert_eq(rig.foe.hp, 193)


func test_fallen_training_target_stays_down_then_comes_back() -> void:
	var rig: Rig = _rig()
	rig.foe.hp = 3
	rig.select()
	rig.auto()
	var outcomes: Array[CombatRules.AttackResult] = rig.advance(50)
	assert_eq([outcomes.size(), outcomes[0].target_died, outcomes[0].target_hp], [1, true, 0])
	assert_eq([rig.me.target_id, rig.me.auto_attack_on, rig.foe.respawn_at_ms], [0, false, 3001])
	assert_eq(rig.select().code, CombatRules.CODE_NO_TARGET)
	rig.run(2950)
	assert_false(rig.foe.is_alive())
	rig.run(50)
	assert_eq([rig.foe.hp, rig.foe.respawn_at_ms, rig.me.target_id], [200, 0, 0], "volta inteiro e é preciso clicar de novo")


func test_round_trip_in_the_middle_of_a_preparation_continues_the_same() -> void:
	var first: Rig = _rig()
	first.select()
	first.auto()
	first.run(100)
	first.skill("heavy_strike")
	first.run(370)
	assert_eq([first.me.phase, first.clock.carry_ms], [CombatantState.Phase.PREPARING, 20])
	var saved: Array = JSON.parse_string(JSON.stringify(first.state()))
	var second: Rig = _rig()
	assert_true(second.clock.from_dict(saved[0], second.catalog.params.encounter_step_ms).ok)
	assert_true(second.me.from_dict(saved[1], second.catalog).ok)
	assert_true(second.foe.from_dict(saved[2], second.catalog).ok)
	assert_eq(second.state(), first.state())
	for turn: int in 200:
		if turn % 9 == 0:
			assert_eq(second.skill("quick_strike").result.code, first.skill("quick_strike").result.code)
		assert_eq(second.run(33), first.run(33))
	assert_eq(second.state(), first.state())


func test_time_runs_in_fixed_steps_and_the_slicing_does_not_matter() -> void:
	var whole: Rig = _rig()
	var pieces: Rig = _rig()
	for rig: Rig in [whole, pieces]:
		rig.select()
		rig.auto()
		rig.skill("heavy_strike")
	assert_eq(pieces.run(49), [])
	assert_eq([pieces.clock.now_ms, pieces.clock.carry_ms], [0, 49], "menos de um passo não anda")
	pieces.run(-500)
	assert_eq([pieces.clock.now_ms, pieces.clock.carry_ms], [0, 49])
	var damages: Array[int] = []
	for slice: int in [1, 33, 99, 1, 850, 967, 2000]:
		damages.append_array(pieces.run(slice))
	assert_eq(damages, whole.run(4000))
	assert_eq(pieces.state(), whole.state())
	assert_eq(whole.clock.now_ms, 4000)
