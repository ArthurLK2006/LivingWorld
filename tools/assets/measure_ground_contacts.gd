extends SceneTree
## Mede os contatos de chão de uma bota com pele e grava o `<bota>.ground.json` lido pelo `GroundContacts` (ART-14d). Determinístico: só a malha e a `Skin` do arquivo entram na conta.
## Uso: "$GODOT_BIN" --headless --path . -s tools/assets/measure_ground_contacts.gd [-- <bota.glb res://> <saída res://>]   (sem argumentos: as botas da guerreira)
## O QUE FAZ: pega os vértices cujo maior peso é de um osso de `CharacterRetarget.GROUND_BONES` e que estão na faixa da sola (até `BAND_M` acima do mais baixo deles); por osso, guarda o extremo em cada direção de `DIRECTIONS` (para baixo e as oito horizontais inclinadas para baixo), sem repetir, no espaço local do osso (bind pose da `Skin` x vértice), com 5 casas. A escolha é feita em coordenadas inteiras (passo `QUANTUM_M`), com empate pela ordem das coordenadas, para não depender de arredondamento da máquina.

const DEFAULT_BOOTS: String = "res://assets/characters/lwae/guerreira/boots.glb"
const DEFAULT_OUTPUT: String = "res://assets/characters/lwae/guerreira/boots.ground.json"
const BAND_M: float = 0.02
const QUANTUM_M: float = 0.0001
const ROUND_M: float = 0.00001
## Nove direções: no máximo 54 pontos nos seis ossos de chão, abaixo do teto de `GroundContacts.MAX_POINTS`.
const DIRECTIONS: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(1, -1, 0), Vector3i(1, -1, 1), Vector3i(0, -1, 1), Vector3i(-1, -1, 1), Vector3i(-1, -1, 0), Vector3i(-1, -1, -1), Vector3i(0, -1, -1), Vector3i(1, -1, -1)]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var boots: String = args[0] if args.size() > 0 else DEFAULT_BOOTS
	var output: String = args[1] if args.size() > 1 else DEFAULT_OUTPUT
	var found: Dictionary[String, Array] = contacts_of(boots)
	var file: FileAccess = FileAccess.open(output, FileAccess.WRITE) if not found.is_empty() else null
	if file == null:
		printerr("measure_ground_contacts: sem contatos em %s ou sem escrita em %s" % [boots, output])
		quit(1)
		return
	file.store_string(json_of(found))
	file.close()
	for bone: String in found:
		print("%s: %d pontos" % [bone, found[bone].size()])
	print("gravado ", output)
	quit()


## Osso -> lista de pontos [x, y, z] (na ordem de `GROUND_BONES` e de `DIRECTIONS`); vazio se a cena não carrega ou não tem sola.
static func contacts_of(scene_path: String) -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	var scene: Node = CharacterSceneLoader.instantiate(scene_path)
	if scene == null:
		return found
	var sole: Dictionary[String, Dictionary] = _skinned_vertices(scene)
	scene.free()
	var lowest: int = 0
	var is_first: bool = true
	for bone: String in sole:
		for key: Vector3i in sole[bone]:
			lowest = key.y if is_first else mini(lowest, key.y)
			is_first = false
	var limit: int = lowest + roundi(BAND_M / QUANTUM_M)
	for bone: String in CharacterRetarget.GROUND_BONES:
		var points: Array = []
		for direction: Vector3i in DIRECTIONS:
			var point: Array = _extreme(sole.get(bone, {}), direction, limit)
			if not point.is_empty() and not points.has(point):
				points.append(point)
		if not points.is_empty():
			found[bone] = points
	return found


## O texto do arquivo, um osso por linha.
static func json_of(found: Dictionary[String, Array]) -> String:
	var rows: PackedStringArray = PackedStringArray()
	for bone: String in found:
		rows.append("\t\t\"%s\": %s" % [bone, JSON.stringify(found[bone])])
	return "{\n\t\"version\": %d,\n\t\"ground_points\": {\n%s\n\t}\n}\n" % [GroundContacts.SUPPORTED_VERSION, ",\n".join(rows)]


## Osso de chão -> {posição quantizada na malha: ponto no espaço local do osso} dos vértices cujo maior peso é dele.
static func _skinned_vertices(scene: Node) -> Dictionary[String, Dictionary]:
	var sole: Dictionary[String, Dictionary] = {}
	for mesh: MeshInstance3D in CharacterSceneLoader.meshes_of(scene):
		if mesh.skin == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var step: int = floori(bones.size() / float(points.size()))
			for vertex: int in points.size():
				var strongest: int = vertex * step
				for slot: int in range(vertex * step, (vertex + 1) * step):
					if weights[slot] > weights[strongest]:
						strongest = slot
				var bone: String = String(mesh.skin.get_bind_name(bones[strongest]))
				if not CharacterRetarget.GROUND_BONES.has(bone):
					continue
				if not sole.has(bone):
					sole[bone] = {}
				var key: Vector3i = Vector3i((points[vertex] / QUANTUM_M).round())
				sole[bone][key] = mesh.skin.get_bind_pose(bones[strongest]) * points[vertex]
	return sole


## O ponto [x, y, z] do vértice da faixa da sola mais distante na direção; vazio se não há nenhum na faixa.
static func _extreme(vertices: Dictionary, direction: Vector3i, limit: int) -> Array:
	var best: Vector3i = Vector3i.ZERO
	var best_score: int = 0
	var is_found: bool = false
	for key: Vector3i in vertices:
		if key.y > limit:
			continue
		var score: int = key.x * direction.x + key.y * direction.y + key.z * direction.z
		if not is_found or score > best_score or (score == best_score and key < best):
			best = key
			best_score = score
			is_found = true
	if not is_found:
		return []
	var local: Vector3 = vertices[best]
	return [snappedf(local.x, ROUND_M), snappedf(local.y, ROUND_M), snappedf(local.z, ROUND_M)]
