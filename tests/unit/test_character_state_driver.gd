extends GutTest
## ART-14c-2c: o `CharacterStateDriver` com ativos REAIS: a guerreira montada (como em test_character_assembler_clips.gd), a espada e o encaixe dela, a receita `armed_states.json` e os clipes armados da ART-14b. Sem janela: o animador anda só por `advance`.

const BASE: String = "res://assets/characters/lwae/guerreira/"
const SWORD: String = BASE + "espada_larga.glb"
const RECIPE: String = "res://assets/characters/quaternius/animations/armed_states.json"
const KEYS: PackedStringArray = ["sword_attack", "sword_idle", "sword_jog", "sword_walk"]
## ART-14e: as chaves que o `bind` com o salto junta além dessas.
const JUMP_KEYS: PackedStringArray = ["jump_air", "jump_land", "jump_start", "sword_jump_air", "sword_jump_land", "sword_jump_start"]
## O osso medido na mistura e os limites do "igual" e do "distante" entre duas rotações (1 - |produto escalar|).
const BONE: String = "thigh_l"
const SAME: float = 0.00001
const APART: float = 0.001
## Velocidades do corpo (m/s) que o `pick` leva ao walk e ao jog da receita real.
const WALK_MPS: float = 1.0
const JOG_MPS: float = 5.0
const STEP: float = 0.05

var _catalog: CharacterCatalog
var _stance: ArmedStance
var _attach: WeaponAttach


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/presentation/character_catalog.json"))
	(data["bodies"] as Array).append({"id": "lwae_guerreira", "gender": "female", "head_scene": BASE + "head.glb"})
	(data["outfits"] as Array).append({"id": "guerreira", "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}})
	(data["hair"] as Array).append({"id": "guerreira_cabelo", "gender": "female", "scene": BASE + "hair.glb"})
	(data["eyebrows"] as Array).append({"id": "guerreira_sobrancelhas", "gender": "female", "scene": BASE + "eyebrow.glb"})
	var loaded: CharacterCatalog.LoadResult = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + guerreira")
	assert_true(loaded.result.ok, loaded.result.message)
	_catalog = loaded.catalog
	var stance: ArmedStance.LoadResult = ArmedStance.load_file(RECIPE, "sword")
	assert_true(stance.result.ok, stance.result.message)
	_stance = stance.stance
	var attach: WeaponAttach.LoadResult = WeaponAttach.load_file(BASE + "espada_larga.attach.json")
	assert_true(attach.result.ok, attach.result.message)
	_attach = attach.attach


func _look() -> CharacterAppearance:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = "lwae_guerreira"
	look.outfit_id = "guerreira"
	look.hair_id = "guerreira_cabelo"
	look.eyebrow_id = "guerreira_sobrancelhas"
	look.scale_permille = 1000
	return look


func _built() -> CharacterAssembler:
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_true(assembler.build(_look(), _catalog), "montou a guerreira")
	return assembler


func _driver() -> CharacterStateDriver:
	return add_child_autofree(CharacterStateDriver.new())


func _bound(assembler: CharacterAssembler) -> CharacterStateDriver:
	var driver: CharacterStateDriver = _driver()
	assert_true(driver.bind(assembler, _stance, SWORD, _attach), "bind")
	return driver


func _player(assembler: CharacterAssembler) -> AnimationPlayer:
	return assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


func _keys(assembler: CharacterAssembler) -> PackedStringArray:
	var keys: PackedStringArray = _player(assembler).get_animation_list()
	keys.sort()
	return keys


func _path(bone: String) -> NodePath:
	return NodePath("%s:%s" % [CharacterRetarget.SKELETON_NODE, bone])


func _gap(a: Quaternion, b: Quaternion) -> float:
	return 1.0 - absf(a.dot(b))


## Um quadro: o driver decide e o animador anda `delta`.
func _frame(driver: CharacterStateDriver, assembler: CharacterAssembler, drawn: bool, speed: float, delta: float = STEP) -> void:
	assert_true(driver.update(CharacterStateMachine.Intent.new(drawn, speed), delta), "update")
	_player(assembler).advance(delta)


func _expect(assembler: CharacterAssembler, clip: String, armed: bool) -> void:
	assert_eq(assembler.current_clip(), clip)
	assert_eq(assembler.has_weapon(), armed, "%s: arma presa" % clip)


## Um quadro de golpe: o animador fica no ataque, no instante `at`.
func _strike(driver: CharacterStateDriver, assembler: CharacterAssembler, phase: CharacterStateMachine.Phase, elapsed_s: float, duration_s: float, at: float) -> void:
	assert_true(driver.update(CharacterStateMachine.Intent.new(true, 0.0, phase, elapsed_s, duration_s), STEP), "golpe")
	_player(assembler).advance(STEP)
	_expect(assembler, "sword_attack", true)
	assert_almost_eq(_player(assembler).current_animation_position, at, 0.0001, "instante do golpe")


## Quantas trilhas fora de `skip` diferem em caminho, tipo ou chaves (o tempo da cópia é float32, o valor é exato).
func _changed_tracks(base: Animation, other: Animation, skip: PackedInt32Array) -> int:
	var changed: int = 0
	for track: int in base.get_track_count():
		if skip.has(track):
			continue
		var same: bool = base.track_get_path(track) == other.track_get_path(track) and base.track_get_type(track) == other.track_get_type(track) and base.track_get_key_count(track) == other.track_get_key_count(track)
		for key: int in base.track_get_key_count(track) if same else 0:
			same = same and is_equal_approx(base.track_get_key_time(track, key), other.track_get_key_time(track, key)) and base.track_get_key_value(track, key) == other.track_get_key_value(track, key)
		changed += 0 if same else 1
	return changed


## A receita real com um campo trocado (o leitor não confere ativo nem osso: isso é do driver).
func _recipe(field: String, value: Variant) -> ArmedStance:  # Variant: o valor vai para o Dictionary sem tipo do JSON
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	data["stances"]["sword"][field] = value
	var loaded: ArmedStance.LoadResult = ArmedStance.from_json(JSON.stringify(data), "sword")
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.stance


## Um `bind` recusado num driver desligado: falso, biblioteca intacta, sem arma e o `update` falso.
func _refused(assembler: CharacterAssembler, driver: CharacterStateDriver, stance: ArmedStance, weapon: String, attach: WeaponAttach, why: String) -> void:
	var before: PackedStringArray = _keys(assembler)
	assert_false(driver.bind(assembler, stance, weapon, attach), why)
	assert_eq(_keys(assembler), before, "%s: biblioteca intacta" % why)
	assert_false(assembler.has_weapon(), "%s: sem arma" % why)
	assert_false(driver.update(CharacterStateMachine.Intent.new(true), STEP), "%s: update falso" % why)


func test_bind_junta_as_quatro_chaves_sem_prender_a_arma() -> void:
	var assembler: CharacterAssembler = _built()
	assert_true(assembler.attach_weapon(SWORD, _attach), "arma presa antes, por outro caminho")
	var expected: PackedStringArray = _keys(assembler) + KEYS
	expected.sort()
	_bound(assembler)
	assert_eq(_keys(assembler), expected, "exatamente as 4 chaves novas")
	assert_eq(assembler.clip_of("sword_idle").loop_mode, Animation.LOOP_LINEAR)
	assert_eq(assembler.clip_of("sword_attack").loop_mode, Animation.LOOP_NONE)
	assert_false(assembler.has_weapon(), "o bind não prende a arma e tira a presa antes")


func test_walk_e_jog_compostos_travam_so_os_ossos_da_receita() -> void:
	var assembler: CharacterAssembler = _built()
	_bound(assembler)
	var idle: Animation = assembler.clip_of("sword_idle")
	for clip: String in ["walk", "jog"]:
		var base: Animation = assembler.clip_of(clip)
		var composed: Animation = assembler.clip_of("sword_" + clip)
		assert_eq(composed.length, base.length)
		assert_eq(composed.loop_mode, base.loop_mode)
		assert_eq(composed.get_track_count(), base.get_track_count())
		var held: PackedInt32Array = PackedInt32Array()
		var raw_gap: float = 0.0
		for bone: String in _stance.hold_bones:
			var track: int = composed.find_track(_path(bone), Animation.TYPE_ROTATION_3D)
			held.append(track)
			var wanted: Quaternion = idle.rotation_track_interpolate(idle.find_track(_path(bone), Animation.TYPE_ROTATION_3D), _stance.hold_time_s)
			for fraction: float in [0.0, 0.2, 0.5, 0.8, 0.99]:
				var time: float = fraction * base.length
				assert_lt(_gap(composed.rotation_track_interpolate(track, time), wanted), SAME, "%s %s travado em %.2f" % [clip, bone, time])
				raw_gap = maxf(raw_gap, _gap(base.rotation_track_interpolate(track, time), wanted))
		assert_gt(raw_gap, APART, "%s cru difere da pose travada (controle)" % clip)
		assert_eq(_changed_tracks(base, composed, held), 0, "%s: as demais trilhas intactas" % clip)


func test_bind_recusado_nao_muda_nada() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _driver()
	assert_false(driver.update(CharacterStateMachine.Intent.new(), STEP), "sem bind")
	assert_false(driver.bind(null, _stance, SWORD, _attach), "montador nulo")
	var empty: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_false(driver.bind(empty, _stance, SWORD, _attach), "personagem não montado")
	assert_false(driver.update(CharacterStateMachine.Intent.new(), STEP), "update falso sem montagem")
	_refused(assembler, driver, null, SWORD, _attach, "postura nula")
	_refused(assembler, driver, _stance, SWORD, null, "encaixe nulo")
	_refused(assembler, driver, _recipe("file", "res://nao/existe.glb"), SWORD, _attach, "arquivo de clipes inexistente")
	_refused(assembler, driver, _stance, BASE + "nao_existe.glb", _attach, "arma inexistente")
	_refused(assembler, driver, _stance, RECIPE, _attach, "arma que é um recurso e não uma cena")
	_refused(assembler, driver, _stance, ResourceUID.id_to_text(ResourceLoader.get_resource_uid(SWORD)), _attach, "arma fora de res://")
	var wrong: WeaponAttach = WeaponAttach.new()
	wrong.bone = &"osso_que_nao_existe"
	_refused(assembler, driver, _stance, SWORD, wrong, "osso do encaixe inexistente")
	_refused(assembler, driver, _recipe("hold_bones", ["hand_r", "osso_sem_trilha"]), SWORD, _attach, "osso sem trilha")
	assert_true(assembler.add_clip("sword_jog", Animation.new()))
	_refused(assembler, driver, _stance, SWORD, _attach, "uma das chaves ocupada")
	var bare: CharacterAssembler = _built()
	_player(bare).get_animation_library("").remove_animation("jog")
	_refused(bare, driver, _stance, SWORD, _attach, "clipe base ausente")


func test_driver_ligado_ignora_bind_recusado_e_um_aceito_troca_a_ligacao() -> void:
	var assembler: CharacterAssembler = _built()
	var other: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(assembler)
	assert_false(driver.update(null, STEP), "intent nulo")
	_frame(driver, assembler, true, 0.0)
	var keys: PackedStringArray = _keys(assembler)
	assert_false(driver.bind(assembler, _stance, SWORD, _attach), "bind repetido")
	assert_false(driver.bind(null, _stance, SWORD, _attach), "montador nulo")
	assert_false(driver.bind(other, _stance, BASE + "nao_existe.glb", _attach), "outro personagem, arma inexistente")
	assert_eq(_keys(assembler), keys, "biblioteca intacta")
	_expect(assembler, "sword_idle", true)
	_frame(driver, assembler, true, WALK_MPS)
	_expect(assembler, "sword_walk", true)
	assert_true(driver.bind(other, _stance, SWORD, _attach), "um bind aceito troca a ligação")
	assert_false(assembler.has_weapon(), "solta a arma do antigo")
	_frame(driver, other, true, WALK_MPS)
	_expect(other, "sword_walk", true)
	assert_false(assembler.has_weapon(), "o antigo não é mais dirigido")


func test_sequencia_anda_saca_golpeia_e_guarda() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(assembler)
	var contact: float = _stance.contact_s
	var length: float = assembler.clip_of("sword_attack").length
	var part: float = _stance.blend_draw_s * 0.4
	_frame(driver, assembler, false, 0.0)
	_expect(assembler, "idle", false)
	_frame(driver, assembler, false, WALK_MPS)
	_expect(assembler, "walk", false)
	_frame(driver, assembler, true, WALK_MPS)
	_expect(assembler, "sword_walk", true)
	_strike(driver, assembler, CharacterStateMachine.Phase.PREPARING, 0.3, 0.5, contact * 0.6)
	_strike(driver, assembler, CharacterStateMachine.Phase.RECOVERING, 0.2, 0.8, contact + (length - contact) * 0.25)
	_frame(driver, assembler, true, WALK_MPS)
	_expect(assembler, "sword_walk", true)
	_frame(driver, assembler, false, WALK_MPS, part)
	_expect(assembler, "walk", true)
	_frame(driver, assembler, false, WALK_MPS, part)
	_frame(driver, assembler, false, WALK_MPS, part)
	for invalid: float in [-1.0, NAN, INF]:
		assert_true(driver.update(CharacterStateMachine.Intent.new(false, WALK_MPS), invalid))
	_expect(assembler, "walk", true)
	_frame(driver, assembler, false, WALK_MPS, part)
	_expect(assembler, "walk", false)  # os deltas inválidos não contaram nem estragaram a conta
	for drawn: bool in [true, false, false, true, false, false, false]:  # sacar no meio da guarda a cancela
		_frame(driver, assembler, drawn, WALK_MPS, part)
	_expect(assembler, "walk", true)
	_frame(driver, assembler, false, WALK_MPS, part)
	_expect(assembler, "walk", false)
	_frame(driver, assembler, false, 0.0)
	_expect(assembler, "idle", false)


func test_a_mistura_nao_e_cortada_pelas_chamadas_seguintes() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(assembler)
	var player: AnimationPlayer = _player(assembler)
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var jog: Animation = assembler.clip_of("jog")
	var track: int = jog.find_track(_path(BONE), Animation.TYPE_ROTATION_3D)
	for frame: int in 8:
		_frame(driver, assembler, false, WALK_MPS)
	var entry_scale: float = CharacterLocomotion.pick(JOG_MPS, _stance.speeds).scale
	var speed: float = JOG_MPS
	for frame: int in 7:
		speed = JOG_MPS + 0.2 * frame
		_frame(driver, assembler, false, speed)
		assert_eq(assembler.current_clip(), "jog")
		var elapsed: float = STEP * (frame + 1)
		var gap: float = _gap(skeleton.get_bone_pose_rotation(skeleton.find_bone(BONE)), jog.rotation_track_interpolate(track, player.current_animation_position))
		if elapsed < _stance.blend_move_s - 0.001:
			assert_gt(gap, SAME, "%.2f s: ainda misturando" % elapsed)
			assert_almost_eq(player.get_playing_speed(), entry_scale, 0.0001, "%.2f s: repete a velocidade da troca" % elapsed)
		elif elapsed > _stance.blend_move_s + 0.001:
			assert_lt(gap, SAME, "%.2f s: só o jog" % elapsed)
	var current_scale: float = CharacterLocomotion.pick(speed, _stance.speeds).scale
	assert_gt(absf(current_scale - entry_scale), 0.1, "as escalas de entrada e atual são distintas")
	assert_almost_eq(player.get_playing_speed(), current_scale, 0.0001, "passada a mistura, a escala atual")


func test_a_mistura_mais_longa_em_andamento_tambem_segura_a_velocidade() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(assembler)
	var player: AnimationPlayer = _player(assembler)
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var bone: int = skeleton.find_bone("lowerarm_r")
	var tick: float = 0.01
	_frame(driver, assembler, false, 0.0, tick)
	_frame(driver, assembler, true, 0.0, tick)  # sacar: a mistura de `blend_draw_s`
	_frame(driver, assembler, true, WALK_MPS, tick)  # andar no meio dela: a de `blend_move_s`, mais curta
	_expect(assembler, "sword_walk", true)
	assert_gt(_stance.blend_draw_s - tick, _stance.blend_move_s, "a de sacar acaba depois (premissa)")
	var walk: Animation = assembler.clip_of("sword_walk")
	var track: int = walk.find_track(_path("lowerarm_r"), Animation.TYPE_ROTATION_3D)
	var entry_scale: float = CharacterLocomotion.pick(WALK_MPS, _stance.speeds).scale
	var ticks: int = roundi(_stance.blend_draw_s / tick)
	for frame: int in range(3, ticks):
		_frame(driver, assembler, true, WALK_MPS + 0.02 * frame, tick)
		assert_almost_eq(player.get_playing_speed(), entry_scale, 0.0001, "%.2f s: a velocidade da troca" % (frame * tick))
		var gap: float = _gap(skeleton.get_bone_pose_rotation(bone), walk.rotation_track_interpolate(track, player.current_animation_position))
		assert_gt(gap, SAME, "%.2f s: o braço ainda vem do desarmado" % (frame * tick))
	for frame: int in 3:
		_frame(driver, assembler, true, WALK_MPS * 1.4, tick)
	assert_almost_eq(player.get_playing_speed(), CharacterLocomotion.pick(WALK_MPS * 1.4, _stance.speeds).scale, 0.0001, "acabadas as duas, a escala atual")


func test_o_reset_esquece_a_mistura_e_a_maquina() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(assembler)
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var jog: Animation = assembler.clip_of("jog")
	var track: int = jog.find_track(_path(BONE), Animation.TYPE_ROTATION_3D)
	_frame(driver, assembler, false, 0.0)
	_frame(driver, assembler, false, WALK_MPS)  # parado -> andar: há mistura em andamento
	driver.reset()
	_frame(driver, assembler, false, JOG_MPS)
	_expect(assembler, "jog", false)  # sem a espera de andar <-> correr: a máquina é nova
	var position: float = _player(assembler).current_animation_position
	assert_lt(_gap(skeleton.get_bone_pose_rotation(skeleton.find_bone(BONE)), jog.rotation_track_interpolate(track, position)), SAME, "e sem mistura")
	_frame(driver, assembler, false, JOG_MPS + 1.0)
	assert_almost_eq(_player(assembler).get_playing_speed(), CharacterLocomotion.pick(JOG_MPS + 1.0, _stance.speeds).scale, 0.0001, "nem a velocidade fica presa à mistura antiga")


func test_personagem_liberado_nao_derruba_o_driver_e_outro_bind_vale() -> void:
	var gone: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _bound(gone)
	_frame(driver, gone, true, 0.0)
	gone.free()
	assert_false(driver.update(CharacterStateMachine.Intent.new(true), STEP), "personagem liberado")
	driver.reset()
	var other: CharacterAssembler = _built()
	assert_true(driver.bind(other, _stance, SWORD, _attach), "um bind novo vale")
	_frame(driver, other, true, 0.0)
	_expect(other, "sword_idle", true)


func test_reset_e_bind_depois_de_um_build_novo() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _driver()
	driver.reset()
	assert_true(driver.bind(assembler, _stance, SWORD, _attach))
	_frame(driver, assembler, true, WALK_MPS)
	driver.reset()
	assert_false(assembler.has_weapon(), "o reset solta na hora")
	_frame(driver, assembler, true, JOG_MPS)
	_expect(assembler, "sword_jog", true)
	assert_true(assembler.build(_look(), _catalog), "montou de novo")
	var keys: PackedStringArray = _keys(assembler)
	var untouched: String = assembler.current_clip()
	for drawn: bool in [false, true]:
		assert_false(driver.update(CharacterStateMachine.Intent.new(drawn, WALK_MPS), STEP), "build novo sem bind: update falso")
	assert_false(assembler.has_weapon(), "não prende arma")
	driver.reset()
	assert_eq(assembler.current_clip(), untouched, "não toca nada")
	assert_eq(_keys(assembler), keys, "não junta nada")
	assert_true(driver.bind(assembler, _stance, SWORD, _attach), "depois do build novo, o bind vale")
	assert_false(assembler.has_weapon())
	_frame(driver, assembler, true, WALK_MPS)
	_expect(assembler, "sword_walk", true)
	assert_true(assembler.build(_look(), _catalog), "montou outra vez")
	_bound(assembler)
	assert_false(driver.update(CharacterStateMachine.Intent.new(true, WALK_MPS), STEP), "o bind de outro driver não revive a ligação antiga")
	assert_false(assembler.has_weapon())


## ART-14e: o salto da receita real com um campo trocado.
func _jump_with(field: String, value: String) -> ArmedStance.Jump:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	data["jump"][field] = value
	var loaded: ArmedStance.LoadResult = ArmedStance.from_json(JSON.stringify(data), "sword")
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.stance.jump


## Um quadro no ar, subindo a `vertical` m/s.
func _flight(driver: CharacterStateDriver, assembler: CharacterAssembler, drawn: bool, vertical: float) -> void:
	assert_true(driver.update(CharacterStateMachine.Intent.new(drawn, 0.0, CharacterStateMachine.Phase.IDLE, 0.0, 0.0, true, vertical), STEP), "update no ar")
	_player(assembler).advance(STEP)


func test_bind_com_o_salto_junta_as_chaves_dele_e_trava_o_braco_da_arma() -> void:
	var assembler: CharacterAssembler = _built()
	var expected: PackedStringArray = _keys(assembler) + KEYS + JUMP_KEYS
	expected.sort()
	assert_true(_driver().bind(assembler, _stance, SWORD, _attach, _stance.jump), "bind com o salto")
	assert_eq(_keys(assembler), expected, "as 4 chaves da postura e as 6 do salto")
	var idle: Animation = assembler.clip_of("sword_idle")
	for clip: String in ["jump_start", "jump_air", "jump_land"]:
		var base: Animation = assembler.clip_of(clip)
		var composed: Animation = assembler.clip_of("sword_" + clip)
		var loop: Animation.LoopMode = Animation.LOOP_LINEAR if clip == "jump_air" else Animation.LOOP_NONE
		assert_eq([base.loop_mode, composed.loop_mode], [loop, loop], "%s: o laço" % clip)
		var held: PackedInt32Array = PackedInt32Array()
		for bone: String in _stance.hold_bones:
			var track: int = composed.find_track(_path(bone), Animation.TYPE_ROTATION_3D)
			held.append(track)
			var wanted: Quaternion = idle.rotation_track_interpolate(idle.find_track(_path(bone), Animation.TYPE_ROTATION_3D), _stance.hold_time_s)
			assert_lt(_gap(composed.rotation_track_interpolate(track, composed.length * 0.5), wanted), SAME, "%s %s travado" % [clip, bone])
		assert_eq(_changed_tracks(base, composed, held), 0, "%s: as demais trilhas intactas" % clip)


func test_o_salto_decola_pousa_e_volta_e_sem_ele_no_bind_o_ar_e_ignorado() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _driver()
	assert_true(driver.bind(assembler, _stance, SWORD, _attach, _stance.jump), "bind com o salto")
	_frame(driver, assembler, true, 0.0)
	_flight(driver, assembler, true, 5.0)
	_expect(assembler, "sword_jump_start", true)
	assert_almost_eq(_player(assembler).current_animation_position, _stance.jump.start_s, 0.0001, "a saída começa já fora do chão")
	_frame(driver, assembler, true, 0.0)
	_expect(assembler, "sword_jump_land", true)
	assert_almost_eq(_player(assembler).current_animation_position, 0.0, 0.0001, "o toque é o começo da aterrissagem")
	for frame: int in ceili(_stance.jump.land_s / STEP) + 1:
		_frame(driver, assembler, true, 0.0)
	_expect(assembler, "sword_idle", true)
	var plain: CharacterAssembler = _built()
	_flight(_bound(plain), plain, false, 5.0)
	_expect(plain, "idle", false)


func test_bind_com_o_salto_recusado_nao_muda_nada() -> void:
	var assembler: CharacterAssembler = _built()
	var driver: CharacterStateDriver = _driver()
	var cases: Dictionary[String, ArmedStance.Jump] = {"arquivo do salto inexistente": _jump_with("file", "res://nao/existe.glb"), "clipe do salto ausente": _jump_with("air", "Clipe_Que_Nao_Existe"), "chave do salto ocupada": _stance.jump}
	var before: PackedStringArray = _keys(assembler)
	for why: String in cases:
		if why == "chave do salto ocupada":
			assert_true(assembler.add_clip("sword_jump_land", Animation.new()))
			before = _keys(assembler)
		assert_false(driver.bind(assembler, _stance, SWORD, _attach, cases[why]), why)
		assert_eq(_keys(assembler), before, "%s: biblioteca intacta" % why)
		assert_false(driver.update(CharacterStateMachine.Intent.new(true), STEP), "%s: update falso" % why)
