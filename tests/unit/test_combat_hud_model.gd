extends GutTest
## LW-151, tarefa C-5: o MODELO da tela do combate (`CombatHudModel`), puro e sem janela, com respostas da ponte montadas à mão. Uma tabela por regra: leitura que não vale (a tela some), sem alvo (dica), alvo ferido (fração), alvo caído (segundos para cima e nunca negativos), frações limitadas a 0..1 (inclusive com máximo 0), o estado de cada habilidade (pronta, sem estamina, em curso com o progresso do preparo e da recuperação)
## e o golpe especial em curso (sem linha na barra e sem progresso).

const NOW_MS: int = 10000
const EPSILON: float = 0.0001
const WEAPON_KEY: String = "weapon.weapon_sword.name"
const TARGET_ID: String = "training_target_01"
const HEAVY: String = "heavy_strike"
const SPECIAL: String = "sword_power_strike"
const HEAVY_PREPARE_MS: int = 700
const HEAVY_RECOVER_MS: int = 900
const IDLE: int = BridgePlayerCombatReplies.PHASE_IDLE
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING
const RECOVERING: int = BridgePlayerCombatReplies.PHASE_RECOVERING
const READY: CombatHudModel.SkillState = CombatHudModel.SkillState.READY
const NO_STAMINA: CombatHudModel.SkillState = CombatHudModel.SkillState.NO_STAMINA
const ACTIVE: CombatHudModel.SkillState = CombatHudModel.SkillState.ACTIVE


## Uma leitura que vale: espada, estamina cheia (100 de 100), as três habilidades regulares (custos 30, 12 e 20), nenhum golpe em curso e nenhum alvo.
func _reply() -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.success())
	reply.now_ms = NOW_MS
	reply.weapon_id = "weapon_sword"
	reply.weapon_name_key = WEAPON_KEY
	reply.special_skill_id = SPECIAL
	reply.stamina = 100
	reply.stamina_max = 100
	_add_skill(reply, HEAVY, 30, HEAVY_PREPARE_MS, HEAVY_RECOVER_MS)
	_add_skill(reply, "quick_strike", 12, 200, 400)
	_add_skill(reply, "piercing_strike", 20, 400, 600)
	return reply


func _add_skill(reply: BridgePlayerCombatReplies.CombatHudReply, skill_id: String, cost: int, prepare_ms: int, recover_ms: int) -> void:
	reply.skills.append(BridgePlayerCombatReplies.HudSkill.new(skill_id, "combat_skill.%s.name" % skill_id, cost, prepare_ms, recover_ms))


func _with_target(hp: int, hp_max: int, is_alive: bool) -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _reply()
	reply.has_target = true
	reply.target_def_id = TARGET_ID
	reply.target_hp = hp
	reply.target_hp_max = hp_max
	reply.target_alive = is_alive
	return reply


## Um golpe em curso: a estamina dele já foi gasta (zero), e `ms_left` é o que falta para a fase acabar no relógio da resposta.
func _striking(phase: int, strike_id: String, ms_left: int) -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _reply()
	reply.stamina = 0
	reply.phase = phase
	reply.strike_skill_id = strike_id
	reply.phase_ends_ms = NOW_MS + ms_left
	return reply


func test_a_reading_that_is_not_ok_hides_everything() -> void:
	var failed: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.failure("BRIDGE_NO_COMBAT", "sem combate"))
	failed.stamina = 50
	failed.stamina_max = 100
	_add_skill(failed, HEAVY, 30, HEAVY_PREPARE_MS, HEAVY_RECOVER_MS)
	var model: CombatHudModel = CombatHudModel.build(failed)
	assert_false(model.is_visible)
	assert_eq(model.skills.size(), 0, "Nenhum valor de uma leitura que não vale aparece.")
	assert_eq(model.stamina_fraction, 0.0)
	assert_false(CombatHudModel.build(null).is_visible, "Sem resposta nenhuma, a tela também some.")


func test_without_a_target_only_the_hint_is_asked_for() -> void:
	var model: CombatHudModel = CombatHudModel.build(_reply())
	assert_true(model.is_visible)
	assert_false(model.has_target)
	assert_true(model.show_select_hint)
	assert_eq(model.weapon_name_key, WEAPON_KEY)
	assert_false(model.target_fallen)


func test_a_wounded_target_shows_its_name_key_life_and_fraction() -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(50, 200, true)
	var model: CombatHudModel = CombatHudModel.build(reply)
	assert_true(model.has_target)
	assert_false(model.show_select_hint)
	assert_eq(model.target_name_key, "combat_target.training_target_01.name")
	assert_eq(model.target_hp, 50)
	assert_eq(model.target_hp_max, 200)
	assert_almost_eq(model.target_hp_fraction, 0.25, EPSILON)
	assert_false(model.target_fallen)
	assert_eq(model.target_respawn_seconds, 0)
	assert_false(model.auto_attack_on)
	reply.auto_attack_on = true
	assert_true(CombatHudModel.build(reply).auto_attack_on)


func test_a_fallen_target_counts_the_seconds_up_and_never_negative() -> void:
	# [ms que faltam para ele voltar, segundos mostrados]
	var table: Array = [[3000, 3], [2001, 3], [2000, 2], [1500, 2], [1, 1], [0, 0], [-1, 0], [-5000, 0]]
	for row: Array in table:
		var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(0, 200, false)
		reply.target_respawn_at_ms = NOW_MS + int(row[0])
		var model: CombatHudModel = CombatHudModel.build(reply)
		assert_true(model.target_fallen, "Caído com %d ms para voltar." % int(row[0]))
		assert_eq(model.target_respawn_seconds, int(row[1]), "Faltam %d ms." % int(row[0]))
		assert_eq(model.target_hp_fraction, 0.0)


func test_fractions_are_limited_between_zero_and_one() -> void:
	# [valor, máximo, fração esperada], valendo para a estamina e para a vida do alvo
	var table: Array = [[100, 100, 1.0], [0, 100, 0.0], [25, 100, 0.25], [150, 100, 1.0], [-5, 100, 0.0], [10, 0, 0.0], [0, 0, 0.0], [10, -3, 0.0]]
	for row: Array in table:
		var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(int(row[0]), int(row[1]), true)
		reply.stamina = int(row[0])
		reply.stamina_max = int(row[1])
		var model: CombatHudModel = CombatHudModel.build(reply)
		assert_almost_eq(model.stamina_fraction, float(row[2]), EPSILON, "Estamina %d de %d." % [int(row[0]), int(row[1])])
		assert_almost_eq(model.target_hp_fraction, float(row[2]), EPSILON, "Vida %d de %d." % [int(row[0]), int(row[1])])
	var full: CombatHudModel = CombatHudModel.build(_reply())
	assert_eq(full.stamina, 100)
	assert_eq(full.stamina_max, 100)


func test_each_skill_row_carries_its_slot_id_name_key_and_cost() -> void:
	var model: CombatHudModel = CombatHudModel.build(_reply())
	assert_eq(model.skills.size(), 3)
	var ids: Array[String] = [HEAVY, "quick_strike", "piercing_strike"]
	var costs: Array[int] = [30, 12, 20]
	for index: int in 3:
		var row: CombatHudModel.SkillRow = model.skills[index]
		assert_eq(row.slot, index + 1, "Os espaços contam de 1.")
		assert_eq(row.skill_id, ids[index])
		assert_eq(row.name_key, "combat_skill.%s.name" % ids[index])
		assert_eq(row.stamina_cost, costs[index])
		assert_false(row.has_progress)
		assert_eq(row.progress, 0.0)


func test_a_skill_is_ready_or_without_stamina_by_its_cost() -> void:
	# [estamina, estado do pesado (30), do rápido (12) e do perfurante (20)]
	var table: Array = [
		[100, READY, READY, READY], [30, READY, READY, READY], [29, NO_STAMINA, READY, READY],
		[19, NO_STAMINA, READY, NO_STAMINA], [12, NO_STAMINA, READY, NO_STAMINA], [11, NO_STAMINA, NO_STAMINA, NO_STAMINA], [0, NO_STAMINA, NO_STAMINA, NO_STAMINA],
	]
	for row: Array in table:
		var reply: BridgePlayerCombatReplies.CombatHudReply = _reply()
		reply.stamina = int(row[0])
		var model: CombatHudModel = CombatHudModel.build(reply)
		for index: int in 3:
			assert_eq(model.skills[index].state, row[index + 1], "Estamina %d, espaço %d." % [int(row[0]), index + 1])


func test_the_strike_in_progress_shows_its_progress() -> void:
	# [fase, ms que faltam para ela acabar, progresso esperado]; fora da faixa o progresso é limitado
	var table: Array = [
		[PREPARING, 700, 0.0], [PREPARING, 350, 0.5], [PREPARING, 0, 1.0],
		[RECOVERING, 900, 0.0], [RECOVERING, 450, 0.5], [RECOVERING, 0, 1.0],
		[PREPARING, 1500, 0.0], [RECOVERING, -200, 1.0],
	]
	for row: Array in table:
		var model: CombatHudModel = CombatHudModel.build(_striking(int(row[0]), HEAVY, int(row[1])))
		var active: CombatHudModel.SkillRow = model.skills[0]
		var label: String = "Fase %d, faltam %d ms." % [int(row[0]), int(row[1])]
		assert_eq(active.state, ACTIVE, label)
		assert_true(active.has_progress, label)
		assert_almost_eq(active.progress, float(row[2]), EPSILON, label)
		assert_eq(model.skills[1].state, NO_STAMINA, "As outras seguem o custo (estamina zero).")
		assert_false(model.skills[1].has_progress)
		assert_false(model.special_active, "O golpe é de uma linha da barra.")


func test_the_special_strike_in_progress_has_no_row_and_no_bar() -> void:
	var model: CombatHudModel = CombatHudModel.build(_striking(PREPARING, SPECIAL, 450))
	assert_true(model.special_active)
	for row: CombatHudModel.SkillRow in model.skills:
		assert_ne(row.state, ACTIVE)
		assert_false(row.has_progress)
	# [fase, golpe em curso, a especial está em curso?]: livre ou sem nome de golpe não é "em curso"
	var table: Array = [[IDLE, SPECIAL, false], [IDLE, "", false], [PREPARING, "", false], [RECOVERING, SPECIAL, true], [RECOVERING, HEAVY, false]]
	for row: Array in table:
		var other: CombatHudModel = CombatHudModel.build(_striking(int(row[0]), str(row[1]), 100))
		assert_eq(other.special_active, bool(row[2]), "Fase %d, golpe '%s'." % [int(row[0]), str(row[1])])
	var idle: CombatHudModel = CombatHudModel.build(_striking(IDLE, HEAVY, 100))
	assert_eq(idle.skills[0].state, NO_STAMINA, "Livre, o golpe do nome sobrando não conta: vale só o custo.")
	assert_false(idle.skills[0].has_progress)


func test_a_strike_phase_without_time_has_its_bar_full_and_never_divides_by_zero() -> void:
	# [fase, preparo (ms), recuperação (ms), progresso esperado]: a fase em curso sem tempo (zero ou negativo) já acabou; o tempo da OUTRA fase não conta
	var table: Array = [[PREPARING, 0, 900, 1.0], [RECOVERING, 700, 0, 1.0], [PREPARING, -5, 900, 1.0], [RECOVERING, 700, -1, 1.0], [PREPARING, 400, 0, 0.75], [RECOVERING, 0, 400, 0.75]]
	for row: Array in table:
		var reply: BridgePlayerCombatReplies.CombatHudReply = _striking(int(row[0]), HEAVY, 100)
		reply.skills[0] = BridgePlayerCombatReplies.HudSkill.new(HEAVY, "combat_skill.heavy_strike.name", 30, int(row[1]), int(row[2]))
		var active: CombatHudModel.SkillRow = CombatHudModel.build(reply).skills[0]
		var label: String = "Fase %d, preparo %d ms, recuperação %d ms." % [int(row[0]), int(row[1]), int(row[2])]
		assert_eq(active.state, ACTIVE, label)
		assert_true(active.has_progress, label)
		assert_almost_eq(active.progress, float(row[3]), EPSILON, label)


func test_a_living_target_ignores_a_return_time_in_the_future() -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = _with_target(50, 200, true)
	reply.target_respawn_at_ms = NOW_MS + 5000
	var model: CombatHudModel = CombatHudModel.build(reply)
	assert_false(model.target_fallen)
	assert_eq(model.target_respawn_seconds, 0, "De pé, não há segundos para voltar.")
	assert_almost_eq(model.target_hp_fraction, 0.25, EPSILON)
