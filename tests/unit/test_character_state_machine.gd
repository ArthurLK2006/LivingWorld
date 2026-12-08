extends GutTest
## ART-14c-2b: a máquina de estados do personagem (`CharacterStateMachine`) sobre a receita REAL da espada (`armed_states.json`: walk 0,99 e jog 5,87 m/s, `contact_s` 0,4333 s, misturas 0,2 / 0,25 / 0,1 s) e o comprimento real do `Sword_Attack` (1,5333 s): a tabela de movimento, o golpe nas 4 durações de habilidade, a fase ignorada sem arma, as misturas, a histerese do andar, as entradas inválidas, o determinismo e o `reset()`. Só números: sem janela e sem o ativo `UAL1_Armed_Subset.glb`.

const RECIPE_FILE: String = "res://assets/characters/quaternius/animations/armed_states.json"
const ATTACK_LENGTH_S: float = 1.5333
## ART-14e: o `jump_start` dos testes é curto (s), para o `jump_air` aparecer.
const START_LENGTH_S: float = 0.6
## As 4 durações de habilidade do jogo (s).
const SKILL_DURATIONS_S: Array[float] = [0.2, 0.4, 0.8, 1.1]
const TOLERANCE: float = 0.0001
const NO_TIME: float = CharacterStateMachine.NO_TIME
const STRIKE: String = "sword_attack"
const KEYS: PackedStringArray = ["idle", "walk", "jog", "sword_idle", "sword_walk", "sword_jog", STRIKE]
const IDLE: CharacterStateMachine.Phase = CharacterStateMachine.Phase.IDLE
const PREPARING: CharacterStateMachine.Phase = CharacterStateMachine.Phase.PREPARING
const RECOVERING: CharacterStateMachine.Phase = CharacterStateMachine.Phase.RECOVERING
## [velocidade do corpo (m/s), clipe desarmado, escala]: parado, passo, corrida na escala mínima, corrida solta e o que não é velocidade (NaN, negativa, infinita).
const MOVES: Array = [[0.0, "idle", 1.0], [1.0, "walk", 1.0 / 0.99], [4.0, "jog", 0.7], [7.0, "jog", 7.0 / 5.87], [NAN, "idle", 1.0], [-1.0, "idle", 1.0], [INF, "idle", 1.0]]
## [decorrido, duração, proporção esperada]: meio, começo, fim, além do fim, antes do começo; duração 0, negativa, NaN ou infinita = 1; decorrido NaN ou infinito = 0; duração inválida vence o decorrido inválido.
const RATIOS: Array = [[0.1, 0.2, 0.5], [0.0, 0.2, 0.0], [0.2, 0.2, 1.0], [5.0, 0.2, 1.0], [-1.0, 0.2, 0.0], [0.1, 0.0, 1.0], [0.1, -1.0, 1.0], [0.1, NAN, 1.0], [0.1, INF, 1.0], [NAN, 0.2, 0.0], [INF, 0.2, 0.0], [-INF, 0.2, 0.0], [NAN, 0.0, 1.0]]
## [armado, velocidade, fase, decorrido, duração, delta]: anda, corre, saca, golpeia, entradas inválidas e para.
const SEQUENCE: Array = [[false, 1.0, IDLE, 0.0, 0.0, 0.0], [false, 4.0, IDLE, 0.0, 0.0, 0.125], [false, 4.0, IDLE, 0.0, 0.0, 0.125], [true, 4.0, IDLE, 0.0, 0.0, 0.05], [true, 4.0, PREPARING, 0.1, 0.2, 0.05], [true, 4.0, RECOVERING, 0.0, 0.8, 0.05], [true, NAN, RECOVERING, 0.7, 0.8, 0.05], [true, 2.0, IDLE, 0.0, 0.0, NAN], [false, 7.0, IDLE, 0.0, 0.0, 0.3], [false, 0.0, IDLE, 0.0, 0.0, -1.0]]

var _stance: ArmedStance


func before_each() -> void:
	var loaded: ArmedStance.LoadResult = ArmedStance.load_file(RECIPE_FILE, "sword")
	assert_true(loaded.result.ok, loaded.result.message)
	_stance = loaded.stance


func _machine(length_s: float = ATTACK_LENGTH_S) -> CharacterStateMachine:
	return CharacterStateMachine.new(_stance, length_s)


func _in(drawn: bool, speed: float, phase: CharacterStateMachine.Phase = IDLE, elapsed_s: float = 0.0, duration_s: float = 0.0) -> CharacterStateMachine.Intent:
	return CharacterStateMachine.Intent.new(drawn, speed, phase, elapsed_s, duration_s)


## A saída conferida campo a campo (os números com tolerância).
func _expect(choice: CharacterStateMachine.Choice, key: String, scale: float, blend: float, at: float, label: String) -> void:
	assert_eq(choice.clip, key, label + ": a chave")
	assert_almost_eq(choice.scale, scale, TOLERANCE, label + ": a escala")
	assert_almost_eq(choice.blend, blend, TOLERANCE, label + ": a mistura")
	assert_almost_eq(choice.at, at, TOLERANCE, label + ": o instante")


## Roda os passos [armado, velocidade, fase, delta, chave, escala, mistura] numa máquina nova (decorrido 0 de uma fase de 0,2 s: o golpe fica em 0 no PREPARING e em `contact_s` no RECOVERING).
func _run_table(rows: Array, label: String) -> void:
	var machine: CharacterStateMachine = _machine()
	for index: int in rows.size():
		var row: Array = rows[index]
		var phase: CharacterStateMachine.Phase = row[2]
		var at: float = (0.0 if phase == PREPARING else _stance.contact_s) if row[4] == STRIKE else NO_TIME
		_expect(machine.step(_in(row[0], row[1], phase, 0.0, 0.2), row[3]), row[4], row[5], row[6], at, "%s, passo %d" % [label, index])


## A saída de cada passo de `rows` ([armado, velocidade, fase, decorrido, duração, delta]) como [chave, escala, mistura, instante].
func _run(machine: CharacterStateMachine, rows: Array) -> Array:
	var outputs: Array = []
	for row: Array in rows:
		var phase: CharacterStateMachine.Phase = row[2]
		var choice: CharacterStateMachine.Choice = machine.step(_in(row[0], row[1], phase, row[3], row[4]), row[5])
		outputs.append([choice.clip, choice.scale, choice.blend, choice.at])
	return outputs


## Todas as listas de `size` valores tirados de `values` (o produto cartesiano).
func _product(values: Array[float], size: int) -> Array:
	var found: Array = [[]]
	for _slot: int in size:
		var longer: Array = []
		for prefix: Array in found:
			for value: float in values:
				longer.append(prefix + [value])
		found = longer
	return found


## A saída é sã: chave conhecida, escala em [0,7; 1,6], mistura finita e não negativa e instante finito dentro do clipe só no golpe.
func _sane(choice: CharacterStateMachine.Choice) -> bool:
	var at_ok: bool = (choice.at >= 0.0 and choice.at <= ATTACK_LENGTH_S) if choice.clip == STRIKE else choice.at == NO_TIME
	return KEYS.has(choice.clip) and choice.scale >= 0.7 and choice.scale <= 1.6 and is_finite(choice.blend) and choice.blend >= 0.0 and at_ok


func test_the_movement_table_unarmed_and_armed() -> void:
	for row: Array in MOVES:
		var speed: float = row[0]
		for drawn: bool in [false, true]:
			var key: String = ("sword_" if drawn else "") + str(row[1])
			_expect(_machine().step(_in(drawn, speed), 0.0), key, row[2], 0.0, NO_TIME, "%s m/s, armado %s" % [speed, drawn])


func test_the_strike_reaches_the_contact_at_the_end_of_preparing_for_every_skill_duration() -> void:
	var contact: float = _stance.contact_s
	for duration: float in SKILL_DURATIONS_S:
		var machine: CharacterStateMachine = _machine()
		var rows: Array = [[PREPARING, 0.0, 0.0], [PREPARING, duration / 2.0, contact / 2.0], [PREPARING, duration, contact], [RECOVERING, 0.0, contact], [RECOVERING, duration / 2.0, (contact + ATTACK_LENGTH_S) / 2.0], [RECOVERING, duration, ATTACK_LENGTH_S]]
		var outputs: Array[CharacterStateMachine.Choice] = []
		for row: Array in rows:
			var phase: CharacterStateMachine.Phase = row[0]
			outputs.append(machine.step(_in(true, 0.0, phase, row[1], duration), 0.0))
			_expect(outputs[-1], STRIKE, 1.0, 0.0, row[2], "%s s, %s" % [duration, row])
		assert_eq([outputs[2].at, outputs[5].at], [contact, ATTACK_LENGTH_S], "%s s: o fim do PREPARING é o contato e o do RECOVERING é o fim do clipe" % duration)
		assert_eq([outputs[3].clip, outputs[3].blend, outputs[3].at], [outputs[2].clip, 0.0, outputs[2].at], "%s s: a passagem PREPARING -> RECOVERING é contínua (mesmo instante, mesmo clipe, mistura 0)" % duration)


func test_a_contact_beyond_the_clip_is_limited_to_it_and_an_invalid_length_counts_as_zero() -> void:
	var short: CharacterStateMachine = _machine(0.3)
	for row: Array in [[PREPARING, 0.1, 0.15], [PREPARING, 0.2, 0.3], [RECOVERING, 0.0, 0.3], [RECOVERING, 0.1, 0.3], [RECOVERING, 0.2, 0.3]]:
		var phase: CharacterStateMachine.Phase = row[0]
		_expect(short.step(_in(true, 0.0, phase, row[1], 0.2), 0.0), STRIKE, 1.0, 0.0, row[2], "clipe de 0,3 s: %s" % [row])
	for length: float in [NAN, -1.0, INF, 0.0]:
		for phase: CharacterStateMachine.Phase in [PREPARING, RECOVERING]:
			_expect(_machine(length).step(_in(true, 0.0, phase, 0.2, 0.2), 0.0), STRIKE, 1.0, 0.0, 0.0, "comprimento %s, fase %s" % [length, phase])


func test_the_strike_ratio_is_limited_and_an_invalid_elapsed_or_duration_never_breaks_it() -> void:
	var contact: float = _stance.contact_s
	for row: Array in RATIOS:
		var ratio: float = row[2]
		var label: String = "decorrido %s, duração %s" % [row[0], row[1]]
		_expect(_machine().step(_in(true, 0.0, PREPARING, row[0], row[1]), 0.0), STRIKE, 1.0, 0.0, contact * ratio, label + ", PREPARING")
		_expect(_machine().step(_in(true, 0.0, RECOVERING, row[0], row[1]), 0.0), STRIKE, 1.0, 0.0, contact + (ATTACK_LENGTH_S - contact) * ratio, label + ", RECOVERING")


func test_without_a_weapon_the_phase_is_ignored_and_with_one_but_no_phase_there_is_no_strike() -> void:
	for phase: CharacterStateMachine.Phase in [IDLE, PREPARING, RECOVERING]:
		for row: Array in MOVES:
			var speed: float = row[0]
			_expect(_machine().step(_in(false, speed, phase, 0.1, 0.2), 0.0), row[1], row[2], 0.0, NO_TIME, "desarmado, fase %s, %s m/s" % [phase, speed])
	_expect(_machine().step(_in(true, 0.0, IDLE, 0.1, 0.2), 0.0), "sword_idle", 1.0, 0.0, NO_TIME, "armado com a fase IDLE")


## Uma fase que a máquina não conhece não é golpe, e uma postura com um só andar (o leitor a aceita) nunca troca de clipe.
func test_an_unknown_phase_is_not_a_strike_and_a_single_gait_never_swaps() -> void:
	var raw: int = 5
	_expect(_machine().step(_in(true, 0.0, raw as CharacterStateMachine.Phase, 0.1, 0.2), 0.0), "sword_idle", 1.0, 0.0, NO_TIME, "fase desconhecida")
	for gait: String in ["walk", "jog"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE_FILE))
		var stances: Dictionary = data["stances"]
		var sword: Dictionary = stances["sword"]
		var speeds: Dictionary = sword["speeds"]
		sword["compose"] = [gait]
		sword["speeds"] = {gait: speeds[gait]}
		var loaded: ArmedStance.LoadResult = ArmedStance.from_json(JSON.stringify(data), "sword")
		assert_true(loaded.result.ok, loaded.result.message)
		var machine: CharacterStateMachine = CharacterStateMachine.new(loaded.stance, ATTACK_LENGTH_S)
		for speed: float in [1.0, 7.0, 1.0, 4.0]:
			assert_eq(machine.step(_in(true, speed), 0.1).clip, "sword_" + gait, "só %s, a %s m/s" % [gait, speed])


func test_the_blend_of_each_kind_of_transition_and_zero_without_a_change() -> void:
	var move: float = _stance.blend_move_s
	var draw: float = _stance.blend_draw_s
	var strike: float = _stance.blend_strike_s
	assert_eq([move, draw, strike], [0.2, 0.25, 0.1], "as três misturas da receita real, todas diferentes")
	_run_table([
		[false, 0.0, IDLE, 0.5, "idle", 1.0, 0.0],
		[false, 0.0, IDLE, 0.5, "idle", 1.0, 0.0],
		[false, 1.0, IDLE, 0.5, "walk", 1.0 / 0.99, move],
		[false, 1.2, IDLE, 0.5, "walk", 1.2 / 0.99, 0.0],
		[false, 4.0, IDLE, 0.5, "jog", 0.7, move],
		[true, 4.0, IDLE, 0.5, "sword_jog", 0.7, draw],
		[true, 4.0, PREPARING, 0.5, STRIKE, 1.0, strike],
		[true, 4.0, RECOVERING, 0.5, STRIKE, 1.0, 0.0],
		[true, 4.0, IDLE, 0.5, "sword_jog", 0.7, strike],
		[true, 0.0, IDLE, 0.5, "sword_idle", 1.0, move],
		[false, 0.0, IDLE, 0.5, "idle", 1.0, draw],
		[true, 0.0, PREPARING, 0.5, STRIKE, 1.0, draw],
		[false, 1.0, RECOVERING, 0.5, "walk", 1.0 / 0.99, draw],
	], "misturas")


func test_the_walk_jog_hysteresis_holds_the_current_clip_until_the_minimum_dwell_and_the_rest_is_immediate() -> void:
	var move: float = _stance.blend_move_s
	var draw: float = _stance.blend_draw_s
	var strike: float = _stance.blend_strike_s
	assert_eq(CharacterStateMachine.MIN_DWELL_S, 0.25, "a espera mínima")
	_run_table([
		[false, 1.0, IDLE, 0.0, "walk", 1.0 / 0.99, 0.0],
		[false, 4.0, IDLE, 0.125, "walk", 1.6, 0.0],
		[false, 4.0, IDLE, 0.0625, "walk", 1.6, 0.0],
		[false, 4.0, IDLE, 0.0625, "jog", 0.7, move],
		[false, 5.87, IDLE, 0.125, "jog", 1.0, 0.0],
		[false, 2.0, IDLE, 0.0625, "jog", 0.7, 0.0],
		[false, 2.0, IDLE, 0.0625, "walk", 1.6, move],
	], "walk -> jog -> walk")
	_run_table([
		[false, 1.0, IDLE, 0.0, "walk", 1.0 / 0.99, 0.0],
		[false, 0.0, IDLE, 0.0625, "idle", 1.0, move],
		[false, 4.0, IDLE, 0.0625, "jog", 0.7, move],
		[true, 2.0, IDLE, 0.0625, "sword_walk", 1.6, draw],
		[true, 4.0, IDLE, 0.0625, "sword_walk", 1.6, 0.0],
		[true, 4.0, PREPARING, 0.0625, STRIKE, 1.0, strike],
		[true, 4.0, IDLE, 0.0625, "sword_jog", 0.7, strike],
		[true, 2.0, IDLE, 0.0625, "sword_jog", 0.7, 0.0],
	], "trocas imediatas e a espera que recomeça")
	_run_table([
		[false, 1.0, IDLE, 0.0, "walk", 1.0 / 0.99, 0.0],
		[false, 1.0, IDLE, 0.5, "walk", 1.0 / 0.99, 0.0],
		[true, 1.0, IDLE, 0.0625, "sword_walk", 1.0 / 0.99, draw],
		[true, 4.0, IDLE, 0.0625, "sword_walk", 1.6, 0.0],
	], "sacar no mesmo clipe-base reinicia a espera")
	for bad: float in [NAN, INF, -INF, -1.0]:
		_run_table([[false, 1.0, IDLE, 0.0, "walk", 1.0 / 0.99, 0.0], [false, 4.0, IDLE, bad, "walk", 1.6, 0.0], [false, 4.0, IDLE, 0.125, "walk", 1.6, 0.0], [false, 4.0, IDLE, 0.125, "jog", 0.7, move]], "delta %s conta como 0" % bad)


func test_invalid_inputs_never_give_errors_or_nan() -> void:
	var failures: Array[String] = []
	var count: int = 0
	for drawn: bool in [false, true]:
		for phase: CharacterStateMachine.Phase in [IDLE, PREPARING, RECOVERING]:
			for combo: Array in _product([NAN, INF, -INF, -1.0, 0.0], 4):
				var machine: CharacterStateMachine = _machine()
				machine.step(_in(drawn, 1.0), 0.0)
				var choice: CharacterStateMachine.Choice = machine.step(_in(drawn, combo[0], phase, combo[1], combo[2]), combo[3])
				count += 1
				if not _sane(choice):
					failures.append("armado %s, fase %s, [velocidade, decorrido, duração, delta] %s" % [drawn, phase, combo])
	assert_true(failures.is_empty(), "saídas insanas: %s" % [failures.slice(0, 5)])
	assert_eq(count, 3750, "todas as combinações foram percorridas")


func test_the_same_inputs_give_the_same_outputs_and_reset_forgets_everything() -> void:
	var first: Array = _run(_machine(), SEQUENCE)
	assert_eq(_run(_machine(), SEQUENCE), first, "determinismo: outra máquina, a mesma sequência")
	var used: CharacterStateMachine = _machine()
	_run(used, SEQUENCE)
	used.reset()
	assert_eq(_run(used, SEQUENCE), first, "depois do reset a máquina refaz a mesma sequência")
	var keys: Dictionary[String, bool] = {}
	for output: Array in first:
		keys[output[0]] = true
	assert_gt(keys.size(), 4, "a sequência passa por vários clipes")
	var walker: CharacterStateMachine = _machine()
	walker.step(_in(false, 1.0), 0.0)
	walker.reset()
	_expect(walker.step(_in(true, 4.0), 0.0), "sword_jog", 0.7, 0.0, NO_TIME, "a primeira chamada depois do reset não mistura nem espera")
	var runner: CharacterStateMachine = _machine()
	runner.step(_in(false, 1.0), 0.0)
	runner.reset()
	_expect(runner.step(_in(false, 4.0), 0.0), "jog", 0.7, 0.0, NO_TIME, "sem espera depois do reset, com o mesmo drawn")


## ART-14e: o salto (os testes do fim do arquivo).
func _jumper(start_length_s: float = START_LENGTH_S) -> CharacterStateMachine:
	return CharacterStateMachine.new(_stance, ATTACK_LENGTH_S, _stance.jump, start_length_s)


func _air(drawn: bool, speed: float, airborne: bool, vertical: float) -> CharacterStateMachine.Intent:
	return CharacterStateMachine.Intent.new(drawn, speed, IDLE, 0.0, 0.0, airborne, vertical)


## Roda os passos [armado, velocidade, no ar, vertical, delta, chave, mistura, instante] numa máquina nova com salto.
func _run_jump(rows: Array, label: String) -> void:
	var machine: CharacterStateMachine = _jumper()
	for index: int in rows.size():
		var row: Array = rows[index]
		var choice: CharacterStateMachine.Choice = machine.step(_air(row[0], row[1], row[2], row[3]), row[4])
		assert_eq(choice.clip, row[5], "%s, passo %d: a chave" % [label, index])
		assert_almost_eq(choice.blend, row[6], TOLERANCE, "%s, passo %d: a mistura" % [label, index])
		assert_almost_eq(choice.at, row[7], TOLERANCE, "%s, passo %d: o instante" % [label, index])


func test_a_jump_takes_off_flies_and_lands_standing() -> void:
	var jump: ArmedStance.Jump = _stance.jump
	assert_eq([jump.start_s, jump.land_s, jump.land_moving_s, jump.blend_s], [0.07, 0.8, 0.06, 0.1], "o salto da receita real")
	_run_jump([
		[false, 0.0, false, 0.0, 0.25, "idle", 0.0, NO_TIME],
		[false, 0.0, true, 5.0, 0.25, "jump_start", 0.1, 0.07],
		[false, 0.0, true, 2.5, 0.25, "jump_start", 0.0, 0.32],
		[false, 0.0, true, 0.0, 0.25, "jump_start", 0.0, 0.57],
		[false, 0.0, true, -2.5, 0.25, "jump_air", 0.2, NO_TIME],
		[false, 0.0, false, 0.0, 0.25, "jump_land", 0.1, 0.0],
		[false, 0.0, false, 0.0, 0.25, "jump_land", 0.0, 0.25],
		[false, 0.0, false, 0.0, 0.5, "jump_land", 0.0, 0.75],
		[false, 0.0, false, 0.0, 0.25, "idle", 0.2, NO_TIME],
	], "salto parado")
	assert_eq(_jumper(0.0).step(_air(false, 0.0, true, 5.0), 0.0).clip, "jump_air", "sem clipe de saída (comprimento 0), direto no ar")


func test_a_moving_landing_is_short_and_a_new_jump_interrupts_a_landing() -> void:
	_run_jump([
		[false, 4.0, false, 0.0, 0.0, "jog", 0.0, NO_TIME],
		[false, 4.0, true, 5.0, 0.0625, "jump_start", 0.1, 0.07],
		[false, 4.0, false, 0.0, 0.0625, "jump_land", 0.1, 0.0],
		[false, 4.0, false, 0.0, 0.03125, "jump_land", 0.0, 0.03125],
		[false, 4.0, false, 0.0, 0.03125, "jog", 0.2, NO_TIME],
		[false, 0.0, true, 5.0, 0.0625, "jump_start", 0.1, 0.07],
		[false, 0.0, false, 0.0, 0.0625, "jump_land", 0.1, 0.0],
		[false, 0.0, false, 0.0, 0.25, "jump_land", 0.0, 0.25],
		[false, 4.0, false, 0.0, 0.0625, "jog", 0.2, NO_TIME],
		[false, 0.0, true, 5.0, 0.0625, "jump_start", 0.1, 0.07],
		[false, 0.0, false, 0.0, 0.0625, "jump_land", 0.1, 0.0],
		[false, 0.0, true, 5.0, 0.0625, "jump_start", 0.1, 0.07],
	], "aterrissagens andando, interrompida e novo salto")


func test_a_short_step_off_the_floor_is_ignored_and_a_long_fall_flies_without_a_takeoff() -> void:
	_run_jump([
		[false, 4.0, false, 0.0, 0.0, "jog", 0.0, NO_TIME],
		[false, 4.0, true, 5.0, 0.0625, "jump_start", 0.1, 0.07],
		[false, 4.0, false, 0.0, 0.0625, "jump_land", 0.1, 0.0],
		[false, 4.0, false, 0.0, 0.0625, "jog", 0.2, NO_TIME],
		[false, 4.0, true, -0.5, 0.0625, "jog", 0.0, NO_TIME],
		[false, 4.0, true, -1.0, 0.0625, "jog", 0.0, NO_TIME],
		[false, 4.0, false, 0.0, 0.0625, "jog", 0.0, NO_TIME],
		[false, 4.0, true, -0.5, 0.0625, "jog", 0.0, NO_TIME],
		[false, 4.0, true, 1.0, 0.0625, "jog", 0.0, NO_TIME],
		[false, 4.0, true, -2.0, 0.0625, "jump_air", 0.2, NO_TIME],
		[false, 4.0, false, 0.0, 0.0625, "jump_land", 0.1, 0.0],
	], "degrau depois de um pulo e queda longa")
	for bad: float in [NAN, INF, -INF]:
		assert_eq(_jumper().step(_air(false, 0.0, true, bad), 0.0625).clip, "idle", "vertical %s não é um salto" % bad)


func test_the_armed_jump_uses_the_stance_keys_and_the_strike_wins_over_it() -> void:
	_run_jump([
		[true, 0.0, false, 0.0, 0.0, "sword_idle", 0.0, NO_TIME],
		[true, 0.0, true, 5.0, 0.0625, "sword_jump_start", 0.1, 0.07],
		[false, 0.0, true, 4.0, 0.0625, "jump_start", 0.25, 0.1325],
		[true, 0.0, false, 0.0, 0.0625, "sword_jump_land", 0.25, 0.0],
	], "armado, guardando no ar")
	var machine: CharacterStateMachine = _jumper()
	machine.step(_air(true, 0.0, true, 5.0), 0.0625)
	var strike: CharacterStateMachine.Choice = machine.step(CharacterStateMachine.Intent.new(true, 0.0, PREPARING, 0.1, 0.2, true, 3.0), 0.0625)
	_expect(strike, STRIKE, 1.0, _stance.blend_strike_s, _stance.contact_s / 2.0, "o golpe no ar")
	_expect(machine.step(_air(true, 0.0, true, 2.0), 0.0625), "sword_jump_start", 1.0, _stance.blend_strike_s, 0.195, "de volta ao salto, no tempo de voo")


func test_without_a_jump_the_air_is_ignored_and_reset_forgets_the_flight() -> void:
	var plain: CharacterStateMachine = _machine()
	for airborne: bool in [true, true, true, false]:
		_expect(plain.step(_air(false, 0.0, airborne, 5.0), 0.25), "idle", 1.0, 0.0, NO_TIME, "sem salto, no ar %s" % airborne)
	var machine: CharacterStateMachine = _jumper()
	machine.step(_air(false, 0.0, true, 5.0), 0.25)
	machine.reset()
	_expect(machine.step(_air(false, 0.0, false, 0.0), 0.25), "idle", 1.0, 0.0, NO_TIME, "depois do reset não aterrissa")
