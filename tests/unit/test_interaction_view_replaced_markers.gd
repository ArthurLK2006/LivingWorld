extends GutTest
## Jazida com modelo (arte): a coluna do marcador de um ponto que ganhou modelo próprio (`set_marker_replaced`) nunca fica visível, mesmo com chão; os outros pontos seguem o chão como sempre; id desconhecido não quebra nada
## e não cria marcador; o registro vale antes do `setup` também. Mundo do jogo real como em test_interaction_view.gd (arquivo que este não altera): host com terreno e pontos reais, PlayerBody real e rótulos reais.

const BLOCKOUT_DIR: String = "res://data/world"
const WORLD_SEED: int = 3
const NEAR_POINT: Vector3 = Vector3(120.0, 10.0, 513.0)
const FAR_FROM_MARKERS: Vector3 = Vector3(900.0, 10.0, 100.0)
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const NEAR_ID: String = "test_marker_near"
const FAR_ID: String = "test_marker_far"

var _terrain: TerrainData
var _points: Array[PointOfInterest] = []
var _host: SimulationHostNode
var _bridge: SimBridge
var _view: TerrainView
var _reference: Node3D
var _texts: UiText
var _body: PlayerBody
var _prompt: Label
var _result: Label
var _interaction: InteractionView


func before_all() -> void:
	var terrain_loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(BLOCKOUT_DIR)
	assert_true(terrain_loaded.result.ok, terrain_loaded.result.message)
	_terrain = terrain_loaded.terrain
	var points_loaded: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(BLOCKOUT_DIR, _terrain)
	assert_true(points_loaded.result.ok, points_loaded.result.message)
	_points = points_loaded.points
	var texts_loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts_loaded.result.ok, texts_loaded.result.message)
	_texts = texts_loaded.texts
	_host = SimulationHostNode.new()
	_host.start_new_game(WORLD_SEED, _terrain, _points)
	_bridge = SimBridge.new(_host, _terrain)
	_reference = Node3D.new()
	add_child(_reference)
	_view = TerrainView.new()
	add_child(_view)
	_view.setup(_bridge)


func after_all() -> void:
	_host.runner.finish()
	_host.free()
	_view.free()
	_reference.free()


## A vista nasce SEM `setup` (o teste do registro antes do `setup` precisa dela assim) e com o chão construído junto do marco perto.
func before_each() -> void:
	_host.start_new_game(WORLD_SEED, _terrain, _points)
	_body = PlayerBody.new()
	add_child_autofree(_body)
	assert_true(_body.setup(_bridge, _view, _reference))
	_prompt = Label.new()
	_result = Label.new()
	add_child_autofree(_prompt)
	add_child_autofree(_result)
	_interaction = InteractionView.new()
	add_child_autofree(_interaction)
	await _build_ground_at(NEAR_POINT)


func _setup_view() -> void:
	assert_true(_interaction.setup(_bridge, _body, _view, _texts, _prompt, _result))


## Põe o foco do terreno em `focus`, constrói tudo o que cabe e espera os corpos de colisão; depois reavalia os marcadores (sem `setup` a vista não faz nada).
func _build_ground_at(focus: Vector3) -> void:
	_view.set_focus(focus)
	_view.process_budget(HUGE_BUDGET_MS)
	for _frame: int in range(COLLISION_FRAMES):
		await get_tree().physics_frame
	_interaction.refresh()


func test_a_replaced_marker_stays_hidden_with_ground_but_keeps_its_node_and_the_count() -> void:
	_setup_view()
	_interaction.refresh()
	assert_true(_interaction.marker_of(NEAR_ID).visible, "Sem registro, o chão mostra o marcador.")
	_interaction.set_marker_replaced(NEAR_ID)
	_interaction.refresh()
	var marker: MeshInstance3D = _interaction.marker_of(NEAR_ID)
	assert_true(_view.has_collision_at(marker.global_position), "O chão continua lá: a coluna some pelo registro, não pelo chão.")
	assert_false(marker.visible, "Registrado, o marcador não aparece nem com chão.")
	assert_not_null(marker.mesh, "O marcador segue com a malha.")
	assert_not_null(marker.get_active_material(0), "O marcador segue com o material.")
	assert_eq(_interaction.marker_count(), _points.size(), "Um marcador por ponto, como antes.")
	await _build_ground_at(FAR_FROM_MARKERS)
	await _build_ground_at(NEAR_POINT)
	assert_false(marker.visible, "Com o chão de volta, continua escondido.")


func test_the_other_points_still_follow_the_ground() -> void:
	_setup_view()
	_interaction.set_marker_replaced(FAR_ID)
	_interaction.refresh()
	var near: MeshInstance3D = _interaction.marker_of(NEAR_ID)
	assert_true(near.visible, "O ponto sem registro aparece com chão.")
	assert_false(_interaction.marker_of(FAR_ID).visible, "O registrado não aparece.")
	await _build_ground_at(FAR_FROM_MARKERS)
	assert_false(near.visible, "Sem chão o ponto sem registro some.")
	await _build_ground_at(NEAR_POINT)
	assert_true(near.visible, "Com o chão de volta ele reaparece.")


func test_registering_an_unknown_id_breaks_nothing_and_creates_no_marker() -> void:
	_setup_view()
	_interaction.set_marker_replaced("nao_existe")
	_interaction.set_marker_replaced("nao_existe")
	_interaction.refresh()
	assert_eq(_interaction.marker_count(), _points.size(), "Nenhum marcador novo.")
	assert_null(_interaction.marker_of("nao_existe"), "O id desconhecido não vira marcador.")
	assert_true(_interaction.marker_of(NEAR_ID).visible, "Os pontos de verdade seguem o chão.")


func test_the_registration_made_before_the_setup_counts_too() -> void:
	_interaction.set_marker_replaced(NEAR_ID)
	_setup_view()
	_interaction.refresh()
	assert_false(_interaction.marker_of(NEAR_ID).visible, "A ordem das views não importa: o registro anterior ao setup vale.")
	assert_true(_view.has_collision_at(_interaction.marker_of(NEAR_ID).global_position), "E o chão existia.")
