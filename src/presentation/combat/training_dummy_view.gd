class_name TrainingDummyView
extends Node3D
## LW-151 C-4: o boneco de treino PROVISÓRIO (primitivas e material simples, sem arte) de cada alvo de treino que a leitura do combate (`peek_combat_hud`) traz. Mostra: de pé; SELECIONADO (anel no chão, de outra cor com o ataque automático ligado); FERIDO (flash curto quando a vida cai entre duas leituras); CAÍDO (deitado e cinza); e de pé de novo quando a leitura manda. Só apresentação: vida, queda e volta são do módulo `combat`.
## Sem física (nem camada nem colisão): não atrapalha o jogador. O clique acha o boneco por um raio contra uma cápsula vertical (`pick`, em cima da função pura `ray_hits_capsule`); o boneco caído não é achado (deitado, a cápsula em pé mentiria).

## Medidas [HIP] (m): a cápsula do clique e o desenho (tronco e cabeça somam `BODY_HEIGHT_M`); o anel de seleção e o quanto ele sobe do chão; a malha é grosseira de propósito.
const BODY_RADIUS_M: float = 0.45
const BODY_HEIGHT_M: float = 1.8
const TRUNK_RADIUS_M: float = 0.4
const TRUNK_HEIGHT_M: float = 1.2
const HEAD_RADIUS_M: float = 0.3
const RING_INNER_M: float = 0.7
const RING_OUTER_M: float = 0.85
const RING_LIFT_M: float = 0.05
const RADIAL_SEGMENTS: int = 12
const SPHERE_RINGS: int = 6
const RING_STEPS: int = 24
const RING_TUBE_SEGMENTS: int = 4
## Cores [HIP] provisórias: de pé, ferido, caído, selecionado e selecionado com o ataque automático.
const COLOR_STANDING: Color = Color(0.72, 0.6, 0.38)
const COLOR_HURT: Color = Color(0.9, 0.2, 0.15)
const COLOR_FALLEN: Color = Color(0.45, 0.45, 0.45)
const COLOR_SELECTED: Color = Color(1.0, 0.85, 0.2)
const COLOR_AUTO: Color = Color(1.0, 0.4, 0.1)
## Duração do flash do ferido (s) [HIP]; o caído deita girando o corpo (graus) e sobe o raio do tronco para não afundar no chão.
const HURT_FLASH_S: float = 0.25
const LYING_DEGREES: float = 90.0
## Nomes dos nós (o boneco leva o `def_id`): os testes e a depuração os acham por eles.
const BODY_NAME: String = "Body"
const TRUNK_NAME: String = "Trunk"
const HEAD_NAME: String = "Head"
const RING_NAME: String = "Ring"
## Raio sem componente horizontal (ou esfera degenerada): sem entrada.
const EPSILON: float = 0.000001

var _bridge: SimBridge
var _dummies: Dictionary[String, Dummy] = {}
var _has_warned_height: bool = false


## Um boneco: o nó da posição e do giro, o corpo (que deita), o anel e o que a leitura anterior disse.
class Dummy:
	extends RefCounted

	var root: Node3D
	var body: Node3D
	var ring: MeshInstance3D
	var body_material: StandardMaterial3D
	var ring_material: StandardMaterial3D
	var x_m: float = NAN
	var z_m: float = NAN
	var last_hp: int = 0
	var flash_left_s: float = 0.0
	var alive: bool = true
	var selected: bool = false
	var auto_on: bool = false


## Liga o desenho à ponte (a altura do terreno sob cada boneco); ponte nula: push_error e false.
func setup(bridge: SimBridge) -> bool:
	if bridge == null:
		push_error("TrainingDummyView.setup: ponte nula; esperado uma SimBridge.")
		return false
	_bridge = bridge
	return true


## A leitura de agora (uma por quadro): cria o boneco de cada alvo na primeira vez e depois só o põe no lugar e pinta pelo estado.
func apply(reply: BridgePlayerCombatReplies.CombatHudReply) -> void:
	for target: BridgePlayerCombatReplies.HudTarget in reply.targets:
		var dummy: Dummy = _dummies.get(target.def_id)
		if dummy == null:
			dummy = _build(target)
			_dummies[target.def_id] = dummy
		_place(dummy, target)
		if not target.alive:
			dummy.flash_left_s = 0.0
		elif target.hp < dummy.last_hp:
			dummy.flash_left_s = HURT_FLASH_S
		dummy.last_hp = target.hp
		dummy.alive = target.alive
		dummy.selected = reply.has_target and reply.target_def_id == target.def_id
		dummy.auto_on = reply.auto_attack_on
		_paint(dummy)


## O `def_id` do boneco de pé mais perto atingido pelo raio ("" se nenhum).
func pick(ray_origin: Vector3, ray_direction: Vector3) -> String:
	var nearest: String = ""
	var nearest_m: float = INF
	for def_id: String in _dummies:
		var dummy: Dummy = _dummies[def_id]
		if not dummy.alive:
			continue
		var distance_m: float = ray_hits_capsule(ray_origin, ray_direction, dummy.root.global_position, BODY_RADIUS_M, BODY_HEIGHT_M)
		if distance_m >= 0.0 and distance_m < nearest_m:
			nearest = def_id
			nearest_m = distance_m
	return nearest


## Só o tempo do flash do ferido anda aqui; o resto muda com a leitura.
func _process(delta: float) -> void:
	for def_id: String in _dummies:
		var dummy: Dummy = _dummies[def_id]
		if dummy.flash_left_s > 0.0:
			dummy.flash_left_s = maxf(0.0, dummy.flash_left_s - delta)
			_paint(dummy)


## PURA: a distância (m) do começo do raio até onde ele ENTRA numa cápsula vertical (pés em `base`, `height` total com as pontas arredondadas), ou -1.0 se erra ou se a cápsula está atrás da origem. Raio que já começa dentro conta como erro (a câmera não clica de dentro).
static func ray_hits_capsule(origin: Vector3, direction: Vector3, base: Vector3, radius: float, height: float) -> float:
	var dir: Vector3 = direction.normalized()
	var low: Vector3 = base + Vector3.UP * radius
	var high: Vector3 = base + Vector3.UP * (height - radius)
	if _is_inside(origin, low, high, radius):
		return -1.0
	var caps: float = _nearest(_sphere_entry(origin, dir, low, radius), _sphere_entry(origin, dir, high, radius))
	return _nearest(caps, _side_entry(origin, dir, low, high, radius))


## O ponto está dentro da cápsula: a distância dele ao eixo (o segmento entre os centros das pontas) não passa do raio.
static func _is_inside(point: Vector3, low: Vector3, high: Vector3, radius: float) -> bool:
	var on_axis: Vector3 = Vector3(low.x, clampf(point.y, low.y, high.y), low.z)
	return point.distance_squared_to(on_axis) <= radius * radius


static func _nearest(first_m: float, second_m: float) -> float:
	if first_m < 0.0:
		return second_m
	if second_m < 0.0:
		return first_m
	return minf(first_m, second_m)


## Entrada do raio (de direção unitária) na esfera, ou -1.0.
static func _sphere_entry(origin: Vector3, dir: Vector3, center: Vector3, radius: float) -> float:
	var offset: Vector3 = origin - center
	return _entry(1.0, offset.dot(dir), offset.length_squared() - radius * radius)


## Entrada no lado reto: o cilindro infinito (só x e z) cortado entre as alturas das duas pontas, ou -1.0.
static func _side_entry(origin: Vector3, dir: Vector3, low: Vector3, high: Vector3, radius: float) -> float:
	var flat_dir: Vector2 = Vector2(dir.x, dir.z)
	var flat_offset: Vector2 = Vector2(origin.x - low.x, origin.z - low.z)
	var t: float = _entry(flat_dir.length_squared(), flat_offset.dot(flat_dir), flat_offset.length_squared() - radius * radius)
	var y: float = origin.y + t * dir.y
	return t if t >= 0.0 and y >= low.y and y <= high.y else -1.0


## A primeira raiz (>= 0) de a*t^2 + 2*b*t + c = 0, ou -1.0.
static func _entry(a: float, b: float, c: float) -> float:
	var discriminant: float = b * b - a * c
	if a < EPSILON or discriminant < 0.0:
		return -1.0
	var t: float = (-b - sqrt(discriminant)) / a
	return t if t >= 0.0 else -1.0


func _build(target: BridgePlayerCombatReplies.HudTarget) -> Dummy:
	var dummy: Dummy = Dummy.new()
	dummy.root = Node3D.new()
	dummy.root.name = target.def_id
	add_child(dummy.root)
	dummy.body = Node3D.new()
	dummy.body.name = BODY_NAME
	dummy.root.add_child(dummy.body)
	dummy.body_material = StandardMaterial3D.new()
	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = TRUNK_RADIUS_M
	trunk.bottom_radius = TRUNK_RADIUS_M
	trunk.height = TRUNK_HEIGHT_M
	trunk.radial_segments = RADIAL_SEGMENTS
	trunk.rings = 1
	dummy.body.add_child(_mesh_node(TRUNK_NAME, trunk, dummy.body_material, TRUNK_HEIGHT_M / 2.0))
	var head: SphereMesh = SphereMesh.new()
	head.radius = HEAD_RADIUS_M
	head.height = HEAD_RADIUS_M * 2.0
	head.radial_segments = RADIAL_SEGMENTS
	head.rings = SPHERE_RINGS
	dummy.body.add_child(_mesh_node(HEAD_NAME, head, dummy.body_material, TRUNK_HEIGHT_M + HEAD_RADIUS_M))
	dummy.ring_material = StandardMaterial3D.new()
	dummy.ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = RING_INNER_M
	torus.outer_radius = RING_OUTER_M
	torus.rings = RING_STEPS
	torus.ring_segments = RING_TUBE_SEGMENTS
	dummy.ring = _mesh_node(RING_NAME, torus, dummy.ring_material, RING_LIFT_M)
	dummy.root.add_child(dummy.ring)
	dummy.last_hp = target.hp
	return dummy


func _mesh_node(node_name: String, mesh: Mesh, material: Material, height_m: float) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	node.position.y = height_m
	return node


## No lugar da leitura: a altura do terreno só é lida de novo se x ou z mudaram (o alvo de treino não anda); o giro é o `facing_deg` (yaw).
func _place(dummy: Dummy, target: BridgePlayerCombatReplies.HudTarget) -> void:
	if dummy.x_m != target.x_m or dummy.z_m != target.z_m:
		dummy.x_m = target.x_m
		dummy.z_m = target.z_m
		dummy.root.position = Vector3(target.x_m, _ground_m(target.x_m, target.z_m), target.z_m)
	dummy.root.rotation_degrees.y = float(target.facing_deg)


func _ground_m(x_m: float, z_m: float) -> float:
	var ground: BridgeReplies.HeightReply = _bridge.peek_height(x_m, z_m)
	if ground.result.ok:
		return ground.height_m
	if not _has_warned_height:
		_has_warned_height = true
		push_warning("TrainingDummyView: altura do terreno indisponível em (x=%s, z=%s): %s; o boneco fica ao nível zero." % [str(x_m), str(z_m), ground.result.message])
	return 0.0


## O estado visual pelo que o boneco sabe: caído ganha cinza, deitado e sem anel; ferido ganha o vermelho do flash; o anel tem a cor do ataque automático.
func _paint(dummy: Dummy) -> void:
	var color: Color = COLOR_STANDING
	if not dummy.alive:
		color = COLOR_FALLEN
	elif dummy.flash_left_s > 0.0:
		color = COLOR_HURT
	dummy.body_material.albedo_color = color
	dummy.body.rotation_degrees.z = LYING_DEGREES if not dummy.alive else 0.0
	dummy.body.position.y = TRUNK_RADIUS_M if not dummy.alive else 0.0
	dummy.ring.visible = dummy.selected and dummy.alive
	dummy.ring_material.albedo_color = COLOR_AUTO if dummy.auto_on else COLOR_SELECTED
