@tool
extends EditorScenePostImport
## Pós-importação das figuras de malha inteira da LWAE (ART-13a; só apresentação e só no editor), ligada por arquivo em `import_script/path` do `.glb.import`; o GLB não é alterado.
## ESQUELETO: o `CharacterFigure` exige o `Skeleton3D` como filho DIRETO da raiz, e o arquivo da arte o traz dentro do nó `Armature`. Aqui o esqueleto sobe, com a malha, a `Skin` e os owners (sem eles os nós não são gravados na cena importada), e o `Armature` vazio sai.
## COR: a cor de vértice (`COLOR_0`, linear no arquivo) não liga sozinha. A malha é refeita com a cor em sRGB, a convenção do jogo (o `gl_compatibility` usa o sRGB direto; os outros renderizadores convertem de volta), e o material liga `vertex_color_use_as_albedo` e `vertex_color_is_srgb`. Os LODs que o importador gerou, os pesos, a malha de sombra e a compressão de atributos (quando o importador as gerou: nas malhas com esqueleto o Godot 4.7.2 não gera nenhuma das duas, medido também nas peças da Quaternius) são mantidos; as figuras da LWAE não têm blend shapes.
## ATENÇÃO: mudar SÓ este script não reimporta os GLB num `.godot` que já existe (medido em 06/12/2026: o `--import` não os toca). Depois de mudá-lo, mova para fora os `.godot/imported/*.glb-*` das peças da LWAE (ou rode a importação num clone novo, como o CI faz) e importe de novo; o teste das peças confere a cor de vértice já importada e reprova um cache velho.

## As bandeiras do formato da superfície que `add_surface_from_arrays` não deduz dos arrays (8 pesos por vértice e o formato dos canais CUSTOM).
const SURFACE_FLAGS: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


func _post_import(scene: Node) -> Object:
	_lift_skeleton(scene)
	_use_vertex_colors(scene)
	return scene


## Põe o `Skeleton3D` como filho direto da raiz e tira o nó que só o embrulhava. Outro arranjo (sem esqueleto único, o embrulho com mais filhos, ou malha com pele fora do esqueleto, cujo caminho até ele quebraria) fica como veio, e o `CharacterFigure` o recusa com o motivo.
static func _lift_skeleton(root: Node) -> void:
	var skeletons: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() != 1:
		return
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	var holder: Node3D = skeleton.get_parent() as Node3D
	if holder == null or holder == root or holder.get_parent() != root or holder.get_child_count() != 1:
		return
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null and not skeleton.is_ancestor_of(node):
			return
	var owned: Array[Node] = [skeleton]
	owned.append_array(skeleton.find_children("*", "", true, true))
	for node: Node in owned:
		node.owner = null
	skeleton.transform = holder.transform * skeleton.transform
	holder.remove_child(skeleton)
	root.remove_child(holder)
	holder.free()
	root.add_child(skeleton)
	for node: Node in owned:
		node.owner = root


static func _use_vertex_colors(root: Node) -> void:
	var converted: Dictionary[ArrayMesh, ArrayMesh] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		var mesh: ArrayMesh = instance.mesh as ArrayMesh
		if mesh == null:
			continue
		var colored: PackedInt32Array = PackedInt32Array()
		for surface: int in mesh.get_surface_count():
			if (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				colored.append(surface)
		if colored.is_empty():
			continue
		for surface: int in colored:
			var material: BaseMaterial3D = instance.get_active_material(surface) as BaseMaterial3D
			if material == null:
				push_warning("lw_post_import: a superfície %d de '%s' tem cor de vértice e não usa BaseMaterial3D; a cor não foi ligada" % [surface, instance.name])
				continue
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
		if not converted.has(mesh):
			converted[mesh] = _in_srgb(mesh)
		instance.mesh = converted[mesh]


## Uma cópia da malha com a cor de vértice convertida de linear para sRGB (não há como trocar só a cor: a superfície é refeita).
static func _in_srgb(source: ArrayMesh) -> ArrayMesh:
	var result: ArrayMesh = ArrayMesh.new()
	result.resource_name = source.resource_name
	result.shadow_mesh = source.shadow_mesh
	var levels: ImporterMesh = ImporterMesh.from_mesh(source)
	for surface: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(surface)
		var format: int = source.surface_get_format(surface)
		if (format & Mesh.ARRAY_FORMAT_COLOR) != 0:
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for index: int in colors.size():
				colors[index] = colors[index].linear_to_srgb()
			arrays[Mesh.ARRAY_COLOR] = colors
		var lods: Dictionary = {}
		for level: int in levels.get_surface_lod_count(surface):
			lods[levels.get_surface_lod_size(surface, level)] = levels.get_surface_lod_indices(surface, level)
		result.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays, [], lods, format & (SURFACE_FLAGS | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
		result.surface_set_material(surface, source.surface_get_material(surface))
		result.surface_set_name(surface, source.surface_get_name(surface))
	return result
