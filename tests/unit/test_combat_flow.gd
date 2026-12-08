extends GutTest
## LW-150 (tarefa C-2a): o encontro ao longo do tempo, chamado como o módulo vai chamar (vários lutadores e alvos num só `advance`): um relógio só, a volta do alvo caído, a troca de alvo no meio do golpe e a fila. A igualdade com o SP6 está em `test_combat_rules.gd`.

const RulesTest = preload("res://tests/unit/test_combat_rules.gd")
const OTHER_ID: int = 8
const ALLY_ID: int = 2
const NEAR_CM: int = 200

var rig: RulesTest.Rig
var other: TrainingTargetState


func before_each() -> void:
	var skill_ids: Array[String] = []
	for def: SkillDef in SkillDefsLoader.load_dir().skills:
		skill_ids.append(def.id)
	rig = RulesTest.Rig.new(CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, CombatDefsLoader.ItemRefs.new(), skill_ids), "weapon_sword")
	other = TrainingTargetState.create(OTHER_ID, rig.catalog.training_targets[RulesTest.TARGET_DEF])


## A chamada do módulo: cada lutador com a geometria até o alvo dele (aqui, perto e de frente) e TODOS os alvos.
func _advance(ms: int, combatants: Array[CombatantState]) -> Array[CombatRules.AttackResult]:
	var fighters: Array[CombatRules.Fighter] = []
	for combatant: CombatantState in combatants:
		fighters.append(CombatRules.Fighter.new(combatant, NEAR_CM, 0))
	return rig.rules.advance(rig.clock, ms, fighters, [rig.foe, other])


func _ally() -> CombatantState:
	return CombatantState.create(ALLY_ID, "weapon_sword", "", rig.catalog.params)


func test_fallen_target_comes_back_on_time_with_nobody_aiming_at_it() -> void:
	rig.foe.hp = 3
	rig.select()
	rig.auto()
	_advance(50, [rig.me])
	assert_eq([rig.foe.is_alive(), rig.me.engaged_target_id(), rig.foe.respawn_at_ms], [false, IdGenerator.NO_ID, 3001])
	_advance(2950, [rig.me])
	assert_false(rig.foe.is_alive())
	_advance(50, [rig.me])
	assert_eq([rig.foe.hp, rig.foe.respawn_at_ms], [200, 0])
	other.hp = 0
	other.respawn_at_ms = 3100
	_advance(100, [])
	assert_eq([other.hp, rig.clock.now_ms], [200, 3150], "sem lutador nenhum o alvo também volta")


func test_two_fighters_share_one_clock_and_each_result_says_whose_it_is() -> void:
	var ally: CombatantState = _ally()
	rig.select()
	rig.auto()
	rig.rules.select_target(ally, other)
	rig.rules.set_auto_attack(ally, other, true)
	var happened: Array = _advance(1000, [rig.me, ally]).map(func(o: CombatRules.AttackResult) -> Array: return [o.attacker_id, o.target_id, o.damage])
	assert_eq(rig.clock.now_ms, 1000, "o tempo não dobra com dois lutando")
	assert_eq(happened, [[1, RulesTest.TARGET_ID, 4], [ALLY_ID, OTHER_ID, 4]])
	_advance(550, [rig.me, ally])
	assert_eq([rig.foe.hp, other.hp], [192, 192], "o intervalo de 1500 ms vale para cada um")


## O aliado golpeia o segundo alvo, mas tem o primeiro selecionado: quando o primeiro cai, sai da seleção dele também.
func test_fallen_target_leaves_every_selection_even_while_aiming_elsewhere() -> void:
	var ally: CombatantState = _ally()
	rig.rules.select_target(ally, other)
	rig.rules.request_skill(ally, other, "heavy_strike", NEAR_CM, rig.clock)
	rig.rules.select_target(ally, rig.foe)
	rig.foe.hp = 3
	rig.select()
	rig.auto()
	_advance(50, [rig.me, ally])
	assert_eq([rig.foe.is_alive(), ally.target_id, ally.engaged_target_id()], [false, IdGenerator.NO_ID, OTHER_ID])


func test_switching_target_during_the_preparation_keeps_the_strike_on_the_locked_one() -> void:
	rig.select()
	rig.skill("quick_strike")
	assert_true(rig.rules.select_target(rig.me, other).ok)
	assert_eq(rig.me.engaged_target_id(), RulesTest.TARGET_ID)
	_advance(200, [rig.me])
	assert_eq([rig.foe.hp, other.hp, rig.me.target_id, rig.me.engaged_target_id()], [193, 200, OTHER_ID, OTHER_ID])


func test_the_newest_queued_request_replaces_the_previous_one() -> void:
	rig.select()
	rig.skill("quick_strike")
	rig.run(450)
	assert_true(rig.skill("quick_strike").result.ok)
	assert_true(rig.skill("heavy_strike").result.ok)
	assert_eq(rig.me.buffered_skill_id, "heavy_strike")
	rig.run(150)
	assert_eq([rig.me.phase, rig.me.skill_id, rig.me.buffered_skill_id], [CombatantState.Phase.PREPARING, "heavy_strike", ""])


## A leitura do save recusa só o que as regras não produzem: tudo o que sai de uma luta, milissegundo a milissegundo, tem de voltar.
func test_every_state_the_rules_produce_is_accepted_back() -> void:
	rig.catalog.params.encounter_step_ms = 1
	rig.select()
	rig.auto()
	var seen: Dictionary[String, bool] = {}
	var refused: Array[String] = []
	for at_ms: int in 12000:
		if at_ms % 450 == 0:
			rig.skill("quick_strike")
		if at_ms % 3700 == 500:
			rig.special()
		rig.run(1)
		seen["phase %d" % rig.me.phase] = true
		if not rig.me.buffered_skill_id.is_empty():
			seen["queued"] = true
		if rig.me.skill_id == "sword_power_strike":
			seen["special"] = true
		var read: Result = CombatantState.new().from_dict(rig.me.to_dict(), rig.catalog)
		if not read.ok:
			refused.append(read.message)
	assert_eq(refused, [] as Array[String])
	assert_eq(seen.size(), 5, "a luta passou por livre, preparo, recuperação, fila e especial: %s" % str(seen.keys()))
