class_name CombatDefs
extends RefCounted
## Definições de conteúdo do combate (LW-150, tarefa C-1; contrato 2 do `combat`; docs/fase-5/dados.md, seção 1), SÓ LEITURA depois de montadas: o `CombatDefsLoader` valida e cria, e cada `_init` recebe a linha já conferida. Todo número vem de `data/combat/` [HIP] e é inteiro (AGENTS 4.11). Unidades no nome: `_ms`, `_cm`, `_deg` e `_pct` (porcentagem inteira, como no SP6).

## Centímetros por metro: os dados do combate estão em centímetros; a ponte e a tela falam em metros.
const CM_PER_M: float = 100.0


class Params:
	extends RefCounted

	var auto_attack_damage: int
	var auto_attack_interval_ms: int
	var auto_attack_stamina: int
	var stamina_max: int
	var stamina_regen_per_s: int
	## Espera depois do último gasto antes de a estamina voltar.
	var stamina_regen_delay_ms: int
	var range_tolerance_cm: int
	var input_buffer_ms: int
	var encounter_step_ms: int
	## Acima desta distância entre os lados o encontro acaba.
	var disengage_distance_cm: int
	## A dificuldade passada ao `character.request_use_skill` por golpe que causa dano.
	var skill_use_difficulty: int
	## Vida máxima de quem tem `character`; o dono definitivo é o `character/body` (LW-156).
	var character_max_hp: int
	## A "arma" e a "armadura" de quem não tem nada equipado.
	var unarmed_weapon_id: String
	var no_armor_id: String

	func _init(record: Dictionary) -> void:
		auto_attack_damage = record["auto_attack_damage"]
		auto_attack_interval_ms = record["auto_attack_interval_ms"]
		auto_attack_stamina = record["auto_attack_stamina"]
		stamina_max = record["stamina_max"]
		stamina_regen_per_s = record["stamina_regen_per_s"]
		stamina_regen_delay_ms = record["stamina_regen_delay_ms"]
		range_tolerance_cm = record["range_tolerance_cm"]
		input_buffer_ms = record["input_buffer_ms"]
		encounter_step_ms = record["encounter_step_ms"]
		disengage_distance_cm = record["disengage_distance_cm"]
		skill_use_difficulty = record["skill_use_difficulty"]
		character_max_hp = record["character_max_hp"]
		unarmed_weapon_id = record["unarmed_weapon_id"]
		no_armor_id = record["no_armor_id"]


## Um golpe (as habilidades de combate e a ação especial de uma arma); o ataque automático não tem linha.
class Skill:
	extends RefCounted

	var id: String
	var name_key: String
	var prepare_ms: int
	var recover_ms: int
	var damage: int
	var stamina_cost: int
	## A parte da redução da armadura que o golpe ignora (0 a 100).
	var armor_pierce_pct: int

	func _init(record: Dictionary) -> void:
		id = record["id"]
		name_key = record["name_key"]
		prepare_ms = record["prepare_ms"]
		recover_ms = record["recover_ms"]
		damage = record["damage"]
		stamina_cost = record["stamina_cost"]
		armor_pierce_pct = record["armor_pierce_pct"]


class Weapon:
	extends RefCounted

	var id: String
	var name_key: String
	var range_cm: int
	## Multiplica o dano base do golpe ou do ataque automático (100 = o do SP6).
	var damage_pct: int
	## Habilidade do `character` que o uso treina; vazio = não treina.
	var skill_id: String
	var wear_per_hit: int
	## Golpe (`Skill.id`) da ação especial; vazio = arma sem especial.
	var special_skill_id: String

	func _init(record: Dictionary) -> void:
		id = record["id"]
		name_key = record["name_key"]
		range_cm = record["range_cm"]
		damage_pct = record["damage_pct"]
		skill_id = record["skill_id"]
		wear_per_hit = record["wear_per_hit"]
		special_skill_id = record["special_skill_id"]


class Armor:
	extends RefCounted

	var id: String
	var name_key: String
	var reduction_pct: int
	var wear_per_hit_taken: int

	func _init(record: Dictionary) -> void:
		id = record["id"]
		name_key = record["name_key"]
		reduction_pct = record["reduction_pct"]
		wear_per_hit_taken = record["wear_per_hit_taken"]


## Posição do atacante em relação à frente do alvo: vale a primeira zona cujo `max_angle_deg` cobre o ângulo.
class Zone:
	extends RefCounted

	var id: String
	var max_angle_deg: int
	var damage_pct: int

	func _init(record: Dictionary) -> void:
		id = record["id"]
		max_angle_deg = record["max_angle_deg"]
		damage_pct = record["damage_pct"]


class TrainingTarget:
	extends RefCounted

	var id: String
	var x_cm: int
	var z_cm: int
	## Para onde o alvo olha, em graus do yaw do Godot (0 = -Z; 90 = -X; 270 = +X).
	var facing_deg: int
	var max_hp: int
	var armor_id: String
	var respawn_ms: int

	func _init(record: Dictionary) -> void:
		id = record["id"]
		x_cm = record["x_cm"]
		z_cm = record["z_cm"]
		facing_deg = record["facing_deg"]
		max_hp = record["max_hp"]
		armor_id = record["armor_id"]
		respawn_ms = record["respawn_ms"]
