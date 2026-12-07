extends GutTest
## ART-14c-1: a API de clipes do CharacterAssembler (`add_clips`, `add_clip`, `has_clip`, `clip_of`, `play` com mistura e velocidade e `pose`) com ativos REAIS: a guerreira montada (catálogo real mais as linhas dela, como em test_weapon_attach.gd) e os clipes da UAL com os nomes do motor (o importador tira o `_Loop`: Idle, Walk, Jog_Fwd, Idle_Talking, Interact). Sem janela: o animador anda só por `advance`.

const BASE: String = "res://assets/characters/lwae/guerreira/"
const UAL: String = "res://assets/characters/quaternius/animations/UAL1_Standard_Subset.glb"
const BODY: String = "lwae_guerreira"
const OUTFIT: String = "guerreira"
const HAIR: String = "guerreira_cabelo"
const EYEBROW: String = "guerreira_sobrancelhas"
## O osso medido (a coxa balança no walk e quase não mexe no idle) e os limites do "igual" e do "distante" entre duas rotações (1 - |produto escalar|, sem o ruído do acos).
const BONE: String = "thigh_l"
const SAME: float = 0.00001
const APART: float = 0.001
const WALK: Dictionary = {"path": UAL, "name": "Walk"}

var _catalog: CharacterCatalog


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/presentation/character_catalog.json"))
	(data["bodies"] as Array).append({"id": BODY, "gender": "female", "head_scene": BASE + "head.glb"})
	(data["outfits"] as Array).append({"id": OUTFIT, "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}})
	(data["hair"] as Array).append({"id": HAIR, "gender": "female", "scene": BASE + "hair.glb"})
	(data["eyebrows"] as Array).append({"id": EYEBROW, "gender": "female", "scene": BASE + "eyebrow.glb"})
	var loaded: CharacterCatalog.LoadResult = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + guerreira")
	assert_true(loaded.result.ok, loaded.result.message)
	_catalog = loaded.catalog


func _look() -> CharacterAppearance:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = BODY
	look.outfit_id = OUTFIT
	look.hair_id = HAIR
	look.eyebrow_id = EYEBROW
	look.scale_permille = 1000
	return look


func _built() -> CharacterAssembler:
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_true(assembler.build(_look(), _catalog), "montou a guerreira")
	return assembler


func _player(assembler: CharacterAssembler) -> AnimationPlayer:
	return assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


## As chaves da biblioteca, em ordem.
func _keys(assembler: CharacterAssembler) -> PackedStringArray:
	var keys: PackedStringArray = _player(assembler).get_animation_list()
	keys.sort()
	return keys


## A rotação de `BONE` que o animador aplicou no esqueleto e a que o clipe `key` dá no instante `time`.
func _applied(assembler: CharacterAssembler) -> Quaternion:
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	return skeleton.get_bone_pose_rotation(skeleton.find_bone(BONE))


func _pure(assembler: CharacterAssembler, key: String, time: float) -> Quaternion:
	var clip: Animation = assembler.clip_of(key)
	return clip.rotation_track_interpolate(clip.find_track(NodePath("%s:%s" % [CharacterRetarget.SKELETON_NODE, BONE]), Animation.TYPE_ROTATION_3D), time)


func _gap(a: Quaternion, b: Quaternion) -> float:
	return 1.0 - absf(a.dot(b))


func _advance(assembler: CharacterAssembler, steps: int) -> void:
	for _step: int in steps:
		_player(assembler).advance(0.1)


## Duas animações iguais em tudo: comprimento, laço e, trilha a trilha, tipo, caminho e cada chave (tempo e valor).
func _same(a: Animation, b: Animation) -> bool:
	if a.get_track_count() != b.get_track_count() or a.length != b.length or a.loop_mode != b.loop_mode:
		return false
	for track: int in a.get_track_count():
		var keys: int = a.track_get_key_count(track)
		if a.track_get_path(track) != b.track_get_path(track) or a.track_get_type(track) != b.track_get_type(track) or keys != b.track_get_key_count(track):
			return false
		for key: int in keys:
			if a.track_get_key_time(track, key) != b.track_get_key_time(track, key) or a.track_get_key_value(track, key) != b.track_get_key_value(track, key):
				return false
	return true


func test_add_clips_retargets_exactly_like_build_and_keeps_what_was_there() -> void:
	var assembler: CharacterAssembler = _built()
	var before: PackedStringArray = _keys(assembler)
	assert_true(assembler.add_clips({"idle_b": {"path": UAL, "name": "Idle"}, "walk_b": WALK, "jog_b": {"path": UAL, "name": "Jog_Fwd"}}))
	for pair: Array in [["idle_b", "idle"], ["walk_b", "walk"], ["jog_b", "jog"]]:
		assert_true(assembler.has_clip(pair[0]), pair[0])
		assert_true(_same(assembler.clip_of(pair[0]), assembler.clip_of(pair[1])), "%s é o mesmo retarget de %s, trilha a trilha e chave a chave" % pair)
	assert_eq(_keys(assembler).size(), before.size() + 3)
	for key: String in before:
		assert_true(assembler.has_clip(key), "continua: " + key)


func test_add_clips_loop_flag_sets_the_mode_and_absent_keeps_the_source() -> void:
	var assembler: CharacterAssembler = _built()
	assert_true(assembler.add_clips({"talk_once": {"path": UAL, "name": "Idle_Talking", "loop": false}, "interact_loop": {"path": UAL, "name": "Interact", "loop": true}, "interact_b": {"path": UAL, "name": "Interact"}, "talk_src": {"path": UAL, "name": "Idle_Talking"}, "walk_b": WALK}))
	assert_eq(assembler.clip_of("talk_once").loop_mode, Animation.LOOP_NONE, "a fonte repete e loop=false desliga")
	assert_eq(assembler.clip_of("interact_loop").loop_mode, Animation.LOOP_LINEAR, "a fonte não repete e loop=true liga")
	assert_eq(assembler.clip_of("interact_b").loop_mode, Animation.LOOP_NONE, "ausente: a fonte, sem laço")
	assert_eq(assembler.clip_of("walk_b").loop_mode, Animation.LOOP_LINEAR, "ausente: a fonte, em laço")
	assert_eq(assembler.clip_of("talk_src").loop_mode, Animation.LOOP_LINEAR, "controle: a fonte do talk_once repete, então loop=false é que a desliga")


func test_add_clips_refuses_every_bad_input_and_changes_nothing() -> void:
	var assembler: CharacterAssembler = _built()
	var before: PackedStringArray = _keys(assembler)
	var missing: Dictionary = {"path": UAL, "name": "NoSuchClip"}
	var bad: Array[Dictionary] = [{}, {"": WALK}, {"idle": WALK}, {"a/b": WALK}, {"a:b": WALK}, {7: WALK}, {"x": "texto"}, {"x": {"name": "Walk"}}, {"x": {"path": 5, "name": "Walk"}}, {"x": {"path": "user://a.glb", "name": "Walk"}}, {"x": {"path": UAL}}, {"x": {"path": UAL, "name": ""}}, {"x": {"path": UAL, "name": 5}}, {"x": {"path": UAL, "name": "Walk", "loop": "sim"}}, {"x": {"path": BASE + "nao_existe.glb", "name": "Walk"}}, {"x": missing}, {"ok": WALK, "x": missing}, {"ok": WALK, "idle": WALK}]
	for index: int in bad.size():
		assert_false(assembler.add_clips(bad[index]), "recusa o caso %d" % index)
		assert_eq(_keys(assembler), before, "caso %d: a lista de animações é a mesma" % index)


## Uma cópia VÁLIDA da UAL servida só pela memória sob um caminho `user://` (nunca existe no disco): sem o guarda de `res://`, o retarget a usaria.
func test_add_clips_refuses_a_valid_file_served_from_outside_res() -> void:
	var assembler: CharacterAssembler = _built()
	var before: PackedStringArray = _keys(assembler)
	var served: PackedScene = (load(UAL) as PackedScene).duplicate() as PackedScene
	served.take_over_path("user://memory_only_ual.tscn")
	assert_true(ResourceLoader.exists("user://memory_only_ual.tscn"), "servida pela memória")
	var probe: Node = CharacterSceneLoader.instantiate("user://memory_only_ual.tscn")
	assert_not_null(probe, "controle: a cópia em memória se instancia, então só o guarda a barra")
	if probe != null:
		assert_not_null(CharacterSceneLoader.skeleton_of(probe), "controle: com esqueleto")
		probe.free()
	assert_false(assembler.add_clips({"x": {"path": "user://memory_only_ual.tscn", "name": "Walk"}}))
	assert_eq(_keys(assembler), before)


func test_a_repeated_key_is_refused_and_without_a_character_nothing_works() -> void:
	var assembler: CharacterAssembler = _built()
	assert_true(assembler.add_clips({"extra": WALK}))
	var first: Animation = assembler.clip_of("extra")
	assert_false(assembler.add_clips({"extra": WALK}), "a mesma chave de novo")
	assert_same(assembler.clip_of("extra"), first, "e a animação de antes fica")
	var never_built: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assembler.clear()
	for empty: CharacterAssembler in [never_built, assembler]:
		assert_false(empty.add_clips({"extra": WALK}))
		assert_false(empty.add_clip("extra", Animation.new()))
		assert_false(empty.has_clip("idle"))
		assert_null(empty.clip_of("idle"))
		assert_false(empty.play("idle"))
		assert_false(empty.pose("idle", 0.5))
	assert_true(assembler.build(_look(), _catalog))
	assert_false(assembler.has_clip("extra"), "o personagem novo começa só com as animações do catálogo")


func test_add_clip_has_clip_and_clip_of() -> void:
	var assembler: CharacterAssembler = _built()
	var mine: Animation = Animation.new()
	mine.length = 1.0
	assert_true(assembler.add_clip("mine", mine))
	assert_true(assembler.has_clip("mine"))
	assert_same(assembler.clip_of("mine"), mine, "a instância da biblioteca é a que entrou")
	assert_same(assembler.clip_of("idle"), _player(assembler).get_animation("idle"), "clip_of devolve a instância do animador")
	for key: String in ["mine", "", "idle", "a/b", "a:b", "a,b", "a[b"]:
		assert_false(assembler.add_clip(key, Animation.new()), "recusa a chave '%s'" % key)
	assert_false(assembler.add_clip("other", null), "animação nula")
	assert_same(assembler.clip_of("mine"), mine, "e a de antes fica")
	assert_false(assembler.has_clip("other"))
	assert_null(assembler.clip_of("other"))
	assert_true(assembler.play("mine"))
	assert_eq(assembler.current_clip(), "mine")


func test_play_applies_speed_and_blend_and_a_repeat_changes_only_the_speed() -> void:
	var assembler: CharacterAssembler = _built()
	var player: AnimationPlayer = _player(assembler)
	assert_true(assembler.play("walk", -1.0, 2.0))
	assert_eq(player.get_playing_speed(), 2.0)
	player.advance(0.3)
	var at: float = player.current_animation_position
	assert_almost_eq(at, 0.6, 0.0001, "na velocidade 2")
	assert_true(assembler.play("walk", 0.5, 0.5))
	assert_eq(player.current_animation_position, at, "pedir de novo o clipe atual não o reinicia")
	assert_eq(player.get_playing_speed(), 0.5, "mas aplica a nova velocidade")
	player.advance(0.2)
	assert_almost_eq(player.current_animation_position, at + 0.1, 0.0001)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", at + 0.1)), SAME, "o clipe atual não se mistura consigo mesmo")
	assert_true(assembler.play("idle"))
	assert_eq(player.get_playing_speed(), 1.0, "só com o clipe: velocidade 1")
	for bad: Array in [["no_such_clip", -1.0, 1.0], ["idle", NAN, 1.0], ["idle", -1.0, INF]]:
		assert_false(assembler.play(bad[0], bad[1], bad[2]), str(bad))
	assert_eq(assembler.current_clip(), "idle", "recusado: nada mudou")
	assert_true(assembler.play("walk", 1.0))
	_advance(assembler, 5)
	assert_gt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), APART, "no meio da mistura a pose ainda não é a do walk")
	_advance(assembler, 7)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), SAME, "passada a mistura, é a do walk")


func test_pose_holds_the_instant_at_speed_zero_clamps_the_time_and_refuses_bad_input() -> void:
	var assembler: CharacterAssembler = _built()
	var player: AnimationPlayer = _player(assembler)
	assert_true(assembler.pose("walk", 0.4))
	assert_eq(assembler.current_clip(), "walk")
	assert_true(assembler.is_playing())
	assert_eq(player.get_playing_speed(), 0.0)
	assert_eq(player.current_animation_position, 0.4)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.4)), SAME, "o quadro já está aplicado")
	var held: Quaternion = _applied(assembler)
	player.advance(1.0)
	assert_eq(player.current_animation_position, 0.4, "velocidade 0: o tempo não anda")
	assert_eq(_applied(assembler), held)
	assert_true(assembler.pose("walk", 1.1))
	assert_eq(player.current_animation_position, 1.1, "mesmo clipe, outro instante: só reposiciona")
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 1.1)), SAME)
	assert_true(assembler.pose("walk", 0.9, 0.5))
	player.advance(0.1)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.9)), SAME, "o clipe atual não se mistura consigo mesmo")
	assert_true(assembler.play("walk"))
	assert_eq(player.get_playing_speed(), 1.0, "play devolve a velocidade normal")
	assert_eq(player.current_animation_position, 0.9, "e segue do instante, sem reiniciar")
	assert_true(assembler.pose("walk", 0.4))
	player.advance(0.2)
	assert_eq(player.current_animation_position, 0.4, "segurar o clipe que `play` tocava para o tempo")
	var loop_length: float = assembler.clip_of("walk").length
	assert_true(assembler.pose("walk", loop_length + 0.5))
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.0)), SAME, "em laço, passar do fim limita ao fim (sem dar a volta)")
	assert_true(assembler.pose("walk", -0.5))
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.0)), SAME, "e antes do início limita ao início")
	assert_true(assembler.pose("interact", 99.0))
	assert_eq(player.current_animation_position, assembler.clip_of("interact").length, "limitado ao comprimento")
	assert_true(assembler.pose("interact", -4.0))
	assert_eq(player.current_animation_position, 0.0, "e a zero")
	for bad: Array in [["no_such_clip", 0.5, -1.0], ["interact", NAN, -1.0], ["interact", INF, -1.0], ["interact", 0.5, NAN]]:
		assert_false(assembler.pose(bad[0], bad[1], bad[2]), str(bad))
	assert_eq(assembler.current_clip(), "interact", "recusado: nada mudou")


func test_pose_at_the_end_of_a_clip_without_loop_stops_the_player_but_keeps_the_pose() -> void:
	var assembler: CharacterAssembler = _built()
	var player: AnimationPlayer = _player(assembler)
	var length: float = assembler.clip_of("interact").length
	assert_true(assembler.pose("interact", length))
	assert_false(assembler.is_playing(), "sem laço, no instante final o animador para")
	player.advance(0.5)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "interact", length)), SAME, "a pose do fim segue aplicada")
	assert_true(assembler.play("walk", 0.4))
	assert_true(assembler.is_playing())
	_advance(assembler, 1)
	assert_gt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), APART, "o play seguinte mistura a partir da pose do fim")
	_advance(assembler, 4)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), SAME, "e termina no walk")


func test_pose_blend_from_the_previous_clip_finishes_even_at_speed_zero() -> void:
	var assembler: CharacterAssembler = _built()
	assembler.play("idle")
	_player(assembler).advance(0.4)
	assert_true(assembler.pose("walk", 0.3, 1.0))
	_advance(assembler, 5)
	assert_gt(_gap(_applied(assembler), _pure(assembler, "walk", 0.3)), APART, "no meio ainda mistura com o idle")
	_advance(assembler, 7)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.3)), SAME, "passada a mistura, só o clipe seguro")
	assert_eq(_player(assembler).get_playing_speed(), 0.0)


## Quem dirige o personagem pede o clipe a cada quadro. O `AnimationPlayer` cortaria a mistura nesse segundo `play` (medido no Godot 4.7.2): na mesma velocidade o montador não toca de novo, e a mistura dura o pedido em qualquer velocidade.
func test_repeating_play_at_the_same_speed_keeps_the_blend_and_its_duration() -> void:
	for speed: float in [1.0, 2.0, 0.5, 0.05]:
		var assembler: CharacterAssembler = _built()
		var player: AnimationPlayer = _player(assembler)
		assembler.play("idle")
		_advance(assembler, 4)
		assert_true(assembler.play("walk", 0.4, speed))
		for frame: int in 7:
			player.advance(0.05)
			assert_true(assembler.play("walk", [0.4, 0.0, -1.0][frame % 3], speed), "repetir com a mistura da troca, com 0 ou com o padrão")
		assert_gt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), SAME, "a %s: aos 0,35 s ainda mistura" % speed)
		player.advance(0.1)
		assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), SAME, "a %s: aos 0,45 s acabou" % speed)


func test_a_new_speed_keeps_the_position_a_finished_clip_plays_again_and_a_change_mid_blend_cuts_it() -> void:
	var assembler: CharacterAssembler = _built()
	var player: AnimationPlayer = _player(assembler)
	assembler.play("walk")
	player.advance(0.3)
	var at: float = player.current_animation_position
	assert_true(assembler.play("walk", 0.0, 1.5))
	assert_eq(player.get_playing_speed(), 1.5)
	assert_eq(player.current_animation_position, at, "segue de onde está")
	player.advance(0.1)
	assert_almost_eq(player.current_animation_position, at + 0.15, 0.0001, "na velocidade nova")
	assert_true(assembler.play("interact"))
	player.advance(assembler.clip_of("interact").length + 0.5)
	assert_false(assembler.is_playing(), "o clipe sem laço terminou")
	assert_true(assembler.play("interact"))
	assert_true(assembler.is_playing(), "e pedido de novo toca de novo")
	assembler.play("idle")
	_advance(assembler, 4)
	assert_true(assembler.play("walk", 0.4))
	player.advance(0.1)
	assert_true(assembler.play("walk", 0.0, 1.2))
	player.advance(0.001)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", player.current_animation_position)), SAME, "mudar a velocidade no meio corta a mistura (o motor): por isso quem dirige espera")


## O golpe é um `pose` por quadro no mesmo clipe: nem ele pode cortar a mistura vinda do movimento, e o golpe seguinte reposiciona o animador que parou no fim.
func test_repeating_pose_keeps_the_blend_in_progress_and_a_stopped_clip_can_be_posed_again() -> void:
	var assembler: CharacterAssembler = _built()
	var player: AnimationPlayer = _player(assembler)
	assembler.play("idle")
	_advance(assembler, 4)
	assert_true(assembler.pose("walk", 0.3, 0.4))
	for step: int in 3:
		player.advance(0.1)
		assert_true(assembler.pose("walk", 0.3, [0.4, 0.0, -1.0][step]))
		assert_gt(_gap(_applied(assembler), _pure(assembler, "walk", 0.3)), SAME, "a mistura continua, quadro %d" % step)
	player.advance(0.15)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "walk", 0.3)), SAME, "passada a mistura, só o instante seguro")
	assert_true(assembler.pose("interact", assembler.clip_of("interact").length))
	assert_false(assembler.is_playing(), "sem laço, no fim o animador para")
	assert_true(assembler.pose("interact", 0.5), "o golpe seguinte, no mesmo clipe, reposiciona o animador parado")
	assert_eq(player.current_animation_position, 0.5)
	assert_lt(_gap(_applied(assembler), _pure(assembler, "interact", 0.5)), SAME)


func test_add_clips_passes_the_options_to_the_retarget() -> void:
	var assembler: CharacterAssembler = _built()
	var options: CharacterRetarget.Options = CharacterRetarget.Options.new()
	options.samples_per_second = 60.0
	assert_true(assembler.add_clips({"walk_60": WALK}, options))
	var path: NodePath = NodePath("%s:%s" % [CharacterRetarget.SKELETON_NODE, BONE])
	var dense: Animation = assembler.clip_of("walk_60")
	var sparse: Animation = assembler.clip_of("walk")
	var dense_keys: int = dense.track_get_key_count(dense.find_track(path, Animation.TYPE_ROTATION_3D))
	var sparse_keys: int = sparse.track_get_key_count(sparse.find_track(path, Animation.TYPE_ROTATION_3D))
	assert_gt(sparse_keys, 2, "a trilha medida existe e é amostrada")
	assert_gt(float(dense_keys), float(sparse_keys) * 1.5, "60 por segundo: cerca do dobro de chaves")
