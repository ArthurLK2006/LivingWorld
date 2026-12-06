extends GutTest
## LW-151, tarefa C-5: os TEXTOS da tela do combate. Toda chave nova existe no data/text/pt_br.json REAL; cada `name_key` das habilidades, das armas e das armaduras de data/combat tem texto; cada alvo de treino tem o nome que o modelo monta (`combat_target.<id>.name`); cada código de recusa do combate tem o aviso (a chave é o código em minúsculas) e o genérico existe; e as chaves que a tela lê (`CombatHudView.KEY_*`) existem.

const COMBAT_DIR: String = "res://data/combat/"
## As chaves que esta tarefa acrescentou ao arquivo de textos (as 27: as 20 pedidas, as 4 de custo e estado da barra de habilidades e as 3 das armaduras).
const NEW_KEYS: Array[String] = [
	"armor.armor_none.name", "armor.armor_light.name", "armor.armor_heavy.name",
	"combat_skill.heavy_strike.name", "combat_skill.quick_strike.name", "combat_skill.piercing_strike.name", "combat_skill.sword_power_strike.name",
	"weapon.weapon_fists.name", "weapon.weapon_sword.name", "combat_target.training_target_01.name",
	"ui.combat.stamina", "ui.combat.skill_cost", "ui.combat.skill_ready", "ui.combat.skill_no_stamina", "ui.combat.skill_active",
	"ui.combat.auto_on", "ui.combat.auto_off", "ui.combat.target_fallen", "ui.combat.hint_select",
	"ui.combat.refuse.combat_no_target", "ui.combat.refuse.combat_no_stamina", "ui.combat.refuse.combat_out_of_range", "ui.combat.refuse.combat_busy",
	"ui.combat.refuse.combat_no_special", "ui.combat.refuse.combat_unknown_skill", "ui.combat.refuse.combat_too_far", "ui.combat.refuse.other",
]

var _texts: UiText


func before_all() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, loaded.result.message)
	_texts = loaded.texts


## As linhas de um arquivo de dados do combate (lista de objetos).
func _rows(file_name: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMBAT_DIR + file_name))  # Variant: fronteira com o JSON, conferida logo abaixo.
	assert_true(parsed is Array, "%s deve ser uma lista." % file_name)
	return parsed as Array


func test_every_new_key_exists_in_the_real_text_file() -> void:
	assert_eq(NEW_KEYS.size(), 27)
	for key: String in NEW_KEYS:
		assert_true(_texts.has_key(key), "Falta a chave %s." % key)


func test_every_name_key_of_skills_weapons_and_armors_has_a_text() -> void:
	for file_name: String in ["combat_skills.json", "weapons.json", "armors.json"]:
		var rows: Array = _rows(file_name)
		assert_gt(rows.size(), 0, file_name)
		for row: Dictionary in rows:
			assert_true(_texts.has_key(str(row["name_key"])), "%s: sem texto para %s." % [file_name, str(row["name_key"])])


func test_every_training_target_has_the_name_the_model_builds() -> void:
	var rows: Array = _rows("training_targets.json")
	assert_gt(rows.size(), 0)
	for row: Dictionary in rows:
		var key: String = CombatHudModel.KEY_TARGET_NAME % str(row["id"])
		assert_true(_texts.has_key(key), "Alvo %s sem a chave %s." % [str(row["id"]), key])


func test_every_refusal_code_of_the_combat_has_its_notice() -> void:
	var codes: Array[String] = [
		CombatRules.CODE_NO_TARGET, CombatRules.CODE_NO_STAMINA, CombatRules.CODE_OUT_OF_RANGE, CombatRules.CODE_BUSY, CombatRules.CODE_NO_SPECIAL, CombatRules.CODE_UNKNOWN_SKILL,
	]
	for code: String in codes:
		var key: String = CombatHudView.KEY_REFUSAL_PREFIX + code.to_lower()
		assert_true(_texts.has_key(key), "O código %s não tem aviso (%s)." % [code, key])
	assert_true(_texts.has_key(CombatHudView.KEY_REFUSAL_OTHER))


func test_the_keys_the_view_reads_exist() -> void:
	var keys: Array[String] = [
		CombatHudView.KEY_STAMINA, CombatHudView.KEY_AUTO_ON, CombatHudView.KEY_AUTO_OFF, CombatHudView.KEY_FALLEN, CombatHudView.KEY_HINT,
		CombatHudView.KEY_COST, CombatHudView.KEY_READY, CombatHudView.KEY_NO_STAMINA, CombatHudView.KEY_ACTIVE, CombatHudView.KEY_REFUSAL_OTHER,
	]
	for key: String in keys:
		assert_true(NEW_KEYS.has(key), "%s não está na lista das chaves novas." % key)
		assert_true(_texts.has_key(key), key)
	assert_eq(_texts.get_text(CombatHudView.KEY_FALLEN, {"seconds": 4}), "Caído: volta em 4 s", "O marcador {seconds} é trocado.")
	assert_eq(_texts.get_text(CombatHudView.KEY_COST, {"cost": 30}), "Custo: 30", "O marcador {cost} é trocado.")
