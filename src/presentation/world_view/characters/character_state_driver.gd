class_name CharacterStateDriver
extends Node
## O driver dos estados do personagem (ART-14c-2c; só apresentação): liga a `CharacterStateMachine` a um `CharacterAssembler` MONTADO. `bind` junta ao personagem, TUDO OU NADA, as chaves da postura: `idle` (em laço) e `attack` (sem laço), retargetados do arquivo da receita (com a trava de chão do personagem, `ground_options`, quando ele a tem), e os clipes de movimento de `compose` com a cadeia da arma travada na pose do idle armado (`ClipCompose.hold_bones`). Um `bind` recusado não muda nada: a ligação anterior, se houver, segue valendo e com a arma; um aceito a troca, soltando antes a arma do personagem antigo, e deixa o novo sem arma, mesmo a que outro caminho tenha prendido (a arma passa a ser do driver). A ligação vale enquanto o personagem tem o idle armado que o `bind` juntou: depois de um `build` novo, `update` dá falso e não mexe em nada até um `bind` novo. Com o salto (`jump`, o da receita; ART-14e) entregue ao `bind`, ele junta também `jump_start`, `jump_air` e `jump_land`, SEMPRE com a trava de piso (a completa puxaria o corpo para o chão no ar; sem nenhuma, a sola passava até 20 cm abaixo da origem), e as versões armadas deles com o mesmo braço travado. `update` passa a máquina, aplica a escolha (`play`, ou `pose` no golpe, na saída e na aterrissagem), prende a arma ao sacar e a solta `blend_draw_s` depois do pedido de guarda (a UAL não tem clipe de sacar nem de guardar). Não lê a ponte nem o relógio: quem chama entrega a intenção e o `delta`. Contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md (14c-2).

## O `_sheath_s` de quem não tem guarda pendente.
const NO_SHEATH: float = -1.0
## [HIP] Chaves por segundo dos clipes armados com a trava de chão: a 30, o golpe afundava a sola 1,07 cm entre duas chaves; a 60, 0,55 (medido a 480 amostras por segundo).
const GROUND_SAMPLES_PER_SECOND: float = 60.0
## As chaves do salto no montador (a armada leva o prefixo da postura).
const JUMP_KEYS: PackedStringArray = [CharacterStateMachine.JUMP_START, CharacterStateMachine.JUMP_AIR, CharacterStateMachine.JUMP_LAND]

## O que o último `bind` aceito guardou; `_machine` nula = nunca ligado.
var _assembler: CharacterAssembler = null
var _stance: ArmedStance = null
var _weapon_path: String = ""
var _attach: WeaponAttach = null
var _machine: CharacterStateMachine = null
## O idle armado que o `bind` juntou: enquanto o personagem o tem, a ligação vale.
var _idle: Animation = null
## A chave em cena, a velocidade pedida ao animador e os segundos de mistura que faltam.
var _key: String = ""
var _speed: float = 1.0
var _blend_left_s: float = 0.0
## Há quantos segundos a guarda da arma foi pedida.
var _sheath_s: float = NO_SHEATH


## Liga o driver ao personagem montado (`jump` null = sem os estados do salto, como antes); falso, sem exceção, sem log e sem mudar nada, se algo faltar (também se as chaves já existem: só um `build` novo as libera).
func bind(assembler: CharacterAssembler, stance: ArmedStance, weapon_path: String, attach: WeaponAttach, jump: ArmedStance.Jump = null) -> bool:
	var clips: Dictionary[String, Animation] = _prepare(assembler, stance, weapon_path, attach, jump)
	if clips.is_empty():
		return false
	reset()
	assembler.detach_weapon()
	for key: String in clips:
		assembler.add_clip(key, clips[key])
	_assembler = assembler
	_stance = stance
	_weapon_path = weapon_path
	_attach = attach
	_idle = clips[stance.key_of(CharacterLocomotion.IDLE)]
	var start: Animation = clips.get(CharacterStateMachine.JUMP_START)
	_machine = CharacterStateMachine.new(stance, clips[stance.key_of(CharacterStateMachine.ATTACK)].length, jump, 0.0 if start == null else start.length)
	return true


## Um quadro, `delta` segundos depois do anterior: a arma e a escolha da máquina no personagem. Falso, sem mudar nada, sem ligação válida ou sem `intent`; senão, o que `play` ou `pose` retornaram.
func update(intent: CharacterStateMachine.Intent, delta: float) -> bool:
	if intent == null or not _is_bound():
		return false
	var elapsed: float = delta if is_finite(delta) and delta > 0.0 else 0.0
	_follow_weapon(intent.drawn, elapsed)
	var choice: CharacterStateMachine.Choice = _machine.step(intent, elapsed)
	_follow_speed(choice, elapsed)
	if choice.at != CharacterStateMachine.NO_TIME:
		return _assembler.pose(choice.clip, choice.at, choice.blend)
	return _assembler.play(choice.clip, choice.blend, _speed)


## Reinicia a máquina e as contagens e solta a arma na hora (sem ligação válida, não toca no personagem).
func reset() -> void:
	_key = ""
	_blend_left_s = 0.0
	_sheath_s = NO_SHEATH
	if _is_bound():
		_machine.reset()
		_assembler.detach_weapon()


## A MESMA instância do idle armado: um `build` novo a descarta, ainda que o `bind` de outro driver recrie a chave.
func _is_bound() -> bool:
	return _machine != null and is_instance_valid(_assembler) and _assembler.clip_of(_stance.key_of(CharacterLocomotion.IDLE)) == _idle


## Mudar a velocidade cortaria a mistura em andamento (limite do motor): a da troca de chave se repete até acabarem TODAS as misturas (uma troca no meio de outra empilha as duas no animador, então vale a que acaba por último).
func _follow_speed(choice: CharacterStateMachine.Choice, elapsed: float) -> void:
	_blend_left_s -= elapsed
	if choice.clip != _key:
		_key = choice.clip
		_blend_left_s = maxf(_blend_left_s, choice.blend)
		_speed = choice.scale
	elif _blend_left_s <= 0.0:
		_speed = choice.scale


## Sacar prende na hora e cancela a guarda; guardar só solta depois de `blend_draw_s`, contados nas chamadas SEGUINTES à que pediu.
func _follow_weapon(drawn: bool, elapsed: float) -> void:
	if drawn or not _assembler.has_weapon():
		_sheath_s = NO_SHEATH
		if drawn and not _assembler.has_weapon():
			_assembler.attach_weapon(_weapon_path, _attach)
		return
	_sheath_s = 0.0 if _sheath_s == NO_SHEATH else _sheath_s + elapsed
	if _sheath_s >= _stance.blend_draw_s:
		_assembler.detach_weapon()
		_sheath_s = NO_SHEATH


## Confere os argumentos e monta os clipes POR FORA do personagem, sem mudar nada; vazio = algo faltou.
static func _prepare(assembler: CharacterAssembler, stance: ArmedStance, weapon_path: String, attach: WeaponAttach, jump: ArmedStance.Jump) -> Dictionary[String, Animation]:
	var none: Dictionary[String, Animation] = {}
	if assembler == null or stance == null or attach == null:
		return none
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	if skeleton == null or skeleton.find_bone(attach.bone) < 0 or not _is_weapon(weapon_path):
		return none
	var idle_key: String = stance.key_of(CharacterLocomotion.IDLE)
	var attack_key: String = stance.key_of(CharacterStateMachine.ATTACK)
	if assembler.has_clip(idle_key) or assembler.has_clip(attack_key):
		return none
	for clip: String in stance.compose:
		if not assembler.has_clip(clip) or assembler.has_clip(stance.key_of(clip)):
			return none
	if jump != null:
		for key: String in JUMP_KEYS:
			if assembler.has_clip(key) or assembler.has_clip(stance.key_of(key)):
				return none
	var ground: CharacterRetarget.Options = assembler.ground_options()
	if ground != null:
		ground.samples_per_second = GROUND_SAMPLES_PER_SECOND
	var library: AnimationLibrary = CharacterRetarget.library_for(skeleton, {idle_key: {"path": stance.file, "name": stance.idle_clip}, attack_key: {"path": stance.file, "name": stance.attack_clip}}, ground)
	if library == null:
		return none
	var idle: Animation = library.get_animation(idle_key)
	idle.loop_mode = Animation.LOOP_LINEAR
	var attack: Animation = library.get_animation(attack_key)
	attack.loop_mode = Animation.LOOP_NONE
	var clips: Dictionary[String, Animation] = {idle_key: idle, attack_key: attack}
	var bases: Dictionary[String, Animation] = {}
	for clip: String in stance.compose:
		bases[clip] = assembler.clip_of(clip)
	if jump != null:
		var jumping: Dictionary[String, Animation] = _jump_clips(assembler, skeleton, jump)
		if jumping.is_empty():
			return none
		clips.merge(jumping)
		bases.merge(jumping)
	for clip: String in bases:
		var composed: Animation = ClipCompose.hold_bones(bases[clip], idle, stance.hold_bones, stance.hold_time_s)
		if composed == null:
			return none
		clips[stance.key_of(clip)] = composed
	return clips


## Os três clipes do salto retargetados no esqueleto, com a trava de piso: ela só sobe a pélvis, então o encolhimento no ar fica e a sola não passa abaixo da origem, que é a base do corpo físico. Mede os contatos da bota quando o personagem os tem e, senão, os ossos do pé (a sola da bota ainda passa alguns centímetros, como nos outros clipes sem trava). Vazio se algo faltar.
static func _jump_clips(assembler: CharacterAssembler, skeleton: Skeleton3D, jump: ArmedStance.Jump) -> Dictionary[String, Animation]:
	var none: Dictionary[String, Animation] = {}
	var floor_only: CharacterRetarget.Options = assembler.ground_options()
	if floor_only == null:
		floor_only = CharacterRetarget.Options.new()
		floor_only.ground_lock = true
	floor_only.ground_floor_only = true
	floor_only.samples_per_second = GROUND_SAMPLES_PER_SECOND
	var names: Dictionary[String, String] = {CharacterStateMachine.JUMP_START: jump.start_clip, CharacterStateMachine.JUMP_AIR: jump.air_clip, CharacterStateMachine.JUMP_LAND: jump.land_clip}
	var specs: Dictionary = {}
	for key: String in names:
		specs[key] = {"path": jump.file, "name": names[key]}
	var library: AnimationLibrary = CharacterRetarget.library_for(skeleton, specs, floor_only)
	if library == null:
		return none
	var clips: Dictionary[String, Animation] = {}
	for key: String in names:
		clips[key] = library.get_animation(key)
		clips[key].loop_mode = Animation.LOOP_LINEAR if key == CharacterStateMachine.JUMP_AIR else Animation.LOOP_NONE
	return clips


## Um caminho `res://` de uma cena que instancia um `Node3D` (a instância de conferência é liberada). O tipo é conferido antes porque carregar como cena um recurso que não é cena, e ainda não está em memória, escreve erro no log do motor (se já está, o motor ignora o tipo e a conversão da carga dá nulo).
static func _is_weapon(path: String) -> bool:
	if not path.begins_with(CharacterAssembler.RES_PREFIX) or not ResourceLoader.exists(path, "PackedScene"):
		return false
	var scene: Node = CharacterSceneLoader.instantiate(path)
	var is_3d: bool = scene is Node3D
	if scene != null:
		scene.free()
	return is_3d
