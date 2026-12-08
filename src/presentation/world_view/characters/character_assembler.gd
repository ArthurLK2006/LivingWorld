class_name CharacterAssembler
extends Node3D
## Monta UM personagem animado a partir de uma ficha de aparência e do catálogo (ART-12, entrega 4a; só apresentação): um Skeleton3D compartilhado e uma MeshInstance3D por malha de cada peça (cabeça do corpo com olhos, roupa, cabelo, barba opcional, sobrancelha), todas ligadas ao MESMO esqueleto, cada uma com a própria pele (que liga por NOME de osso). Monta QUALQUER conjunto de peças que compartilhe o esqueleto do catálogo: o visual vem só dos caminhos do catálogo e da ficha. Origem NOS PÉS; `scale_permille` vira escala uniforme. Falha (peça ou animação ausente, ficha vazia) devolve falso, sem exceção e sem log, e não deixa nada pela metade. A paleta (4b) não é daqui: o `CharacterPainter` pinta as malhas montadas e deixa uma chamada em `set_paint`, que o montador repete a cada peça montada ou trocada depois. Sem normais planas nem LOD (entregas seguintes). Depois da montagem, `attach_weapon` prende UMA arma rígida (cena separada, sem esqueleto) a um osso do esqueleto (ART-14a, só aditivo: nada do que já existe muda; contrato do encaixe: docs/arte/CONTRATO_ATTACH_WEAPON.md). Contrato: docs/modules/presentation.md.
## Clipes (ART-14c-1, só aditivo): `add_clips` e `add_clip` juntam à biblioteca clipes de OUTROS arquivos (retargetados como no `build`) ou já prontos (compostos pelo `ClipCompose`), `has_clip` e `clip_of` os consultam, e `play` (com mistura e velocidade) e `pose` (instante fixo, velocidade 0) os tocam. Contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md.
## Trava de chão (ART-14d, só aditivo): `set_ground_contacts` antes do `build` trava os pés no plano do próprio personagem (idle, walk, talk, interact e pick_up com a trava completa; jog só de piso); sem a chamada nada muda. `add_clips` sem `options` e o driver armado (`ground_options`) usam a mesma trava. `swap_part` não refaz clipes: trocar a bota exige `clear()`, `set_ground_contacts` e `build`.
## O esqueleto vem da PRIMEIRA peça do plano (o tronco da roupa), não da cabeça: a cabeça-base masculina da Quaternius tem braços e pernas ligeiramente diferentes (até 3,4 cm e 13° nos polegares, medido nos ativos), mas os ossos da cabeça e do pescoço são iguais, então ela se encaixa no esqueleto das roupas.

const SLOT_TORSO: String = "torso_arms"
const SLOT_LEGS: String = "legs"
const SLOT_BOOTS: String = "boots"
const SLOT_HEAD: String = "head"
const SLOT_HAIR: String = "hair"
const SLOT_BEARD: String = "beard"
const SLOT_EYEBROW: String = "eyebrow"
## Cada peça extra da roupa ocupa um encaixe "extra_<posição na lista do catálogo>".
const SLOT_EXTRA_PREFIX: String = "extra_"
const PERMILLE: float = 1000.0
## O nome do nó do encaixe da arma (filho do esqueleto) e o único prefixo de caminho aceito para a cena dela (AGENTS 4.16: nada de cena de pasta do usuário).
const WEAPON_NODE: String = "WeaponAttachment"
const RES_PREFIX: String = "res://"
## Os clipes do catálogo que a trava de chão (ART-14d) mantém no chão; os de `FLOOR_ONLY_CLIPS` só não afundam (a fase aérea fica) e os demais saem sem trava.
const LOCKED_CLIPS: PackedStringArray = ["idle", "walk", "talk", "interact", "pick_up"]
const FLOOR_ONLY_CLIPS: PackedStringArray = ["jog"]

var _skeleton: Skeleton3D = null
var _player: AnimationPlayer = null
var _slots: Dictionary[String, Array] = {}
## A pintura da ficha (recebe as malhas recém-montadas); vazia = o visual original das peças. Dura até o próximo `clear()` ou montagem.
var _paint: Callable = Callable()
## O encaixe da arma presa (filho do esqueleto, com a cena da arma dentro); null = sem arma. Some com o `clear()`.
var _weapon: BoneAttachment3D = null
## A velocidade passada ao último `_player.play` (0 enquanto um clipe é segurado por `pose`).
var _rate: float = 0.0
## Os contatos de chão à espera do PRÓXIMO `build` e os do personagem montado; null = sem trava.
var _next_ground: GroundContacts = null
var _ground: GroundContacts = null


## Guarda os contatos de chão do arquivo (`GroundContacts`) para o PRÓXIMO `build`, que os consome mesmo se falhar. Falso, com um aviso que diz o motivo e sem mudar nada, se já há personagem montado ou o arquivo falta ou é inválido.
func set_ground_contacts(path: String) -> bool:
	var loaded: GroundContacts.LoadResult = GroundContacts.load_file(path) if _player == null else null
	if loaded == null or not loaded.result.ok:
		var reason: String = "há um personagem montado (chame antes do build; clear() o desmonta)" if loaded == null else loaded.result.message
		push_warning("CharacterAssembler.set_ground_contacts recusou %s: %s" % [path, reason])
		return false
	_next_ground = loaded.contacts
	return true


## Uma `Options` NOVA com a trava completa e os contatos do personagem montado; null se ele foi montado sem contatos.
func ground_options() -> CharacterRetarget.Options:
	return _ground.options() if _ground != null else null


## Monta o personagem sob este nó. O conteúdo anterior só é trocado se TUDO der certo.
func build(appearance: CharacterAppearance, catalog: CharacterCatalog) -> bool:
	var ground: GroundContacts = _next_ground
	_next_ground = null
	var plan: Dictionary[String, String] = _plan(appearance, catalog)
	var scenes: Dictionary[String, Node] = _instantiate_all(plan)
	if scenes.is_empty():
		return false
	var donor: Skeleton3D = CharacterSceneLoader.skeleton_of(scenes[plan.keys()[0]])
	var library: AnimationLibrary = _library_of(donor, catalog.animations(), ground) if donor != null else null
	if library == null or donor.get_bone_count() != catalog.skeleton_bones or not _all_fit(scenes, donor):
		_free_all(scenes)
		return false
	clear()
	_ground = ground
	_skeleton = donor
	for slot: String in scenes:
		_mount(slot, CharacterSceneLoader.meshes_of(scenes[slot]))
	donor.get_parent().remove_child(donor)
	donor.owner = null
	donor.name = CharacterRetarget.SKELETON_NODE
	add_child(donor)
	_free_all(scenes)
	_player = AnimationPlayer.new()
	add_child(_player)
	_player.add_animation_library("", library)
	var permille: int = appearance.scale_permille if appearance.scale_permille > 0 else CharacterAppearance.NEUTRAL_SCALE_PERMILLE
	scale = Vector3.ONE * (float(permille) / PERMILLE)
	return true


## Troca a peça de um encaixe sem recriar o esqueleto nem mexer na animação; caminho vazio tira a peça. Peça que não existe ou não serve ao esqueleto devolve falso e deixa a atual no lugar.
func swap_part(slot: String, scene_path: String) -> bool:
	if _skeleton == null:
		return false
	if scene_path.is_empty():
		_free_slot(slot)
		return true
	var scene: Node = CharacterSceneLoader.instantiate(scene_path)
	if scene == null:
		return false
	var fits: bool = CharacterSceneLoader.fits(scene, _skeleton)
	if fits:
		_free_slot(slot)
		_mount(slot, CharacterSceneLoader.meshes_of(scene))
	scene.free()
	return fits


## Toca o clipe de chave `clip` do catálogo ("idle", "walk", ...) em laço. `blend` = a mistura com o clipe anterior em segundos (-1 = o padrão do AnimationPlayer) e `speed` = a escala de reprodução; só com `clip` o resultado é o de sempre. Pedir de novo o clipe que já toca na MESMA velocidade não faz nada (o `AnimationPlayer` cortaria a mistura em andamento: medido no Godot 4.7.2), então quem dirige o personagem pode pedi-lo a cada quadro; com outra velocidade, o clipe segue de onde está na nova, mas uma mistura em andamento é cortada: quem muda a velocidade espera a mistura acabar. Falso se não há personagem montado, a chave não existe ou `blend` ou `speed` não é número finito.
func play(clip: String, blend: float = -1.0, speed: float = 1.0) -> bool:
	if _player == null or not _player.has_animation(clip) or not is_finite(blend) or not is_finite(speed):
		return false
	if speed == _rate and _player.is_playing() and _player.assigned_animation == clip:
		return true
	_player.play(clip, _blend_for(clip, blend), speed)
	_rate = speed
	return true


## Segura o clipe `clip` no instante `time` (segundos, limitado a [0, comprimento]) com velocidade 0 e aplica o quadro na hora, para os clipes que o ESTADO do combate dirige quadro a quadro: chamar de novo com o mesmo clipe segurado só reposiciona (sem reiniciar nem cortar a mistura em andamento; o `blend` das chamadas seguintes é ignorado). Passar o MESMO clipe de `play` para `pose`, ou o contrário, no meio da mistura a corta. Se o clipe muda e `blend` > 0, a mistura vinda do anterior termina normalmente: a velocidade 0 é a do `play` (medido no Godot 4.7.2: `speed_scale` = 0 congelaria a mistura, `custom_speed` = 0 não). Num clipe sem laço, no instante final o animador PARA (`is_playing()` fica falso), a pose segue aplicada, outro `pose` do mesmo clipe a reposiciona e o `play` seguinte mistura a partir dela (medido). Falso, sem exceção e sem mudar nada, se não há personagem montado, o clipe não existe ou `time` ou `blend` não é número finito.
func pose(clip: String, time: float, blend: float = -1.0) -> bool:
	if _player == null or not _player.has_animation(clip) or not is_finite(time) or not is_finite(blend):
		return false
	if _rate != 0.0 or _player.assigned_animation != clip:
		_player.play(clip, _blend_for(clip, blend), 0.0)
		_rate = 0.0
	_player.seek(clampf(time, 0.0, _player.get_animation(clip).length), true)
	return true


## Retargeta clipes de OUTROS arquivos para o esqueleto montado, com o mesmo `CharacterRetarget` do `build`, e os junta à biblioteca (ART-14c-1). Sem `options`, um personagem montado com contatos de chão recebe os clipes com a trava completa (`ground_options`); para outro modo (corrida com fase aérea, ou sem trava), passe as `options`, que têm prioridade. `clips` = {chave: {"path": cena `res://`, "name": animação, "loop": bool opcional}}, o formato de `CharacterCatalog.animations()` mais `loop`: `true` liga `Animation.LOOP_LINEAR` no clipe retargetado, `false` liga `LOOP_NONE` e ausente deixa o modo da fonte. `options` vale como em `CharacterRetarget.library_for` (com `bind_pose`, a chave de `options.reference_key` tem de estar em `clips`). TUDO OU NADA: falso, sem exceção, sem log e sem mudar nada, se não há personagem montado, `clips` está vazio, uma chave é inválida ou já existe, uma entrada não tem a forma acima ou o retarget falha (arquivo ou clipe ausente).
func add_clips(clips: Dictionary, options: CharacterRetarget.Options = null) -> bool:
	if _player == null or clips.is_empty() or not clips.keys().all(_is_free_key) or not clips.values().all(_is_clip_spec):
		return false
	var library: AnimationLibrary = CharacterRetarget.library_for(_skeleton, clips, options if options != null else ground_options())
	if library == null or library.get_animation_list().size() != clips.size():
		return false
	for key: String in clips:
		var clip: Animation = library.get_animation(StringName(key))
		var spec: Dictionary = clips[key]
		if spec.has("loop"):
			clip.loop_mode = Animation.LOOP_LINEAR if spec["loop"] else Animation.LOOP_NONE
		_player.get_animation_library("").add_animation(StringName(key), clip)
	return true


## Junta uma animação PRONTA (por exemplo composta pelo `ClipCompose`) à biblioteca sob `key`; a instância passa a ser da biblioteca e ninguém mais a altera. Falso, sem exceção e sem log, se não há personagem montado, `clip` é nulo ou a chave é inválida ou já existe.
func add_clip(key: String, clip: Animation) -> bool:
	if _player == null or clip == null or not _is_free_key(key):
		return false
	_player.get_animation_library("").add_animation(StringName(key), clip)
	return true


func has_clip(key: String) -> bool:
	return _player != null and _player.has_animation(key)


## A animação da biblioteca de chave `key`: a PRÓPRIA instância, compartilhada com o animador (quem compõe duplica; ninguém a altera). Nula se não há personagem montado ou a chave não existe.
func clip_of(key: String) -> Animation:
	return _player.get_animation(key) if has_clip(key) else null


func is_playing() -> bool:
	return _player != null and _player.is_playing()


## A chave do último clipe iniciado ("" se nenhum).
func current_clip() -> String:
	return String(_player.assigned_animation) if _player != null else ""


## Desmonta o personagem (esqueleto, malhas, arma presa e animações), sem deixar nó órfão.
func clear() -> void:
	for node: Node in [_player, _skeleton]:
		if node != null:
			remove_child(node)
			node.free()
	_slots.clear()
	_player = null
	_skeleton = null
	_weapon = null
	_paint = Callable()
	_next_ground = null
	_ground = null


## Guarda a pintura (uma chamada que recebe `Array[MeshInstance3D]`) para as peças montadas ou trocadas daqui em diante; chamada vazia a tira. Não pinta o que já está montado (isso é do `CharacterPainter.apply`).
func set_paint(paint: Callable) -> void:
	_paint = paint


## Prende UMA arma rígida ao osso `attach.bone`: um `BoneAttachment3D` ("WeaponAttachment") filho do esqueleto, com a cena `res://` da arma por filha na transformação `attach.transform` (malha da arma -> osso). Prender de novo troca a arma anterior, só depois de a nova estar pronta. Falso, sem exceção e SEM mudar o que já está preso, se não há personagem montado, `attach` é nulo, o caminho não é `res://`, a cena não carrega ou não é 3D, ou o osso não existe no esqueleto. A arma acompanha a escala do personagem. Atenção: o `CharacterPainter.apply` pinta toda malha sob o montador, inclusive a da arma se ela já estiver presa; pinte antes de prender.
func attach_weapon(scene_path: String, attach: WeaponAttach) -> bool:
	if _skeleton == null or attach == null or not scene_path.begins_with(RES_PREFIX) or _skeleton.find_bone(attach.bone) < 0:
		return false
	var scene: Node = CharacterSceneLoader.instantiate(scene_path)
	var weapon: Node3D = scene as Node3D
	if weapon == null:
		if scene != null:
			scene.free()
		return false
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.name = WEAPON_NODE
	holder.bone_name = attach.bone
	weapon.transform = attach.transform
	holder.add_child(weapon)
	detach_weapon()
	_skeleton.add_child(holder)
	_weapon = holder
	return true


## Tira a arma presa (o encaixe e a cena dela); sem arma, não faz nada.
func detach_weapon() -> void:
	if _weapon == null:
		return
	_skeleton.remove_child(_weapon)
	_weapon.free()
	_weapon = null


func has_weapon() -> bool:
	return _weapon != null


## A biblioteca do `build`: sem contatos, a de sempre; com eles, uma chamada de `library_for` por modo (sem trava, trava completa e só de piso, esta com a taxa do jog da figura). Null se o retarget falha.
static func _library_of(donor: Skeleton3D, clips: Dictionary, ground: GroundContacts) -> AnimationLibrary:
	if ground == null:
		return CharacterRetarget.library_for(donor, clips)
	var plain: Dictionary = {}
	var locked: Dictionary = {}
	var floored: Dictionary = {}
	for key: String in clips:
		var group: Dictionary = floored if FLOOR_ONLY_CLIPS.has(key) else (locked if LOCKED_CLIPS.has(key) else plain)
		group[key] = clips[key]
	var floor_only: CharacterRetarget.Options = ground.options()
	floor_only.ground_floor_only = true
	floor_only.samples_per_second = CharacterFigure.JOG_SAMPLES_PER_SECOND
	var library: AnimationLibrary = CharacterRetarget.library_for(donor, plain)
	for part: Array in [[locked, ground.options()], [floored, floor_only]]:
		var made: AnimationLibrary = CharacterRetarget.library_for(donor, part[0], part[1])
		if library == null or made == null:
			return null
		for key: StringName in made.get_animation_list():
			library.add_animation(key, made.get_animation(key))
	return library


## Encaixe -> caminho da cena, com o tronco da roupa primeiro (dele vem o esqueleto). Vazio se a ficha ou uma peça não existe no catálogo; cabelo, barba e sobrancelha vazios na ficha significam "sem a peça"; cada um sai da lista do catálogo para o gênero do corpo (a sobrancelha cai em todas se o catálogo não tem nenhuma para o gênero, como a ficha).
static func _plan(appearance: CharacterAppearance, catalog: CharacterCatalog) -> Dictionary[String, String]:
	var plan: Dictionary[String, String] = {}
	if appearance == null or catalog == null or not appearance.is_resolved() or not catalog.is_ready():
		return plan
	var body: Dictionary = _row(catalog.bodies(), appearance.body_id)
	var gender: String = String(body.get("gender", ""))
	var outfit: Dictionary = _row(catalog.outfits_for(gender), appearance.outfit_id)
	if body.is_empty() or outfit.is_empty():
		return plan
	var parts: Dictionary = outfit["parts"]
	plan = {SLOT_TORSO: parts["torso_arms"], SLOT_LEGS: parts["legs"], SLOT_BOOTS: parts["boots"]}
	var extras: Array = parts["extras"]
	for index: int in extras.size():
		plan[SLOT_EXTRA_PREFIX + str(index)] = extras[index]
	plan[SLOT_HEAD] = body["head_scene"]
	var is_complete: bool = _add_optional(plan, SLOT_HAIR, catalog.hair_for(gender), appearance.hair_id)
	is_complete = is_complete and _add_optional(plan, SLOT_BEARD, catalog.beards_for(gender), appearance.beard_id)
	is_complete = is_complete and _add_optional(plan, SLOT_EYEBROW, _eyebrows_of(catalog, gender), appearance.eyebrow_id)
	if not is_complete:
		plan.clear()
	return plan


## As sobrancelhas do gênero do corpo; se o catálogo não tem nenhuma para ele, todas (a mesma regra da ficha, `CharacterAppearance`).
static func _eyebrows_of(catalog: CharacterCatalog, gender: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = catalog.eyebrows_for(gender)
	return rows if not rows.is_empty() else catalog.eyebrows()


static func _row(rows: Array[Dictionary], id: String) -> Dictionary:
	for row: Dictionary in rows:
		if row["id"] == id:
			return row
	return {}


## Id vazio = sem a peça (verdadeiro); id que não está na tabela = falha (falso).
static func _add_optional(plan: Dictionary[String, String], slot: String, rows: Array[Dictionary], id: String) -> bool:
	if id.is_empty():
		return true
	var row: Dictionary = _row(rows, id)
	if not row.is_empty():
		plan[slot] = row["scene"]
	return not row.is_empty()


## Instancia todas as peças do plano; se alguma faltar, libera as já criadas e devolve vazio.
static func _instantiate_all(plan: Dictionary[String, String]) -> Dictionary[String, Node]:
	var scenes: Dictionary[String, Node] = {}
	for slot: String in plan:
		var scene: Node = CharacterSceneLoader.instantiate(plan[slot])
		if scene == null:
			_free_all(scenes)
			return {}
		scenes[slot] = scene
	return scenes


static func _all_fit(scenes: Dictionary[String, Node], skeleton: Skeleton3D) -> bool:
	for scene: Node in scenes.values():
		if not CharacterSceneLoader.fits(scene, skeleton):
			return false
	return true


static func _free_all(scenes: Dictionary[String, Node]) -> void:
	for scene: Node in scenes.values():
		scene.free()
	scenes.clear()


## Liga as malhas ao esqueleto compartilhado (pele própria de cada uma, transformação zerada).
func _mount(slot: String, meshes: Array[MeshInstance3D]) -> void:
	for mesh: MeshInstance3D in meshes:
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.transform = Transform3D.IDENTITY
		_skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
	_slots[slot] = meshes
	if _paint.is_valid():
		_paint.call(meshes)


func _free_slot(slot: String) -> void:
	if not _slots.has(slot):
		return
	for mesh: MeshInstance3D in _slots[slot]:
		_skeleton.remove_child(mesh)
		mesh.free()
	_slots.erase(slot)


## O clipe que já é o atual não se mistura consigo mesmo: pedir de novo com `blend` > 0 empilharia, a cada chamada, uma cópia dele na velocidade antiga e a pose ficaria presa à cópia (medido: com a velocidade mudando, o quadro mostrado atrasa). Sem `blend` > 0 a chamada passa como veio.
func _blend_for(clip: String, blend: float) -> float:
	return 0.0 if blend > 0.0 and _player.assigned_animation == clip else blend


## Uma chave nova para a biblioteca: String não vazia, sem os caracteres que a `AnimationLibrary` recusa com um erro no log ("/", ":", "," e "[") e que ainda não existe.
func _is_free_key(key: Variant) -> bool:  # Variant: a chave vem de um Dictionary sem tipo, conferida na linha seguinte
	if typeof(key) != TYPE_STRING:
		return false
	var text: String = key
	return not text.is_empty() and not (text.contains("/") or text.contains(":") or text.contains(",") or text.contains("[")) and not _player.has_animation(text)


## A forma de uma entrada de `add_clips`: Dictionary com "path" (String `res://`), "name" (String não vazia) e, se houver, "loop" bool.
static func _is_clip_spec(spec: Variant) -> bool:  # Variant: a entrada vem de um Dictionary sem tipo, conferida na linha seguinte
	if typeof(spec) != TYPE_DICTIONARY:
		return false
	var row: Dictionary = spec
	var path: Variant = row.get("path")  # Variant: fronteira com o Dictionary sem tipo, conferido logo abaixo
	var clip_name: Variant = row.get("name")  # Variant: idem
	return typeof(path) == TYPE_STRING and String(path).begins_with(RES_PREFIX) and typeof(clip_name) == TYPE_STRING and not String(clip_name).is_empty() and (not row.has("loop") or typeof(row["loop"]) == TYPE_BOOL)
