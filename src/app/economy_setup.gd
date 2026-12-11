class_name EconomySetup
extends RefCounted
## LW-090c: monta, a partir dos arquivos de `data/economy/`, TUDO o que o `EconomyModule` recebe pelo construtor (bens, tipos de dono, alvos de mercado, constantes de preço e produção), no mesmo padrão do `NpcSetup`: sem global e
## sem autoload, e qualquer arquivo ausente ou inválido vira UMA falha tratada (`result`, `ECONOMY_SETUP_INVALID`) com o assunto e a mensagem do carregador (arquivo, item e campo). Nunca lança erro nem escreve no log.
## LW-098d3: lê também `caravan_params.json` (os parâmetros do comerciante) e os põe nas definições; a porta de rotas do `world`, quem a entrega à economia é o `GameModules`.
## LW-107c1: lê também `contract_templates.json` (os modelos do postador; arquivo OPCIONAL) e os põe nas definições; nada os usa até o `ContractPoster` (LW-107c2).
## LW-107f2: lê também `contract_limits.json` (o limite de encomendas aceitas ao mesmo tempo, por categoria; arquivo OPCIONAL) e o põe nas definições; só `EconomyModule.peek_contract_limit` o lê.
## LW-100e: lê também `flow_params.json` (os parâmetros do fluxo agregado por rota; arquivo OBRIGATÓRIO, como o da caravana) e os põe nas definições (`flow_params`, fora do construtor); com a chave de nenhuma rota ligada nada os usa e o jogo é igual ao de antes (9.16.6).
## LW-160b1: lê também `resource_nodes.json` (os nós de recurso da coleta) e `gather_tiers.json` (os patamares de rendimento), ambos OPCIONAIS, e os põe nas definições (fora do construtor); nada os usa ainda.
## LW-148 T5b1: lê também `forgeable_goods.json` (os bens que cada tipo de dono pode forjar; arquivo OPCIONAL, sem ele nenhum tipo forja) e o põe nas definições (`forgeable_goods`, fora do construtor); só o `request_forge_goods` e o `request_finish_craft` o leem.
## LW-148c C5-T4: lê também `buyback_params.json` (o parâmetro da venda de equipamento ao mercado, `buyback_bp`; arquivo OPCIONAL, sem ele o jogo continua sem venda e o `request_sell_item` recusa com `ECON_DATA_INVALID`; presente e inválido, o setup falha) e o põe nas definições (`buyback_params`, fora do construtor); só o `SaleEngine` o lê.
## Horas de serviço dos postos (APROVADO por Arthur em 09/12/2026 (incremental); desligada até a ativação dos dados): lê também `service_hours.json` (as horas do dia em que o posto de cada ofício paga folha; arquivo OPCIONAL, sem ele todo posto paga toda hora, como antes; presente e inválido, o setup falha) e o põe nas definições (`service_hours`, fora do construtor); só o `ServicePostBook` o lê.

const CODE_INVALID: String = "ECONOMY_SETUP_INVALID"
const DEFAULT_DIR: String = "res://data/economy"

## Só vale se `result.ok`.
var result: Result = Result.success()
var definitions: EconomyDefinitions


## `is_development_build`: vem da fronteira do app (`OS.is_debug_build()`); a simulação nunca lê `OS`.
static func from_dir(data_dir: String = DEFAULT_DIR, is_development_build: bool = false) -> EconomySetup:
	var setup: EconomySetup = EconomySetup.new()
	var goods: GoodsLoader.LoadResult = GoodsLoader.load_dir(data_dir)
	if not goods.result.ok:
		return setup._fail("bens e tipos de dono", goods.result)
	var markets: MarketLoader.LoadResult = MarketLoader.load_dir(data_dir)
	if not markets.result.ok:
		return setup._fail("mercados e preços", markets.result)
	var production: ProductionLoader.LoadResult = ProductionLoader.load_dir(data_dir)
	if not production.result.ok:
		return setup._fail("produção", production.result)
	var posts: PostLoader.LoadResult = PostLoader.load_dir(data_dir)
	if not posts.result.ok:
		return setup._fail("postos de serviço", posts.result)
	var caravan: CaravanParamsLoader.LoadResult = CaravanParamsLoader.load_dir(data_dir)
	if not caravan.result.ok:
		return setup._fail("parâmetros do comerciante", caravan.result)
	var flow: FlowParamsLoader.LoadResult = FlowParamsLoader.load_dir(data_dir)
	if not flow.result.ok:
		return setup._fail("parâmetros do fluxo", flow.result)
	var templates: ContractTemplateLoader.LoadResult = ContractTemplateLoader.load_dir(data_dir)
	if not templates.result.ok:
		return setup._fail("modelos de contrato", templates.result)
	var limits: ContractLimitLoader.LoadResult = ContractLimitLoader.load_dir(data_dir)
	if not limits.result.ok:
		return setup._fail("limites de contrato", limits.result)
	var nodes: ResourceNodeLoader.LoadResult = ResourceNodeLoader.load_dir(data_dir, goods.goods)
	if not nodes.result.ok:
		return setup._fail("nós de recurso", nodes.result)
	var tiers: GatherTierLoader.LoadResult = GatherTierLoader.load_dir(data_dir)
	if not tiers.result.ok:
		return setup._fail("patamares de coleta", tiers.result)
	var forgeable: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(data_dir, goods.goods, goods.kinds)
	if not forgeable.result.ok:
		return setup._fail("bens forjáveis", forgeable.result)
	var buyback: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(data_dir)
	if not buyback.result.ok:
		return setup._fail("parâmetros da recompra", buyback.result)
	var hours: ServiceHoursLoader.LoadResult = ServiceHoursLoader.load_dir(data_dir)
	if not hours.result.ok:
		return setup._fail("horas de serviço dos postos", hours.result)
	var renewal: MarketRenewalLoader.LoadResult = MarketRenewalLoader.load_dir(data_dir)
	if not renewal.result.ok:
		return setup._fail("renovação dos mercados", renewal.result)
	var renewal_names: Result = MarketRenewalLoader.check_references(renewal.renewal, markets.targets)
	if not renewal_names.ok:
		return setup._fail("renovação dos mercados", renewal_names)
	var conflict: String = place_conflict(production.sites, posts.posts)
	if not conflict.is_empty():
		return setup._fail("locais de trabalho", Result.failure(EconomyCodes.DATA_INVALID, conflict))
	setup.definitions = EconomyDefinitions.new(goods.goods, goods.kinds, markets.targets, markets.params, is_development_build, null, production.recipes, production.params, production.sites, posts.posts, caravan.params, templates.templates, limits.limits)
	setup.definitions.flow_params = flow.params
	setup.definitions.resource_nodes = nodes.nodes
	setup.definitions.gather_tiers = tiers.tiers
	setup.definitions.forgeable_goods = forgeable.entries
	setup.definitions.buyback_params = buyback.params
	setup.definitions.service_hours = hours.hours
	setup.definitions.market_renewal = renewal.renewal
	return setup


## Cada local `work` serve a UM só: o mesmo `place_id` num local de produção e num posto é recusado (texto vazio = nenhum conflito).
static func place_conflict(sites: Array[SiteDef], posts: Array[PostDef]) -> String:
	for post: PostDef in posts:
		for site: SiteDef in sites:
			if site.place_id == post.place_id:
				return "o local '%s' tem o local de produção '%s' e o posto '%s'; esperado um só por local" % [post.place_id, site.id, post.id]
	return ""


func _fail(subject: String, loaded: Result) -> EconomySetup:
	result = Result.failure(CODE_INVALID, "EconomySetup.from_dir: %s inválidos: %s" % [subject, loaded.message])
	return self
