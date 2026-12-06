extends GutTest
## ART-14a: o encaixe de arma do CharacterAssembler (`attach_weapon`, `detach_weapon`, `has_weapon`) e o dado `WeaponAttach` (o arquivo `espada_larga.attach.json`), com os ativos REAIS da guerreira (as peças e a espada separada) e o catálogo real mais as linhas da guerreira feitas na memória, como em test_character_pieces_guerreira.gd (que prova a convenção das 16 posições; o catálogo público não muda). Sem janela. A pose do osso é fixada por `seek` com o animador em modo manual, então nenhum quadro a desfaz antes da conferência.

const BASE: String = "res://assets/characters/lwae/guerreira/"
const SWORD: String = BASE + "espada_larga.glb"
const ATTACH_FILE: String = BASE + "espada_larga.attach.json"
const BODY: String = "lwae_guerreira"
const OUTFIT: String = "guerreira"
const HAIR: String = "guerreira_cabelo"
const EYEBROW: String = "guerreira_sobrancelhas"
## As malhas das peças da guerreira (cabeça, cabelo, sobrancelha, tronco e braços, pernas e botas) e o que o montador tem no topo (esqueleto e animador).
const PIECE_MESHES: int = 6
const ASSEMBLER_CHILDREN: int = 2
const HAND: String = "hand_r"
const NODE_NAME: String = "WeaponAttachment"
## A empunhadura de porte, 16 números por linha (a mesma constante CARRY de test_character_pieces_guerreira.gd): o arquivo entregue tem de valê-la.
const CARRY: Array = [0.191846, -0.021585, 0.981188, -0.022741, 0.966675, 0.176837, -0.185118, 0.066642, -0.169515, 0.984003, 0.054792, 0.000587, 0.0, 0.0, 0.0, 1.0]
const NUMBER_TOLERANCE: float = 0.000001
const POSE_TOLERANCE: float = 0.0001
## Uma cena de raiz Control (não é 3D) que o teste põe só na memória, no cache de recursos, sob um caminho que nunca existe no disco.
const NOT_3D: String = "res://tests/unit/support/memory_only_not_3d.tscn"
## Uma cena 3D VÁLIDA que o teste serve só pela memória sob um caminho `user://` (nunca existe no disco): sem o guarda de `res://`, o montador a prenderia.
const MEMORY_3D: String = "user://memory_only_valid_weapon.tscn"
const IDENTITY_INTS: String = "1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
const SCALED: String = "2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 1"
const SHEARED: String = "1, 0.5, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
const MIRRORED: String = "-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
## Os dois lados da tolerância de 1e-3 da base: comprimento 1,01 e cisalhamento de 0,002 passam dela (recusa); 1,0002 e 0,0005 ficam dentro (aceita).
const LONG_COLUMN: String = "1.01, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
const SHEAR_OUT: String = "1, 0.002, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
const LONG_COLUMN_IN: String = "1.0002, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"
const SHEAR_IN: String = "1, 0.0005, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1"

var _catalog: CharacterCatalog
## As cenas servidas só pela memória neste teste (o PackedScene precisa viver enquanto o caminho vale; some no after_each).
var _served: Array[PackedScene] = []


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/presentation/character_catalog.json"))
	(data["bodies"] as Array).append({"id": BODY, "gender": "female", "head_scene": BASE + "head.glb"})
	(data["outfits"] as Array).append({"id": OUTFIT, "gender": "female", "parts": {"torso_arms": BASE + "torso_arms.glb", "legs": BASE + "legs.glb", "boots": BASE + "boots.glb", "extras": []}})
	(data["hair"] as Array).append({"id": HAIR, "gender": "female", "scene": BASE + "hair.glb"})
	(data["eyebrows"] as Array).append({"id": EYEBROW, "gender": "female", "scene": BASE + "eyebrow.glb"})
	var loaded: CharacterCatalog.LoadResult = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + guerreira")
	assert_true(loaded.result.ok, loaded.result.message)
	_catalog = loaded.catalog


func after_each() -> void:
	_served.clear()


## Serve pela memória uma cena de uma raiz só (a `root`, que o PackedScene copia e este helper libera) sob `path`.
func _serve(path: String, root: Node) -> void:
	var scene: PackedScene = PackedScene.new()
	assert_eq(scene.pack(root), OK)
	root.free()
	scene.take_over_path(path)
	assert_true(ResourceLoader.exists(path), "a cena está servida pela memória: " + path)
	_served.append(scene)


func _look(permille: int = 1000) -> CharacterAppearance:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = BODY
	look.outfit_id = OUTFIT
	look.hair_id = HAIR
	look.eyebrow_id = EYEBROW
	look.scale_permille = permille
	return look


## A guerreira montada e dentro da árvore (some sozinha ao fim do teste).
func _built(permille: int = 1000) -> CharacterAssembler:
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_true(assembler.build(_look(permille), _catalog), "montou a guerreira")
	return assembler


func _attach() -> WeaponAttach:
	var loaded: WeaponAttach.LoadResult = WeaponAttach.load_file(ATTACH_FILE)
	assert_true(loaded.result.ok, loaded.result.message)
	return loaded.attach


func _skeleton(assembler: CharacterAssembler) -> Skeleton3D:
	return CharacterSceneLoader.skeleton_of(assembler)


func _holder(assembler: CharacterAssembler) -> BoneAttachment3D:
	return _skeleton(assembler).get_node_or_null(NODE_NAME) as BoneAttachment3D


## A cena da arma (o filho do encaixe).
func _sword(assembler: CharacterAssembler) -> Node3D:
	return _holder(assembler).get_child(0) as Node3D


## Põe o personagem no instante `time` do clipe `key` com o animador em modo manual (nenhum quadro o move depois).
func _pose(assembler: CharacterAssembler, key: String, time: float) -> void:
	var player: AnimationPlayer = assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_skeleton(assembler).reset_bone_poses()
	player.play(key)
	player.seek(time, true)
	_skeleton(assembler).force_update_all_bone_transforms()


## A matriz de 16 números (linhas) como Transform3D: colunas da base = (m0,m4,m8), (m1,m5,m9), (m2,m6,m10); origem = (m3,m7,m11).
func _transform(m: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(m[0], m[4], m[8]), Vector3(m[1], m[5], m[9]), Vector3(m[2], m[6], m[10])), Vector3(m[3], m[7], m[11]))


## O caminho inverso, escrito à mão (sem passar pelo leitor): as 12 primeiras posições de um Transform3D.
func _first_twelve(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]


## Os 16 números de CARRY como texto de JSON, com os itens de `replace` (índice -> texto cru) trocados.
func _rows(replace: Dictionary = {}) -> String:
	var items: PackedStringArray = PackedStringArray()
	for index: int in CARRY.size():
		items.append(str(replace.get(index, str(CARRY[index]))))
	return ", ".join(items)


func _text(rows: String, version: String = "1", bone: String = "\"hand_r\"", extra: String = "") -> String:
	return "{\"version\": %s, \"bone\": %s, \"transform\": [%s]%s}" % [version, bone, rows, extra]


## O que o leitor tem de recusar: nome do caso -> [texto do arquivo, pedaço da mensagem].
func _refusals() -> Dictionary[String, Array]:
	return {
		"versão 2": [_text(_rows(), "2"), "'version'"],
		"versão em texto": [_text(_rows(), "\"1\""), "'version'"],
		"versão fracionária": [_text(_rows(), "1.5"), "'version'"],
		"osso vazio": [_text(_rows(), "1", "\"\""), "'bone'"],
		"osso que não é texto": [_text(_rows(), "1", "7"), "'bone'"],
		"15 números": [_text(_rows().rsplit(", ", true, 1)[0]), "esperados 16"],
		"17 números": [_text(_rows() + ", 0.0"), "esperados 16"],
		"item que é texto": [_text(_rows({3: "\"x\""})), "finito"],
		"última linha com 2 na posição 15": [_text(_rows({15: "2.0"})), "última linha"],
		"última linha com 0,5 na posição 12": [_text(_rows({12: "0.5"})), "última linha"],
		"base com escala": [_text(SCALED), "ortonormal"],
		"base cisalhada": [_text(SHEARED), "ortonormal"],
		"base espelhada (determinante -1)": [_text(MIRRORED), "espelha"],
		"chave extra (per_clip é da versão 2)": [_text(_rows(), "1", "\"hand_r\"", ", \"per_clip\": {}"), "'per_clip'"],
		"transform ausente": ["{\"version\": 1, \"bone\": \"hand_r\"}", "'transform'"],
		"transform que não é lista": ["{\"version\": 1, \"bone\": \"hand_r\", \"transform\": 5}", "'transform'"],
		"item verdadeiro (true)": [_text(_rows({3: "true"})), "o item 3"],
		"item nulo": [_text(_rows({3: "null"})), "o item 3"],
		"item que é lista": [_text(_rows({3: "[1]"})), "o item 3"],
		"origem finita mas fora do float de 32 bits (1e300)": [_text(_rows({3: "1e300"})), "o item 3"],
		"última linha com 0,5 na posição 13": [_text(_rows({13: "0.5"})), "última linha"],
		"última linha com 0,5 na posição 14": [_text(_rows({14: "0.5"})), "última linha"],
		"coluna com comprimento 1,01 (passa da tolerância)": [_text(LONG_COLUMN), "ortonormal"],
		"cisalhamento de 0,002 (passa da tolerância)": [_text(SHEAR_OUT), "ortonormal"],
		"versão verdadeira": [_text(_rows(), "true"), "'version'"],
		"versão ausente": ["{\"bone\": \"hand_r\", \"transform\": [%s]}" % _rows(), "'version'"],
		"osso ausente": ["{\"version\": 1, \"transform\": [%s]}" % _rows(), "'bone'"],
		"osso nulo": [_text(_rows(), "1", "null"), "'bone'"],
		"JSON inválido": ["{\"version\": 1,", "JSON inválido"],
		"raiz que não é objeto": ["[1, 2, 3]", "objeto"],
	}


func test_the_delivered_file_reads_and_holds_the_carry_numbers() -> void:
	var loaded: WeaponAttach.LoadResult = WeaponAttach.load_file(ATTACH_FILE)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_eq(loaded.attach.bone, &"hand_r", "o osso da mão direita")
	var written: Array = _first_twelve(loaded.attach.transform)
	for index: int in written.size():
		assert_almost_eq(written[index], CARRY[index], NUMBER_TOLERANCE, "a posição %d das 16" % index)
	assert_true(loaded.attach.transform.is_equal_approx(_transform(CARRY)), "a mesma transformação que a conta direta da guerreira")
	assert_almost_eq(loaded.attach.transform.basis.determinant(), 1.0, 0.001, "uma rotação, sem espelhar")


func test_valid_files_are_accepted_integers_included_and_a_missing_file_is_refused() -> void:
	var loaded: WeaponAttach.LoadResult = WeaponAttach.from_json(_text(_rows()))
	assert_true(loaded.result.ok, "a base de todos os casos de recusa é válida: " + loaded.result.message)
	assert_true(loaded.attach.transform.is_equal_approx(_transform(CARRY)))
	loaded = WeaponAttach.from_json(_text(IDENTITY_INTS))
	assert_true(loaded.result.ok, "números inteiros no JSON valem: " + loaded.result.message)
	assert_eq(loaded.attach.transform, Transform3D.IDENTITY)
	for within: String in [LONG_COLUMN_IN, SHEAR_IN]:
		loaded = WeaponAttach.from_json(_text(within))
		assert_true(loaded.result.ok, "dentro da tolerância de 1e-3: %s (%s)" % [within, loaded.result.message])
	loaded = WeaponAttach.load_file(BASE + "nao_existe.attach.json")
	assert_false(loaded.result.ok)
	assert_string_contains(loaded.result.message, "arquivo não encontrado")
	assert_string_contains(WeaponAttach.from_json("{", "meu_arquivo.attach.json").result.message, "meu_arquivo.attach.json")


func test_every_malformed_file_is_refused_with_a_message_and_an_empty_attach() -> void:
	var cases: Dictionary[String, Array] = _refusals()
	for label: String in cases:
		var loaded: WeaponAttach.LoadResult = WeaponAttach.from_json(cases[label][0])
		assert_false(loaded.result.ok, "recusa: " + label)
		assert_eq(loaded.result.code, WeaponAttach.CODE_INVALID, label)
		assert_string_contains(loaded.result.message, cases[label][1])
		assert_eq([loaded.attach.bone, loaded.attach.transform], [&"", Transform3D.IDENTITY], "o encaixe da falha é vazio: " + label)


## No JSON do Godot `0e999` vira NaN e `1e999` e `-1e999` viram infinito (o único caminho de um texto até um valor não finito, já que `NaN` e `Infinity` são erro de sintaxe). O motor avisa "Exponent too high" em cada um, e o GUT trata aviso do motor como falha se o teste não o declarar.
func test_non_finite_numbers_are_refused_with_the_position_of_the_item() -> void:
	var literals: Array[String] = ["0e999", "1e999", "-1e999"]
	for literal: String in literals:
		var loaded: WeaponAttach.LoadResult = WeaponAttach.from_json(_text(_rows({3: literal})))
		assert_false(loaded.result.ok, "recusa: " + literal)
		assert_string_contains(loaded.result.message, "o item 3 não é um número finito")
		assert_eq(loaded.attach.transform, Transform3D.IDENTITY, "o encaixe da falha é vazio: " + literal)
	assert_engine_error_count(literals.size(), "um aviso do motor por literal fora da faixa")


func test_attach_weapon_builds_the_documented_structure_and_swap_part_leaves_it_alone() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = _skeleton(assembler)
	var attach: WeaponAttach = _attach()
	assert_false(assembler.has_weapon())
	assert_true(assembler.attach_weapon(SWORD, attach), "prendeu a espada")
	assert_true(assembler.has_weapon())
	var holder: BoneAttachment3D = _holder(assembler)
	assert_not_null(holder, "o encaixe se chama WeaponAttachment e é filho do esqueleto")
	assert_same(holder.get_parent(), skeleton)
	assert_eq(holder.bone_name, HAND)
	assert_eq(holder.get_child_count(), 1, "só a cena da arma")
	assert_eq(_sword(assembler).transform, attach.transform, "a cena da arma leva a transformação do arquivo")
	assert_eq(CharacterSceneLoader.meshes_of(_sword(assembler)).size(), 1, "a espada é uma malha só")
	assert_null(CharacterSceneLoader.meshes_of(_sword(assembler))[0].skin, "rígida: sem pele")
	assert_eq([skeleton.get_child_count(), assembler.get_child_count()], [PIECE_MESHES + 1, ASSEMBLER_CHILDREN], "uma filha a mais no esqueleto e nada a mais no montador")
	assert_true(assembler.swap_part("boots", BASE + "boots.glb"), "trocar uma peça com a arma presa")
	assert_same(_holder(assembler), holder, "a troca de peça não mexe na arma")


## O mundo da espada = pose do osso da mão no mundo x a transformação do arquivo, no idle e no walk, na escala 1 e numa escala maior.
func test_the_sword_world_transform_follows_the_hand_bone_in_idle_and_walk() -> void:
	var hands: Array[Vector3] = []
	for permille: int in [1000, 1200]:
		var assembler: CharacterAssembler = _built(permille)
		var attach: WeaponAttach = _attach()
		assert_true(assembler.attach_weapon(SWORD, attach))
		var skeleton: Skeleton3D = _skeleton(assembler)
		for key: String in ["idle", "walk"]:
			for time: float in [0.0, 0.4]:
				_pose(assembler, key, time)
				await get_tree().process_frame
				var expected: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(HAND)) * attach.transform
				var actual: Transform3D = _sword(assembler).global_transform
				var label: String = "%s a %s s, escala %d" % [key, time, permille]
				assert_almost_eq(actual.origin, expected.origin, Vector3.ONE * POSE_TOLERANCE, "a origem: " + label)
				assert_almost_eq(actual.basis.x, expected.basis.x, Vector3.ONE * POSE_TOLERANCE, "o eixo x: " + label)
				assert_almost_eq(actual.basis.y, expected.basis.y, Vector3.ONE * POSE_TOLERANCE, "o eixo do cabo: " + label)
				assert_almost_eq(actual.basis.z, expected.basis.z, Vector3.ONE * POSE_TOLERANCE, "o eixo z: " + label)
				hands.append(expected.origin)
	assert_gt(hands[0].distance_to(hands[3]), 0.01, "a mão se mexe entre o idle e o walk: a conferência não passa por acaso")


func test_a_refused_attach_changes_nothing_and_keeps_the_weapon_already_held() -> void:
	var attach: WeaponAttach = _attach()
	var loose: CharacterAssembler = CharacterAssembler.new()
	assert_false(loose.attach_weapon(SWORD, attach), "sem personagem montado")
	assert_eq([loose.has_weapon(), loose.get_child_count()], [false, 0], "e nada fica")
	loose.free()
	var assembler: CharacterAssembler = _built()
	assert_true(assembler.attach_weapon(SWORD, attach))
	var holder: BoneAttachment3D = _holder(assembler)
	var sword: Node3D = _sword(assembler)
	var skeleton: Skeleton3D = _skeleton(assembler)
	var unknown_bone: WeaponAttach = WeaponAttach.new()
	unknown_bone.bone = &"osso_que_nao_existe"
	_serve(NOT_3D, Control.new())
	_serve(MEMORY_3D, Node3D.new())
	var probe: Node = CharacterSceneLoader.instantiate(MEMORY_3D)
	assert_true(probe is Node3D, "a cena da memória é 3D e carrega: só o caminho que não é res:// a faz falhar")
	if probe != null:
		probe.free()
	var cases: Dictionary[String, Array] = {
		"attach nulo": [SWORD, null],
		"cena inexistente": [BASE + "nao_existe.glb", attach],
		"caminho vazio": ["", attach],
		"caminho que não é res:// (cena 3D válida, só na memória)": [MEMORY_3D, attach],
		"cena que não é 3D": [NOT_3D, attach],
		"osso inexistente": [SWORD, unknown_bone],
		"osso vazio": [SWORD, WeaponAttach.new()],
	}
	var children: int = skeleton.get_child_count()
	for label: String in cases:
		assert_false(assembler.attach_weapon(cases[label][0], cases[label][1]), label)
		assert_true(assembler.has_weapon(), "a arma anterior continua: " + label)
		assert_same(_holder(assembler), holder, "o mesmo encaixe: " + label)
		assert_same(_sword(assembler), sword, "a mesma espada: " + label)
		assert_eq(skeleton.get_child_count(), children, "nada a mais nem a menos: " + label)


func test_attaching_again_replaces_the_weapon_with_a_single_encaixe_named_the_same() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = _skeleton(assembler)
	assert_true(assembler.attach_weapon(SWORD, _attach()))
	var first: BoneAttachment3D = _holder(assembler)
	var other: WeaponAttach = WeaponAttach.new()
	other.bone = &"hand_l"
	other.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0))
	assert_true(assembler.attach_weapon(SWORD, other), "prender de novo troca")
	assert_false(is_instance_valid(first), "a anterior foi liberada")
	var holder: BoneAttachment3D = _holder(assembler)
	assert_not_null(holder, "e o novo encaixe tem o mesmo nome, sem sufixo")
	assert_eq([holder.name, holder.bone_name, _sword(assembler).transform], [StringName(NODE_NAME), "hand_l", other.transform])
	assert_eq(skeleton.get_child_count(), PIECE_MESHES + 1, "continua uma arma só")
	assert_true(assembler.has_weapon())


func test_detach_weapon_removes_it_and_is_harmless_without_one() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = _skeleton(assembler)
	assembler.detach_weapon()
	assert_eq([assembler.has_weapon(), skeleton.get_child_count()], [false, PIECE_MESHES], "sem arma, nada acontece")
	assert_true(assembler.attach_weapon(SWORD, _attach()))
	var holder: BoneAttachment3D = _holder(assembler)
	assembler.detach_weapon()
	assert_false(is_instance_valid(holder), "o encaixe e a cena foram liberados")
	assert_eq([assembler.has_weapon(), skeleton.get_child_count(), assembler.get_child_count()], [false, PIECE_MESHES, ASSEMBLER_CHILDREN])
	assembler.detach_weapon()
	var empty: CharacterAssembler = CharacterAssembler.new()
	empty.detach_weapon()
	empty.free()
	assert_true(assembler.attach_weapon(SWORD, _attach()), "dá para prender de novo")


func test_build_and_clear_remove_the_weapon_and_every_path_leaves_no_orphan_nodes() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var attach: WeaponAttach = _attach()
	var loose: CharacterAssembler = CharacterAssembler.new()
	assert_true(loose.build(_look(), _catalog))
	assert_true(loose.attach_weapon(SWORD, attach))
	assert_true(loose.attach_weapon(SWORD, attach), "trocar a arma não deixa a anterior")
	_serve(NOT_3D, Control.new())
	_serve(MEMORY_3D, Node3D.new())
	assert_false(loose.attach_weapon(BASE + "nao_existe.glb", attach))
	assert_false(loose.attach_weapon(NOT_3D, attach), "cena que não é 3D: a instância é liberada")
	assert_false(loose.attach_weapon(MEMORY_3D, attach), "caminho que não é res://: nada é instanciado")
	assert_true(loose.build(_look(), _catalog), "remontar libera o anterior e a arma")
	assert_false(loose.has_weapon(), "o build tira a arma")
	assert_null(loose.find_child(NODE_NAME, true, false), "e o nó dela")
	assert_true(loose.attach_weapon(SWORD, attach))
	loose.clear()
	assert_eq([loose.has_weapon(), loose.get_child_count()], [false, 0], "clear() desmonta tudo, arma incluída")
	assert_false(loose.attach_weapon(SWORD, attach), "depois do clear() não há personagem")
	assert_true(loose.build(_look(), _catalog))
	assert_true(loose.attach_weapon(SWORD, attach))
	loose.free()
	assert_eq(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), orphans_before, "free() com a arma presa não deixa órfão")


func test_a_failed_build_keeps_the_character_and_the_weapon() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = _skeleton(assembler)
	assert_true(assembler.attach_weapon(SWORD, _attach()))
	var holder: BoneAttachment3D = _holder(assembler)
	assert_false(assembler.build(null, _catalog), "uma ficha nula não monta")
	assert_true(assembler.has_weapon(), "a arma continua")
	assert_same(_holder(assembler), holder, "o mesmo encaixe")
	assert_same(_skeleton(assembler), skeleton, "e o mesmo personagem")


## Não-regressão: sem arma o personagem montado é exatamente o de antes (mesmas filhas, mesmas malhas, mesmos clipes), e prender e tirar uma arma devolve o mesmo estado.
func test_without_a_weapon_the_assembled_character_is_exactly_as_before() -> void:
	var assembler: CharacterAssembler = _built()
	var skeleton: Skeleton3D = _skeleton(assembler)
	var player: AnimationPlayer = assembler.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clips: Array = Array(player.get_animation_list())
	clips.sort()
	var catalog_clips: Array = _catalog.animations().keys()
	catalog_clips.sort()
	assert_eq(clips, catalog_clips, "os clipes do catálogo, nem mais nem menos")
	assert_eq([skeleton.get_child_count(), assembler.get_child_count(), assembler.has_weapon()], [PIECE_MESHES, ASSEMBLER_CHILDREN, false])
	assert_eq(CharacterSceneLoader.meshes_of(assembler).size(), PIECE_MESHES)
	assert_null(skeleton.get_node_or_null(NODE_NAME), "nenhum encaixe sozinho")
	assert_true(assembler.attach_weapon(SWORD, _attach()))
	assembler.detach_weapon()
	assert_eq([skeleton.get_child_count(), assembler.get_child_count(), CharacterSceneLoader.meshes_of(assembler).size()], [PIECE_MESHES, ASSEMBLER_CHILDREN, PIECE_MESHES], "prender e tirar devolve o mesmo estado")
	assert_true(assembler.play("walk"), "a animação segue funcionando")
	assert_eq(assembler.current_clip(), "walk")
