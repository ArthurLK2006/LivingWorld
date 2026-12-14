class_name EconomyPersistence
extends RefCounted
## O save, a validação e o resumo de depuração da economia (LW-092f; divisão do `EconomyModule`, sem mudar comportamento). `serialize`: o bloco `economy` do save, vazio quando não há estado; `load_into`: aceita o bloco vazio
## ou os campos conhecidos, TUDO conferido antes de trocar o estado (o `EconomyState` alvo só recebe os livros no fim, se nada falhou); `validation_problems` e `summary`: o `validate()` e o `debug_summary()` do módulo.

const CODE_INVALID_SAVE: String = EconomyCodes.INVALID_SAVE
const KEY_OWNERS: String = "owners"
const KEY_LEDGER: String = "ledger"
const KEY_GOODS: String = "goods"
const KEY_MARKETS: String = "markets"
const KEY_PRODUCTION: String = "production"
const KEY_POSTS: String = ServicePostBook.KEY_POSTS
const KEY_CONTRACTS: String = ContractBook.KEY_CONTRACTS
## Só quando há caravana; ao contrário dos outros livros, o valor é a LISTA dos registros por `trader_id` crescente (`CaravanBook.serialize`), não um objeto (9.10).
const KEY_CARAVANS: String = "caravans"
## Só quando o livro do fluxo NÃO é virgem (9.16.6); o valor é o objeto de `FlowBook.serialize`. Chave presente com objeto vazio é recusada: o livro virgem nem leva a chave.
const KEY_TRADE_FLOW: String = "trade_flow"
## Só quando o livro dos nós de recurso NÃO é virgem (LW-160b2; 18.10); o valor é o objeto de `ResourceNodeBook.serialize`. Chave presente com objeto vazio é recusada: o livro virgem nem leva a chave. O dono do nó e o estoque dele já estão nos blocos `owners` e `goods`.
const KEY_RESOURCE_NODES: String = "resource_nodes"
## Só quando o livro da atividade do jogador NÃO é virgem (LW-160c1; 18.10); o valor é o objeto de `ActivityBook.serialize` (o ID do dono em texto, por ID crescente). Chave presente com objeto vazio é recusada: o livro virgem nem leva a chave. O dono e o tipo dele já estão no bloco `owners`.
const KEY_ACTIVITIES: String = "activities"
## A renovação comercial (PROVA, 11/12/2026): só entra no save quando há compra recente de peça num mercado que renova.
const KEY_EXTERNAL_TRADE: String = "external_trade"


## Sem dono e sem movimento: bloco vazio (nada entra no hash além da presença do módulo).
static func serialize(state: EconomyState) -> Dictionary:
	if state.book.is_empty() and state.ledger.is_pristine() and state.goods.is_pristine():
		return {}
	var block: Dictionary = {KEY_OWNERS: state.book.serialize(), KEY_LEDGER: state.ledger.serialize()}
	if not state.goods.is_pristine():
		block[KEY_GOODS] = state.goods.serialize()
	if state.markets != null and not state.markets.is_pristine():
		block[KEY_MARKETS] = state.markets.serialize()
	if state.production != null and not state.production.is_pristine():
		block[KEY_PRODUCTION] = state.production.serialize()
	if state.posts != null and not state.posts.is_pristine():
		block[KEY_POSTS] = state.posts.serialize()
	if not state.contracts.is_pristine():
		block[KEY_CONTRACTS] = state.contracts.serialize()
	if not state.caravans.is_pristine():
		block[KEY_CARAVANS] = state.caravans.serialize()
	if not state.flow.is_pristine():
		block[KEY_TRADE_FLOW] = state.flow.serialize()
	if not state.nodes.is_pristine():
		block[KEY_RESOURCE_NODES] = state.nodes.serialize()
	if not state.activities.is_pristine():
		block[KEY_ACTIVITIES] = state.activities.serialize()
	if state.renewal != null and not state.renewal.is_pristine():
		block[KEY_EXTERNAL_TRADE] = state.renewal.serialize()
	return block


## Aceita o bloco vazio ou os campos conhecidos (`owners` e `ledger` sempre; `goods`, `markets`, `production`, `posts`, `contracts`, `caravans`, `trade_flow`, `resource_nodes` e `activities` quando há), tudo conferido antes de trocar o estado; qualquer outra chave é recusada com mensagem clara.
static func load_into(target: EconomyState, data: Dictionary) -> Result:
	var names: PackedStringArray = PackedStringArray()
	for key: Variant in data.keys():
		names.append(str(key))
	names.sort()
	for name: String in names:
		if not [KEY_OWNERS, KEY_LEDGER, KEY_GOODS, KEY_MARKETS, KEY_PRODUCTION, KEY_POSTS, KEY_RESOURCE_NODES, KEY_ACTIVITIES, KEY_CONTRACTS, KEY_CARAVANS, KEY_TRADE_FLOW, KEY_EXTERNAL_TRADE].has(name):
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: o bloco 'economy' do save tem %d chave(s) (%s); esperado vazio ou só '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s' e '%s' (e '%s', com a renovação dos mercados)." % [names.size(), ", ".join(names), KEY_OWNERS, KEY_LEDGER, KEY_GOODS, KEY_MARKETS, KEY_PRODUCTION, KEY_POSTS, KEY_RESOURCE_NODES, KEY_ACTIVITIES, KEY_CONTRACTS, KEY_CARAVANS, KEY_TRADE_FLOW, KEY_EXTERNAL_TRADE])
	# Variant: valores crus do save (JSON); o tipo é conferido na linha seguinte.
	var raw_owners: Variant = data.get(KEY_OWNERS)
	var raw_ledger: Variant = data.get(KEY_LEDGER)
	var raw_goods: Variant = data.get(KEY_GOODS, {})
	var raw_markets: Variant = data.get(KEY_MARKETS, {})
	var raw_production: Variant = data.get(KEY_PRODUCTION, {})
	var raw_posts: Variant = data.get(KEY_POSTS, {})
	var raw_contracts: Variant = data.get(KEY_CONTRACTS, {})
	var raw_caravans: Variant = data.get(KEY_CARAVANS, [])
	var raw_flow: Variant = data.get(KEY_TRADE_FLOW, {})
	var raw_nodes: Variant = data.get(KEY_RESOURCE_NODES, {})
	var raw_activities: Variant = data.get(KEY_ACTIVITIES, {})
	var raw_external_trade: Variant = data.get(KEY_EXTERNAL_TRADE, {})
	if typeof(raw_external_trade) != TYPE_DICTIONARY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s', se houver, deve ser um objeto." % KEY_EXTERNAL_TRADE)
	if typeof(raw_owners) != TYPE_DICTIONARY or typeof(raw_ledger) != TYPE_DICTIONARY or typeof(raw_goods) != TYPE_DICTIONARY or typeof(raw_markets) != TYPE_DICTIONARY or typeof(raw_production) != TYPE_DICTIONARY or typeof(raw_posts) != TYPE_DICTIONARY or typeof(raw_contracts) != TYPE_DICTIONARY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s' e '%s' devem ser objetos e estar os dois no bloco 'economy' (e '%s', '%s', '%s', '%s' e '%s', se houver, também objetos)." % [KEY_OWNERS, KEY_LEDGER, KEY_GOODS, KEY_MARKETS, KEY_PRODUCTION, KEY_POSTS, KEY_CONTRACTS])
	if typeof(raw_caravans) != TYPE_ARRAY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s', se houver, deve ser uma lista." % KEY_CARAVANS)
	if typeof(raw_flow) != TYPE_DICTIONARY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s', se houver, deve ser um objeto." % KEY_TRADE_FLOW)
	if typeof(raw_nodes) != TYPE_DICTIONARY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s', se houver, deve ser um objeto." % KEY_RESOURCE_NODES)
	if typeof(raw_activities) != TYPE_DICTIONARY:
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s', se houver, deve ser um objeto." % KEY_ACTIVITIES)
	var market_data: Dictionary = raw_markets
	var book: OwnerBook = OwnerBook.new()
	var loaded: Result = book.load_from(raw_owners)
	if not loaded.ok:
		return loaded
	var kind_problems: Array[String] = target.unknown_kind_problems(book)
	if not kind_problems.is_empty():
		return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: %s." % kind_problems[0])
	var ledger: Ledger = Ledger.new(book, target.record_history)
	loaded = ledger.load_from(raw_ledger)
	if not loaded.ok:
		return loaded
	var goods: GoodsStore = GoodsStore.new(book, target.definitions.goods, target.definitions.kinds)
	var goods_data: Dictionary = raw_goods
	if not goods_data.is_empty():
		loaded = goods.load_from(goods_data)
		if not loaded.ok:
			return loaded
	var markets: MarketBook = EconomyState.new_market_book(target.definitions, book, goods)
	if not market_data.is_empty():
		if markets == null:
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: o save tem mercados, mas este módulo não recebeu as constantes de preço.")
		loaded = markets.load_from(market_data)
		if not loaded.ok:
			return loaded
	var engine: TradeEngine = EconomyState.new_engine(target.definitions, target.rules, book, ledger, goods, markets)
	var production: ProductionBook = EconomyState.new_production_book(target.definitions, book, goods, markets, engine, ledger)
	var production_data: Dictionary = raw_production
	if not production_data.is_empty():
		if production == null:
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: o save tem locais de produção, mas este módulo não recebeu as receitas, as constantes dos locais e os mercados.")
		loaded = production.load_from(production_data)
		if not loaded.ok:
			return loaded
	var posts: ServicePostBook = EconomyState.new_post_book(target.definitions, book, markets, ledger)
	var posts_data: Dictionary = raw_posts
	if not posts_data.is_empty():
		if posts == null:
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: o save tem postos de serviço, mas este módulo não recebeu as constantes de preço (sem mercado não há folha).")
		loaded = posts.load_from(posts_data)
		if not loaded.ok:
			return loaded
	var contracts: ContractBook = ContractBook.new(book, ledger, goods, production, posts, markets)
	var contracts_data: Dictionary = raw_contracts
	if not contracts_data.is_empty():
		loaded = contracts.load_from(contracts_data)
		if not loaded.ok:
			return loaded
	var caravans: CaravanBook = CaravanBook.new(book, markets)
	var caravans_data: Array = raw_caravans
	if not caravans_data.is_empty():
		loaded = caravans.load_from(caravans_data)
		if not loaded.ok:
			return loaded
	var flow: FlowBook = FlowBook.new(book, markets, goods)
	if data.has(KEY_TRADE_FLOW):
		var flow_data: Dictionary = raw_flow
		loaded = flow.load_from(flow_data)
		if not loaded.ok:
			return loaded
		# As conferências cruzadas (dono-trânsito, mercados, bens e estoque) também valem ANTES de trocar o estado: o livro as dá pelo mesmo `validate()`.
		var flow_problems: Array[String] = flow.validate()
		if not flow_problems.is_empty():
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s': %s." % [KEY_TRADE_FLOW, flow_problems[0]])
	var nodes: ResourceNodeBook = ResourceNodeBook.new(book, goods, target.definitions)
	if data.has(KEY_RESOURCE_NODES):
		var nodes_data: Dictionary = raw_nodes
		loaded = nodes.load_from(nodes_data)
		if not loaded.ok:
			return loaded
		# As conferências cruzadas (definições, dono, tipo e estoque) também valem ANTES de trocar o estado: o livro as dá pelo mesmo `validate()`.
		var node_problems: Array[String] = nodes.validate()
		if not node_problems.is_empty():
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s': %s." % [KEY_RESOURCE_NODES, node_problems[0]])
	var activities: ActivityBook = ActivityBook.new(book, target.definitions)
	if data.has(KEY_ACTIVITIES):
		var activities_data: Dictionary = raw_activities
		loaded = activities.load_from(activities_data)
		if not loaded.ok:
			return loaded
		# As conferências cruzadas (o dono existe, está aberto e é do tipo `player`; o nó e o patamar constam das definições) também valem ANTES de trocar o estado: o livro as dá pelo mesmo `validate()`.
		var activity_problems: Array[String] = activities.validate()
		if not activity_problems.is_empty():
			return Result.failure(CODE_INVALID_SAVE, "EconomyModule.on_load: '%s': %s." % [KEY_ACTIVITIES, activity_problems[0]])
	var renewal: ExternalTradeBook = ExternalTradeBook.new(target.definitions.market_renewal, ledger, goods, markets)
	if data.has(KEY_EXTERNAL_TRADE):
		var external_trade_data: Dictionary = raw_external_trade
		loaded = renewal.load_from(external_trade_data)
		if not loaded.ok:
			return loaded
	target.book = book
	target.ledger = ledger
	target.goods = goods
	target.markets = markets
	target.engine = engine
	target.production = production
	target.posts = posts
	target.contracts = contracts
	target.caravans = caravans
	target.flow = flow
	target.nodes = nodes
	target.activities = activities
	target.renewal = renewal
	return Result.success()


static func validation_problems(state: EconomyState) -> Array[String]:
	var problems: Array[String] = []
	for problem: String in state.book.validate():
		problems.append("[owners] " + problem)
	for problem: String in state.unknown_kind_problems(state.book):
		problems.append("[owners] " + problem)
	for problem: String in state.ledger.validate():
		problems.append("[ledger] " + problem)
	for problem: String in state.goods.validate():
		problems.append("[goods] " + problem)
	if state.markets != null:
		for problem: String in state.markets.validate():
			problems.append("[markets] " + problem)
	if state.production != null:
		for problem: String in state.production.validate():
			problems.append("[production] " + problem)
	if state.posts != null:
		for problem: String in state.posts.validate():
			problems.append("[posts] " + problem)
	for problem: String in state.contracts.validate():
		problems.append("[contracts] " + problem)
	for problem: String in state.caravans.validate():
		problems.append("[caravans] " + problem)
	for problem: String in state.flow.validate():
		problems.append("[trade_flow] " + problem)
	for problem: String in state.nodes.validate():
		problems.append("[resource_node] " + problem)
	for problem: String in state.activities.validate():
		problems.append("[activity] " + problem)
	for problem: String in state.renewal.validate():
		problems.append("[external_trade] " + problem)
	return problems


## Resumo para o painel de depuração (backlog I4; revisão independente I1): só números e se a conservação do dinheiro e dos bens fecha. Não vai para o save nem para o hash.
static func summary(state: EconomyState) -> Dictionary:
	var report: Dictionary = {
		"owners": state.book.owner_ids().size(),
		"balances_sum": state.ledger.sum_of_balances(),
		"money_created": state.ledger.total_created(),
		"money_destroyed": state.ledger.total_destroyed(),
		"money_conserved": state.ledger.is_conserved(),
		"goods_conserved": state.goods.is_conserved(),
		"production_sites": 0 if state.production == null else state.production.site_ids().size(),
	}
	# Os postos de serviço (R8-M2; AGENTS 4.15): a chave só aparece quando há postos, porque `test_economy_debug_and_kinds.gd` compara o resumo inteiro em três pontos (sem postos) e nenhum teste existente pode mudar.
	if state.posts != null and not state.posts.is_pristine():
		report["service_posts"] = state.posts.post_ids().size()
	# As caravanas (LW-098c; AGENTS 4.15): a chave só aparece quando há caravana, pelo mesmo motivo dos postos acima (o resumo inteiro é comparado em testes sem elas).
	if not state.caravans.is_pristine():
		report["caravans"] = state.caravans.trader_ids().size()
	# O fluxo (LW-100c2; AGENTS 4.15): a chave só aparece quando o livro não é virgem, pelo mesmo motivo acima.
	if not state.flow.is_pristine():
		report["flow_lots"] = state.flow.lot_ids().size()
	# Os nós de recurso (LW-160b2; AGENTS 4.15): a chave só aparece quando o livro não é virgem, pelo mesmo motivo acima (o resumo inteiro é comparado em testes sem nós abertos).
	if not state.nodes.is_pristine():
		report["resource_nodes"] = state.nodes.node_ids().size()
	# As atividades do jogador (LW-160c1; AGENTS 4.15): a chave só aparece quando o livro não é virgem, pelo mesmo motivo acima.
	if not state.activities.is_pristine():
		report["activities"] = state.activities.owner_ids().size()
	# A renovação comercial (prova; AGENTS 4.15): a chave só aparece quando há compra recente lembrada.
	if not state.renewal.is_pristine():
		report["external_trade_markets"] = state.renewal.serialize().size()
	return report
