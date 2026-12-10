class_name ClipCompose
extends RefCounted
## Composição de clipes JÁ retargetados (ART-14c-1; só apresentação, sem Node): `hold_bones` trava ossos de um clipe na pose de outro, por exemplo a cadeia do braço da arma no andar e no correr (contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md). Nenhuma entrada é alterada.


## Uma CÓPIA de `base` em que a trilha de rotação de cada osso de `bones` ("Skeleton3D:<osso>", o caminho dos clipes do `CharacterRetarget`) vira CONSTANTE: duas chaves, em 0 e no fim do clipe, ambas com a rotação que `pose` tem em `at_time` (limitado a [0, comprimento de `pose`]). Todas as outras trilhas, o comprimento e o modo de repetição ficam como em `base`; `base` e `pose` nunca mudam. Nulo, sem exceção, se `base` ou `pose` é nulo, `bones` está vazio, `at_time` não é finito ou falta a trilha de rotação de algum osso em `base` ou em `pose` (ou a de `pose` não tem chaves).
static func hold_bones(base: Animation, pose: Animation, bones: PackedStringArray, at_time: float) -> Animation:
	if base == null or pose == null or bones.is_empty() or not is_finite(at_time):
		return null
	var time: float = clampf(at_time, 0.0, pose.length)
	var held: Dictionary[int, Quaternion] = {}
	for bone: String in bones:
		var path: NodePath = NodePath("%s:%s" % [CharacterRetarget.SKELETON_NODE, bone])
		var in_base: int = base.find_track(path, Animation.TYPE_ROTATION_3D)
		var in_pose: int = pose.find_track(path, Animation.TYPE_ROTATION_3D)
		if in_base < 0 or in_pose < 0 or pose.track_get_key_count(in_pose) == 0:
			return null
		held[in_base] = pose.rotation_track_interpolate(in_pose, time)
	var out: Animation = base.duplicate() as Animation
	for track: int in held:
		while out.track_get_key_count(track) > 0:
			out.track_remove_key(track, out.track_get_key_count(track) - 1)
		out.rotation_track_insert_key(track, 0.0, held[track])
		out.rotation_track_insert_key(track, out.length, held[track])
	return out
