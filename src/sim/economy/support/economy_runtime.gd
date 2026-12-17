class_name EconomyRuntime
extends RefCounted
## O que a economia faz com o tempo e na abertura do jogo (LW-092f; divisão do `EconomyModule`, sem mudar comportamento): o jogo novo (mercados e locais de produção, com os IDs do `core`), o fim do dia (mercados, depois locais
## de produção), a hora de produção e, a cada passo, as chegadas das caravanas (LW-098d2), publicando os eventos no `EventBus`. Funções estáticas sobre o `EconomyState`; o relógio (qual hora e qual dia) continua no módulo.


## Jogo novo: um mercado por assentamento dos dados, com o saldo inicial do tipo `market` (motivo `game_start`) e o estoque inicial de cada bem; depois um local de produção por linha dos dados. Falha visível (`push_error`) se um dado não couber.
static func open_new_game(state: EconomyState, ids: IdGenerator) -> void:
	if state.markets == null:
		return
	for settlement_id: String in state.markets.settlement_ids():
		var market_id: int = ids.next_id()
		var opened: Result = state.book.open_owner(market_id, MarketBook.KIND_MARKET)
		if opened.ok:
			opened = _fund_market(state, market_id, settlement_id)
		if not opened.ok:
			push_error("EconomyModule.on_new_game: o mercado de '%s' não abriu: %s" % [settlement_id, opened.message])
			continue
		state.markets.register_market(settlement_id, market_id)
	if state.production != null:
		for definition: SiteDef in state.definitions.production_sites:
			_open_production_site(state, ids, definition)
	if state.posts != null:
		for definition: PostDef in state.definitions.service_posts:
			_open_service_post(state, ids, definition)


static func close_day(state: EconomyState, events: EventBus, day: int) -> void:
	# A renovação dos mercados vem ANTES de eles recalcularem os preços.
	MarketRefill.run(state, day)
	state.recent_sales.close_day()
	for event: SimEvent in state.markets.end_of_day():
		events.publish(event)
	if state.production != null:
		state.production.end_of_day()


## A conferência das CHEGADAS (LW-098d2; 9.4, "Ordem e determinismo"): a CADA passo, antes das horas cheias, por `trader_id` crescente (a chegada é por minuto, não por hora). Cada caravana anda os trechos que já acabaram e, se chegou, vende o lote e o `CaravanArrived` sai (depois da venda e do registro apagado).
## Livro vazio (o jogo real, até a 098h): sai na hora, sem montar nada e sem mudar o estado nem o hash. `world`: a porta de rotas da economia (pode ser nula: então ninguém anda).
static func check_arrivals(state: EconomyState, world: WorldModule, events: EventBus, now: int) -> void:
	if state.caravans.is_pristine():
		return
	var runner: CaravanRunner = CaravanRunner.new(state, world)
	for trader_id: int in state.caravans.trader_ids():
		var arrived: CaravanArrived = runner.advance(trader_id, now)
		if arrived != null:
			events.publish(arrived)


## A hora do FLUXO agregado por rota (LW-100d1a; docs/modules/economy.md, 9.16.2): as entregas dos lotes vencidos e, na primeira hora de cada dia, os envios. `now` é o minuto da hora cheia (`hora x 60`). Livro VIRGEM (a chave nunca foi ligada: o jogo real): sai na PRIMEIRA linha, sem ler mercado, cotação, `world` nem relógio, então save, hash e IDs ficam idênticos (9.16.6).
static func run_flow_hour(state: EconomyState, world: WorldModule, now: int) -> void:
	if state.flow.is_pristine():
		return
	FlowRunner.new(state, world).run_hour(now)


## A hora da folha: primeiro os postos de serviço, pela conta do mercado (passo 0; eles recebem a hora absoluta para as horas de serviço, se houver), depois os locais de produção os contratos que venceram (`now` é o minuto da hora cheia que está sendo processada, `hora x 60`: LW-107c3, num passo que cobre várias horas cada hora atrasada
## traz o minuto da PRÓPRIA hora), as vagas (a conferência de quem falta nos locais de trabalho) e, por fim, o postador de contratos de entrega (LW-107c2): um contrato vencido nesta hora já abre espaço para o próximo.
static func run_production_hour(state: EconomyState, events: EventBus, ids: IdGenerator, now: int) -> void:
	var hour: int = IntMath.floor_div(now, SimClock.MINUTES_PER_HOUR)
	if state.posts != null:
		for event: SimEvent in state.posts.hour_step(hour):
			events.publish(event)
	if state.production != null:
		for event: SimEvent in state.production.hour_step(hour):
			events.publish(event)
	for expired: ContractBook.Expired in state.contracts.expire(now):
		events.publish(ContractFailed.new(expired.contract_id, expired.issuer_id, ContractFailed.REASON_EXPIRED))
	EconomyVacancies.refresh(state, ids, events)
	ContractPoster.post_due(state, ids, events, now)


## Saldo inicial do tipo `market` (se o tipo tem) e o estoque inicial de cada bem negociado no assentamento.
static func _fund_market(state: EconomyState, market_id: int, settlement_id: String) -> Result:
	var funded: Result = mint_initial_balance(state, market_id, MarketBook.KIND_MARKET)
	if not funded.ok:
		return funded
	for good_id: String in state.markets.traded_goods(settlement_id):
		var initial_stock: int = state.markets.initial_stock_of(settlement_id, good_id)
		if initial_stock > 0:
			var created: Result = state.goods.create(market_id, good_id, initial_stock, GoodsStore.REASON_GAME_START)
			if not created.ok:
				return created
	return Result.success()


## O saldo inicial do tipo (se o tipo tem), com o motivo `game_start`.
static func mint_initial_balance(state: EconomyState, owner_id: int, kind_id: String) -> Result:
	for kind: OwnerKindDef in state.definitions.kinds:
		if kind.id == kind_id and kind.initial_balance > 0:
			return state.ledger.mint(owner_id, kind.initial_balance, Ledger.REASON_GAME_START)
	return Result.success()


## Um local de produção por linha dos dados: dono do tipo `site` com o saldo inicial do tipo. Falha visível (`push_error`) se algo não couber.
static func _open_production_site(state: EconomyState, ids: IdGenerator, definition: SiteDef) -> void:
	var site_id: int = ids.next_id()
	var opened: Result = state.book.open_owner(site_id, ProductionBook.KIND_SITE)
	if opened.ok:
		opened = mint_initial_balance(state, site_id, ProductionBook.KIND_SITE)
	if opened.ok:
		opened = state.production.register_site(site_id, definition)
	if not opened.ok:
		push_error("EconomyModule.on_new_game: o local de produção '%s' não abriu: %s" % [definition.id, opened.message])


## Um posto de serviço por definição: só um ID do `core` (o posto não é dono). Falha visível (`push_error`) se algo não couber.
static func _open_service_post(state: EconomyState, ids: IdGenerator, definition: PostDef) -> void:
	var registered: Result = state.posts.register_post(ids.next_id(), definition)
	if not registered.ok:
		push_error("EconomyModule.on_new_game: o posto de serviço '%s' não abriu: %s" % [definition.id, registered.message])
