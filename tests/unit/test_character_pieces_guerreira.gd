extends GutTest
## ART-13b: a guerreira aprovada em PEÇAS no formato do CharacterAssembler (cabeça, cabelo, sobrancelha, tronco e braços, pernas e botas) e a espada como malha rígida separada,
## montadas com os ativos REAIS e o catálogo real mais as linhas da guerreira feitas na memória (o catálogo público não muda: acrescentar linhas à tabela de roupas mudaria a roupa
## sorteada para os NPCs femininos). Sem janela. As peças vêm da LWAE; o pós-importador (`lw_post_import.gd`) liga a cor de vértice em sRGB.

const PostImport: GDScript = preload("res://tools/visual/lwae/lw_post_import.gd")
const BASE: String = "res://assets/characters/lwae/guerreira/"
const BONES: int = 65
const SKINNED: Array[String] = ["head", "hair", "eyebrow", "torso_arms", "legs", "boots"]
const BODY: String = "lwae_guerreira"
const OUTFIT: String = "guerreira"
const HAIR: String = "guerreira_cabelo"
const EYEBROW: String = "guerreira_sobrancelhas"
const CLIPS: Array[String] = ["idle", "walk", "jog"]
const SAMPLES: int = 24
## Os triângulos das seis peças (as que se veem juntas) e o teto do pedido do jogo para o personagem inteiro.
const TRIANGLES: int = 9042
const TRIANGLES_CAP: int = 10000
## A altura da guerreira montada (do chão ao ponto mais alto, o topo do cabelo, em m) e a folga da conferência. Uma figura no dobro do tamanho tem de reprovar.
const HEIGHT_M: float = 1.783
const HEIGHT_TOLERANCE_M: float = 0.03
## A sola contra o chão no repouso (m).
const SOLE_TOLERANCE_M: float = 0.01
## O contrato do montador (test_character_assembler.gd): o osso do pé fica a menos de 2 cm da altura de repouso no idle e nunca afunda 2 cm no walk.
const FOOT_TOLERANCE_M: float = 0.02
## A sola das botas DEFORMADA pelo esqueleto montado (teto de afundamento por clipe, m): o montador ainda não liga a trava de chão do retarget (só a figura inteira liga, e o ferreiro afunda no máximo 0,5 cm), então a sola afunda 2,0 cm no idle, 3,4 cm no walk e 0,3 cm no jog (medido). Os tetos são o medido mais 5 mm, um por clipe, e guardam o estado de hoje; devem cair para 0,005 quando o montador ganhar a trava com pontos de contato.
const SOLE_SINK_ASSEMBLER_M: Dictionary = {"idle": 0.025, "walk": 0.04, "jog": 0.008}
const SOLE_SAMPLES: int = 40
## A espada: da origem (o ponto que a mão segura) à ponta e a folga (m), medidos no arquivo.
const SWORD_TIP_M: float = 1.265
const SWORD_TOLERANCE_M: float = 0.02
## O pomo, abaixo da origem (m): a origem é o ponto que a mão segura, no cabo, e não a base da guarda.
const SWORD_POMMEL_M: float = -0.065
## A malha de hoje tem os vértices 12,5 cm acima dos da original da engine (a origem é o ponto seguro, perto da base do cabo): para valer com a empunhadura da versão 1 a malha desce de volta.
const SWORD_ORIGIN_SHIFT_M: float = 0.125
## A empunhadura de porte (idle, walk, jog), 16 números por linha (malha canônica -> osso hand_r), medida nas peças reais: o cabo atravessa o oco do punho, a lâmina vai para a frente e um pouco para cima.
const CARRY: Array = [0.191846, -0.021585, 0.981188, -0.022741, 0.966675, 0.176837, -0.185118, 0.066642, -0.169515, 0.984003, 0.054792, 0.000587, 0.0, 0.0, 0.0, 1.0]
## O cabo no punho: o desvio máximo entre o eixo do cabo e o eixo do punho (graus: o cabo cruza a palma na diagonal, 10 no ajuste, e a versão 1 errava por 82) e entre a origem da espada (o ponto que a mão segura) e o centro do oco (m); o ponto mais baixo da espada fica acima do chão (m).
## A empunhadura da versão 1 (`soquete_v1` da engine, aprovada na primeira prova; 16 números por linha, malha ORIGINAL da espada -> hand_r, com a origem na base da guarda): é o ANTES e serve só de controle negativo da conferência.
const GRIP_V1: Array = [0.000948, 0.408563, -0.91273, -0.005219, -0.121547, 0.90601, 0.405428, 0.098821, 0.992585, 0.110555, 0.050518, -0.008828, 0.0, 0.0, 0.0, 1.0]
const GRIP_AXIS_DEG: float = 12.0
const GRIP_CENTER_M: float = 0.005
const SWORD_FLOOR_M: float = 0.02
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
## Um passo da cor de 8 bits em que a superfície guarda a cor, com folga.
const COLOR_TOLERANCE: float = 0.01
const LINEAR_GRAY: float = 0.2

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


func _look(permille: int = 1000) -> CharacterAppearance:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = BODY
	look.outfit_id = OUTFIT
	look.hair_id = HAIR
	look.eyebrow_id = EYEBROW
	look.scale_permille = permille
	return look


func _built(permille: int = 1000) -> CharacterAssembler:
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_true(assembler.build(_look(permille), _catalog), "montou a guerreira")
	return assembler


func _player(assembler: CharacterAssembler) -> AnimationPlayer:
	return assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


func _pose(skeleton: Skeleton3D, player: AnimationPlayer, key: String, time: float) -> void:
	skeleton.reset_bone_poses()
	player.play(key)
	player.seek(time, true)
	skeleton.force_update_all_bone_transforms()


func test_every_piece_is_one_skinned_mesh_with_65_bones_one_surface_and_srgb_vertex_color() -> void:
	var names: PackedStringArray = PackedStringArray()
	for piece: String in SKINNED:
		var scene: Node = CharacterSceneLoader.instantiate(BASE + piece + ".glb")
		assert_not_null(scene, piece + ": a cena existe e importa")
		if scene == null:
			continue
		var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(scene)
		assert_not_null(skeleton, piece + ": traz o esqueleto")
		assert_eq(skeleton.get_bone_count(), BONES, piece + ": 65 ossos")
		var bone_names: PackedStringArray = PackedStringArray()
		for bone: int in skeleton.get_bone_count():
			bone_names.append(skeleton.get_bone_name(bone))
		if names.is_empty():
			names = bone_names
		assert_eq(bone_names, names, piece + ": os mesmos ossos, na mesma ordem, em todas as peças")
		var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(scene)
		assert_eq(meshes.size(), 1, piece + ": uma malha")
		assert_true(CharacterSceneLoader.fits(scene, skeleton), piece + ": a pele liga por nome de osso")
		var mesh: ArrayMesh = meshes[0].mesh as ArrayMesh
		assert_eq(mesh.get_surface_count(), 1, piece + ": uma superfície")
		assert_true((mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) != 0, piece + ": cor de vértice")
		assert_eq(mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV, 0, piece + ": sem UV")
		var material: BaseMaterial3D = meshes[0].get_active_material(0) as BaseMaterial3D
		assert_true(material.vertex_color_use_as_albedo and material.vertex_color_is_srgb, piece + ": a cor vem dos vértices, em sRGB")
		assert_null(material.albedo_texture, piece + ": sem textura")
		scene.free()


func test_the_assembler_builds_the_guerreira_from_the_pieces_with_the_triangle_budget() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	assert_eq(skeleton.get_bone_count(), BONES)
	var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(assembler)
	assert_eq(meshes.size(), SKINNED.size(), "uma malha por peça")
	var triangles: int = 0
	for mesh: MeshInstance3D in meshes:
		triangles += floori((mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
	assert_eq(triangles, TRIANGLES, "os triângulos do conjunto aprovado")
	assert_lt(triangles, TRIANGLES_CAP, "dentro do orçamento do personagem inteiro")
	assert_true(assembler.play("idle"), "o idle toca")


## Cada peça no seu espaço do corpo, em repouso (a caixa da malha, no referencial do esqueleto).
func test_each_piece_sits_in_its_own_space_at_rest() -> void:
	var boxes: Dictionary[String, AABB] = {}
	for piece: String in SKINNED:
		var scene: Node = CharacterSceneLoader.instantiate(BASE + piece + ".glb")
		var instance: MeshInstance3D = CharacterSceneLoader.meshes_of(scene)[0]
		boxes[piece] = instance.mesh.get_aabb()
		scene.free()
	assert_lt(boxes["boots"].end.y, 0.35, "as botas ficam nos pés")
	assert_gt(boxes["legs"].get_center().y, 0.45, "as pernas acima dos pés")
	assert_lt(boxes["legs"].get_center().y, 1.0, "e abaixo da cintura")
	assert_gt(boxes["torso_arms"].get_center().y, 1.0, "o tronco e os braços acima da cintura")
	assert_lt(boxes["torso_arms"].get_center().y, 1.6)
	assert_gt(boxes["head"].get_center().y, 1.45, "a cabeça no alto")
	assert_gt(boxes["hair"].end.y, boxes["head"].get_center().y, "o cabelo cobre o alto da cabeça")
	assert_gt(boxes["eyebrow"].get_center().y, boxes["head"].position.y + boxes["head"].size.y * 0.4, "a sobrancelha no rosto")
	assert_almost_eq(boxes["boots"].position.y, 0.0, SOLE_TOLERANCE_M, "a sola das botas no chão do repouso")


func test_height_scale_and_feet_are_checked_and_a_double_size_figure_fails() -> void:
	var assembler: CharacterAssembler = _built()
	assert_true(_height_ok(assembler), "a altura da guerreira montada: " + str(_height_of(assembler)))
	var doubled: CharacterAssembler = _built(2000)
	assert_false(_height_ok(doubled), "uma figura no dobro do tamanho reprova: " + str(_height_of(doubled)))
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	_pose(skeleton, _player(assembler), "idle", 0.0)
	var soles: float = INF
	for bone: String in ["foot_l", "foot_r"]:
		soles = minf(soles, skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin.y)
	assert_lt(soles, 0.12, "os ossos dos pés rentes ao chão parado")


## O mesmo contrato dos corpos do catálogo (test_character_assembler.gd), agora com a guerreira: o osso do pé parado fica a menos de 2 cm do repouso e no walk nunca afunda 2 cm.
func test_the_foot_bones_of_the_guerreira_follow_the_assembler_contract_in_idle_and_walk() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var player: AnimationPlayer = _player(assembler)
	for sample: int in SAMPLES:
		_pose(skeleton, player, "idle", player.get_animation("idle").length * sample / SAMPLES)
		for foot: String in ["foot_l", "foot_r"]:
			assert_lt(absf(_lift(skeleton, foot)), FOOT_TOLERANCE_M, "idle %s (amostra %d)" % [foot, sample])
	var highest: float = 0.0
	for sample: int in SAMPLES:
		_pose(skeleton, player, "walk", player.get_animation("walk").length * sample / SAMPLES)
		var left: float = _lift(skeleton, "foot_l")
		var right: float = _lift(skeleton, "foot_r")
		assert_gt(minf(left, right), -FOOT_TOLERANCE_M, "walk: o pé mais baixo afunda (amostra %d)" % sample)
		highest = maxf(highest, maxf(left, right))
	assert_gt(highest, 0.1, "no passo o pé sai do chão")


## A sola das botas deformada em cada clipe fica abaixo do teto do montador de hoje (sem trava de chão); ver SOLE_SINK_ASSEMBLER_M, um teto por clipe.
func test_the_deformed_soles_stay_within_the_assembler_ceiling_in_idle_walk_and_jog() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var player: AnimationPlayer = _player(assembler)
	var boots: MeshInstance3D = _mesh_named(assembler, "boots")
	assert_not_null(boots, "as botas montadas")
	if boots == null:
		return
	var arrays: Array = boots.mesh.surface_get_arrays(0)
	var feet: PackedInt32Array = _foot_vertices(boots.skin, arrays)
	assert_gt(feet.size(), 0, "vértices dos pés")
	for key: String in CLIPS:
		var lowest: float = INF
		for sample: int in SOLE_SAMPLES:
			_pose(skeleton, player, key, player.get_animation(key).length * sample / SOLE_SAMPLES)
			lowest = minf(lowest, _lowest(skeleton, boots.skin, arrays, feet))
		assert_gt(lowest, -float(SOLE_SINK_ASSEMBLER_M[key]), key + ": a sola mais baixa (m): " + str(lowest))


func test_swap_part_replaces_and_removes_a_piece_without_touching_the_skeleton_or_the_animation() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	assert_true(assembler.play("walk"))
	assert_true(assembler.swap_part("boots", BASE + "boots.glb"), "troca por uma peça do mesmo conjunto")
	assert_true(assembler.swap_part("hair", ""), "tira o cabelo")
	assert_eq(CharacterSceneLoader.meshes_of(assembler).size(), SKINNED.size() - 1)
	assert_same(CharacterSceneLoader.skeleton_of(assembler), skeleton, "o esqueleto é o mesmo")
	assert_eq(assembler.current_clip(), "walk", "a animação segue")
	assert_false(assembler.swap_part("legs", BASE + "nao_existe.glb"), "peça que não existe devolve falso")


func test_the_sword_is_a_rigid_mesh_framed_at_the_grip_with_the_tip_along_plus_y() -> void:
	var scene: Node = CharacterSceneLoader.instantiate(BASE + "espada_larga.glb")
	assert_not_null(scene, "a espada importa")
	assert_null(CharacterSceneLoader.skeleton_of(scene), "sem esqueleto")
	var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(scene)
	assert_eq(meshes.size(), 1)
	assert_null(meshes[0].skin, "sem pele")
	var mesh: ArrayMesh = meshes[0].mesh as ArrayMesh
	assert_eq(mesh.get_surface_count(), 1)
	var box: AABB = mesh.get_aabb()
	assert_almost_eq(box.end.y, SWORD_TIP_M, SWORD_TOLERANCE_M, "a ponta, ao longo de +Y")
	assert_lt(box.position.y, 0.0, "o pomo fica do outro lado da origem")
	assert_almost_eq(box.position.y, SWORD_POMMEL_M, SWORD_TOLERANCE_M, "a origem é o ponto seguro: o pomo fica 6,5 cm abaixo dela")
	assert_gt(box.end.y, 4.0 * absf(box.position.y), "a lâmina é bem mais longa que o cabo")
	assert_not_null(mesh.shadow_mesh, "a malha de sombra que o importador faz na espada segue depois do pós-importador")
	assert_ne(mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, 0, "e a compressão de atributos")
	var material: BaseMaterial3D = meshes[0].get_active_material(0) as BaseMaterial3D
	assert_true(material.vertex_color_use_as_albedo and material.vertex_color_is_srgb, "cor de vértice em sRGB")
	scene.free()


## O cabo atravessa o punho fechado em todos os quadros de idle, walk e jog, e a espada não passa do chão. O oco e o eixo do punho saem dos ossos dos dedos (círculo por dedo).
func test_the_carry_socket_holds_the_handle_in_the_closed_fist_and_clears_the_floor() -> void:
	var metrics: Dictionary = _grip_metrics(_built(), _transform(CARRY), _sword_vertices())
	assert_lt(metrics["angle"], GRIP_AXIS_DEG, "o eixo do cabo a menos de %d graus do eixo do punho" % int(GRIP_AXIS_DEG))
	assert_lt(metrics["center"], GRIP_CENTER_M, "a origem da espada (o ponto seguro) no centro do oco do punho")
	assert_gt(metrics["lowest"], SWORD_FLOOR_M, "a espada não entra no chão em idle, walk e jog")


## Controle negativo: a mesma conferência REPROVA a empunhadura da versão 1 (o cabo de través e a origem fora do oco, com a malha original da espada), então ela não passa vazia.
func test_the_grip_check_fails_with_the_version_1_grip() -> void:
	var original: PackedVector3Array = PackedVector3Array()
	for vertex: Vector3 in _sword_vertices():
		original.append(vertex - Vector3(0.0, SWORD_ORIGIN_SHIFT_M, 0.0))
	var metrics: Dictionary = _grip_metrics(_built(), _transform(GRIP_V1), original)
	assert_gt(metrics["angle"], 45.0, "o eixo do cabo da versão 1 fica longe do eixo do punho (graus): " + str(metrics["angle"]))
	assert_gt(metrics["center"], 4.0 * GRIP_CENTER_M, "a origem da versão 1 fica fora do oco (m): " + str(metrics["center"]))
	assert_lt(metrics["lowest"], 0.0, "a espada da versão 1 entra no chão (m): " + str(metrics["lowest"]))


## A convenção que o montador vai usar: filho de um BoneAttachment3D em hand_r com a matriz de 16 números (linhas) = a mesma pose que a conta direta.
func test_the_socket_convention_matches_a_bone_attachment_on_hand_r() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = "hand_r"
	skeleton.add_child(attachment)
	var holder: Node3D = Node3D.new()
	holder.transform = _transform(CARRY)
	attachment.add_child(holder)
	_pose(skeleton, _player(assembler), "idle", 0.0)
	await get_tree().process_frame
	var expected: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")) * _transform(CARRY)
	assert_almost_eq(holder.global_transform.origin, expected.origin, Vector3.ONE * 0.001, "a posição")
	assert_almost_eq(holder.global_transform.basis.y, expected.basis.y, Vector3.ONE * 0.001, "a direção do cabo")
	# Leitura direta dos 16 números, sem passar por _transform: a origem é a quarta coluna das três primeiras linhas e o eixo do cabo (o Y da malha) é a segunda.
	assert_almost_eq(holder.transform.origin, Vector3(CARRY[3], CARRY[7], CARRY[11]), Vector3.ONE * 0.00001, "a origem é a quarta coluna das linhas")
	assert_almost_eq(holder.transform.basis.y, Vector3(CARRY[1], CARRY[5], CARRY[9]), Vector3.ONE * 0.00001, "o eixo do cabo é a segunda coluna das linhas")
	# No idle a lâmina aponta para a frente do personagem (+Z) e um pouco para cima (medido em Blender nas peças: 0,07 / 0,31 / 0,95); uma leitura transposta daria outra direção.
	var blade: Vector3 = holder.global_transform.basis.y.normalized()
	assert_gt(blade.z, 0.9, "a lâmina aponta para a frente no idle: " + str(blade))
	assert_between(blade.y, 0.1, 0.5, "e um pouco para cima: " + str(blade))
	assert_between(blade.x, -0.2, 0.2, "sem desvio para o lado: " + str(blade))


## A leitura das 16 posições: três linhas de uma matriz 3x4 (rotação | origem) mais a de baixo (0 0 0 1), como a LWAE grava; conferida com um exemplo feito à mão (M·p + t).
func test_the_sixteen_numbers_are_read_as_rows_of_a_three_by_four_matrix() -> void:
	var example: Array = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 0.0, 0.0, 0.0, 1.0]
	# p = (1, 10, 100): linha 0 = 1 + 20 + 300 + 4 = 325; linha 1 = 5 + 60 + 700 + 8 = 773; linha 2 = 9 + 100 + 1100 + 12 = 1221.
	assert_almost_eq(_transform(example) * Vector3(1.0, 10.0, 100.0), Vector3(325.0, 773.0, 1221.0), Vector3.ONE * 0.001, "M·p + t, linha a linha")


func test_the_post_import_keeps_the_shadow_mesh_and_the_attribute_compression_when_the_importer_made_them() -> void:
	var root: Node3D = Node3D.new()
	var instance: MeshInstance3D = MeshInstance3D.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var gray: Color = Color(LINEAR_GRAY, LINEAR_GRAY, LINEAR_GRAY)
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([gray, gray, gray, gray])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	mesh.surface_set_material(0, StandardMaterial3D.new())
	var shadow: ArrayMesh = ArrayMesh.new()
	shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, 0)
	mesh.shadow_mesh = shadow
	instance.mesh = mesh
	root.add_child(instance)
	PostImport.call("_use_vertex_colors", root)
	var converted: ArrayMesh = instance.mesh as ArrayMesh
	assert_not_null(converted.shadow_mesh, "a malha de sombra segue")
	assert_ne(converted.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, 0, "a compressão de atributos segue")
	assert_almost_eq((converted.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0].r, gray.linear_to_srgb().r, COLOR_TOLERANCE, "e a cor continua convertida para sRGB")
	root.free()


## Os vértices da malha da espada (no referencial dela).
func _sword_vertices() -> PackedVector3Array:
	var sword: Node = CharacterSceneLoader.instantiate(BASE + "espada_larga.glb")
	var vertices: PackedVector3Array = CharacterSceneLoader.meshes_of(sword)[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	sword.free()
	return vertices


## Pior desvio do eixo do cabo em relação ao eixo do punho (graus), pior distância da origem da espada ao centro do oco (m) e ponto mais baixo da espada (m) em todos os quadros de idle, walk e jog, para um encaixe `socket` (malha da espada -> hand_r).
func _grip_metrics(assembler: CharacterAssembler, socket: Transform3D, vertices: PackedVector3Array) -> Dictionary:
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var player: AnimationPlayer = _player(assembler)
	var hand: int = skeleton.find_bone("hand_r")
	var worst_angle: float = 0.0
	var worst_center: float = 0.0
	var lowest: float = INF
	for key: String in CLIPS:
		for sample: int in SAMPLES:
			_pose(skeleton, player, key, player.get_animation(key).length * sample / SAMPLES)
			var fit: Dictionary = _fist_fit(skeleton)
			worst_angle = maxf(worst_angle, rad_to_deg(socket.basis.y.normalized().angle_to(fit["axis"])))
			worst_center = maxf(worst_center, socket.origin.distance_to(fit["center"]))
			var hand_world: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(hand)
			for vertex: Vector3 in vertices:
				lowest = minf(lowest, (hand_world * socket * vertex).y)
	return {"angle": worst_angle, "center": worst_center, "lowest": lowest}


## Altura do osso sobre a que ele tem no repouso, em que a sola está no chão (o mesmo cálculo do teste do montador).
func _lift(skeleton: Skeleton3D, bone_name: String) -> float:
	var bone: int = skeleton.find_bone(bone_name)
	return skeleton.get_bone_global_pose(bone).origin.y - skeleton.get_bone_global_rest(bone).origin.y


## Altura = do chão do montador (o pé do personagem) ao ponto mais alto das malhas montadas, no referencial do mundo (a escala do montador entra). A sola tem teste próprio.
func _height_of(assembler: CharacterAssembler) -> float:
	var high: float = -INF
	for mesh: MeshInstance3D in CharacterSceneLoader.meshes_of(assembler):
		high = maxf(high, (mesh.global_transform * mesh.mesh.get_aabb()).end.y)
	return high - assembler.global_position.y


## A malha montada cujo nome contém `fragment` (as peças vêm com o nome da malha da LWAE: lw_boots, lw_hair...).
func _mesh_named(assembler: CharacterAssembler, fragment: String) -> MeshInstance3D:
	for mesh: MeshInstance3D in CharacterSceneLoader.meshes_of(assembler):
		if String(mesh.name).to_lower().contains(fragment):
			return mesh
	return null


## Os vértices cujo maior peso é de um osso do pé (mesmo critério do teste do ferreiro).
func _foot_vertices(skin: Skin, arrays: Array) -> PackedInt32Array:
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var step: int = floori(bones.size() / float(count))
	var feet: PackedInt32Array = PackedInt32Array()
	for vertex: int in count:
		var heaviest: int = vertex * step
		for slot: int in range(vertex * step, (vertex + 1) * step):
			if weights[slot] > weights[heaviest]:
				heaviest = slot
		var bone_name: String = skin.get_bind_name(bones[heaviest])
		if bone_name.begins_with("foot_") or bone_name.begins_with("ball_"):
			feet.append(vertex)
	return feet


## A altura do mais baixo dos vértices `feet` na pose atual (pele calculada na CPU).
func _lowest(skeleton: Skeleton3D, skin: Skin, arrays: Array, feet: PackedInt32Array) -> float:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var step: int = floori(bones.size() / float(vertices.size()))
	var matrices: Array[Transform3D] = []
	for bind: int in skin.get_bind_count():
		matrices.append(skeleton.get_bone_global_pose(skeleton.find_bone(skin.get_bind_name(bind))) * skin.get_bind_pose(bind))
	var low: float = INF
	for vertex: int in feet:
		var height: float = 0.0
		for slot: int in range(vertex * step, (vertex + 1) * step):
			height += weights[slot] * (matrices[bones[slot]] * vertices[vertex]).y
		low = minf(low, height)
	return low


func _height_ok(assembler: CharacterAssembler) -> bool:
	return absf(_height_of(assembler) - HEIGHT_M) <= HEIGHT_TOLERANCE_M


## A matriz de 16 números (linhas) da LWAE como Transform3D: colunas da base = (m0,m4,m8), (m1,m5,m9), (m2,m6,m10); origem = (m3,m7,m11).
func _transform(m: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(m[0], m[4], m[8]), Vector3(m[1], m[5], m[9]), Vector3(m[2], m[6], m[10])), Vector3(m[3], m[7], m[11]))


## Centro e eixo do oco do punho no referencial de hand_r: cada dedo curvado (juntas 01, 02, 03) define um círculo; o eixo aponta para o lado de +Z.
func _fist_fit(skeleton: Skeleton3D) -> Dictionary:
	var inverse: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")).affine_inverse()
	var centers: Vector3 = Vector3.ZERO
	var normals: Vector3 = Vector3.ZERO
	var used: int = 0
	for finger: String in FINGERS:
		var p: Array[Vector3] = []
		for joint: int in [1, 2, 3]:
			p.append(inverse * skeleton.get_bone_global_pose(skeleton.find_bone("%s_0%d_r" % [finger, joint])).origin)
		var a: Vector3 = p[0] - p[2]
		var b: Vector3 = p[1] - p[2]
		var cross: Vector3 = a.cross(b)
		if cross.length_squared() < 1e-12:
			continue
		centers += p[2] + (a.length_squared() * b - b.length_squared() * a).cross(cross) / (2.0 * cross.length_squared())
		normals += (p[1] - p[0]).cross(p[2] - p[1]).normalized()
		used += 1
	var axis: Vector3 = normals.normalized()
	if axis.z < 0.0:
		axis = -axis
	return {"center": centers / used, "axis": axis}
