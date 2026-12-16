extends GutTest
## LW-176b: o F9 devolve o JOGADOR por inteiro (o F5 e o F9 de desenvolvimento só servem se o jogo salvo volta como estava). O jogo é o REAL (`GameAppNode.start_default_game`, só `--headless`, sem janela): o `PlayerBody` de verdade nasce, anda até o bosque,
## recebe a ferramenta, ENTREGA uma coleta e deixa a seguinte ATIVA; o F5 (`quick_save`) grava; o jogador sai do alcance e o mundo anda; o F9 (`quick_load`) carrega num runner novo e a ponte é renovada. Confere que `peek_saved_player` devolve o MESMO ator e a MESMA
## posição, que o corpo ADOTA esse ator (sem pedir outro) e que a posição, a mochila (economia e kit), a proficiência, o saldo e a coleta em andamento são iguais aos do F5, com UMA conta de jogador só (nenhum dono novo, nenhuma moeda criada). Cobre também: o jogo novo
## (nada muda: o nascimento do corpo é o histórico), adotar duas vezes seguidas, o save sem jogador, o save ambíguo, a posição fora do terreno (`push_error` e nascimento normal) e a leitura que nunca escreve. A decisão pura fica em `tests/unit/test_player_adoption.gd`.

const WORLD_DIR: String = "res://data/world"
const SETTLEMENT: String = "test_settlement_a"
const WOOD_POI: String = "poi_wood_a"
## A ferramenta que o nó de madeira pede (S6b: machado nível 1; o bem genérico `tool` já não coleta madeira).
const TOOL: String = "axe_stone"
const BESIDE_M: float = 2.0
const FAR_M: float = 80.0
const OUTSIDE_M: float = -50.0
const MISSING_ACTOR: int = 777777
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const STEPS_AFTER_SAVE: int = 90
const MINUTES_INTO_SECOND_GATHER: int = 4
const SKILL_USES: int = 3
const SKILL_DIFFICULTY: int = 100
const MAX_STEPS: int = 200
const POSITION_TOLERANCE_M: float = 0.001

var _dir: DirAccess
var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge


## Uma ponte cujo `peek_saved_player` devolve o que o teste mandar (o resto é a ponte real do jogo): serve a um save que o `character` jamais aceitaria, como uma posição fora do mapa.
class LyingBridge:
	extends SimBridge

	var answer: BridgeReplies.SavedPlayerReply

	func peek_saved_player() -> BridgeReplies.SavedPlayerReply:
		return answer


func before_each() -> void:
	_dir = DirAccess.create_temp("lw176b_player")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()


func after_each() -> void:
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


## O corpo do jogador NOVO sobre a ponte dada (ou a atual), como a cena principal o cria a cada carga: terreno ligado, nó de referência e `setup`. Sem física depois daqui: o corpo só vai aonde o teste o põe.
func _spawn_body(bridge: SimBridge = null) -> PlayerBody:
	var used: SimBridge = _app.peek_bridge() if bridge == null else bridge
	var terrain_view: TerrainView = TerrainView.new()
	add_child_autofree(terrain_view)
	terrain_view.setup(used)
	terrain_view.set_focus(_wood_position())
	terrain_view.process_budget(HUGE_BUDGET_MS)
	for _frame: int in COLLISION_FRAMES:
		await get_tree().physics_frame
	var reference: Node3D = Node3D.new()
	add_child_autofree(reference)
	var body: PlayerBody = PlayerBody.new()
	add_child_autofree(body)
	assert_true(body.setup(used, terrain_view, reference), "O corpo nasceu.")
	body.set_physics_process(false)
	return body


func _wood_position() -> Vector3:
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == WOOD_POI:
			return point.position
	assert_true(false, "O ponto %s existe nos dados reais." % WOOD_POI)
	return Vector3.ZERO


func _now() -> int:
	return _host.runner.world.context.clock.total_minutes()


func _advance_to(minute: int) -> void:
	for step: int in MAX_STEPS:
		if _now() >= minute:
			return
		_host.runner.run_steps(1)
	assert_true(_now() >= minute, "O relógio chegou ao minuto %d." % minute)


## O jogador até o F5: a 2 m do bosque, com a ferramenta do mercado, UMA coleta ENTREGUE (madeira na mochila), pontos na habilidade e a coleta seguinte ATIVA, no meio do caminho. Termina entre passos (sem eventos na fila): pronto para o F5.
func _play_until_f5(actor_id: int) -> void:
	assert_true(_bridge.request_report_position(actor_id, _wood_position() + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok, "O jogador anda até 2 m do bosque.")
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, actor_id, TOOL, 1).ok, "Recebe a ferramenta do mercado.")
	var first: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(actor_id, WOOD_POI)
	assert_true(first.result.ok, first.result.message)
	_advance_to(first.ends_minute)
	var delivered: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(actor_id)
	assert_true(delivered.result.ok, delivered.result.message)
	assert_gt(delivered.quantity, 0, "A coleta entregue pôs madeira na mochila.")
	for use: int in SKILL_USES:
		assert_true(_host.character.request_use_skill(actor_id, BridgePlayerGathering.SKILL_ID, SKILL_DIFFICULTY).result.ok)
	var second: BridgePlayerGatheringReplies.StartReply = _bridge.request_start_gather(actor_id, WOOD_POI)
	assert_true(second.result.ok, second.result.message)
	_advance_to(_now() + MINUTES_INTO_SECOND_GATHER)


## Tudo o que o F9 precisa devolver, em cópia, lido pela ponte e pelos módulos ATUAIS do host: o(s) ator(es), a posição, a mochila (economia: saldo, peso, capacidade e bens; kit do personagem), a proficiência, a coleta e o resumo da economia (donos, saldos e dinheiro criado).
func _snapshot(actor_id: int) -> Dictionary:
	var bridge: SimBridge = _app.peek_bridge()
	var stored: BridgeReplies.CharacterReply = bridge.peek_character(actor_id)
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = bridge.peek_player_economy(actor_id)
	var kit: CharacterInventoryQuery = _host.character.peek_inventory(actor_id)
	var skill: SkillQuery = _host.character.peek_skill(actor_id, BridgePlayerGathering.SKILL_ID)
	var gather: BridgePlayerGatheringReplies.GatherViewReply = bridge.peek_gather(actor_id)
	var kit_ids: Array[int] = []
	for item: ItemView in kit.items:
		kit_ids.append(item.item_id)
	var taken: Dictionary = {
		"actor_ids": _host.character.peek_actor_ids(),
		"position_x": stored.position.x,
		"position_z": stored.position.z,
		"funds": player.funds,
		"weight": player.weight,
		"capacity": player.capacity,
		"goods": player.goods,
		"kit_ids": kit_ids,
		"kit_weight": kit.total_weight,
		"skill_level": skill.level,
		"skill_points": skill.points,
		"gather": [gather.active, gather.node_id, gather.poi_id, gather.good_id, gather.started_minute, gather.ends_minute, gather.remaining_minutes, gather.quantity],
	}
	var summary: Dictionary = _host.economy.debug_summary()
	for key: String in summary:
		taken["economy." + key] = summary[key]
	return taken


func _assert_same_player(actual: Dictionary, expected: Dictionary, when: String) -> void:
	for key: String in expected:
		assert_eq(actual[key], expected[key], "%s: '%s' é o do F5." % [when, key])


## O jogador do F5 (corpo novo, jogada, `quick_save`), o mundo andando e o jogador longe, e o F9. Devolve o que foi lido ANTES do F5; a ponte (`_app.peek_bridge()`) e os módulos do host já são os do mundo carregado.
func _play_save_and_load() -> Dictionary:
	var body: PlayerBody = await _spawn_body()
	var actor_id: int = body.get_actor_id()
	_play_until_f5(actor_id)
	var before: Dictionary = _snapshot(actor_id)
	assert_true(before["gather"][0], "A coleta ficou ATIVA no F5.")
	assert_gt(int(before["skill_level"]) + int(before["skill_points"]), 0, "A habilidade tem proficiência a devolver.")
	var saved_hash: String = _host.runner.world.state_hash()
	assert_true(_app.quick_save().ok, "O F5 gravou.")
	assert_true(_bridge.request_report_position(actor_id, _wood_position() + Vector3(-FAR_M, 0.0, 0.0), 0.0).ok)
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_false(_bridge.peek_gather(actor_id).active, "Longe do bosque a coleta foi cancelada: o F9 tem de trazê-la de volta.")
	assert_true(_app.quick_load().ok, "O F9 carregou.")
	assert_ne(_app.peek_bridge(), _bridge, "A ponte é a do mundo carregado.")
	assert_eq(_host.runner.world.state_hash(), saved_hash, "O F9 devolveu o mundo do F5.")
	return before


func test_f5_then_f9_bring_back_the_same_player_with_everything() -> void:
	var before: Dictionary = await _play_save_and_load()
	var actor_id: int = (before["actor_ids"] as Array[int])[0]
	var bridge: SimBridge = _app.peek_bridge()
	var saved: BridgeReplies.SavedPlayerReply = bridge.peek_saved_player()
	assert_true(saved.result.ok, saved.result.message)
	assert_eq(saved.actor_id, actor_id, "A leitura devolve o MESMO ator.")
	assert_eq([saved.x_m, saved.z_m], [before["position_x"], before["position_z"]], "E a MESMA posição.")
	_assert_same_player(_snapshot(actor_id), before, "Logo depois do F9, antes do corpo")
	var reborn: PlayerBody = await _spawn_body()
	assert_eq(reborn.get_actor_id(), actor_id, "O corpo ADOTOU o ator do save, em vez de pedir outro.")
	assert_almost_eq(reborn.global_position.x, saved.x_m, POSITION_TOLERANCE_M, "O corpo nasceu no X guardado.")
	assert_almost_eq(reborn.global_position.z, saved.z_m, POSITION_TOLERANCE_M, "E no Z guardado.")
	var ground: BridgeReplies.HeightReply = bridge.peek_height(saved.x_m, saved.z_m)
	assert_almost_eq(reborn.global_position.y, ground.height_m + PlayerBody.SPAWN_CLEARANCE_M, POSITION_TOLERANCE_M, "Sobre o terreno.")
	_assert_same_player(_snapshot(actor_id), before, "Depois de o corpo adotar o ator")
	assert_true(bridge.peek_gather(actor_id).active, "A coleta em andamento continua ativa.")


func test_adopting_twice_in_a_row_duplicates_nothing() -> void:
	var before: Dictionary = await _play_save_and_load()
	var actor_id: int = (before["actor_ids"] as Array[int])[0]
	var first: PlayerBody = await _spawn_body()
	var second: PlayerBody = await _spawn_body()
	assert_eq([first.get_actor_id(), second.get_actor_id()], [actor_id, actor_id], "Os dois corpos adotam o mesmo ator.")
	_assert_same_player(_snapshot(actor_id), before, "Depois de adotar duas vezes")


func test_a_new_game_has_no_saved_player_and_the_body_spawns_as_always() -> void:
	var hash_before: String = _host.runner.world.state_hash()
	var saved: BridgeReplies.SavedPlayerReply = _bridge.peek_saved_player()
	assert_false(saved.result.ok)
	assert_eq([saved.result.code, saved.actor_id], [BridgeSavedPlayer.CODE_NO_SAVED_PLAYER, IdGenerator.NO_ID], "Jogo novo: nenhum jogador salvo.")
	assert_eq(_host.runner.world.state_hash(), hash_before, "Perguntar não muda o mundo.")
	var body: PlayerBody = await _spawn_body()
	var spawn: BridgeReplies.SpawnReply = _bridge.peek_spawn_point()
	var ids: Array[int] = [body.get_actor_id()]
	assert_ne(body.get_actor_id(), IdGenerator.NO_ID, "O corpo pediu um ator novo.")
	assert_eq(_host.character.peek_actor_ids(), ids, "Um ator só.")
	assert_eq(body.global_position, spawn.point + Vector3(0.0, PlayerBody.SPAWN_CLEARANCE_M, 0.0), "No ponto de nascimento do terreno.")
	var again: BridgeReplies.SavedPlayerReply = _bridge.peek_saved_player()
	assert_true(again.result.ok, "Agora há um jogador, e é o do corpo.")
	assert_eq(again.actor_id, body.get_actor_id())


func test_a_new_games_body_spawn_equals_the_historic_manual_spawn() -> void:
	var body: PlayerBody = await _spawn_body()
	var other_host: SimulationHostNode = SimulationHostNode.new()
	var other_app: GameAppNode = GameAppNode.new()
	other_app.bind_host(other_host)
	other_app.start_default_game(other_host)
	var other: SimBridge = other_app.peek_bridge()
	var spawned: BridgeReplies.SpawnCharacterReply = other.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	assert_true(other.request_open_player_account(spawned.actor_id).ok)
	assert_true(other.request_report_position(spawned.actor_id, body.global_position, 0.0).ok)
	assert_eq(spawned.actor_id, body.get_actor_id(), "Mesmo ID.")
	assert_eq(other_host.runner.world.state_hash(), _host.runner.world.state_hash(), "Jogo novo: o corpo faz o mesmo que o nascimento de sempre (pedir ator, abrir conta, relatar), nada a mais.")
	other_app.free()
	other_host.runner.finish()
	other_host.free()


func test_a_save_without_a_player_falls_to_the_normal_spawn() -> void:
	_host.runner.run_steps(STEPS_AFTER_SAVE)
	assert_true(_app.quick_save().ok)
	assert_true(_app.quick_load().ok)
	var saved: BridgeReplies.SavedPlayerReply = _app.peek_bridge().peek_saved_player()
	assert_eq(saved.result.code, BridgeSavedPlayer.CODE_NO_SAVED_PLAYER, "O save não tem jogador.")
	var body: PlayerBody = await _spawn_body()
	var ids: Array[int] = [body.get_actor_id()]
	assert_ne(body.get_actor_id(), IdGenerator.NO_ID)
	assert_eq(_host.character.peek_actor_ids(), ids, "Nasceu um ator só.")
	assert_true(_app.peek_bridge().peek_player_economy(body.get_actor_id()).result.ok, "Com a conta aberta.")


func test_two_saved_actors_are_never_guessed_the_body_reports_and_spawns_normally() -> void:
	var first: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	var second: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(first.result.ok and second.result.ok)
	var ids: Array[int] = _host.character.peek_actor_ids()
	assert_eq(ids, [first.actor_id, second.actor_id] as Array[int], "Os IDs saem em ordem crescente.")
	ids.clear()
	assert_eq(_host.character.peek_actor_ids().size(), 2, "A lista é uma cópia: esvaziá-la não mexe no módulo.")
	var saved: BridgeReplies.SavedPlayerReply = _bridge.peek_saved_player()
	assert_eq([saved.result.code, saved.actor_id], [BridgeSavedPlayer.CODE_AMBIGUOUS_SAVED_PLAYER, IdGenerator.NO_ID], "Ambíguo: não escolhe nenhum dos dois.")
	var body: PlayerBody = await _spawn_body()
	assert_push_error("mais de um personagem")
	assert_true(body.is_spawned())
	assert_false([first.actor_id, second.actor_id].has(body.get_actor_id()), "Nasceu um ator novo, sem adotar o errado.")
	assert_eq(_host.character.peek_actor_ids().size(), 3)


func test_a_saved_position_outside_the_terrain_falls_to_the_normal_spawn_and_logs_the_error() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	var lying: LyingBridge = LyingBridge.new(_host, loaded.terrain, [], _host.npc)
	lying.answer = BridgeReplies.SavedPlayerReply.new(Result.success(), MISSING_ACTOR, OUTSIDE_M, OUTSIDE_M)
	var body: PlayerBody = await _spawn_body(lying)
	assert_push_error("fora do terreno")
	assert_true(body.is_spawned(), "O jogo não caiu.")
	assert_ne(body.get_actor_id(), MISSING_ACTOR, "Não adotou o ator da posição inválida.")
	var ids: Array[int] = [body.get_actor_id()]
	assert_eq(_host.character.peek_actor_ids(), ids, "Nasceu um ator novo, como num jogo novo.")
	assert_true(body.global_position.x > 0.0 and body.global_position.z > 0.0, "No ponto de nascimento, dentro do mapa.")


func test_asking_for_the_saved_player_never_writes() -> void:
	var empty_hash: String = _host.runner.world.state_hash()
	_bridge.peek_saved_player()
	assert_eq(_host.runner.world.state_hash(), empty_hash, "Sem jogador salvo: o mundo ficou igual.")
	var body: PlayerBody = await _spawn_body()
	var hash_before: String = _host.runner.world.state_hash()
	var characters_before: Dictionary = _host.character.serialize()
	var snapshot_before: Dictionary = _snapshot(body.get_actor_id())
	for ask: int in 3:
		assert_true(_bridge.peek_saved_player().result.ok)
	assert_eq(_host.runner.world.state_hash(), hash_before, "Com jogador salvo: o mundo ficou igual.")
	assert_eq(_host.character.serialize(), characters_before, "O personagem ficou igual.")
	_assert_same_player(_snapshot(body.get_actor_id()), snapshot_before, "Depois de perguntar")


func test_opening_the_player_account_again_creates_no_second_account_and_no_money() -> void:
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	assert_true(_bridge.request_open_player_account(spawned.actor_id).ok)
	var summary_before: Dictionary = _host.economy.debug_summary()
	var funds_before: int = _bridge.peek_player_economy(spawned.actor_id).funds
	for again: int in 2:
		assert_true(_bridge.request_open_player_account(spawned.actor_id).ok, "Abrir de novo para o mesmo ator é aceito.")
	assert_eq(_host.economy.debug_summary(), summary_before, "Nenhum dono novo e nenhum `mint`: o resumo da economia é o mesmo.")
	assert_eq(_bridge.peek_player_economy(spawned.actor_id).funds, funds_before, "O saldo não mudou.")
