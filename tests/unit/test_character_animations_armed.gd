extends GutTest
## ART-14b: o subconjunto ARMADO da Universal Animation Library (CC0), `UAL1_Armed_Subset.glb`, com 2 dos 43 clipes (`Sword_Idle` e
## `Sword_Attack`, versão sem movimento de raiz), gerado por `tools/assets/process_quaternius --armed` (manifesto, seção 7.1; o estado armado
## do personagem: docs/arte/ENTREGA_ART-13b.md). Sem janela e sem o zip original: confere que o arquivo tem SÓ os 2 clipes (com os nomes que o
## Godot dá depois da importação e os comprimentos medidos), o MESMO esqueleto do subconjunto Standard (65 ossos, nomes e ordem), nenhuma
## malha, as trilhas que o retarget lê (e só elas; a cadeia do braço direito, que a ART-14c trava na pose do `Sword_Idle`, e a lista da ferramenta contra a do retarget), o `Sword_Idle` sem salto no laço e o teto de tamanho. O SHA-256 do arquivo é conferido por test_character_assets.gd (o manifesto
## precisa citar o de todo arquivo versionado).

const ARMED: String = "res://assets/characters/quaternius/animations/UAL1_Armed_Subset.glb"
const STANDARD: String = "res://assets/characters/quaternius/animations/UAL1_Standard_Subset.glb"
const BONES: int = 65
## Nomes depois da importação do Godot (os mesmos da UAL) e comprimentos medidos, em segundos. Sem o sufixo `_Loop` o Godot NÃO liga o laço
## sozinho (os dois chegam com loop_mode em LOOP_NONE): quem tocar o `Sword_Idle` em laço precisa ligá-lo.
const CLIP_LENGTHS: Dictionary = {"Sword_Idle": 1.667, "Sword_Attack": 1.533}
const LENGTH_TOLERANCE: float = 0.01
## O maior salto aceito, em graus, entre a primeira e a última chave de uma trilha de rotação do clipe em laço (medido: 0,0, a UAL fecha o laço com chaves iguais).
const MAX_LOOP_JUMP_DEGREES: float = 0.5
## Medido: 153.788 bytes para 2 clipes (76.894 por clipe); o teto deixa o equivalente a 3 clipes desse tamanho.
const MAX_BYTES: int = 240000
## Medido: 54 trilhas de rotação em cada clipe (o importador do Godot tira as que nunca mudam; o Standard tem 55).
const MIN_ROTATION_TRACKS: int = 50
## Os ossos que a ART-14c trava na pose do `Sword_Idle` para compor o andar e o correr armados: a cadeia do braço direito.
const ARM_CHAIN: PackedStringArray = ["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]
## ART-14e: o subconjunto do salto (`--jump`): comprimentos depois da importação e o teto de tamanho (medido: 230.784 bytes).
const JUMP: String = "res://assets/characters/quaternius/animations/UAL1_Jump_Subset.glb"
const JUMP_LENGTHS: Dictionary = {"Jump": 2.5, "Jump_Land": 1.267, "Jump_Start": 1.333}
const MAX_JUMP_BYTES: int = 300000


func _instance(path: String) -> Node:
	var scene: PackedScene = load(path) as PackedScene
	assert_not_null(scene, "não carregou: " + path)
	return autofree(scene.instantiate()) if scene != null else autofree(Node.new())


func _player_of(root: Node) -> AnimationPlayer:
	var players: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	assert_eq(players.size(), 1, "um AnimationPlayer")
	return players[0] as AnimationPlayer if players.size() == 1 else null


func _skeleton_of(root: Node) -> Skeleton3D:
	var skeletons: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	assert_eq(skeletons.size(), 1, "um esqueleto")
	return skeletons[0] as Skeleton3D if skeletons.size() == 1 else null


func _bone_names(skeleton: Skeleton3D) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for bone: int in skeleton.get_bone_count():
		names.append(skeleton.get_bone_name(bone))
	return names


## O maior ângulo, em graus, entre a primeira e a última chave entre todas as trilhas de rotação do clipe.
func _max_loop_jump_degrees(clip: Animation) -> float:
	var worst: float = 0.0
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D and clip.track_get_key_count(track) > 0:
			var first: Quaternion = clip.track_get_key_value(track, 0)
			var last: Quaternion = clip.track_get_key_value(track, clip.track_get_key_count(track) - 1)
			worst = maxf(worst, rad_to_deg(first.angle_to(last)))
	return worst


func _rotation_tracks(clip: Animation) -> int:
	var count: int = 0
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			count += 1
	return count


func test_the_file_has_exactly_the_two_sword_clips_with_their_lengths() -> void:
	var player: AnimationPlayer = _player_of(_instance(ARMED))
	if player == null:
		return
	var names: PackedStringArray = player.get_animation_list()
	names.sort()
	assert_eq(",".join(names), "Sword_Attack,Sword_Idle", "só os dois clipes de espada, com os nomes da importação")
	for clip_name: String in CLIP_LENGTHS:
		assert_true(player.has_animation(clip_name), "existe " + clip_name)
		if player.has_animation(clip_name):
			assert_almost_eq(player.get_animation(clip_name).length, float(CLIP_LENGTHS[clip_name]), LENGTH_TOLERANCE, clip_name + ": comprimento em segundos")


func test_the_skeleton_is_the_standard_subsets_65_bones_in_the_same_order() -> void:
	var armed: Skeleton3D = _skeleton_of(_instance(ARMED))
	var standard: Skeleton3D = _skeleton_of(_instance(STANDARD))
	if armed == null or standard == null:
		return
	assert_eq(armed.get_bone_count(), BONES, "ossos do arquivo armado")
	assert_eq(armed.get_bone_count(), standard.get_bone_count(), "mesmo número de ossos do Standard")
	assert_eq(_bone_names(armed), _bone_names(standard), "mesmos nomes de ossos, na mesma ordem")


func test_every_track_points_to_a_bone_of_the_skeleton() -> void:
	var root: Node = _instance(ARMED)
	var player: AnimationPlayer = _player_of(root)
	var skeleton: Skeleton3D = _skeleton_of(root)
	if player == null or skeleton == null:
		return
	for clip_name: String in player.get_animation_list():
		var clip: Animation = player.get_animation(clip_name)
		assert_gt(clip.get_track_count(), 0, "trilhas em " + clip_name)
		for track: int in clip.get_track_count():
			var bone: String = clip.track_get_path(track).get_concatenated_subnames()
			assert_gte(skeleton.find_bone(bone), 0, "%s: o osso da trilha existe: %s" % [clip_name, bone])


## As trilhas são as que o `CharacterRetarget` lê (a ferramenta leva só essas, ART-14b): rotação, e translação só nos ossos que ele move (a pelvis tem de ter), nenhuma escala nem outro tipo. O importador do Godot ainda tira as trilhas que nunca mudam, por isso a contagem é um piso.
func test_the_tracks_are_the_ones_the_retarget_reads() -> void:
	var player: AnimationPlayer = _player_of(_instance(ARMED))
	if player == null:
		return
	for clip_name: String in player.get_animation_list():
		var clip: Animation = player.get_animation(clip_name)
		var rotated: int = 0
		var pelvis_moves: bool = false
		for track: int in clip.get_track_count():
			var bone: String = clip.track_get_path(track).get_concatenated_subnames()
			match clip.track_get_type(track):
				Animation.TYPE_ROTATION_3D:
					rotated += 1
				Animation.TYPE_POSITION_3D:
					assert_true(CharacterRetarget.MOVING_BONES.has(bone), "%s: translação só nos ossos que o retarget move (osso %s)" % [clip_name, bone])
					pelvis_moves = pelvis_moves or bone == CharacterRetarget.PELVIS_BONE
				_:
					fail_test("%s: trilha de um tipo que o retarget não lê (osso %s)" % [clip_name, bone])
		assert_gte(rotated, MIN_ROTATION_TRACKS, clip_name + ": trilhas de rotação (um clipe esvaziado não passa)")
		assert_true(pelvis_moves, clip_name + ": a pelvis tem a trilha de translação")


## Os ossos com trilha de rotação no clipe.
func _rotated_bones(clip: Animation) -> PackedStringArray:
	var bones: PackedStringArray = PackedStringArray()
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			bones.append(clip.track_get_path(track).get_concatenated_subnames())
	return bones


## A cadeia do braço direito tem trilha de rotação nos dois clipes (o piso de trilhas sozinho deixaria passar a falta de um desses ossos); o controle negativo prova que a busca recusa um osso que não existe.
func test_the_right_arm_chain_has_rotation_tracks_in_both_clips() -> void:
	var player: AnimationPlayer = _player_of(_instance(ARMED))
	if player == null:
		return
	for clip_name: String in CLIP_LENGTHS:
		if not player.has_animation(clip_name):
			fail_test("sem o clipe " + clip_name)
			continue
		var bones: PackedStringArray = _rotated_bones(player.get_animation(clip_name))
		for bone: String in ARM_CHAIN:
			assert_true(bones.has(bone), "%s: trilha de rotação do osso %s" % [clip_name, bone])
		assert_false(bones.has("osso_que_nao_existe"), clip_name + ": a busca recusa um osso que não existe")


## O filtro da ferramenta (`READ_MOVING`) e o que o retarget move (`MOVING_BONES`) são a mesma lista: se o retarget passar a mover outro osso, o arquivo precisa ser regerado com a translação dele.
func test_the_tool_filter_is_the_list_of_bones_the_retarget_moves() -> void:
	var quaternius_tool: Script = load("res://tools/assets/process_quaternius.gd") as Script
	assert_not_null(quaternius_tool, "carregou a ferramenta")
	if quaternius_tool == null:
		return
	assert_eq(quaternius_tool.get_script_constant_map().get("READ_MOVING"), CharacterRetarget.MOVING_BONES, "READ_MOVING da ferramenta é o MOVING_BONES do retarget")


func test_the_file_has_no_mesh() -> void:
	assert_eq(_instance(ARMED).find_children("*", "MeshInstance3D", true, false).size(), 0, "arquivo de animações: nenhuma malha")


func test_sword_idle_loops_without_a_jump() -> void:
	var player: AnimationPlayer = _player_of(_instance(ARMED))
	if player == null or not player.has_animation("Sword_Idle"):
		fail_test("sem o Sword_Idle")
		return
	var clip: Animation = player.get_animation("Sword_Idle")
	assert_gt(_rotation_tracks(clip), 0, "o Sword_Idle tem trilhas de rotação (a medição não pode ser vazia)")
	assert_lt(_max_loop_jump_degrees(clip), MAX_LOOP_JUMP_DEGREES, "salto, em graus, entre a primeira e a última chave de rotação")


## Controle negativo: a medição enxerga um salto de verdade (10 graus entre a primeira e a última chave).
func test_the_loop_jump_measure_sees_a_real_jump() -> void:
	var clip: Animation = Animation.new()
	var track: int = clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.rotation_track_insert_key(track, 0.0, Quaternion.IDENTITY)
	clip.rotation_track_insert_key(track, 1.0, Quaternion(Vector3.UP, deg_to_rad(10.0)))
	assert_almost_eq(_max_loop_jump_degrees(clip), 10.0, 0.1, "a medição devolve o ângulo real")
	assert_gt(_max_loop_jump_degrees(clip), MAX_LOOP_JUMP_DEGREES, "e ele passaria do limite do laço")


func test_the_file_stays_under_the_size_ceiling() -> void:
	var file: FileAccess = FileAccess.open(ARMED, FileAccess.READ)
	assert_not_null(file, "abre " + ARMED)
	if file != null:
		assert_between(file.get_length(), 1, MAX_BYTES, "tamanho do arquivo, em bytes")


func test_the_jump_subset_has_exactly_the_three_jump_clips_and_no_mesh() -> void:
	var root: Node = _instance(JUMP)
	var player: AnimationPlayer = _player_of(root)
	var skeleton: Skeleton3D = _skeleton_of(root)
	var standard: Skeleton3D = _skeleton_of(_instance(STANDARD))
	if player == null or skeleton == null or standard == null:
		return
	var names: PackedStringArray = player.get_animation_list()
	names.sort()
	assert_eq(",".join(names), "Jump,Jump_Land,Jump_Start", "só os três clipes do salto")
	for clip_name: String in JUMP_LENGTHS:
		assert_almost_eq(player.get_animation(clip_name).length, float(JUMP_LENGTHS[clip_name]), LENGTH_TOLERANCE, clip_name + ": comprimento")
	assert_eq(_bone_names(skeleton), _bone_names(standard), "o esqueleto do Standard")
	assert_eq(root.find_children("*", "MeshInstance3D", true, false).size(), 0, "nenhuma malha")
	assert_eq(player.get_animation("Jump").loop_mode, Animation.LOOP_LINEAR, "o do ar chega em laço")
	assert_lt(_max_loop_jump_degrees(player.get_animation("Jump")), MAX_LOOP_JUMP_DEGREES, "sem salto no laço")
	assert_between(FileAccess.get_file_as_bytes(JUMP).size(), 1, MAX_JUMP_BYTES, "tamanho, em bytes")
