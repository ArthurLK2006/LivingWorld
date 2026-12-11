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
