class_name CharacterStateMachine
extends RefCounted
## A máquina de estados PURA do personagem (ART-14c-2b; só apresentação): sem Node, sem relógio e sem acaso; a mesma sequência de entradas e deltas dá a mesma sequência de saídas. `step(intent, delta)` recebe o que o corpo faz agora (`Intent`: arma na mão, velocidade, fase do golpe, decorrido e duração dela) e devolve a escolha (`Choice`: a chave do clipe no montador, a escala de reprodução, a mistura em segundos para entrar nele e, só no golpe, o instante do clipe). GOLPE só com `drawn` e fase PREPARING ou RECOVERING (sem `drawn` a fase é ignorada): a proporção decorrido/duração, limitada a [0, 1] (duração não positiva ou não finita = 1; decorrido não finito = 0), leva o instante de 0 a `contact_s` no PREPARING e de `contact_s` ao fim do clipe no RECOVERING, então o contato cai no fim do PREPARING qualquer que seja a duração da habilidade, e a passagem de uma fase à outra é contínua. MOVIMENTO: `CharacterLocomotion.pick` escolhe `idle`, `walk` ou `jog` e a escala; armado, a chave ganha o prefixo da postura (`sword_walk`). HISTERESE: uma troca walk <-> jog só vale depois de `MIN_DWELL_S` do clipe atual em cena (antes, mantém o atual com a escala recalculada); idle <-> movimento e qualquer troca de armado ou de golpe são imediatas. MISTURA: a de sacar ou guardar sobre a do golpe, e esta sobre a do movimento; chave igual, primeira chamada e depois de `reset()` = 0. `delta` não finito ou negativo conta como 0. SALTO (ART-14e; só para quem entrega o `jump` ao construir a máquina; sem ele `airborne` é ignorado): quem deixa o chão subindo mais que `JUMP_RISE_MPS` saltou e toca `jump_start` a partir de `start_s`, acompanhando o tempo no ar, e depois `jump_air` em laço; quem só caiu entra em `jump_air` depois de `FALL_AFTER_S` (menos que isso é o terreno e o corpo segue no movimento); ao tocar o chão toca `jump_land` por `land_s` parado ou `land_moving_s` andando e volta ao movimento. O golpe armado passa à frente do salto. A máquina não muda física, altura nem velocidade: só lê `airborne` e `vertical_mps`. Aplicar a escolha num personagem montado é do driver (14c-2c); ligar o driver ao jogo é do Maestro. Contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md (14c-2).

## As fases do golpe, as do combate (quem liga a máquina ao jogo mapeia os valores da ponte).
enum Phase { IDLE, PREPARING, RECOVERING }

## O clipe-base do golpe (a chave no montador é `stance.key_of(ATTACK)`).
const ATTACK: String = "attack"
## O instante de quem não está no golpe.
const NO_TIME: float = -1.0
## Os clipes do salto (ART-14e), as chaves no montador sem arma; armado levam o prefixo da postura.
const JUMP_START: String = "jump_start"
const JUMP_AIR: String = "jump_air"
const JUMP_LAND: String = "jump_land"
## [HIP] Quem deixa o chão subindo mais rápido que isto saltou (o salto do jogo sai a 5 m/s); o resto é queda, sem a saída.
const JUMP_RISE_MPS: float = 1.5
## [HIP] Sem salto, fora do chão por menos que isto é o terreno (um degrau, uma descida): o corpo segue no movimento.
const FALL_AFTER_S: float = 0.12
## [HIP] Até esta velocidade o corpo está parado ao aterrissar (a aterrissagem inteira).
const STILL_MPS: float = 0.1
## [HIP] Quanto o clipe de andar fica em cena antes de uma troca walk <-> jog valer: com a velocidade oscilando perto do ponto de troca (~2,85 m/s na guerreira) o clipe tremeria a cada quadro.
const MIN_DWELL_S: float = 0.25

var _stance: ArmedStance
var _length_s: float
## A memória: se a última saída estava armada, o clipe-base dela (`idle`, `walk`, `jog` ou `attack`; vazio = ainda nenhuma saída) e há quantos segundos está em cena.
var _drawn: bool = false
var _clip: String = ""
var _dwell_s: float = 0.0
## O salto: há quanto o corpo está no ar (`NO_TIME` = no chão), se saiu saltando e há quanto aterrissou (`NO_TIME` = não está aterrissando).
var _jump: ArmedStance.Jump
var _start_length_s: float
var _air_s: float = NO_TIME
var _jumped: bool = false
var _land_s: float = NO_TIME


## `attack_length_s` e `start_length_s` são os comprimentos do ataque e do `jump_start`, que vêm do montador (não finito ou negativo vale 0); `jump` é o salto da receita (null = sem salto).
func _init(stance: ArmedStance, attack_length_s: float, jump: ArmedStance.Jump = null, start_length_s: float = 0.0) -> void:
	_stance = stance
	_jump = jump
	_length_s = maxf(attack_length_s, 0.0) if is_finite(attack_length_s) else 0.0
	_start_length_s = maxf(start_length_s, 0.0) if is_finite(start_length_s) else 0.0


## A escolha para o que o corpo faz agora (`intent`), `delta` segundos depois da chamada anterior; guarda a memória.
func step(intent: Intent, delta: float) -> Choice:
	var elapsed: float = delta if is_finite(delta) and delta > 0.0 else 0.0
	_dwell_s += elapsed
	_follow_jump(intent, elapsed)
	var clip: String = ATTACK
	var scale: float = 1.0
	var at: float = NO_TIME
	if intent.drawn and (intent.phase == Phase.PREPARING or intent.phase == Phase.RECOVERING):
		at = _strike_time(intent)
	elif _is_in_the_air():
		clip = JUMP_AIR
		if _jumped and _jump.start_s + _air_s < _start_length_s:
			clip = JUMP_START
			at = _jump.start_s + _air_s
	elif _land_s != NO_TIME:
		clip = JUMP_LAND
		at = _land_s
	else:
		var gait: CharacterLocomotion.Pick = _gait(intent)
		clip = gait.clip
		scale = gait.scale
	var blend: float = _blend_to(intent.drawn, clip)
	if intent.drawn != _drawn or clip != _clip:
		_dwell_s = 0.0
	_drawn = intent.drawn
	_clip = clip
	return Choice.new(_stance.key_of(clip) if intent.drawn else clip, scale, blend, at)


## Esquece a memória: a próxima chamada é uma primeira (sem mistura nem espera).
func reset() -> void:
	_drawn = false
	_clip = ""
	_dwell_s = 0.0
	_air_s = NO_TIME
	_jumped = false
	_land_s = NO_TIME


## A memória do salto: no ar conta o tempo e se saiu saltando; tocar o chão depois de aparecer no ar começa a aterrissagem, que dura `land_s` parado e `land_moving_s` andando.
func _follow_jump(intent: Intent, elapsed: float) -> void:
	if _jump == null:
		return
	if intent.airborne:
		_air_s = 0.0 if _air_s == NO_TIME else _air_s + elapsed
		_jumped = _jumped or (is_finite(intent.vertical_mps) and intent.vertical_mps > JUMP_RISE_MPS)
		_land_s = NO_TIME
		return
	if _is_in_the_air():
		_land_s = 0.0
	elif _land_s != NO_TIME:
		_land_s += elapsed
	_air_s = NO_TIME
	_jumped = false
	if _land_s != NO_TIME and _land_s >= (_jump.land_s if intent.speed_mps <= STILL_MPS else _jump.land_moving_s):
		_land_s = NO_TIME


## No ar para a animação: saltou, ou está caindo há tempo bastante.
func _is_in_the_air() -> bool:
	return _air_s != NO_TIME and (_jumped or _air_s >= FALL_AFTER_S)


## O instante do clipe de ataque: o contato (`contact_s`, limitado ao comprimento do clipe) no fim do PREPARING e o fim do clipe no fim do RECOVERING.
func _strike_time(intent: Intent) -> float:
	var ratio: float = 1.0
	if is_finite(intent.phase_duration_s) and intent.phase_duration_s > 0.0:
		ratio = clampf(intent.phase_elapsed_s / intent.phase_duration_s, 0.0, 1.0) if is_finite(intent.phase_elapsed_s) else 0.0
	var contact: float = minf(_stance.contact_s, _length_s)
	if intent.phase == Phase.PREPARING:
		return contact * ratio
	return contact + (_length_s - contact) * ratio


## O movimento: o que o `pick` escolhe, salvo uma troca walk <-> jog (com a mesma arma) antes de `MIN_DWELL_S`: mantém o clipe atual com a escala recalculada para ele.
func _gait(intent: Intent) -> CharacterLocomotion.Pick:
	var wanted: CharacterLocomotion.Pick = CharacterLocomotion.pick(intent.speed_mps, _stance.speeds)
	var swap: bool = intent.drawn == _drawn and wanted.clip != _clip and CharacterLocomotion.CLIPS.has(wanted.clip) and CharacterLocomotion.CLIPS.has(_clip)
	if not swap or _dwell_s >= MIN_DWELL_S:
		return wanted
	var current: Dictionary[String, float] = {_clip: _stance.speeds.get(_clip, 0.0)}
	return CharacterLocomotion.pick(intent.speed_mps, current)


## A mistura para entrar em `clip`: 0 se nada mudou (ou é a primeira saída); a de sacar ou guardar se mudou `drawn`; a do golpe se entrou ou saiu dele; a do salto ao entrar na saída ou na aterrissagem; a do movimento nas outras trocas.
func _blend_to(drawn: bool, clip: String) -> float:
	if _clip.is_empty() or (drawn == _drawn and clip == _clip):
		return 0.0
	if drawn != _drawn:
		return _stance.blend_draw_s
	if (clip == ATTACK) != (_clip == ATTACK):
		return _stance.blend_strike_s
	return _jump.blend_s if clip == JUMP_START or clip == JUMP_LAND else _stance.blend_move_s


## O que o corpo faz agora: arma na mão, velocidade (m/s), a fase do golpe com quanto dela já passou e quanto dura (s) e, para o salto, se está fora do chão e a velocidade vertical (m/s, positiva subindo). O padrão é parado, sem arma, fase IDLE, no chão.
class Intent:
	extends RefCounted

	var drawn: bool
	var speed_mps: float
	var phase: CharacterStateMachine.Phase
	var phase_elapsed_s: float
	var phase_duration_s: float
	var airborne: bool
	var vertical_mps: float

	func _init(is_drawn: bool = false, speed: float = 0.0, current_phase: CharacterStateMachine.Phase = CharacterStateMachine.Phase.IDLE, elapsed_s: float = 0.0, duration_s: float = 0.0, is_airborne: bool = false, vertical: float = 0.0) -> void:
		drawn = is_drawn
		speed_mps = speed
		phase = current_phase
		phase_elapsed_s = elapsed_s
		phase_duration_s = duration_s
		airborne = is_airborne
		vertical_mps = vertical


## A escolha: a chave do clipe no montador, a escala de reprodução, a mistura (s) para entrar nele (0 se o clipe não mudou) e, só no golpe, o instante do clipe (nos demais casos `NO_TIME`).
class Choice:
	extends RefCounted

	var clip: String
	var scale: float
	var blend: float
	var at: float

	func _init(choice_clip: String = "", choice_scale: float = 1.0, choice_blend: float = 0.0, choice_at: float = CharacterStateMachine.NO_TIME) -> void:
		clip = choice_clip
		scale = choice_scale
		blend = choice_blend
		at = choice_at
