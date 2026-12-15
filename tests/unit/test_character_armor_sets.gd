extends GutTest
## ART-15a: as cinco armaduras pesadas aprovadas por Arthur, mulher e homem, em peças no formato do CharacterAssembler (assets/characters/lwae/armaduras/).
## Obra própria gerada pela LWAE (fora do repositório). Nada daqui entra no catálogo público (a roupa sorteada dos NPCs não muda): o teste junta na memória as
## linhas de conjuntos.json ao catálogo real. Sem janela. Lança e escudo não foram publicados.
## ART-15c: a leve de bronze, aprovada em 14/12 (a do homem é peça própria). Sem elmo, ela leva cabelo.

const BASE: String = "res://assets/characters/lwae/armaduras/"
const CATALOG: String = "res://data/presentation/character_catalog.json"
const LIGHT: String = "bronze_leve"
const FAMILIES: Array[String] = ["bronze", "ferro", "aco", "osso", "cristal", "bronze_leve"]
const SEXES: Array[String] = ["mulher", "homem"]
const PIECES: Array[String] = ["torso_arms", "legs", "boots"]
const MAN_PIECES: Array[String] = ["head", "eyebrow", "beard", "hair"]
const BONES: int = 65
## O teto do pedido do jogo para o personagem inteiro (triângulos das peças vistas juntas, sem arma).
const TRIANGLES_CAP: int = 10000
## Teto próprio da pasta das armaduras, em bytes (hoje 13,7 MiB, contando os .import). O teto de 20 MiB de test_character_assets conta só os ativos da
## Quaternius e não muda. Este é o orçamento das armaduras, aceito por Arthur: 12 MiB em 14/12 para as cinco pesadas e 14 MiB em 15/12 para somar a leve
## de bronze (resposta "Sim, publicar" à pergunta "Publico a leve de bronze, subindo o teto das armaduras de 12 para 14 MiB?"). Não é o limite da
## biblioteca artística, e crescer além dele exige nova decisão.
const MAX_BYTES: int = 14 * 1024 * 1024
## Altura do conjunto montado, do chão do montador ao ponto mais alto (topo da crista, dos chifres ou do elmo), em m.
const HEIGHT_MIN_M: float = 1.70
const HEIGHT_MAX_M: float = 2.15
## Ossos dos pés rentes ao chão parado (m).
const FOOT_M: float = 0.12

var _catalog: CharacterCatalog


func before_all() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))  # Variant: fronteira com JSON
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE + "conjuntos.json"))  # Variant: fronteira com JSON
	for table: String in ["bodies", "outfits", "eyebrows", "beards", "hair"]:
		(data[table] as Array).append_array(rows[table] as Array)
	var loaded: CharacterCatalog.LoadResult = CharacterCatalog.from_json(JSON.stringify(data), "catálogo real + armaduras")
	assert_true(loaded.result.ok, loaded.result.message)
	_catalog = loaded.catalog


func _built(family: String, sex: String) -> CharacterAssembler:
	var look: CharacterAppearance = CharacterAppearance.new()
	look.body_id = "lwae_armadura_" + sex
	look.outfit_id = "armadura_%s_%s" % [family, sex]
	look.eyebrow_id = "armadura_sobrancelhas_" + sex
	if sex == "homem":
		look.beard_id = "armadura_barba_homem"
	if family == LIGHT:
		look.hair_id = "armadura_cabelo_" + sex
	var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
	assert_true(assembler.build(look, _catalog), "montou " + look.outfit_id)
	return assembler


func _paths() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for family: String in FAMILIES:
		for sex: String in SEXES:
			for piece: String in PIECES:
				out.append("%s%s_%s/%s.glb" % [BASE, family, sex, piece])
	for piece: String in MAN_PIECES:
		out.append("%shomem/%s.glb" % [BASE, piece])
	return out


func test_every_armor_piece_is_one_skinned_mesh_with_the_same_65_bones_one_surface_and_vertex_color() -> void:
	var names: PackedStringArray = PackedStringArray()
	for path: String in _paths():
		var scene: Node = CharacterSceneLoader.instantiate(path)
		assert_not_null(scene, path + ": a cena existe e importa")
		if scene == null:
			continue
		var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(scene)
		assert_eq(skeleton.get_bone_count(), BONES, path + ": 65 ossos")
		var bone_names: PackedStringArray = PackedStringArray()
		for bone: int in skeleton.get_bone_count():
			bone_names.append(skeleton.get_bone_name(bone))
		if names.is_empty():
			names = bone_names
		assert_eq(bone_names, names, path + ": os mesmos ossos, na mesma ordem")
		var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(scene)
		assert_eq(meshes.size(), 1, path + ": uma malha")
		assert_true(CharacterSceneLoader.fits(scene, skeleton), path + ": a pele liga por nome de osso")
		var mesh: ArrayMesh = meshes[0].mesh as ArrayMesh
		assert_eq(mesh.get_surface_count(), 1, path + ": uma superfície")
		assert_true((mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) != 0, path + ": cor de vértice")
		assert_eq(mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV, 0, path + ": sem UV")
		var material: BaseMaterial3D = meshes[0].get_active_material(0) as BaseMaterial3D
		assert_true(material.vertex_color_use_as_albedo and material.vertex_color_is_srgb, path + ": a cor vem dos vértices, em sRGB")
		assert_null(material.albedo_texture, path + ": sem textura")
		scene.free()


func test_the_assembler_builds_every_set_within_the_triangle_budget_and_on_the_floor() -> void:
	for family: String in FAMILIES:
		for sex: String in SEXES:
			var label: String = family + " " + sex
			var assembler: CharacterAssembler = _built(family, sex)
			var meshes: Array[MeshInstance3D] = CharacterSceneLoader.meshes_of(assembler)
			assert_eq(meshes.size(), (6 if sex == "homem" else 5) + (1 if family == LIGHT else 0), label + ": uma malha por peça")
			var triangles: int = 0
			var high: float = -INF
			for mesh: MeshInstance3D in meshes:
				triangles += floori((mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
				high = maxf(high, (mesh.global_transform * mesh.mesh.get_aabb()).end.y)
			assert_lt(triangles, TRIANGLES_CAP, label + ": dentro do orçamento do personagem inteiro")
			assert_between(high - assembler.global_position.y, HEIGHT_MIN_M, HEIGHT_MAX_M, label + ": altura")
			assert_true(assembler.play("idle"), label + ": o idle toca")
			var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
			skeleton.force_update_all_bone_transforms()
			for bone: String in ["foot_l", "foot_r"]:
				assert_lt(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin.y, FOOT_M, label + ": " + bone + " rente ao chão")


func test_swapping_one_armor_for_another_keeps_the_skeleton_and_the_animation() -> void:
	var assembler: CharacterAssembler = _built("bronze", "mulher")
	var skeleton: Skeleton3D = CharacterSceneLoader.skeleton_of(assembler)
	assert_true(assembler.play("walk"))
	for piece: String in PIECES:
		assert_true(assembler.swap_part(piece, "%sferro_mulher/%s.glb" % [BASE, piece]), "troca " + piece)
	assert_same(CharacterSceneLoader.skeleton_of(assembler), skeleton, "o esqueleto é o mesmo")
	assert_eq(assembler.current_clip(), "walk", "a animação segue")


## O bronze (o do v0.1) publica os contatos de chão das botas; o montador tem de aceitá-los antes do build.
func test_the_bronze_boots_publish_ground_contacts_the_assembler_accepts() -> void:
	for family: String in ["bronze", LIGHT]:
		for sex: String in SEXES:
			var assembler: CharacterAssembler = add_child_autofree(CharacterAssembler.new())
			assert_true(assembler.set_ground_contacts("%s%s_%s/boots.ground.json" % [BASE, family, sex]), family + " " + sex)


func test_the_armor_folder_stays_within_its_own_ceiling() -> void:
	var total: int = 0
	var folders: Array[String] = [BASE.trim_suffix("/")]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder + "/" + sub)
		for file: String in DirAccess.get_files_at(folder):
			total += FileAccess.open(folder + "/" + file, FileAccess.READ).get_length()
	assert_between(total, 1, MAX_BYTES, "tamanho da pasta das armaduras, em bytes")
