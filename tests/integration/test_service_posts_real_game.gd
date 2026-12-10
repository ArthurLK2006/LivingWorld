extends GutTest
## LW-095e: os postos de serviço no JOGO REAL (`res://data` inteiro: NPCs, mundo e economia, com `data/economy/service_posts.json` e as horas de serviço de `data/economy/service_hours.json`, ativadas em 09/12/2026; docs/modules/economy.md, seção 6). Na partida nova, pela hora do jogo novo e pela semente padrão, confere em 24 horas (um dia de relógio inteiro: cada hora do dia passa uma vez):
## (1) a lista de trabalhadores de cada posto é a que o `npc` informa (o `work_place_id` de cada NPC vivo; o `npc` é o dono do dado e a economia só deriva); (2) a conta do MERCADO paga a folha de cada posto SÓ nas horas de serviço do ofício dele (as janelas lidas dos dados, não números fixos), com UM `WagesPaid` por posto e por hora aberta e 1 de salário a cada guarda e estalajadeiro;
## (3) os postos seguem `running` e as conservações do dinheiro e dos bens fecham. A folha que os postos pagam é a soma do `amount_each` vezes os trabalhadores (os mercados também vendem comida nessas horas). Antes da ativação das horas o teste cobria 2 horas com o posto pago em todas; agora o dia inteiro, contando as folhas de cada posto (pega o posto pago em horas a mais ou a menos; a hora exata de cada janela é conferida em `test_service_hours.gd`).

const HOURS: int = 24
const MINUTES_PER_HOUR: int = 60
const POST_PLACES: Array[String] = ["a_work_06", "a_work_07", "b_work_07", "b_work_08", "c_work_04", "c_work_05"]
const WAGE: int = 1
const PAID_WORKERS: int = 30


func test_the_markets_pay_every_guard_and_innkeeper_only_in_the_service_hours_of_the_new_game() -> void:
	var data: NpcLifeCheck.GameData = NpcLifeCheck.load_game_data()
	assert_eq(data.problem, "")
	var npc_setup: NpcSetup = NpcSetup.from_dir("res://data", SettlementService.new(data.settlements, data.places))
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	var service_hours: ServiceHours = economy_setup.definitions.service_hours
	assert_false(service_hours.is_empty(), "Os dados reais trazem as horas de serviço dos postos.")
	var runner: SimulationRunner = SimulationRunner.new(GameAppNode.DEFAULT_WORLD_SEED, GameAppNode.NEW_GAME_START_MINUTE)
	var modules: GameModules = GameModules.register(runner, data.terrain, data.points, npc_setup, economy_setup, WorldSetup.from_dir("res://data/world", data.settlements))
	runner.start_new_game()
	var economy: EconomyModule = modules.economy
	var post_ids: Dictionary[int, String] = {}
	for place_id: String in POST_PLACES:
		var post: EconomyReplies.PostQuery = economy.peek_post_at(place_id)
		assert_true(post.result.ok, "Há um posto em %s." % place_id)
		post_ids[post.workplace_id] = place_id
	var paid: Array[WagesPaid] = []
	runner.world.context.events.subscribe("WagesPaid", func(event: SimEvent) -> void:
		if post_ids.has((event as WagesPaid).workplace_id):
			paid.append(event))
	for _minute: int in HOURS * MINUTES_PER_HOUR:
		runner.step_once()
	var workers_by_place: Dictionary[String, Array] = {}
	for npc_id: int in modules.npc.peek_npc_ids():
		var npc: NpcModule.NpcQuery = modules.npc.peek_npc(npc_id)
		if npc.is_alive and POST_PLACES.has(npc.work_place_id):
			if not workers_by_place.has(npc.work_place_id):
				workers_by_place[npc.work_place_id] = []
			workers_by_place[npc.work_place_id].append(npc_id)
	var events_by_post: Dictionary[int, int] = {}
	for event: WagesPaid in paid:
		var count: int = events_by_post.get(event.workplace_id, 0)
		events_by_post[event.workplace_id] = count + 1
	var assigned: int = 0
	var expected_events: int = 0
	var expected_payroll: int = 0
	for place_id: String in POST_PLACES:
		var post: EconomyReplies.PostQuery = economy.peek_post_at(place_id)
		var expected: Array = workers_by_place.get(place_id, [])
		expected.sort()
		assert_eq(Array(post.worker_ids), expected, "%s: a folha do posto é a lista que o `npc` informa." % place_id)
		assert_true(post.running, "%s segue pago." % place_id)
		assigned += post.workers_assigned
		var open_hours: int = 0
		for hour_of_day: int in HOURS:
			if service_hours.is_open(post.occupation_id, hour_of_day):
				open_hours += 1
		assert_eq(events_by_post.get(post.workplace_id, 0), open_hours, "%s (%s): uma folha por hora de serviço do ofício, nem mais nem menos." % [place_id, post.occupation_id])
		expected_events += open_hours
		expected_payroll += open_hours * post.workers_assigned * WAGE
	assert_eq(assigned, PAID_WORKERS, "Os 30 guardas e estalajadeiros da população nascem nos postos.")
	assert_lt(expected_events, HOURS * POST_PLACES.size(), "Os postos ficam fechados parte do dia: não são as 24 horas de cada um.")
	assert_gt(expected_events, 0, "Os postos abrem em alguma hora do dia.")
	assert_eq(paid.size(), expected_events, "Um `WagesPaid` por posto e por hora de serviço.")
	var payroll: int = 0
	for event: WagesPaid in paid:
		assert_eq(event.amount_each, WAGE)
		payroll += event.amount_each * economy.peek_post(event.workplace_id).workers_assigned
	assert_eq(payroll, expected_payroll, "A folha dos postos no dia, só nas horas de serviço.")
	assert_true(economy.peek_conservation().ok)
	assert_eq(economy.validate(), [] as Array[String])
	runner.world.teardown()
