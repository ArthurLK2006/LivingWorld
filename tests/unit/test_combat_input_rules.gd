extends GutTest
## LW-151 C-4: a tabela de entrada do combate do jogador (`CombatInputRules`, P39/P40), pura: sem nó, sem ponte e sem jogo; a leitura do HUD é montada à mão.
## Confere o clique (selecionar sem atacar, alternar o automático, soltar por vazio, caído e desconhecido, trocar de alvo, longe demais e o limite exato), o Esc (solta só se há alvo) e o espaço da habilidade (slot sem habilidade e fora de 1 a 4).

const TARGET: String = "training_target_01"
const OTHER: String = "training_target_02"
const DISENGAGE_M: float = 40.0
const NEAR_M: float = 5.0
const FAR_M: float = 40.5
const SKILLS: Array[String] = ["heavy_strike", "quick_strike", "piercing_strike"]


## A leitura do HUD com dois bonecos de treino; `selected`: o alvo selecionado ("" = nenhum); `fallen`: o boneco caído ("" = nenhum).
func _reply(selected: String = "", auto_on: bool = false, fallen: String = "") -> BridgePlayerCombatReplies.CombatHudReply:
	var reply: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.success())
	reply.disengage_distance_m = DISENGAGE_M
	reply.has_target = not selected.is_empty()
	reply.target_def_id = selected
	reply.auto_attack_on = auto_on
	for def_id: String in [TARGET, OTHER]:
		reply.targets.append(BridgePlayerCombatReplies.HudTarget.new(def_id, 0.0, 0.0, 0, 0 if def_id == fallen else 100, 100, def_id != fallen, 0))
	for skill_id: String in SKILLS:
		reply.skills.append(BridgePlayerCombatReplies.HudSkill.new(skill_id, "", 1, 1, 1))
	return reply


func _expect(decision: CombatInputRules.Decision, kind: CombatInputRules.Kind, def_id: String = "", auto_on: bool = false) -> void:
	assert_eq(decision.kind, kind)
	assert_eq(decision.target_def_id, def_id)
	assert_eq(decision.auto_attack_on, auto_on)


func test_the_first_click_on_a_standing_dummy_selects_without_attacking() -> void:
	_expect(CombatInputRules.for_click(_reply(), TARGET, NEAR_M), CombatInputRules.Kind.SELECT, TARGET)


func test_a_second_click_on_the_selected_dummy_toggles_the_automatic_attack() -> void:
	_expect(CombatInputRules.for_click(_reply(TARGET), TARGET, NEAR_M), CombatInputRules.Kind.TOGGLE_AUTO, TARGET, true)
	_expect(CombatInputRules.for_click(_reply(TARGET, true), TARGET, NEAR_M), CombatInputRules.Kind.TOGGLE_AUTO, TARGET, false)


func test_toggling_the_selected_dummy_is_not_gated_by_the_distance() -> void:
	_expect(CombatInputRules.for_click(_reply(TARGET), TARGET, FAR_M), CombatInputRules.Kind.TOGGLE_AUTO, TARGET, true)


func test_a_click_on_the_empty_clears_only_when_there_is_a_target() -> void:
	_expect(CombatInputRules.for_click(_reply(TARGET), "", NEAR_M), CombatInputRules.Kind.CLEAR)
	_expect(CombatInputRules.for_click(_reply(), "", NEAR_M), CombatInputRules.Kind.NONE)


func test_a_click_on_a_fallen_or_unknown_dummy_counts_as_the_empty() -> void:
	_expect(CombatInputRules.for_click(_reply(OTHER, false, TARGET), TARGET, NEAR_M), CombatInputRules.Kind.CLEAR)
	_expect(CombatInputRules.for_click(_reply("", false, TARGET), TARGET, NEAR_M), CombatInputRules.Kind.NONE)
	_expect(CombatInputRules.for_click(_reply(TARGET, true, TARGET), TARGET, NEAR_M), CombatInputRules.Kind.CLEAR)
	_expect(CombatInputRules.for_click(_reply(TARGET), "training_target_99", NEAR_M), CombatInputRules.Kind.CLEAR)


func test_a_click_on_another_standing_dummy_switches_the_selection() -> void:
	_expect(CombatInputRules.for_click(_reply(TARGET, true), OTHER, NEAR_M), CombatInputRules.Kind.SELECT, OTHER)


func test_a_dummy_beyond_the_disengage_distance_is_too_far_and_the_limit_itself_still_selects() -> void:
	_expect(CombatInputRules.for_click(_reply(), OTHER, FAR_M), CombatInputRules.Kind.TOO_FAR, OTHER)
	_expect(CombatInputRules.for_click(_reply(TARGET), OTHER, FAR_M), CombatInputRules.Kind.TOO_FAR, OTHER)
	_expect(CombatInputRules.for_click(_reply(), OTHER, DISENGAGE_M), CombatInputRules.Kind.SELECT, OTHER)


func test_escape_clears_only_when_there_is_a_target() -> void:
	_expect(CombatInputRules.for_escape(_reply(TARGET, true)), CombatInputRules.Kind.CLEAR)
	_expect(CombatInputRules.for_escape(_reply()), CombatInputRules.Kind.NONE)


func test_each_slot_maps_to_the_skill_at_its_place_and_a_slot_without_skill_is_ignored() -> void:
	for index: int in SKILLS.size():
		assert_eq(CombatInputRules.skill_for_slot(_reply(), index + 1), SKILLS[index])
	for slot: int in [SKILLS.size() + 1, 0, -1]:
		assert_eq(CombatInputRules.skill_for_slot(_reply(), slot), "", "O slot %d não tem habilidade." % slot)
