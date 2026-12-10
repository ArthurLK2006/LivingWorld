extends GutTest
## ART-14c-1: `ClipCompose.hold_bones` com os clipes retargetados REAIS da guerreira (os mesmos `idle`, `walk` e `jog` que o `build` do montador retargeta para o esqueleto dela, o de `torso_arms.glb`, a primeira peça do plano): os 4 ossos do braço direito do walk e do jog viram constantes iguais ao idle em `at_time` e todo o resto fica como estava.

const TORSO: String = "res://assets/characters/lwae/guerreira/torso_arms.glb"
const UAL: String = "res://assets/characters/quaternius/animations/UAL1_Standard_Subset.glb"
const ARM: PackedStringArray = ["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
const AT: float = 1.1
## O `duplicate()` do motor guarda o tempo das chaves em float32 (erro de ~1e-7 s): os tempos valem a menos disto, os valores são exatos.
const TIME_EPS: float = 0.000001

var _library: AnimationLibrary


func before_all() -> void:
	var torso: Node = CharacterSceneLoader.instantiate(TORSO)
	_library = CharacterRetarget.library_for(CharacterSceneLoader.skeleton_of(torso), {"idle": {"path": UAL, "name": "Idle"}, "walk": {"path": UAL, "name": "Walk"}, "jog": {"path": UAL, "name": "Jog_Fwd"}})
	torso.free()
	assert_not_null(_library, "retargetou os clipes para o esqueleto da guerreira")


func _clip(key: String) -> Animation:
	return _library.get_animation(key)


func _path(bone: String) -> NodePath:
	return NodePath("%s:%s" % [CharacterRetarget.SKELETON_NODE, bone])


## Vazio se as duas animações são iguais em comprimento, laço e, trilha a trilha (salvo nas de `skip`), tipo, caminho e cada chave (valor exato, tempo a menos de `TIME_EPS`); senão, a primeira diferença.
func _diff(a: Animation, b: Animation, skip: Array[int]) -> String:
	if a.get_track_count() != b.get_track_count() or a.length != b.length or a.loop_mode != b.loop_mode:
		return "comprimento, laço ou número de trilhas"
	for track: int in a.get_track_count():
		if track in skip:
			continue
		var keys: int = a.track_get_key_count(track)
		if a.track_get_path(track) != b.track_get_path(track) or a.track_get_type(track) != b.track_get_type(track) or keys != b.track_get_key_count(track):
			return "trilha %d: caminho, tipo ou número de chaves" % track
		for key: int in keys:
			if absf(a.track_get_key_time(track, key) - b.track_get_key_time(track, key)) > TIME_EPS or a.track_get_key_value(track, key) != b.track_get_key_value(track, key):
				return "trilha %d chave %d: %s x %s" % [track, key, a.track_get_key_value(track, key), b.track_get_key_value(track, key)]
	return ""


func _value_at(clip: Animation, bone: String, time: float) -> Quaternion:
	return clip.rotation_track_interpolate(clip.find_track(_path(bone), Animation.TYPE_ROTATION_3D), time)


func test_the_arm_chain_of_walk_and_jog_is_held_at_the_idle_pose() -> void:
	var idle: Animation = _clip("idle")
	for key: String in ["walk", "jog"]:
		var base: Animation = _clip(key)
		var out: Animation = ClipCompose.hold_bones(base, idle, ARM, AT)
		assert_not_null(out, key)
		var held: Array[int] = []
		for bone: String in ARM:
			var track: int = out.find_track(_path(bone), Animation.TYPE_ROTATION_3D)
			var want: Quaternion = _value_at(idle, bone, AT)
			held.append(track)
			assert_gt(base.track_get_key_count(track), 2, "%s %s: na base o osso se mexe" % [key, bone])
			assert_eq(out.track_get_key_count(track), 2, "%s %s: duas chaves" % [key, bone])
			assert_eq([out.track_get_key_time(track, 0), out.track_get_key_time(track, 1)], [0.0, base.length], "%s %s: em 0 e no fim" % [key, bone])
			assert_eq([out.track_get_key_value(track, 0), out.track_get_key_value(track, 1)], [want, want], "%s %s: a pose do idle em at_time" % [key, bone])
		assert_eq(_diff(out, base, held), "", key + ": as outras trilhas ficam como em base")
		assert_eq(out.length, base.length)
		assert_eq(out.loop_mode, base.loop_mode)
		assert_not_same(out, base)


func test_the_inputs_are_never_changed() -> void:
	var base: Animation = _clip("jog")
	var idle: Animation = _clip("idle")
	var base_before: Animation = base.duplicate() as Animation
	var idle_before: Animation = idle.duplicate() as Animation
	assert_not_null(ClipCompose.hold_bones(base, idle, ARM, AT))
	assert_null(ClipCompose.hold_bones(base, idle, PackedStringArray(["hand_r", "no_such_bone"]), AT), "recusa no fim da lista")
	assert_eq(_diff(base, base_before, []), "", "base intacta")
	assert_eq(_diff(idle, idle_before, []), "", "pose intacta")


func test_every_refusal_returns_null() -> void:
	var walk: Animation = _clip("walk")
	var idle: Animation = _clip("idle")
	var without_hand: Animation = idle.duplicate() as Animation
	without_hand.remove_track(without_hand.find_track(_path("hand_r"), Animation.TYPE_ROTATION_3D))
	var keyless: Animation = idle.duplicate() as Animation
	var keyless_hand: int = keyless.find_track(_path("hand_r"), Animation.TYPE_ROTATION_3D)
	while keyless.track_get_key_count(keyless_hand) > 0:
		keyless.track_remove_key(keyless_hand, 0)
	var cases: Array[Array] = [[walk, keyless, ARM, AT], [null, idle, ARM, AT], [walk, null, ARM, AT], [walk, idle, PackedStringArray(), AT], [walk, idle, ARM, NAN], [walk, idle, ARM, INF], [walk, idle, ARM, -INF], [walk, without_hand, ARM, AT], [without_hand, idle, ARM, AT], [walk, idle, PackedStringArray(["hand_r", "no_such_bone"]), AT], [walk, idle, PackedStringArray([""]), AT]]
	for index: int in cases.size():
		assert_null(ClipCompose.hold_bones(cases[index][0], cases[index][1], cases[index][2], cases[index][3]), "recusa o caso %d" % index)


func test_at_time_is_clamped_to_the_pose_clip() -> void:
	var pose: Animation = _clip("walk")
	assert_ne(_value_at(pose, "hand_r", pose.length * 0.5), _value_at(pose, "hand_r", pose.length), "o clipe-fonte se mexe: os instantes se distinguem")
	assert_ne(_value_at(pose, "hand_r", 0.3), _value_at(pose, "hand_r", 0.0))
	var cases: Dictionary[float, float] = {-5.0: 0.0, 0.3: 0.3, pose.length + 7.0: pose.length}
	for at: float in cases:
		var out: Animation = ClipCompose.hold_bones(_clip("jog"), pose, PackedStringArray(["hand_r"]), at)
		assert_eq(out.track_get_key_value(out.find_track(_path("hand_r"), Animation.TYPE_ROTATION_3D), 0), _value_at(pose, "hand_r", cases[at]), "at_time %s" % at)
