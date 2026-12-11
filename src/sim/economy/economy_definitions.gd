class_name EconomyDefinitions
extends RefCounted
## Definições (conteúdo de `data/economy/`, SÓ LEITURA) que o `EconomyModule` recebe pelo construtor, já lidas e validadas (sem global nem autoload, arquitetura 4.3). Cada tarefa da economia acrescenta a sua tabela
## aqui: bens e tipos de dono (LW-089c), alvos de mercado e constantes de preço (LW-090c), a regra de comércio (LW-091b) e as receitas, as constantes e as linhas dos locais de produção (LW-092c), os parâmetros da caravana (LW-098d1), os modelos de contrato do postador (LW-107c1) e os limites de encomendas por categoria (LW-107f2). Vazia (o padrão) é um módulo sem bens nem mercados: tudo que cita um bem falha com `ECON_UNKNOWN_GOOD`, qualquer tipo de
## dono é aceito e nenhum mercado nasce. `is_development_build` vem da fronteira do app (`OS.is_debug_build()`); a simulação nunca lê `OS`: liga os comandos de depuração (`request_set_stock`).

var goods: Array[GoodDef] = []
var kinds: Array[OwnerKindDef] = []
var market_targets: Array[MarketTargetDef] = []
var price_params: PriceParams
var is_development_build: bool = false
## A regra de comércio (DEC-049), entregue pronta ao construtor da economia; sem ela vale a neutra (`NeutralTradeRules`). Na Fase 4 o módulo `politics` entrega a sua.
var trade_rules: TradeRules
var recipes: Dictionary[String, RecipeDef] = {}
var site_params: SiteParams
var production_sites: Array[SiteDef] = []
## Os postos de serviço (LW-095): locais de trabalho sem receita, com a folha paga pela conta do mercado do povoado.
var service_posts: Array[PostDef] = []
## Os parâmetros do comerciante e da caravana (LW-098d1; `caravan_params.json`, lido pelo `CaravanParamsLoader`): OPCIONAIS. Sem eles não há caravana (`ECON_NO_ROUTE`, 9.2); o `EconomySetup` lê o arquivo e o põe aqui no jogo montado desde a LW-098d3.
var caravan_params: CaravanParams
## Os modelos de contrato do postador (LW-107c1; `contract_templates.json`, lido pelo `ContractTemplateLoader`): OPCIONAIS. Sem o arquivo a lista é vazia e o postador (LW-107c2) não posta nada; nenhum código a lê ainda.
var contract_templates: Array[ContractTemplateDef] = []
## Os limites de encomendas aceitas ao mesmo tempo, uma linha por categoria (LW-107f2; `contract_limits.json`, lido pelo `ContractLimitLoader`): OPCIONAIS. Sem o arquivo a lista é vazia (nenhuma categoria tem limite definido); só `EconomyModule.peek_contract_limit` a lê.
var contract_limits: Array[ContractLimitDef] = []
## Os parâmetros PRÓPRIOS do fluxo agregado por rota (LW-100d1a; `flow_params.json`, lido pelo `FlowParamsLoader`): OPCIONAIS e fora do construtor. Nulo = sem fluxo (`request_set_flow_enabled` devolve `ECON_NO_ROUTE`). O `EconomySetup` lê o arquivo e os põe aqui no jogo montado desde a LW-100e; os testes de fluxo também os põem direto.
var flow_params: FlowParams
## Os nós de recurso do jogador (LW-160b1; `resource_nodes.json`, lido pelo `ResourceNodeLoader`) e os patamares de rendimento da coleta (`gather_tiers.json`, lido pelo `GatherTierLoader`): OPCIONAIS e fora do construtor. Sem os arquivos as listas são vazias. O `EconomySetup` os põe aqui e nenhum código os lê ainda (o estado dos nós é da LW-160b2).
var resource_nodes: Array[ResourceNodeDef] = []
var gather_tiers: Array[GatherTierDef] = []
## Os bens que cada tipo de dono pode forjar (LW-148 T2a; `forgeable_goods.json`, lido pelo `ForgeableGoodLoader`): OPCIONAL e fora do construtor. Sem a lista nenhum tipo forja (`request_forge_goods` devolve `ECON_NOT_FORGEABLE`); a partida é só `metal` para o `player`.
var forgeable_goods: Array[ForgeableGoodDef] = []
## O parâmetro da venda de equipamento ao mercado (LW-148c C5-T1; `buyback_params.json`, lido pelo `BuybackParamsLoader`): OPCIONAL e fora do construtor. Nulo = sem venda. O `EconomySetup` o carrega (LW-148c C5-T4) e o `SaleEngine` (C5-T3) o lê para o `buyback_bp`; os testes de economia o põem aqui direto, como os de fluxo e da forja.
var buyback_params: BuybackParams
## As horas de serviço dos postos (`service_hours.json`, lido pelo `ServiceHoursLoader`; APROVADO por Arthur em 09/12/2026 (incremental)): OPCIONAIS e fora do construtor. Sem o arquivo a tabela é vazia (nenhum ofício tem janela) e todo posto paga toda hora, como antes. O `EconomySetup` a põe aqui e o `ServicePostBook` a recebe na criação.
var service_hours: ServiceHours = ServiceHours.new()
## A renovação comercial dos mercados (`market_renewal.json` e `market_restock.json`, lidos pelo `MarketRenewalLoader`; PROVA autorizada por Arthur em 11/12/2026). Vazia (o jogo de hoje), nenhum mercado renova.
var market_renewal: MarketRenewal = MarketRenewal.new()


func _init(good_defs: Array[GoodDef] = [], kind_defs: Array[OwnerKindDef] = [], targets: Array[MarketTargetDef] = [], params: PriceParams = null, development_build: bool = false, rules: TradeRules = null, recipe_defs: Dictionary[String, RecipeDef] = {}, params_of_sites: SiteParams = null, site_defs: Array[SiteDef] = [], post_defs: Array[PostDef] = [], caravan: CaravanParams = null, template_defs: Array[ContractTemplateDef] = [], limit_defs: Array[ContractLimitDef] = []) -> void:
	goods = good_defs
	kinds = kind_defs
	market_targets = targets
	price_params = params
	is_development_build = development_build
	trade_rules = rules
	recipes = recipe_defs
	site_params = params_of_sites
	production_sites = site_defs
	service_posts = post_defs
	caravan_params = caravan
	contract_templates = template_defs
	contract_limits = limit_defs
