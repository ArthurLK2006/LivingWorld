extends GutTest
## ART-14c: a prova dos clipes armados na guerreira REAL com a espada REAL: a guarda e a lâmina não atravessam o corpo em nenhuma amostra de parado, andar, correr e atacar armados
## (o andar e o correr crus, com a mesma espada, atravessam: o controle negativo), e o pé de apoio dos clipes compostos anda na velocidade que a receita declara. Pele calculada na CPU.

const BASE: String = "res://assets/characters/lwae/guerreira/"
const SWORD: String = BASE + "espada_larga.glb"
const ATTACH: String = BASE + "espada_larga.attach.json"
const RECIPE: String = "res://assets/characters/quaternius/animations/armed_states.json"
## A guarda começa aqui acima do ponto seguro (m); abaixo é o cabo, dentro do punho.
const GUARD_Y_M: float = 0.12
const FEET: PackedStringArray = ["ball_l", "ball_r"]
## Amostras por segundo de clipe, na prova da lâmina e na do pé; no golpe a ponta salta mais de 1 m entre duas amostras a 60.
const RATE: float = 60.0
const ATTACK_RATE: float = 480.0
## Altura acima da mínima do ciclo em que o pé está apoiado (m) e a folga relativa da velocidade contra a receita.
const CONTACT_BAND_M: float = 0.015
const SPEED_TOLERANCE: float = 0.03

var _catalog: CharacterCatalog
var _stance: ArmedStance
var _attach: WeaponAttach


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/presentation/character_catalog.json"))
	(data["bodies"] as Array).append({"id": "lwae_guerreira", "gender": "female", "head_scene": BASE + "head.glb"})
	(data["outfits"] as Array).append({"id": "guerreira", "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}})
	(data["hair"] as Array).append({"id": "guerreira_cabelo", "gender": "female", "scene": BASE + "hair.glb"})
	(data["eyebrows"] as Array).append({"id": "guerreira_sobrancelhas", "gender": "female", "scene": BASE + "eyebrow.glb"})
	_catalog = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + guerreira").catalog
	_stance = ArmedStance.load_file(RECIPE, "sword").stance
	_attach = WeaponAttach.load_file(ATTACH).attach
	assert_true(_catalog != null and _stance != null and _attach != null, "catálogo, receita e encaixe carregados")


## A guerreira com os clipes armados preparados pelo driver (o caminho que o jogo vai usar); com `jumping`, o salto e (com `contacts`) a trava de chão.
func _armed(jumping: bool = false, contacts: bool = true) -> CharacterAssembler:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = "lwae_guerreira"
	look.outfit_id = "guerreira"
	look.hair_id = "guerreira_cabelo"
	look.eyebrow_id = "guerreira_sobrancelhas"
	look.scale_permille = 1000
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	if jumping and contacts:
		assembler.set_ground_contacts(BASE + "boots.ground.json")
	assert_true(assembler.build(look, _catalog), "montou")
	var driver: CharacterStateDriver = add_child_autofree(CharacterStateDriver.new())
	assert_true(driver.bind(assembler, _stance, SWORD, _attach, _stance.jump if jumping else null), "o driver preparou os clipes")
	return assembler


func _skeleton(assembler: CharacterAssembler) -> Skeleton3D:
	return CharacterSceneLoader.skeleton_of(assembler)


func _player(assembler: CharacterAssembler) -> AnimationPlayer:
	return assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


func _pose(assembler: CharacterAssembler, key: String, time: float) -> void:
	_skeleton(assembler).reset_bone_poses()
	_player(assembler).play(key, 0.0)
	_player(assembler).seek(time, true)
	_skeleton(assembler).force_update_all_bone_transforms()


## As arestas da guarda e da lâmina, no referencial da malha da arma.
func _blade_edges() -> Array[PackedVector3Array]:
	var sword: Node3D = add_child_autofree(CharacterSceneLoader.instantiate(SWORD))
	var seen: Dictionary[String, bool] = {}
	var edges: Array[PackedVector3Array] = []
	for mesh: MeshInstance3D in CharacterSceneLoader.meshes_of(sword):
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for corner: int in range(0, index.size(), 3):
				for side: int in 3:
					var a: Vector3 = mesh.transform * points[index[corner + side]]
					var b: Vector3 = mesh.transform * points[index[corner + (side + 1) % 3]]
					var mark: String = "%s|%s" % ([str(a), str(b)] if str(a) < str(b) else [str(b), str(a)])
					if a.y >= GUARD_Y_M and b.y >= GUARD_Y_M and not seen.has(mark):
						seen[mark] = true
						edges.append(PackedVector3Array([a, b]))
	return edges


## Se o osso é a mão da arma ou um dedo dela: o corpo que envolve o cabo de propósito.
func _is_of_the_weapon_hand(skeleton: Skeleton3D, bone: int) -> bool:
	var hand: int = skeleton.find_bone(_attach.bone)
	while bone >= 0 and bone != hand:
		bone = skeleton.get_bone_parent(bone)
	return bone == hand


## Os triângulos do corpo (3 pontos cada) na pose atual, no mundo, menos os que são SÓ da mão da arma (pelo osso de maior peso de cada vértice).
func _body_triangles(assembler: CharacterAssembler) -> PackedVector3Array:
	var skeleton: Skeleton3D = _skeleton(assembler)
	var triangles: PackedVector3Array = PackedVector3Array()
	for mesh: MeshInstance3D in CharacterSceneLoader.meshes_of(assembler):
		if mesh.skin == null:
			continue
		var matrices: Array[Transform3D] = []
		var hand_binds: Dictionary[int, bool] = {}
		for bind: int in mesh.skin.get_bind_count():
			var bone: int = skeleton.find_bone(mesh.skin.get_bind_name(bind))
			matrices.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
			if _is_of_the_weapon_hand(skeleton, bone):
				hand_binds[bind] = true
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var step: int = floori(bones.size() / float(points.size()))
			var posed: PackedVector3Array = PackedVector3Array()
			posed.resize(points.size())
			var in_hand: Array[bool] = []
			for vertex: int in points.size():
				var at: Vector3 = Vector3.ZERO
				var heaviest: int = vertex * step
				for slot: int in range(vertex * step, (vertex + 1) * step):
					if weights[slot] > 0.0:
						at += weights[slot] * (matrices[bones[slot]] * points[vertex])
					if weights[slot] > weights[heaviest]:
						heaviest = slot
				posed[vertex] = at
				in_hand.append(hand_binds.has(bones[heaviest]))
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for corner: int in range(0, indices.size(), 3):
				if not (in_hand[indices[corner]] and in_hand[indices[corner + 1]] and in_hand[indices[corner + 2]]):
					for side: int in 3:
						triangles.append(posed[indices[corner + side]])
	return triangles


## Alguma aresta da guarda ou da lâmina atravessa um triângulo do corpo (fora a mão da arma)?
func _crosses(assembler: CharacterAssembler, edges: Array[PackedVector3Array]) -> bool:
	var skeleton: Skeleton3D = _skeleton(assembler)
	var hand: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(_attach.bone)) * _attach.transform
	var blade: Array[PackedVector3Array] = []
	var box: AABB = AABB(hand * edges[0][0], Vector3.ZERO)
	for edge: PackedVector3Array in edges:
		var a: Vector3 = hand * edge[0]
		var b: Vector3 = hand * edge[1]
		box = box.expand(a).expand(b)
		blade.append(PackedVector3Array([a, b]))
	var body: PackedVector3Array = _body_triangles(assembler)
	for corner: int in range(0, body.size(), 3):
		var p: Vector3 = body[corner]
		var q: Vector3 = body[corner + 1]
		var r: Vector3 = body[corner + 2]
		if not box.intersects(AABB(p, Vector3.ZERO).expand(q).expand(r).grow(0.001)):
			continue
		for segment: PackedVector3Array in blade:
			if Geometry3D.segment_intersects_triangle(segment[0], segment[1], p, q, r) != null:
				return true
	return false


## Em quantos passos o ciclo (ou o golpe inteiro) é dividido.
func _samples(assembler: CharacterAssembler, key: String) -> int:
	return ceili(assembler.clip_of(key).length * (ATTACK_RATE if key == _stance.key_of(CharacterStateMachine.ATTACK) else RATE))


## Quantas amostras, do começo ao último instante do clipe, têm a arma atravessando o corpo.
func _crossings(assembler: CharacterAssembler, key: String, edges: Array[PackedVector3Array]) -> int:
	var samples: int = _samples(assembler, key)
	var count: int = 0
	for sample: int in samples + 1:
		_pose(assembler, key, assembler.clip_of(key).length * sample / samples)
		if _crosses(assembler, edges):
			count += 1
	return count


func test_the_blade_never_crosses_the_body_in_the_armed_clips_and_does_in_the_raw_ones() -> void:
	var assembler: CharacterAssembler = _armed()
	var edges: Array[PackedVector3Array] = _blade_edges()
	assert_gt(edges.size(), 20, "há arestas de guarda e lâmina para conferir")
	for suffix: String in ["idle", "walk", "jog", "attack"]:
		var key: String = _stance.key_of(suffix)
		assert_eq(_crossings(assembler, key, edges), 0, "%s: sem a lâmina no corpo" % key)
	for raw: String in ["walk", "jog"]:
		var hits: int = _crossings(assembler, raw, edges)
		gut.p("controle negativo %s cru: %d de %d amostras atravessam" % [raw, hits, _samples(assembler, raw) + 1])
		assert_gt(hits, 0, "%s cru atravessa (a prova enxerga)" % raw)


## Velocidade (m/s) em que o pé apoiado recua, mediana dos dois pés (a frente do personagem é +Z).
func _support_speed(assembler: CharacterAssembler, key: String) -> float:
	var skeleton: Skeleton3D = _skeleton(assembler)
	var samples: int = _samples(assembler, key)
	var speeds: Array[float] = []
	for foot: String in FEET:
		var bone: int = skeleton.find_bone(foot)
		var heights: Array[float] = []
		var depths: Array[float] = []
		for step: int in samples:
			_pose(assembler, key, step / RATE)
			var origin: Vector3 = skeleton.get_bone_global_pose(bone).origin
			heights.append(origin.y)
			depths.append(origin.z)
		var lowest: float = INF
		for height: float in heights:
			lowest = minf(lowest, height)
		for step: int in range(1, samples - 1):
			if heights[step] < lowest + CONTACT_BAND_M:
				speeds.append(-(depths[step + 1] - depths[step - 1]) * RATE / 2.0)
	assert_gt(speeds.size(), 4, "há quadros de apoio")
	speeds.sort()
	return speeds[floori(speeds.size() / 2.0)]


func test_the_support_foot_of_the_composed_clips_moves_at_the_speed_of_the_recipe() -> void:
	var assembler: CharacterAssembler = _armed()
	for base: String in _stance.compose:
		var composed: float = _support_speed(assembler, _stance.key_of(base))
		var plain: float = _support_speed(assembler, base)
		gut.p("%s: composto %.3f m/s, cru %.3f m/s, receita %.3f m/s" % [base, composed, plain, _stance.speeds[base]])
		assert_almost_eq(composed, plain, 0.001, "%s: travar o braço não mexe nas pernas" % base)
		assert_almost_eq(composed, _stance.speeds[base], _stance.speeds[base] * SPEED_TOLERANCE, "%s: a velocidade da receita" % base)


## O ponto mais baixo da sola (`points`: os contatos da bota) na pose atual.
func _sole_low(assembler: CharacterAssembler, points: Dictionary[String, PackedVector3Array]) -> float:
	var skeleton: Skeleton3D = _skeleton(assembler)
	var low: float = INF
	for bone: String in points:
		var pose: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
		for point: Vector3 in points[bone]:
			low = minf(low, (pose * point).y)
	return low


## O ponto mais baixo da guarda e da lâmina na pose atual.
func _blade_low(assembler: CharacterAssembler, edges: Array[PackedVector3Array]) -> float:
	var skeleton: Skeleton3D = _skeleton(assembler)
	var hand: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(_attach.bone)) * _attach.transform
	var low: float = INF
	for edge: PackedVector3Array in edges:
		low = minf(low, minf((hand * edge[0]).y, (hand * edge[1]).y))
	return low


## Os instantes amostrados de um clipe armado do salto (`jump_start` a partir de `start_s`, onde o jogo o começa).
func _jump_times(assembler: CharacterAssembler, suffix: String) -> PackedFloat64Array:
	var from: float = _stance.jump.start_s if suffix == "jump_start" else 0.0
	var span: float = assembler.clip_of(_stance.key_of(suffix)).length - from
	var samples: int = ceili(span * RATE)
	var times: PackedFloat64Array = PackedFloat64Array()
	for sample: int in samples + 1:
		times.append(from + span * sample / samples)
	return times


## ART-14e: nos três clipes armados do salto a sola não passa abaixo da origem (a base do corpo físico), os pés sobem no encolhimento e a lâmina não atravessa o corpo. Só na aterrissagem parada a ponta passa do chão, menos de 6 cm (medido 4,9 cm no fundo do agachamento; registrado na entrega).
func test_the_jump_clips_keep_the_soles_up_and_the_blade_out_of_the_body() -> void:
	var assembler: CharacterAssembler = _armed(true)
	var points: Dictionary[String, PackedVector3Array] = assembler.ground_options().ground_points
	var edges: Array[PackedVector3Array] = _blade_edges()
	for suffix: String in ["jump_start", "jump_air", "jump_land"]:
		var key: String = _stance.key_of(suffix)
		var sole: Vector2 = Vector2(INF, -INF)
		var blade: float = INF
		var crossed: int = 0
		for time: float in _jump_times(assembler, suffix):
			_pose(assembler, key, time)
			var low: float = _sole_low(assembler, points)
			sole = Vector2(minf(sole.x, low), maxf(sole.y, low))
			blade = minf(blade, _blade_low(assembler, edges))
			crossed += 1 if _crosses(assembler, edges) else 0
		gut.p("%s: sola de %.1f a %.1f cm, lâmina %.1f cm, atravessa %d vezes" % [key, sole.x * 100.0, sole.y * 100.0, blade * 100.0, crossed])
		assert_gt(sole.x, -0.002, "%s: a sola não passa abaixo da origem" % key)
		if suffix == "jump_start":
			assert_gt(sole.y, 0.25, "%s: o encolhimento no ar fica (a trava completa o apagaria)" % key)
		assert_eq(crossed, 0, "%s: sem a lâmina no corpo" % key)
		assert_gt(blade, -0.06 if suffix == "jump_land" else 0.5, "%s: a lâmina e o chão" % key)


## Sem contatos de bota (outro personagem), a trava de piso do salto mede os ossos do pé: a sola passa só alguns centímetros (medido até 3,7), como nos outros clipes sem trava, e não 20.
func test_without_boot_contacts_the_jump_still_stays_off_the_floor() -> void:
	var points: Dictionary[String, PackedVector3Array] = _armed(true).ground_options().ground_points
	var plain: CharacterAssembler = _armed(true, false)
	assert_null(plain.ground_options(), "sem contatos (premissa)")
	for suffix: String in ["jump_start", "jump_air", "jump_land"]:
		var low: float = INF
		for time: float in _jump_times(plain, suffix):
			_pose(plain, _stance.key_of(suffix), time)
			low = minf(low, _sole_low(plain, points))
		gut.p("%s sem contatos: sola %.1f cm" % [suffix, low * 100.0])
		assert_gt(low, -0.05, "%s: sem contatos a sola não afunda como no clipe cru" % suffix)
