class_name CombatRules
extends RefCounted
## Regras puras do combate (LW-150, tarefa C-2a; contrato do `combat`, seções 4 e 16.4 a 16.7), com os números do SP6 vindos de `data/combat/`. Sem cena, sem tempo do motor, sem sorteio e sem outro módulo de simulação: arma e armadura são os ids do estado; distância e ângulo vêm de quem chama. Recusa não muda nada. INERTE até a C-2b (módulo, save e registro).
## `advance` anda em passos fixos de `encounter_step_ms`, e cada passo é resolvido milissegundo a milissegundo na ordem do SP6 (relógios, fase, ataque automático), para o golpe cair no mesmo instante do combate que Arthur jogou.

const CODE_NO_TARGET: String = "COMBAT_NO_TARGET"
const CODE_NO_STAMINA: String = "COMBAT_NO_STAMINA"
const CODE_OUT_OF_RANGE: String = "COMBAT_OUT_OF_RANGE"
const CODE_BUSY: String = "COMBAT_BUSY"
const CODE_NO_SPECIAL: String = "COMBAT_NO_SPECIAL"
## Golpe que não existe ou que é a especial de uma arma (essa só sai por `request_special`: o cliente não a escolhe).
const CODE_UNKNOWN_SKILL: String = "COMBAT_UNKNOWN_SKILL"
## O `skill_id` do ataque automático e de "nenhum golpe".
const NO_SKILL: String = ""
const PERCENT: int = 100
## Posição% x (100 - redução%).
const DAMAGE_DIVISOR: int = 10000
const MIN_DAMAGE: int = 1

var _catalog: CombatCatalog


func _init(catalog: CombatCatalog) -> void:
	_catalog = catalog


## Dano de um golpe que acerta: o percentual da arma sobre o dano base, depois posição e armadura (`armor_pierce_pct` tira parte da redução). Inteiro, mínimo 1.
static func resolve_hit(base_damage: int, weapon: CombatDefs.Weapon, armor: CombatDefs.Armor, zone: CombatDefs.Zone, armor_pierce_pct: int) -> int:
	var scaled: int = IntMath.floor_div(base_damage * weapon.damage_pct, PERCENT)
	var reduction: int = IntMath.floor_div(armor.reduction_pct * (PERCENT - armor_pierce_pct), PERCENT)
	return maxi(MIN_DAMAGE, IntMath.floor_div(scaled * zone.damage_pct * (PERCENT - reduction), DAMAGE_DIVISOR))


## A primeira zona que cobre o ângulo (0 = de frente para o alvo, 180 = pelas costas): o limite exato fica na de menor bônus.
static func zone_for(zones: Array[CombatDefs.Zone], angle_deg: int) -> CombatDefs.Zone:
	for zone: CombatDefs.Zone in zones:
		if angle_deg <= zone.max_angle_deg:
			return zone
	return zones.back()


## Selecionar não ataca; trocar de alvo desliga o ataque automático (R1 e R3).
func select_target(attacker: CombatantState, target: TrainingTargetState) -> Result:
	if target == null or not target.is_alive():
		return Result.failure(CODE_NO_TARGET, "não há alvo de pé para selecionar")
	if attacker.target_id != target.target_id:
		attacker.auto_attack_on = false
	attacker.target_id = target.target_id
	return Result.success()


func clear_target(attacker: CombatantState) -> void:
	attacker.target_id = IdGenerator.NO_ID
	attacker.auto_attack_on = false


## Ligar exige o alvo selecionado e de pé; desligar sempre pode (R2 e R3).
func set_auto_attack(attacker: CombatantState, target: TrainingTargetState, is_on: bool) -> Result:
	if is_on and not _is_engaged(attacker, target):
		return Result.failure(CODE_NO_TARGET, "ataque automático sem alvo selecionado e de pé")
	attacker.auto_attack_on = is_on
	return Result.success()


func request_skill(attacker: CombatantState, target: TrainingTargetState, skill_id: String, distance_cm: int, clock: CombatClock) -> AttackResult:
	if not _catalog.skills.has(skill_id) or _is_special(skill_id):
		return _refused(skill_id, CODE_UNKNOWN_SKILL, "golpe '%s' inexistente ou exclusivo da ação especial" % skill_id)
	return _request(attacker, target, _catalog.skills[skill_id], distance_cm, clock.now_ms)


## O golpe é o da arma equipada; arma sem especial recusa sem gastar.
func request_special(attacker: CombatantState, target: TrainingTargetState, distance_cm: int, clock: CombatClock) -> AttackResult:
	var special_id: String = _catalog.weapons[attacker.weapon_id].special_skill_id
	if special_id.is_empty():
		return _refused(NO_SKILL, CODE_NO_SPECIAL, "a arma '%s' não tem ação especial" % attacker.weapon_id)
	return _request(attacker, target, _catalog.skills[special_id], distance_cm, clock.now_ms)


## Avança o relógio e devolve o que aconteceu: acertos, erros (dano 0) e golpes da fila que não puderam começar (recusa). `target`, `distance_cm` e `angle_deg` são os do alvo `attacker.engaged_target_id()`; sem ele, `target` é null.
func advance(clock: CombatClock, dt_ms: int, attacker: CombatantState, target: TrainingTargetState, distance_cm: int, angle_deg: int) -> Array[AttackResult]:
	var happened: Array[AttackResult] = []
	var step_ms: int = _catalog.params.encounter_step_ms
	clock.carry_ms += maxi(dt_ms, 0)
	while clock.carry_ms >= step_ms:
		clock.carry_ms -= step_ms
		for _tick: int in step_ms:
			clock.now_ms += 1
			_tick_clocks(attacker, target, clock.now_ms)
			# Longe demais para o encontro continuar: o ataque automático desliga. Fora do alcance da arma ele só espera.
			if distance_cm > _catalog.params.disengage_distance_cm:
				attacker.auto_attack_on = false
			_advance_phase(attacker, target, distance_cm, angle_deg, clock.now_ms, happened)
			_try_auto_attack(attacker, target, distance_cm, angle_deg, clock.now_ms, happened)
	return happened


## O alvo caído volta na hora marcada (enquanto não volta, ninguém o mantém selecionado) e a estamina regenera.
func _tick_clocks(attacker: CombatantState, target: TrainingTargetState, now_ms: int) -> void:
	if target != null and not target.is_alive():
		if now_ms >= target.respawn_at_ms:
			target.hp = _catalog.training_targets[target.def_id].max_hp
			target.respawn_at_ms = 0
		elif attacker.target_id == target.target_id:
			clear_target(attacker)
	if now_ms > attacker.stamina_regen_at_ms:
		# Pontos por segundo é o mesmo número que milésimos por milissegundo.
		attacker.stamina_milli = mini(attacker.stamina_milli + _catalog.params.stamina_regen_per_s, _catalog.params.stamina_max * CombatantState.MILLI_PER_POINT)


## Ocupado vem antes das outras recusas, como no SP6 (apertar durante o golpe não dá mensagem). No fim da recuperação o golpe entra na fila (o mais novo substitui) e só é conferido quando começa.
func _request(attacker: CombatantState, target: TrainingTargetState, skill: CombatDefs.Skill, distance_cm: int, now_ms: int) -> AttackResult:
	if attacker.phase == CombatantState.Phase.IDLE:
		return _try_start(attacker, target, skill, distance_cm, now_ms)
	if attacker.phase == CombatantState.Phase.RECOVERING and attacker.phase_ends_ms - now_ms <= _catalog.params.input_buffer_ms:
		attacker.buffered_skill_id = skill.id
		var queued: AttackResult = AttackResult.new(Result.success(), skill.id)
		queued.phase_ends_ms = attacker.phase_ends_ms
		return queued
	return _refused(skill.id, CODE_BUSY, "ocupado com outro golpe")


## Ordem das recusas: sem alvo, sem estamina, longe demais. A estamina sai no começo do preparo.
func _try_start(attacker: CombatantState, target: TrainingTargetState, skill: CombatDefs.Skill, distance_cm: int, now_ms: int) -> AttackResult:
	if not _is_engaged(attacker, target):
		return _refused(skill.id, CODE_NO_TARGET, "sem alvo selecionado e de pé")
	if attacker.stamina_milli < skill.stamina_cost * CombatantState.MILLI_PER_POINT:
		return _refused(skill.id, CODE_NO_STAMINA, "estamina insuficiente")
	if distance_cm > _catalog.weapons[attacker.weapon_id].range_cm:
		return _refused(skill.id, CODE_OUT_OF_RANGE, "alvo fora do alcance da arma")
	_spend(attacker, skill.stamina_cost, now_ms)
	attacker.phase = CombatantState.Phase.PREPARING
	attacker.skill_id = skill.id
	attacker.strike_target_id = target.target_id
	attacker.phase_ends_ms = now_ms + skill.prepare_ms
	var accepted: AttackResult = AttackResult.new(Result.success(), skill.id)
	accepted.phase_ends_ms = attacker.phase_ends_ms + skill.recover_ms
	return accepted


## Fim do preparo: o golpe cai. Fim da recuperação: livre, e o golpe da fila começa neste mesmo milissegundo.
func _advance_phase(attacker: CombatantState, target: TrainingTargetState, distance_cm: int, angle_deg: int, now_ms: int, happened: Array[AttackResult]) -> void:
	if attacker.phase == CombatantState.Phase.IDLE or now_ms < attacker.phase_ends_ms:
		return
	if attacker.phase == CombatantState.Phase.PREPARING:
		happened.append(_impact(attacker, target, distance_cm, angle_deg, now_ms))
		return
	var next_id: String = attacker.buffered_skill_id
	attacker.buffered_skill_id = NO_SKILL
	attacker.skill_id = NO_SKILL
	attacker.phase = CombatantState.Phase.IDLE
	attacker.phase_ends_ms = 0
	if next_id.is_empty():
		return
	var started: AttackResult = _try_start(attacker, target, _catalog.skills[next_id], distance_cm, now_ms)
	if not started.result.ok:
		happened.append(started)


## Acerta só o alvo travado no começo, se de pé e dentro do alcance mais a tolerância; senão erra (dano 0).
func _impact(attacker: CombatantState, target: TrainingTargetState, distance_cm: int, angle_deg: int, now_ms: int) -> AttackResult:
	var skill: CombatDefs.Skill = _catalog.skills[attacker.skill_id]
	var reach_cm: int = _catalog.weapons[attacker.weapon_id].range_cm + _catalog.params.range_tolerance_cm
	var lands: bool = target != null and target.target_id == attacker.strike_target_id and target.is_alive() and distance_cm <= reach_cm
	attacker.phase = CombatantState.Phase.RECOVERING
	attacker.phase_ends_ms = now_ms + skill.recover_ms
	attacker.strike_target_id = IdGenerator.NO_ID
	var outcome: AttackResult = AttackResult.new(Result.success(), skill.id)
	if lands:
		outcome = _hit(attacker, target, skill.id, skill.damage, skill.armor_pierce_pct, angle_deg, now_ms)
	outcome.phase_ends_ms = attacker.phase_ends_ms
	return outcome


## Suspende sem desligar fora do alcance (sem tolerância), no meio de um golpe, antes do intervalo e sem estamina (R4).
func _try_auto_attack(attacker: CombatantState, target: TrainingTargetState, distance_cm: int, angle_deg: int, now_ms: int, happened: Array[AttackResult]) -> void:
	var params: CombatDefs.Params = _catalog.params
	if attacker.phase != CombatantState.Phase.IDLE or not attacker.auto_attack_on or not _is_engaged(attacker, target):
		return
	if now_ms < attacker.auto_next_ms or distance_cm > _catalog.weapons[attacker.weapon_id].range_cm:
		return
	if attacker.stamina_milli < params.auto_attack_stamina * CombatantState.MILLI_PER_POINT:
		return
	_spend(attacker, params.auto_attack_stamina, now_ms)
	attacker.auto_next_ms = now_ms + params.auto_attack_interval_ms
	happened.append(_hit(attacker, target, NO_SKILL, params.auto_attack_damage, 0, angle_deg, now_ms))


## Aplica o dano; alvo que cai marca a volta e sai da seleção de quem o derrubou.
func _hit(attacker: CombatantState, target: TrainingTargetState, skill_id: String, base_damage: int, armor_pierce_pct: int, angle_deg: int, now_ms: int) -> AttackResult:
	var def: CombatDefs.TrainingTarget = _catalog.training_targets[target.def_id]
	var zone: CombatDefs.Zone = zone_for(_catalog.zones, angle_deg)
	var outcome: AttackResult = AttackResult.new(Result.success(), skill_id)
	outcome.damage = resolve_hit(base_damage, _catalog.weapons[attacker.weapon_id], _catalog.armors[def.armor_id], zone, armor_pierce_pct)
	outcome.position_zone = zone.id
	target.hp = maxi(target.hp - outcome.damage, 0)
	outcome.target_hp = target.hp
	outcome.target_died = not target.is_alive()
	if outcome.target_died:
		target.respawn_at_ms = now_ms + def.respawn_ms
		if attacker.target_id == target.target_id:
			clear_target(attacker)
	return outcome


func _spend(attacker: CombatantState, points: int, now_ms: int) -> void:
	attacker.stamina_milli -= points * CombatantState.MILLI_PER_POINT
	attacker.stamina_regen_at_ms = now_ms + _catalog.params.stamina_regen_delay_ms


func _is_engaged(attacker: CombatantState, target: TrainingTargetState) -> bool:
	return target != null and attacker.target_id == target.target_id and target.is_alive()


func _is_special(skill_id: String) -> bool:
	for weapon_id: String in _catalog.weapons:
		if _catalog.weapons[weapon_id].special_skill_id == skill_id:
			return true
	return false


func _refused(skill_id: String, code: String, message: String) -> AttackResult:
	return AttackResult.new(Result.failure(code, message), skill_id)


## O resultado de uma intenção ou de um golpe (contrato do `combat`, seção 4), para quem chama mostrar o que aconteceu. `target_hp`, `target_died` e `position_zone` só valem com `damage` maior que 0.
class AttackResult:
	extends RefCounted

	var result: Result
	var skill_id: String
	var damage: int = 0
	var target_hp: int = 0
	var target_died: bool = false
	var position_zone: String = ""
	## Instante do relógio do encontro: na intenção aceita, quando o atacante fica livre; na fila, quando o golpe vai começar.
	var phase_ends_ms: int = 0

	func _init(outcome: Result, used_skill_id: String) -> void:
		result = outcome
		skill_id = used_skill_id
