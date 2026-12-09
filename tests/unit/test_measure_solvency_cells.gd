extends GutTest
## Régua P29 (PROPOSTA): as colunas de solvência do `tools/measure_economy --solvency` (`SolvencyCells`) num jogo MONTADO como o real (`GameModules`, dados de `res://data`, build de desenvolvimento, a montagem de `test_measure_merchant_cells.gd`) e SEM a
## população dos dados: quem nasce é quem o teste cria. Cobre: os nomes e a ordem das colunas; o caixa de cada mercado bate com a economia e só o do povoado de um posto pago cai; a sequência de paradas dos locais de produção (1, 7 e 8 linhas; só passa
## do limite quem está acima de 7) e o local que volta a rodar, que sai da conta; `posts_paid_hours` conta só o `WagesPaid` de POSTO de serviço (24 por dia), nunca o de local de produção, e não conta a hora em que o mercado não tinha o dinheiro; ler as
## células não muda o estado e duas leituras no mesmo dia dão a mesma linha.

const DATA_DIR: String = "res://data"
const WORLD_DIR: String = "res://data/world"
const SEED: int = 29
const SETTLEMENT_A: String = "test_settlement_a"
const SETTLEMENT_B: String = "test_settlement_b"
const SETTLEMENT_C: String = "test_settlement_c"
const SETTLEMENTS: Array[String] = [SETTLEMENT_A, SETTLEMENT_B, SETTLEMENT_C]
const HOME_A: String = "a_home_01"
## Nos dados de hoje: `post_a_guard` ocupa `a_work_06` (salário 1 por hora) e `site_a_grow_grain_1` ocupa `a_work_01` (`grow_grain`: 4 lavradores por lote).
const POST_PLACE: String = "a_work_06"
const SITE_PLACE: String = "a_work_01"
const GUARD: String = "guard"
const FARMER: String = "farmer"
const GUARD_WAGE: int = 1
const GUARDS: int = 3
const FARM_TEAM: int = 4
## Horas de folha que o caixa do mercado cobre no teste da hora sem pagamento.
const FUNDED_HOURS: int = 2
const HUNGER: int = 0
const MORNING: int = 7 * 60
const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
## Os índices das células de `row()` com os três povoados.
const MONEY_A: int = 0
const MONEY_B: int = 1
const MONEY_C: int = 2
const IDLE_MAX: int = 3
const IDLE_OVER: int = 4
const POSTS_PAID: int = 5

var _data: NpcLifeCheck.GameData
var _places: SettlementService
var _runners: Array[SimulationRunner] = []
## Os nomes que o medidor põe no fim do cabeçalho (variável e não constante: `PackedStringArray([...])` não é expressão constante).
var _names: PackedStringArray = PackedStringArray(["money_market_a", "money_market_b", "money_market_c", "sites_idle_max_days", "sites_idle_over_7d", "posts_paid_hours"])


class Rig:
	extends RefCounted

	var runner: SimulationRunner
	var setup: NpcSetup
	var economy: EconomyModule
	var npc: NpcModule
	var cells: SolvencyCells
	## Todo `WagesPaid` que a assinatura do PRÓPRIO teste ouviu (a da classe é outra).
	var wages: Array[WagesPaid] = []


func before_all() -> void:
	_data = NpcLifeCheck.load_game_data()
	assert_eq(_data.problem, "", "Os dados reais do jogo carregam.")
	_places = SettlementService.new(_data.settlements, _data.places)


func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()


# ---------------------------------------------------------------------------------------------------- montagem

## O jogo como o real, sem população. `market_money` de 0 em diante troca o saldo inicial dos mercados (o dado real é bem maior); -1 deixa o dado. As células nascem logo depois do início, como no `measure_economy`.
func _rig(start_minute: int, market_money: int = -1) -> Rig:
	var rig: Rig = Rig.new()
	rig.setup = NpcSetup.from_dir(DATA_DIR, _places, true)
	assert_true(rig.setup.result.ok, rig.setup.result.message)
	rig.setup.definitions.population = null
	var economy_setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(economy_setup.result.ok, economy_setup.result.message)
	## Horas de serviço (ativadas em 09/12/2026): os dados reais fecham o posto fora do horário do ofício; este teste é da folha por hora e conta com os postos abertos as 24 horas, como antes (as horas têm teste próprio: `test_service_hours.gd`, `test_service_hours_official_data.gd` e `test_service_posts_real_game.gd`).
	economy_setup.definitions.service_hours = ServiceHours.new()
	for kind: OwnerKindDef in economy_setup.definitions.kinds:
		if kind.id == MarketBook.KIND_MARKET and market_money >= 0:
			kind.initial_balance = market_money
	rig.runner = SimulationRunner.new(SEED, start_minute)
	_runners.append(rig.runner)
	var modules: GameModules = GameModules.register(rig.runner, _data.terrain, _data.points, rig.setup, economy_setup, WorldSetup.from_dir(WORLD_DIR, _data.settlements, true))
	assert_true(modules.result.ok, modules.result.message)
	rig.runner.start_new_game()
	var events: EventBus = rig.runner.world.context.events
	events.subscribe(NpcModule.WAGES_PAID_EVENT_TYPE, func(event: SimEvent) -> void: rig.wages.append(event as WagesPaid))
	rig.cells = SolvencyCells.new(modules.economy, SETTLEMENTS, events)
	rig.economy = modules.economy
	rig.npc = modules.npc
	return rig


## Cria `count` NPCs do ofício dado, nascidos no local de trabalho dado, com a casa no A e SEM fome (ela sobe 5 por hora: nas primeiras horas ninguém come nem compra). A economia atribui cada um ao posto ou ao local de produção que ocupa o `work_place_id`.
func _staff(rig: Rig, occupation_id: String, work_place_id: String, count: int) -> void:
	rig.setup.need_defs[HUNGER].start_value = 0
	var spot: Vector3 = _places.peek_place(work_place_id).place.position
	for _worker: int in count:
		var spec: NpcSpec = NpcSpec.new()
		spec.name_key = "npc.name.villager"
		spec.name_number = 1
		spec.occupation_id = occupation_id
		spec.settlement_id = SETTLEMENT_A
		spec.place_id = work_place_id
		spec.home_place_id = HOME_A
		spec.work_place_id = work_place_id
		spec.x_cm = roundi(spot.x * TerrainData.CM_PER_METER)
		spec.z_cm = roundi(spot.z * TerrainData.CM_PER_METER)
		var created: NpcModule.CreateResult = rig.npc.request_create_npc(spec)
		assert_true(created.result.ok, created.result.message)


## As células do dia `day` como inteiros, na ordem das colunas.
func _numbers(rig: Rig, day: int) -> Array[int]:
	var numbers: Array[int] = []
	for cell: String in rig.cells.row(day):
		numbers.append(int(cell))
	return numbers


## O caixa de cada mercado, direto da economia, na ordem de `SETTLEMENTS`.
func _market_cash(rig: Rig) -> Array[int]:
	var cash: Array[int] = []
	for settlement_id: String in SETTLEMENTS:
		cash.append(rig.economy.peek_balance(rig.economy.peek_market_of(settlement_id).market_id).balance)
	return cash


func _site_count(rig: Rig) -> int:
	var total: int = 0
	for settlement_id: String in SETTLEMENTS:
		total += rig.economy.peek_sites_of(settlement_id).sites.size()
	return total


func _running_sites(rig: Rig) -> int:
	var running: int = 0
	for settlement_id: String in SETTLEMENTS:
		for site: EconomyReplies.SiteQuery in rig.economy.peek_sites_of(settlement_id).sites:
			running += int(site.running)
	return running


## Os `WagesPaid` ouvidos pelo teste que são de posto de serviço: quem classifica é a economia (`peek_post`), não a classe.
func _post_wages(rig: Rig) -> Array[WagesPaid]:
	var found: Array[WagesPaid] = []
	for paid: WagesPaid in rig.wages:
		if rig.economy.peek_post(paid.workplace_id).result.ok:
			found.append(paid)
	return found


## Os `WagesPaid` ouvidos pelo teste que são de local de produção (`peek_site`).
func _site_wages(rig: Rig) -> Array[WagesPaid]:
	var found: Array[WagesPaid] = []
	for paid: WagesPaid in rig.wages:
		if rig.economy.peek_site(paid.workplace_id).result.ok:
			found.append(paid)
	return found


# ---------------------------------------------------------------------------------------------------- o que o medidor imprime

func test_the_columns_are_the_six_named_ones_in_order_and_each_row_has_one_cell_per_column() -> void:
	var rig: Rig = _rig(MORNING)
	assert_eq(rig.cells.columns(), _names, "Os nomes e a ordem que o medidor põe no fim do cabeçalho: um caixa por povoado e as três colunas fixas.")
	assert_eq(rig.cells.row(0).size(), _names.size(), "Uma célula por coluna, nem uma a mais nem a menos.")


func test_the_market_cash_cells_match_the_economy_and_only_the_one_of_a_paid_post_falls() -> void:
	var rig: Rig = _rig(MORNING)
	var cash_before: Array[int] = _market_cash(rig)
	var opening: Array[int] = _numbers(rig, 0)
	assert_eq([opening[MONEY_A], opening[MONEY_B], opening[MONEY_C]] as Array[int], cash_before, "Cada célula é o saldo da conta do mercado do povoado, a mesma que o `money_market` soma.")
	assert_gt(cash_before[0] + cash_before[1] + cash_before[2], 0, "Os mercados têm dinheiro: o zero não passaria por igual.")
	_staff(rig, GUARD, POST_PLACE, GUARDS)
	assert_eq(rig.economy.peek_post_at(POST_PLACE).workers_assigned, GUARDS, "A economia pôs os guardas no posto pelo `work_place_id`.")
	rig.runner.run_steps(3 * MINUTES_PER_HOUR)
	var paid_hours: int = _post_wages(rig).size()
	assert_gt(paid_hours, 0, "O posto pagou a folha nessas horas.")
	var cash_after: Array[int] = _market_cash(rig)
	var cells: Array[int] = _numbers(rig, 1)
	assert_eq([cells[MONEY_A], cells[MONEY_B], cells[MONEY_C]] as Array[int], cash_after, "As células seguem a economia depois da folha.")
	assert_eq(cash_after, [cash_before[0] - paid_hours * GUARDS * GUARD_WAGE, cash_before[1], cash_before[2]] as Array[int], "Só o mercado do povoado do posto cai, pela folha exata: horas pagas x guardas x salário.")


func test_a_site_stopped_for_n_lines_reads_n_and_only_the_ones_over_seven_count_as_idle() -> void:
	var rig: Rig = _rig(MORNING)
	var total: int = _site_count(rig)
	assert_gt(total, 0, "Os dados reais têm locais de produção.")
	assert_eq(_numbers(rig, 0)[IDLE_MAX], 0, "No dia 0, antes da primeira hora de folha, os locais seguem como o jogo os cria: rodando.")
	rig.runner.run_days(1)
	assert_eq(_running_sites(rig), 0, "Sem população nenhum local tem trabalhador: todos pararam na primeira hora.")
	assert_eq(_numbers(rig, 1)[IDLE_MAX], 1, "A primeira linha com o local parado vale 1.")
	rig.runner.run_days(6)
	var seventh: Array[int] = _numbers(rig, 7)
	assert_eq([seventh[IDLE_MAX], seventh[IDLE_OVER]] as Array[int], [7, 0] as Array[int], "No dia 7 a sequência é 7, o limite: ainda não passa dele.")
	rig.runner.run_days(1)
	var eighth: Array[int] = _numbers(rig, 8)
	assert_eq([eighth[IDLE_MAX], eighth[IDLE_OVER]] as Array[int], [8, total] as Array[int], "No dia 8 todo local passou de 7 linhas seguidas.")


func test_a_site_that_runs_again_leaves_the_idle_count() -> void:
	var rig: Rig = _rig(MORNING)
	var total: int = _site_count(rig)
	rig.runner.run_days(1)
	_numbers(rig, 1)
	rig.runner.run_days(7)
	assert_eq(_numbers(rig, 8)[IDLE_OVER], total, "No dia 8 todos passam do limite: a base da prova.")
	_staff(rig, FARMER, SITE_PLACE, FARM_TEAM)
	rig.runner.run_steps(MINUTES_PER_HOUR)
	var farm: EconomyReplies.SiteQuery = rig.economy.peek_site_at(SITE_PLACE)
	assert_true(farm.running, "Uma hora depois de ganhar a equipe inteira o local de produção roda de novo (motivo da parada, se parou: '%s')." % farm.reason)
	var ninth: Array[int] = _numbers(rig, 9)
	assert_eq([ninth[IDLE_MAX], ninth[IDLE_OVER]] as Array[int], [9, total - 1] as Array[int], "Os outros locais seguem parados (9 linhas); o que voltou a rodar saiu da conta.")


## Um local que volta a rodar e para DE NOVO começa a contar outra vez do 1: só volta a passar do limite na oitava linha em que é visto parado depois da nova parada (e não direto, como se a parada antiga continuasse).
## Conta com a calibração de hoje (a fazenda para sozinha em poucos dias): se a economia mudar, o teste falha à vista na linha da segunda parada. Os dias sem chamada de `_numbers` são dias em que nada volta a rodar.
func test_a_site_that_stops_again_restarts_its_sequence_at_one() -> void:
	var rig: Rig = _rig(MORNING)
	var total: int = _site_count(rig)
	rig.runner.run_days(1)
	_numbers(rig, 1)
	rig.runner.run_days(7)
	assert_eq(_numbers(rig, 8)[IDLE_OVER], total, "No dia 8 todos passam do limite: a base da prova.")
	_staff(rig, FARMER, SITE_PLACE, FARM_TEAM)
	rig.runner.run_steps(MINUTES_PER_HOUR)
	assert_true(rig.economy.peek_site_at(SITE_PLACE).running, "Com a equipe inteira o local de produção roda de novo.")
	assert_eq(_numbers(rig, 9)[IDLE_OVER], total - 1, "Visto rodando, ele sai da conta e a memória dele se apaga.")
	var stopped_day: int = 9
	while rig.economy.peek_site_at(SITE_PLACE).running and stopped_day < 12:
		rig.runner.run_days(1)
		stopped_day += 1
	var farm: EconomyReplies.SiteQuery = rig.economy.peek_site_at(SITE_PLACE)
	assert_false(farm.running, "Em poucos dias o local para outra vez (motivo: '%s')." % farm.reason)
	assert_eq(_numbers(rig, stopped_day)[IDLE_OVER], total - 1, "A sequência dele recomeça: não volta direto para os que passaram do limite.")
	rig.runner.run_days(6)
	assert_eq(_numbers(rig, stopped_day + 6)[IDLE_OVER], total - 1, "Na sétima linha parado (sequência 7) ainda não passou do limite.")
	rig.runner.run_days(1)
	assert_eq(_numbers(rig, stopped_day + 7)[IDLE_OVER], total, "Na oitava linha parado (sequência 8) volta a passar: a sequência recomeçou do 1.")
	assert_false(rig.economy.peek_site_at(SITE_PLACE).running, "E ele seguia parado no fim: a contagem não veio de uma leitura rodando.")


func test_posts_paid_hours_count_the_post_payroll_every_hour_and_not_the_one_of_production_sites() -> void:
	var rig: Rig = _rig(MORNING)
	_staff(rig, GUARD, POST_PLACE, GUARDS)
	_staff(rig, FARMER, SITE_PLACE, FARM_TEAM)
	assert_eq(rig.economy.peek_post_at(POST_PLACE).workers_assigned, GUARDS, "A economia pôs os guardas no posto pelo `work_place_id`.")
	assert_eq(rig.economy.peek_site_at(SITE_PLACE).workers_assigned, FARM_TEAM, "E os lavradores no local de produção.")
	assert_eq(_numbers(rig, 0)[POSTS_PAID], 0, "Nada foi pago antes do primeiro passo.")
	rig.runner.run_days(1)
	assert_eq([rig.economy.peek_post_at(POST_PLACE).workers_assigned, rig.economy.peek_site_at(SITE_PLACE).workers_assigned] as Array[int], [GUARDS, FARM_TEAM] as Array[int], "Ninguém trocou de emprego no dia.")
	assert_eq(_numbers(rig, 1)[POSTS_PAID], HOURS_PER_DAY, "O posto com equipe e caixa paga uma folha por hora: 24 por dia.")
	assert_gt(_site_wages(rig).size(), 0, "O local de produção com equipe também pagou folha (`WagesPaid`) no mesmo dia, e isso não entra na coluna.")
	assert_eq(_post_wages(rig).size(), HOURS_PER_DAY, "A contagem do próprio teste, só de posto, é a da coluna.")
	rig.runner.run_days(1)
	assert_eq(_numbers(rig, 2)[POSTS_PAID], 2 * HOURS_PER_DAY, "A coluna ACUMULA: o dia 2 soma os dois dias.")


func test_an_hour_the_market_could_not_pay_does_not_count() -> void:
	var rig: Rig = _rig(MORNING, FUNDED_HOURS * GUARDS * GUARD_WAGE)
	_staff(rig, GUARD, POST_PLACE, GUARDS)
	assert_eq(rig.economy.peek_post_at(POST_PLACE).wage_per_hour, GUARD_WAGE, "O salário do posto é o dos dados de hoje, o que a conta do caixa usa.")
	rig.runner.run_steps(4 * MINUTES_PER_HOUR)
	var post: EconomyReplies.PostQuery = rig.economy.peek_post_at(POST_PLACE)
	assert_eq([post.running, post.reason] as Array, [false, ServicePostBook.NO_FUNDS] as Array, "Passadas quatro horas o caixa não cobre mais a folha: o posto parou por falta de dinheiro.")
	assert_eq(_post_wages(rig).size(), FUNDED_HOURS, "Só as horas em que o caixa pagou geraram `WagesPaid`.")
	var cells: Array[int] = _numbers(rig, 1)
	assert_eq([cells[MONEY_A], cells[POSTS_PAID]] as Array[int], [0, FUNDED_HOURS] as Array[int], "O caixa do A zerou e a coluna conta só as horas pagas, não as quatro.")


func test_reading_the_cells_does_not_change_the_state_and_reading_twice_on_the_same_day_gives_the_same_row() -> void:
	var rig: Rig = _rig(MORNING)
	_staff(rig, GUARD, POST_PLACE, GUARDS)
	_numbers(rig, 0)
	rig.runner.run_days(1)
	_numbers(rig, 1)
	rig.runner.run_days(1)
	var hash_before: String = rig.runner.world.state_hash()
	var first: Array[int] = _numbers(rig, 2)
	var second: Array[int] = _numbers(rig, 2)
	assert_eq(second, first, "Duas leituras no mesmo dia dão a mesma linha.")
	assert_eq(rig.runner.world.state_hash(), hash_before, "Ler as células não muda o estado do jogo.")
	assert_eq([first[IDLE_MAX], first[POSTS_PAID]] as Array[int], [2, 2 * HOURS_PER_DAY] as Array[int], "A linha não é vazia: duas linhas com os locais parados e dois dias de folha de posto.")
