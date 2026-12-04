extends GutTest
## LW-160d2 (docs/modules/world.md; docs/modules/bridge.md, "Coleta"): `InteractionService.peek_within_reach`, a pergunta de alcance SÓ DE LEITURA que a ponte da coleta faz ao `world`. É a MESMA regra do `request_interact`: distância HORIZONTAL (x, z) de até `INTERACT_REACH_M`,
## inclusive no limite (3,000 m passa, 3,001 m não) e sem contar a altura; ponto desconhecido e posição não finita têm código próprio e a mesma ordem de conferência. Não publica evento nem muda nada e dá a MESMA decisão que o `request_interact` numa grade de distâncias.
## O `request_interact` mantém as mensagens de antes (a refatoração do auxiliar comum não as muda). Pontos montados à mão, sem arquivo.

const SEED: int = 1602
const START_MINUTE: int = 1000
const POI_ID: String = "poi_reach_test"
const OTHER_POI_ID: String = "poi_reach_other"
const UNKNOWN_POI_ID: String = "poi_nowhere"
const ACTOR_ID: int = 7
const EVENT_TYPE: String = "InteractionPerformed"
const MILLIMETER_M: float = 0.001
## Um ponto no plano (100; 200) e outro bem longe (500; 600); a altura é a do ponto, de propósito diferente de 0.
const CENTER: Vector3 = Vector3(100.0, 5.0, 200.0)
const OTHER_CENTER: Vector3 = Vector3(500.0, 5.0, 600.0)
## Na diagonal (a, a): a 2,1 m de cada eixo o ponto está a 2,97 m (passa, embora os dois catetos somem 4,2 m); a 2,13 m, a 3,012 m (falha, embora cada eixo esteja dentro dos 3 m).
const DIAGONAL_IN_M: float = 2.1
const DIAGONAL_OUT_M: float = 2.13
## A grade (metros): dentro, no limite, um milímetro depois e longe.
const GRID_M: Array[float] = [0.0, 1.0, 2.5, 2.999, 3.0, 3.001, 3.5, 10.0, 300.0]

var _runner: SimulationRunner
var _service: InteractionService
var _received: Array[InteractionPerformed] = []


func before_each() -> void:
	_received.clear()
	_runner = SimulationRunner.new(SEED, START_MINUTE)
	_runner.start_new_game()
	var points: Array[PointOfInterest] = [
		PointOfInterest.new(POI_ID, "test_marker", CENTER, "poi.test_marker_near"),
		PointOfInterest.new(OTHER_POI_ID, "test_marker", OTHER_CENTER, "poi.test_marker_far"),
	]
	_service = InteractionService.new(points, _runner.world.context)
	_runner.world.context.events.subscribe(EVENT_TYPE, _on_interaction)


func after_each() -> void:
	_runner.finish()


func _on_interaction(event: SimEvent) -> void:
	var performed: InteractionPerformed = event as InteractionPerformed
	if performed != null:
		_received.append(performed)


## Uma posição a `offset` metros do centro do ponto (a altura também soma, para o teste de altura).
func _around(offset: Vector3, center: Vector3 = CENTER) -> Vector3:
	return center + offset


func test_the_limit_is_inclusive_on_each_axis_and_a_millimeter_more_is_out() -> void:
	var axes: Array[Vector3] = [Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0)]
	for axis: Vector3 in axes:
		var at_limit: Result = _service.peek_within_reach(_around(axis * InteractionService.INTERACT_REACH_M), POI_ID)
		assert_true(at_limit.ok, "Em %s, no limite exato, passa." % str(axis))
		var beyond: Result = _service.peek_within_reach(_around(axis * (InteractionService.INTERACT_REACH_M + MILLIMETER_M)), POI_ID)
		assert_eq(beyond.code, InteractionService.CODE_TOO_FAR, "Em %s, um milímetro depois, não." % str(axis))


func test_the_distance_is_euclidean_on_the_horizontal_plane() -> void:
	for side: float in [1.0, -1.0]:
		assert_true(_service.peek_within_reach(_around(Vector3(side * DIAGONAL_IN_M, 0.0, DIAGONAL_IN_M)), POI_ID).ok, "A 2,97 m na diagonal passa (lado %s)." % str(side))
		assert_eq(_service.peek_within_reach(_around(Vector3(side * DIAGONAL_OUT_M, 0.0, DIAGONAL_OUT_M)), POI_ID).code, InteractionService.CODE_TOO_FAR, "A 3,012 m na diagonal não (lado %s)." % str(side))


func test_the_height_does_not_count() -> void:
	for height: float in [-500.0, 0.0, CENTER.y, 5000.0]:
		assert_true(_service.peek_within_reach(Vector3(CENTER.x + 1.0, height, CENTER.z), POI_ID).ok, "A 1 m na horizontal passa em qualquer altura (%s)." % str(height))
		assert_eq(_service.peek_within_reach(Vector3(CENTER.x + 4.0, height, CENTER.z), POI_ID).code, InteractionService.CODE_TOO_FAR, "A 4 m na horizontal não passa em nenhuma altura (%s)." % str(height))


func test_an_unknown_point_and_a_non_finite_position_are_refused_with_their_own_codes() -> void:
	assert_eq(_service.peek_within_reach(_around(Vector3.ZERO), UNKNOWN_POI_ID).code, InteractionService.CODE_UNKNOWN_POI)
	assert_eq(_service.peek_within_reach(_around(Vector3.ZERO), "").code, InteractionService.CODE_UNKNOWN_POI, "Ponto vazio também não existe.")
	var bad_positions: Array[Vector3] = [Vector3(INF, CENTER.y, CENTER.z), Vector3(CENTER.x, NAN, CENTER.z), Vector3(CENTER.x, CENTER.y, -INF)]
	for bad: Vector3 in bad_positions:
		assert_eq(_service.peek_within_reach(bad, POI_ID).code, InteractionService.CODE_INVALID_POSITION, "Posição %s não é finita." % str(bad))
		assert_eq(_service.peek_within_reach(bad, UNKNOWN_POI_ID).code, InteractionService.CODE_INVALID_POSITION, "A posição é conferida ANTES do ponto, como no `request_interact`.")


func test_it_publishes_no_event_and_changes_nothing() -> void:
	var summary: Dictionary = _service.debug_summary()
	var points_before: Array[PointOfInterest] = _service.peek_points()
	var spots: Array[Vector3] = [_around(Vector3.ZERO), _around(Vector3(InteractionService.INTERACT_REACH_M + 1.0, 0.0, 0.0)), Vector3(INF, 0.0, 0.0)]
	for spot: Vector3 in spots:
		for poi_id: String in [POI_ID, OTHER_POI_ID, UNKNOWN_POI_ID]:
			_service.peek_within_reach(spot, poi_id)
	_runner.run_steps(1)
	assert_eq(_received.size(), 0, "Nenhum `InteractionPerformed`, nem no sucesso nem na recusa.")
	assert_eq(_service.debug_summary(), summary, "O serviço segue com os mesmos pontos.")
	var points_after: Array[PointOfInterest] = _service.peek_points()
	assert_eq(points_after.size(), points_before.size())
	for index: int in points_before.size():
		assert_eq([points_after[index].id, points_after[index].position], [points_before[index].id, points_before[index].position], "Os pontos não mudaram.")
	assert_true(_service.request_interact(ACTOR_ID, _around(Vector3.ZERO), POI_ID).result.ok)
	_runner.run_steps(1)
	assert_eq(_received.size(), 1, "Controle: o `request_interact` publica, e o teste enxerga o evento.")


func test_the_decision_is_the_same_as_request_interact_over_a_grid_of_distances() -> void:
	var directions: Array[Vector3] = [Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.7071, 0.0, 0.7071), Vector3(-0.6, 0.0, 0.8)]
	var centers: Array[Vector3] = [CENTER, OTHER_CENTER]
	var poi_ids: Array[String] = [POI_ID, OTHER_POI_ID, UNKNOWN_POI_ID]
	var checked: int = 0
	for center: Vector3 in centers:
		for direction: Vector3 in directions:
			for distance: float in GRID_M:
				for poi_id: String in poi_ids:
					var spot: Vector3 = _around(direction * distance, center)
					var peeked: Result = _service.peek_within_reach(spot, poi_id)
					var interacted: Result = _service.request_interact(ACTOR_ID, spot, poi_id).result
					assert_eq([peeked.ok, peeked.code], [interacted.ok, interacted.code], "Posição %s, ponto %s: a mesma decisão." % [str(spot), poi_id])
					checked += 1
	assert_eq(checked, centers.size() * directions.size() * GRID_M.size() * poi_ids.size(), "A grade inteira foi percorrida.")


func test_request_interact_keeps_its_messages_and_peek_within_reach_speaks_of_the_position() -> void:
	var bad: Vector3 = Vector3(INF, CENTER.y, CENTER.z)
	var far: Vector3 = _around(Vector3(4.0, 0.0, 0.0))
	assert_eq(_service.request_interact(ACTOR_ID, bad, POI_ID).result.message, "InteractionService.request_interact: ator %d, posição %s não finita; esperado números finitos." % [ACTOR_ID, str(bad)])
	assert_eq(_service.request_interact(ACTOR_ID, _around(Vector3.ZERO), UNKNOWN_POI_ID).result.message, "InteractionService.request_interact: o ponto '%s' não existe; esperado um dos 2 pontos carregados (%s, %s)." % [UNKNOWN_POI_ID, POI_ID, OTHER_POI_ID])
	assert_eq(_service.request_interact(ACTOR_ID, far, POI_ID).result.message, "InteractionService.request_interact: ator %d muito longe do ponto '%s' (4.0 m, alcance de 3.0 m); esperado chegar a 3.0 m ou menos." % [ACTOR_ID, POI_ID])
	assert_eq(_service.peek_within_reach(bad, POI_ID).message, "InteractionService.peek_within_reach: posição %s não finita; esperado números finitos." % str(bad))
	assert_eq(_service.peek_within_reach(far, POI_ID).message, "InteractionService.peek_within_reach: a posição %s muito longe do ponto '%s' (4.0 m, alcance de 3.0 m); esperado chegar a 3.0 m ou menos." % [str(far), POI_ID])
	assert_string_contains(_service.peek_within_reach(far, UNKNOWN_POI_ID).message, "InteractionService.peek_within_reach: o ponto '%s' não existe" % UNKNOWN_POI_ID)
