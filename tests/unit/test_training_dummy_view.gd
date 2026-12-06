extends GutTest
## LW-151 C-4: o boneco de treino provisório (`TrainingDummyView`), sem janela e com a leitura do HUD montada à mão e uma ponte que só mente a altura do terreno (plana, ou falhando, contando as leituras).
## Confere a função pura `ray_hits_capsule` (acerta, erra por pouco, atrás da origem, de dentro, raio horizontal e vertical, base deslocada), o `pick` (o mais perto, o caído não é achado), o lugar e o giro, e os estados visuais (de pé, selecionado, com o automático, ferido, caído, de volta).

const A: String = "training_target_01"
const B: String = "training_target_02"
const Z_A: float = -5.0
const Z_B: float = -10.0
const FACING_DEG: int = 270
const MAX_HP: int = 100
const GROUND_M: float = 12.5
const RADIUS_M: float = 0.45
const HEIGHT_M: float = 1.8
const TOLERANCE_M: float = 0.001
## O peito do boneco no chão de `GROUND_M`: de onde o raio parte.
const CHEST_M: float = GROUND_M + 0.9
const BODY_PATH: String = "Body"
const TRUNK_PATH: String = "Body/Trunk"
const RING_PATH: String = "Ring"

var _bridge: FlatBridge
var _view: TrainingDummyView


## Ponte que mente só a altura do terreno: plana em `GROUND_M` (ou falhando), contando as leituras.
class FlatBridge:
	extends SimBridge

	var is_broken: bool = false
	var reads: int = 0

	func peek_height(_x: float, _z: float) -> BridgeReplies.HeightReply:
		reads += 1
		if is_broken:
			return BridgeReplies.HeightReply.new(Result.failure("TEST_NO_TERRAIN", "sem terreno"), 0.0)
		return BridgeReplies.HeightReply.new(Result.success(), GROUND_M)


func before_each() -> void:
	_bridge = FlatBridge.new(null, null)
	_view = TrainingDummyView.new()
	add_child_autofree(_view)
	assert_true(_view.setup(_bridge))


func _hit(origin: Vector3, direction: Vector3, base: Vector3 = Vector3.ZERO) -> float:
	return TrainingDummyView.ray_hits_capsule(origin, direction, base, RADIUS_M, HEIGHT_M)


func _target(def_id: String, z_m: float, hp: int = MAX_HP) -> BridgePlayerCombatReplies.HudTarget:
	return BridgePlayerCombatReplies.HudTarget.new(def_id, 0.0, z_m, FACING_DEG, hp, MAX_HP, hp > 0, 0)


## Entrega à vista a leitura com um ou dois bonecos; `selected`: o alvo selecionado ("" = nenhum).
func _show(first: BridgePlayerCombatReplies.HudTarget, second: BridgePlayerCombatReplies.HudTarget = null, selected: String = "", auto_on: bool = false) -> void:
	var reply: BridgePlayerCombatReplies.CombatHudReply = BridgePlayerCombatReplies.CombatHudReply.new(Result.success())
	reply.targets.append(first)
	if second != null:
		reply.targets.append(second)
	reply.has_target = not selected.is_empty()
	reply.target_def_id = selected
	reply.auto_attack_on = auto_on
	_view.apply(reply)


func _node(def_id: String, path: String = "") -> Node3D:
	return _view.get_node_or_null(NodePath(def_id if path.is_empty() else "%s/%s" % [def_id, path])) as Node3D


func _color(def_id: String) -> Color:
	return ((_node(def_id, TRUNK_PATH) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color


func _ring_color(def_id: String) -> Color:
	return ((_node(def_id, RING_PATH) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color


func test_the_ray_hits_the_capsule_where_it_enters_whatever_the_direction_length() -> void:
	assert_almost_eq(_hit(Vector3(0, 0.9, 5), Vector3(0, 0, -1)), 5.0 - RADIUS_M, TOLERANCE_M)
	assert_almost_eq(_hit(Vector3(0, 0.9, 5), Vector3(0, 0, -3)), 5.0 - RADIUS_M, TOLERANCE_M, "A direção é normalizada.")
	assert_almost_eq(_hit(Vector3(10, 3.9, 6), Vector3(0, 0, -1), Vector3(10, 3, -4)), 10.0 - RADIUS_M, TOLERANCE_M, "A base deslocada leva a cápsula junto.")
	var slanted: Vector3 = Vector3(0, -4.1, -6)
	var entry: Vector3 = Vector3(0, 5, 6) + slanted.normalized() * _hit(Vector3(0, 5, 6), slanted)
	assert_almost_eq(Vector2(entry.x, entry.z).length(), RADIUS_M, TOLERANCE_M, "Um raio inclinado, como o da câmera, entra pelo lado do boneco.")
	assert_between(entry.y, 0.0, HEIGHT_M)


func test_the_ray_misses_by_a_little_but_hits_just_inside_the_radius() -> void:
	assert_eq(_hit(Vector3(RADIUS_M + 0.05, 0.9, 5), Vector3(0, 0, -1)), -1.0)
	assert_almost_eq(_hit(Vector3(RADIUS_M - 0.01, 0.9, 5), Vector3(0, 0, -1)), 5.0 - sqrt(RADIUS_M * RADIUS_M - 0.44 * 0.44), TOLERANCE_M)


func test_a_capsule_behind_the_origin_or_around_it_is_a_miss() -> void:
	assert_eq(_hit(Vector3(0, 0.9, -5), Vector3(0, 0, -1)), -1.0, "Atrás da origem.")
	assert_eq(_hit(Vector3(0, 0.9, 0.1), Vector3(0, 0, -1)), -1.0, "Começando dentro: a câmera não clica de dentro.")


func test_a_horizontal_ray_hits_the_rounded_ends_and_misses_above_and_below() -> void:
	var toward: Vector3 = Vector3(0, 0, -1)
	assert_almost_eq(_hit(Vector3(0, 1.7, 5), toward), 5.0 - sqrt(RADIUS_M * RADIUS_M - 0.35 * 0.35), TOLERANCE_M, "A ponta de cima é redonda.")
	assert_almost_eq(_hit(Vector3(0, 0.2, 5), toward), 5.0 - sqrt(RADIUS_M * RADIUS_M - 0.25 * 0.25), TOLERANCE_M, "A de baixo também.")
	assert_eq(_hit(Vector3(0, HEIGHT_M + 0.05, 5), toward), -1.0)
	assert_eq(_hit(Vector3(0, -0.05, 5), toward), -1.0)


func test_a_vertical_ray_hits_the_top_cap_and_misses_beside_it() -> void:
	assert_almost_eq(_hit(Vector3(0, 5, 0), Vector3.DOWN), 5.0 - HEIGHT_M, TOLERANCE_M)
	assert_eq(_hit(Vector3(RADIUS_M + 0.05, 5, 0), Vector3.DOWN), -1.0)


func test_pick_returns_the_nearest_standing_dummy_hit_and_nothing_when_it_misses() -> void:
	_show(_target(A, Z_A), _target(B, Z_B))
	var forward: Vector3 = Vector3(0, 0, -1)
	assert_eq(_view.pick(Vector3(0, CHEST_M, 0), forward), A, "De um lado o mais perto é A.")
	assert_eq(_view.pick(Vector3(0, CHEST_M, -20), -forward), B, "Do outro lado o mais perto é B.")
	assert_eq(_view.pick(Vector3(3, CHEST_M, 0), forward), "", "Um raio ao lado dos dois não acha nada.")
	_show(_target(A, Z_A, 0), _target(B, Z_B))
	assert_eq(_view.pick(Vector3(0, CHEST_M, 0), forward), B, "O boneco caído não é achado: o de trás aparece.")


func test_the_dummy_stands_on_the_terrain_turned_by_its_facing_and_reads_the_height_only_when_it_moves() -> void:
	_show(_target(A, Z_A))
	_show(_target(A, Z_A))
	assert_eq(_node(A).position, Vector3(0, GROUND_M, Z_A))
	assert_eq(_node(A).rotation_degrees.y, float(FACING_DEG))
	assert_eq(_bridge.reads, 1, "O alvo de treino não anda: a altura é lida uma vez.")
	_show(_target(A, Z_B))
	assert_eq(_node(A).position, Vector3(0, GROUND_M, Z_B))
	assert_eq(_bridge.reads, 2)


func test_a_terrain_that_cannot_be_read_puts_the_dummy_at_zero_and_warns_once() -> void:
	_bridge.is_broken = true
	_show(_target(A, Z_A))
	_show(_target(A, Z_B))
	assert_eq(_node(A).position, Vector3(0, 0, Z_B))
	assert_push_warning_count(1, "UM aviso, não um por leitura.")


func test_a_null_bridge_is_refused() -> void:
	assert_false(autofree(TrainingDummyView.new()).setup(null))
	assert_push_error("ponte nula")


func test_standing_selected_and_selected_with_the_automatic_attack() -> void:
	_show(_target(A, Z_A))
	assert_eq(_color(A), TrainingDummyView.COLOR_STANDING)
	assert_false(_node(A, RING_PATH).visible, "Sem seleção, sem anel.")
	_show(_target(A, Z_A), null, A)
	assert_true(_node(A, RING_PATH).visible)
	assert_eq(_ring_color(A), TrainingDummyView.COLOR_SELECTED)
	_show(_target(A, Z_A), null, A, true)
	assert_eq(_ring_color(A), TrainingDummyView.COLOR_AUTO)
	_show(_target(A, Z_A), _target(B, Z_B), B)
	assert_false(_node(A, RING_PATH).visible, "Trocar de alvo tira o anel do antigo.")
	assert_true(_node(B, RING_PATH).visible)


func test_a_drop_in_hp_between_two_readings_flashes_and_then_goes_back() -> void:
	_show(_target(A, Z_A, 70))
	assert_eq(_color(A), TrainingDummyView.COLOR_STANDING, "A primeira leitura não é ferida.")
	_show(_target(A, Z_A, 50))
	assert_eq(_color(A), TrainingDummyView.COLOR_HURT)
	_view._process(TrainingDummyView.HURT_FLASH_S / 2.0)
	assert_eq(_color(A), TrainingDummyView.COLOR_HURT, "O flash ainda dura.")
	_view._process(TrainingDummyView.HURT_FLASH_S)
	assert_eq(_color(A), TrainingDummyView.COLOR_STANDING)
	_show(_target(A, Z_A, 50))
	_show(_target(A, Z_A, 60))
	assert_eq(_color(A), TrainingDummyView.COLOR_STANDING, "Vida igual ou subindo não pisca.")


func test_a_fallen_dummy_lies_gray_without_ring_and_stands_up_when_it_is_back() -> void:
	_show(_target(A, Z_A), null, A, true)
	_show(_target(A, Z_A, 0), null, A, true)
	assert_eq(_color(A), TrainingDummyView.COLOR_FALLEN)
	assert_eq(_node(A, BODY_PATH).rotation_degrees.z, TrainingDummyView.LYING_DEGREES)
	assert_almost_eq(_node(A, BODY_PATH).position.y, TrainingDummyView.TRUNK_RADIUS_M, TOLERANCE_M, "Deitado, apoiado no chão e não enterrado.")
	assert_false(_node(A, RING_PATH).visible, "Caído não mostra o anel.")
	_show(_target(A, Z_A))
	assert_eq(_color(A), TrainingDummyView.COLOR_STANDING, "De volta: de pé e neutro, sem flash velho.")
	assert_eq(_node(A, BODY_PATH).rotation_degrees.z, 0.0)
	assert_eq(_node(A, BODY_PATH).position.y, 0.0)
