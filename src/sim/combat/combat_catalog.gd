class_name CombatCatalog
extends RefCounted
## As definições do combate indexadas por id, só leitura. Monta de um `LoadResult` VÁLIDO do `CombatDefsLoader`: quem chama confere `result.ok` antes.

var params: CombatDefs.Params
var zones: Array[CombatDefs.Zone] = []
var skills: Dictionary[String, CombatDefs.Skill] = {}
var weapons: Dictionary[String, CombatDefs.Weapon] = {}
var armors: Dictionary[String, CombatDefs.Armor] = {}
var training_targets: Dictionary[String, CombatDefs.TrainingTarget] = {}


func _init(loaded: CombatDefsLoader.LoadResult) -> void:
	params = loaded.params
	zones = loaded.zones
	for skill: CombatDefs.Skill in loaded.skills:
		skills[skill.id] = skill
	for weapon: CombatDefs.Weapon in loaded.weapons:
		weapons[weapon.id] = weapon
	for armor: CombatDefs.Armor in loaded.armors:
		armors[armor.id] = armor
	for target: CombatDefs.TrainingTarget in loaded.training_targets:
		training_targets[target.id] = target


## O golpe é a especial de alguma arma.
func is_special(skill_id: String) -> bool:
	for weapon_id: String in weapons:
		if weapons[weapon_id].special_skill_id == skill_id:
			return true
	return false


## Com a arma `weapon_id` saem os golpes comuns e a especial dela; a especial de outra arma, nunca.
func can_use(weapon_id: String, skill_id: String) -> bool:
	return skills.has(skill_id) and (not is_special(skill_id) or weapons[weapon_id].special_skill_id == skill_id)
