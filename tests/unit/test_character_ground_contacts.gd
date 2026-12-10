extends GutTest
## ART-14d: a trava de chão do personagem em peças, na guerreira REAL: o leitor `GroundContacts`, o arquivo gerado pela ferramenta, as recusas do montador e a sola da bota (pele na CPU) com e sem a trava.

const BASE: String = "res://assets/characters/lwae/guerreira/"
const GROUND: String = BASE + "boots.ground.json"
const SWORD: String = BASE + "espada_larga.glb"
const Generator = preload("res://tools/assets/measure_ground_contacts.gd")
## A faixa da sola em volta do chão, o quanto ela afunda sem a trava e a altura que prova a fase aérea do jog (m).
const RANGE_M: float = 0.01
const SINK_M: float = 0.015
const AIR_M: float = 0.05
const FILE_TOLERANCE: float = 0.0001
const RATE: float = 60.0
## Os clipes travados; nos de `PLANTED` os DOIS pés ficam no chão o clipe inteiro (no andar e no golpe um pé sai de propósito).
const LOCKED: PackedStringArray = ["idle", "walk", "talk", "interact", "pick_up", "sword_idle", "sword_attack"]
const PLANTED: PackedStringArray = ["idle", "talk", "interact", "pick_up", "sword_idle"]

var _catalog: CharacterCatalog
var _stance: ArmedStance
var _attach: WeaponAttach


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/presentation/character_catalog.json"))
	(data["bodies"] as Array).append({"id": "lwae_guerreira", "gender": "female", "head_scene": BASE + "head.glb"})
	(data["outfits"] as Array).append({"id": "guerreira", "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}})
	_catalog = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + guerreira").catalog
	_stance = ArmedStance.load_file("res://assets/characters/quaternius/animations/armed_states.json", "sword").stance
	_attach = WeaponAttach.load_file(BASE + "espada_larga.attach.json").attach
	assert_true(_catalog.is_ready() and _stance != null and _attach != null, "catálogo, receita e encaixe carregados")


func _look() -> CharacterAppearance:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = "lwae_guerreira"
	look.outfit_id = "guerreira"
	look.scale_permille = 1000
	return look


func _assembler() -> CharacterAssembler:
	return add_child_autofree(CharacterAssembler.new())


## Montada, com ou sem a trava, e com os clipes armados do driver.
func _armed(locked: bool) -> CharacterAssembler:
	var assembler: CharacterAssembler = _assembler()
	if locked:
		assert_true(assembler.set_ground_contacts(GROUND), "contatos aceitos")
	assert_true(assembler.build(_look(), _catalog), "montou")
	var driver: CharacterStateDriver = add_child_autofree(CharacterStateDriver.new())
	assert_true(driver.bind(assembler, _stance, SWORD, _attach), "bind")
	return assembler


func _same(a: Animation, b: Animation) -> bool:
	if a.length != b.length or a.loop_mode != b.loop_mode or a.get_track_count() != b.get_track_count():
		return false
	for track: int in a.get_track_count():
		if a.track_get_path(track) != b.track_get_path(track) or a.track_get_type(track) != b.track_get_type(track) or a.track_get_key_count(track) != b.track_get_key_count(track):
			return false
		for key: int in a.track_get_key_count(track):
			if a.track_get_key_time(track, key) != b.track_get_key_time(track, key) or a.track_get_key_value(track, key) != b.track_get_key_value(track, key):
				return false
	return true


## O clipe de hoje: o retarget sem `Options`.
func _plain(assembler: CharacterAssembler, key: String) -> Animation:
	return CharacterRetarget.library_for(CharacterSceneLoader.skeleton_of(assembler), _catalog.animations()).get_animation(key)


## Por amostra do clipe, a altura do vértice mais baixo de cada bota: {x = esquerda, y = direita}.
func _soles(assembler: CharacterAssembler, key: String) -> PackedVector2Array:
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	var player: AnimationPlayer = assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var boot: MeshInstance3D = assembler.find_child("lw_boots", true, false) as MeshInstance3D
	var arrays: Array = boot.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var step: int = floori(bones.size() / float(points.size()))
	var soles: PackedVector2Array = PackedVector2Array()
	var length: float = player.get_animation(key).length
	for sample: int in int(ceil(length * RATE)) + 1:
		skeleton.reset_bone_poses()
		player.play(key, 0.0)
		player.seek(minf(sample / RATE, length), true)
		var matrices: Array[Transform3D] = []
		for bind: int in boot.skin.get_bind_count():
			matrices.append(skeleton.get_bone_global_pose(skeleton.find_bone(boot.skin.get_bind_name(bind))) * boot.skin.get_bind_pose(bind))
		var low: Vector2 = Vector2(INF, INF)
		for vertex: int in points.size():
			var height: float = 0.0
			for slot: int in range(vertex * step, (vertex + 1) * step):
				height += weights[slot] * (matrices[bones[slot]] * points[vertex]).y
			if points[vertex].x > 0.0:
				low.x = minf(low.x, height)
			else:
				low.y = minf(low.y, height)
		soles.append(low)
	return soles


## O menor e o maior, entre as amostras, do ponto mais baixo das duas botas.
func _span(soles: PackedVector2Array) -> Vector2:
	var span: Vector2 = Vector2(INF, -INF)
	for low: Vector2 in soles:
		span = Vector2(minf(span.x, minf(low.x, low.y)), maxf(span.y, minf(low.x, low.y)))
	return span


func test_reader_refuses_bad_data() -> void:
	var good: Dictionary = {"version": 1, "ground_points": {"foot_l": [[0, 0.5, 0]]}}
	var loaded: GroundContacts.LoadResult = GroundContacts.from_json(JSON.stringify(good))
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.contacts.points["foot_l"], PackedVector3Array([Vector3(0, 0.5, 0)]))
	var many: Array = []
	many.resize(32)
	many.fill([0, 0, 0])
	assert_true(GroundContacts.from_json(JSON.stringify({"version": 1, "ground_points": {"foot_l": many, "foot_r": many}})).result.ok, "64 pontos no total passam")
	var bad: Array = [
		["JSON inválido", "{"], ["version", {"ground_points": good["ground_points"]}], ["version", {"version": 2, "ground_points": good["ground_points"]}],
		["extra", {"version": 1, "ground_points": good["ground_points"], "extra": 1}], ["ground_points", {"version": 1}], ["ground_points", {"version": 1, "ground_points": {}}],
		["osso fora", {"version": 1, "ground_points": {"pelvis": [[0, 0, 0]]}}], ["lista", {"version": 1, "ground_points": {"foot_l": []}}], ["lista", {"version": 1, "ground_points": {"foot_l": 3}}],
		["lista", {"version": 1, "ground_points": {"foot_l": [[0, 0]]}}], ["lista", {"version": 1, "ground_points": {"foot_l": [[0, "0", 0]]}}], ["lista", {"version": 1, "ground_points": {"foot_l": [[0, 1e39, 0]]}}],
		["pontos demais", {"version": 1, "ground_points": {"foot_l": many, "foot_r": many, "ball_l": [[0, 0, 0]]}}],
	]
	for row: Array in bad:
		var refused: GroundContacts.LoadResult = GroundContacts.from_json(row[1] if row[1] is String else JSON.stringify(row[1]))
		assert_false(refused.result.ok, str(row[1]))
		assert_string_contains(refused.result.message, row[0])
		assert_true(refused.contacts.points.is_empty(), "nada pela metade")
	assert_false(GroundContacts.load_file(BASE + "nao_existe.ground.json").result.ok)


func test_versioned_file_is_the_generator_output() -> void:
	var loaded: GroundContacts.LoadResult = GroundContacts.load_file(GROUND)
	assert_true(loaded.result.ok, loaded.result.message)
	var made: Dictionary[String, Array] = Generator.contacts_of(BASE + "boots.glb")
	assert_eq(loaded.contacts.points.keys(), made.keys())
	for bone: String in made:
		var points: PackedVector3Array = loaded.contacts.points.get(bone, PackedVector3Array())
		assert_eq(points.size(), made[bone].size(), bone)
		for index: int in mini(points.size(), made[bone].size()):
			var expected: Vector3 = Vector3(made[bone][index][0], made[bone][index][1], made[bone][index][2])
			assert_lt((points[index] - expected).abs()[(points[index] - expected).abs().max_axis_index()], FILE_TOLERANCE, "%s %d" % [bone, index])


func test_refused_contacts_warn_and_change_nothing() -> void:
	var assembler: CharacterAssembler = _assembler()
	assert_false(assembler.set_ground_contacts(BASE + "nao_existe.ground.json"))
	assert_push_warning("arquivo não encontrado")
	assert_false(assembler.set_ground_contacts(BASE + "espada_larga.attach.json"))
	assert_push_warning("campo desconhecido")
	assert_true(assembler.build(_look(), _catalog))
	assert_null(assembler.ground_options())
	var idle: Animation = assembler.clip_of("idle")
	assert_false(assembler.set_ground_contacts(GROUND))
	assert_push_warning("há um personagem montado")
	assert_push_warning_count(3)
	assert_null(assembler.ground_options())
	assert_same(assembler.clip_of("idle"), idle)
	assembler.clear()
	assert_true(assembler.set_ground_contacts(GROUND))
	assert_false(assembler.set_ground_contacts(BASE + "nao_existe.ground.json"))
	assert_true(assembler.build(_look(), _catalog))
	assert_not_null(assembler.ground_options(), "a recusa não apaga os contatos já aceitos")


func test_without_the_call_nothing_changes_and_contacts_serve_one_build() -> void:
	var assembler: CharacterAssembler = _assembler()
	assert_true(assembler.build(_look(), _catalog))
	for key: String in _catalog.animations():
		assert_true(_same(assembler.clip_of(key), _plain(assembler, key)), "sem a chamada, " + key + " é o de hoje")
	assembler.clear()
	assert_true(assembler.set_ground_contacts(GROUND))
	assert_true(assembler.build(_look(), _catalog))
	assert_false(_same(assembler.clip_of("idle"), _plain(assembler, "idle")), "com a chamada o idle muda")
	assert_true(assembler.build(_look(), _catalog))
	assert_null(assembler.ground_options())
	assert_true(_same(assembler.clip_of("idle"), _plain(assembler, "idle")), "o segundo build não reaproveita os contatos")
	assembler.clear()
	assert_true(assembler.set_ground_contacts(GROUND))
	assert_false(assembler.build(null, _catalog))
	assert_true(assembler.build(_look(), _catalog))
	assert_null(assembler.ground_options(), "um build que falha também os consome")
	assembler.clear()
	assert_true(assembler.set_ground_contacts(GROUND))
	assembler.clear()
	assert_true(assembler.build(_look(), _catalog))
	assert_null(assembler.ground_options(), "clear() esquece")


func test_add_clips_follows_the_build_unless_options_are_given() -> void:
	var assembler: CharacterAssembler = _assembler()
	assert_true(assembler.set_ground_contacts(GROUND))
	assert_true(assembler.build(_look(), _catalog))
	var options: CharacterRetarget.Options = assembler.ground_options()
	assert_true(options.ground_lock and not options.ground_floor_only and not options.ground_points.is_empty())
	options.ground_points.clear()
	assert_false(assembler.ground_options().ground_points.is_empty(), "cada chamada dá uma Options nova")
	var walk: Dictionary = _catalog.animations()["walk"]
	assert_true(assembler.add_clips({"locked": walk}))
	assert_true(_same(assembler.clip_of("locked"), assembler.clip_of("walk")), "sem options vale a trava do build")
	assert_true(assembler.add_clips({"free": walk}, CharacterRetarget.Options.new()))
	assert_true(_same(assembler.clip_of("free"), _plain(assembler, "walk")), "options explícitas têm prioridade")
	assembler.clear()
	assert_null(assembler.ground_options())


func test_without_the_lock_the_boots_sink() -> void:
	var assembler: CharacterAssembler = _armed(false)
	for key: String in LOCKED:
		var span: Vector2 = _span(_soles(assembler, key))
		gut.p("sem a trava %s: sola de %.4f a %.4f m" % [key, span.x, span.y])
		assert_lt(span.x, -SINK_M, key)


func test_with_the_lock_the_boots_stay_on_the_floor() -> void:
	var assembler: CharacterAssembler = _armed(true)
	for key: String in LOCKED:
		var soles: PackedVector2Array = _soles(assembler, key)
		var span: Vector2 = _span(soles)
		gut.p("com a trava %s: sola de %.4f a %.4f m" % [key, span.x, span.y])
		assert_between(span.x, -RANGE_M, RANGE_M, key + " (o mais baixo do clipe)")
		assert_between(span.y, -RANGE_M, RANGE_M, key + " (o mais alto do apoio)")
		if PLANTED.has(key):
			for low: Vector2 in soles:
				assert_true(absf(low.x) <= RANGE_M and absf(low.y) <= RANGE_M, "%s: os dois pés plantados %s" % [key, low])


## Sem a folga de `RANGE_M`: sem a trava a sola já fica dentro dela (o controle), então só o "nunca abaixo do chão" prova a trava de piso e as 60 amostras por segundo.
func test_the_jog_never_sinks_and_keeps_the_air_phase() -> void:
	var free: Vector2 = _span(_soles(_armed(false), "jog"))
	var span: Vector2 = _span(_soles(_armed(true), "jog"))
	gut.p("jog: sola de %.4f a %.4f m sem a trava e de %.4f a %.4f m com ela" % [free.x, free.y, span.x, span.y])
	assert_lt(free.x, 0.0, "controle: sem a trava a sola passa do chão")
	assert_gt(span.x, 0.0, "com a trava a sola nunca passa do chão")
	assert_gt(span.y, AIR_M)
