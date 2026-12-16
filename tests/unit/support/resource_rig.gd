class_name ResourceRig
extends RefCounted
## Ajudante dos testes dos nós de recurso (LW-160b2; docs/modules/economy.md, 18.10): a economia REAL (data/economy) num `EconomyState` montado à mão, sem `world` e sem relógio do host (o minuto vai em cada chamada do serviço `ResourceNodes`: a coleta ainda não tem comando público, é da 160c), e o módulo da economia dentro de um `SimulationRunner` só com ele (`with_module`) para as consultas e o save.
## O dono do teste chama `release()` nos rigs com módulo.

const SEED: int = 100
const WOOD: String = "node_wood_a"
const ORE: String = "node_ore_b"
## O tipo de dono do jogador: capacidade 60 em `owner_kinds.json` (cabem 12 de madeira, que pesa 5).
const KIND_PLAYER: String = "player"
## Um patamar real de `gather_tiers.json` (as atividades de teste da LW-160c1).
const TIER: String = "apprentice"
## O lastro de peso das mochilas cheias: o bem genérico `tool` (peso 2, o mesmo do machado de pedra; 29 no mercado A). O nó de madeira passou a pedir machado (S6b), então o `tool` já não serve de ferramenta, só de peso.
const BALLAST: String = "tool"

var definitions: EconomyDefinitions
var state: EconomyState
var ids: IdGenerator = IdGenerator.new()
var runner: SimulationRunner
var module: EconomyModule
var _player_id: int = IdGenerator.NO_ID


## `node_capacity`: troca a capacidade do tipo `resource_node` (negativo = a real dos dados).
static func build(node_capacity: int = -1) -> ResourceRig:
	var rig: ResourceRig = ResourceRig.new()
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	rig.definitions = setup.definitions
	if node_capacity >= 0:
		for kind: OwnerKindDef in rig.definitions.kinds:
			if kind.id == ResourceNodeBook.KIND_NODE:
				kind.weight_capacity = node_capacity
	var rules: TradeRules = rig.definitions.trade_rules if rig.definitions.trade_rules != null else NeutralTradeRules.new()
	rig.state = EconomyState.create(rig.definitions, rules, true)
	return rig


## O módulo da economia (definições REAIS; sem `with_nodes`, sem os nós de recurso) num runner só com ele, com o relógio em `minute`, e o `block` do save carregado se houver: é o jeito de pôr nós abertos num módulo, porque esta tarefa não tem comando público de coleta.
static func with_module(minute: int, block: Dictionary = {}, with_nodes: bool = true) -> ResourceRig:
	var rig: ResourceRig = ResourceRig.build()
	if not with_nodes:
		rig.definitions.resource_nodes = []
		rig.definitions.gather_tiers = []
	rig.module = EconomyModule.new(false, rig.definitions)
	rig.runner = SimulationRunner.new(SEED, minute)
	if not rig.runner.register_module("economy", rig.module).ok:
		push_error("ResourceRig: módulo 'economy' não registrado.")
	rig.runner.start_new_game()
	if not block.is_empty():
		var loaded: Result = rig.module.on_load(block)
		if not loaded.ok:
			push_error("ResourceRig: o bloco não carregou: %s" % loaded.message)
	return rig


func release() -> void:
	if runner != null:
		runner.finish()
		runner = null


func service() -> ResourceNodes:
	return ResourceNodes.new(state)


func open(node_id: String, now: int) -> Result:
	return service().open_if_needed(node_id, now, ids)


func materialize(node_id: String, now: int) -> Result:
	return service().materialize(node_id, now)


## O próximo ID que o `ids` dá.
func next_id() -> int:
	return int(ids.serialize()["next_id"])


func owner_of(node_id: String) -> int:
	var row: ResourceNodeBook.ResourceNodeRow = state.nodes.row_of(node_id)
	return IdGenerator.NO_ID if row == null else row.owner_id


func last_of(node_id: String) -> int:
	var row: ResourceNodeBook.ResourceNodeRow = state.nodes.row_of(node_id)
	return -1 if row == null else row.last_regrow_minute


func stock_of(node_id: String) -> int:
	return state.goods.quantity_of(owner_of(node_id), _good(node_id))


## O jogador leva `units` do nó NA ORDEM da 160c (materializa o minuto e SÓ ENTÃO tira); aqui como consumo, sem destino, porque o jogador só carrega 60 de peso.
func take(node_id: String, units: int, now: int) -> Result:
	var materialized: Result = materialize(node_id, now)
	if not materialized.ok:
		return materialized
	return state.goods.destroy(owner_of(node_id), _good(node_id), units, GoodsStore.REASON_CONSUMED)


## O mesmo, mas por TRANSFERÊNCIA nó para jogador (o caminho da entrega da 160c).
func give(node_id: String, units: int, now: int) -> Result:
	var materialized: Result = materialize(node_id, now)
	if not materialized.ok:
		return materialized
	return state.goods.transfer(owner_of(node_id), player(), _good(node_id), units)


## Um dono do tipo `player` aberto (sempre o mesmo).
func player() -> int:
	if _player_id == IdGenerator.NO_ID:
		_player_id = ids.next_id()
		if not state.book.open_owner(_player_id, KIND_PLAYER).ok:
			push_error("ResourceRig: o dono do jogador não abriu.")
	return _player_id


## A atividade de coleta do jogador (LW-160c1) direto no livro do estado montado à mão, de `started` a `ends`: o comando que parte é da 160c2. Falso se o jogador já tem uma.
func begin_gather(node_id: String, started: int, ends: int, quantity: int = 5, tier_id: String = TIER) -> bool:
	return state.activities.begin(player(), ActivityBook.ACTIVITY_GATHER, node_id, started, ends, tier_id, quantity)


## Os bytes do bloco `economy` do estado montado à mão (chaves em ordem).
func bytes() -> String:
	return JSON.stringify(EconomyPersistence.serialize(state), "", true, true)


## LW-160c2 (os comandos da coleta). O serviço `Gathering` sobre o estado montado à mão: os testes de ordem e de recusa precisam de estados que a porta não monta (nó esvaziado, dono fechado).
func gathering() -> Gathering:
	return Gathering.new(state)


## Cria `units` do bem na mochila do jogador do estado montado à mão (motivo `game_start`: só o cenário do teste): a ferramenta e o peso que enche a mochila.
func equip(good_id: String, units: int) -> void:
	if not state.goods.create(player(), good_id, units, GoodsStore.REASON_GAME_START).ok:
		push_error("ResourceRig: %d de '%s' não couberam na mochila do jogador." % [units, good_id])


## O jogador do estado montado à mão parte a coleta (patamar `tier_id`) no minuto `now`, pelo serviço e com os `ids` do rig.
func start(node_id: String, now: int, tier_id: String = TIER) -> ActivityReplies.ActivityResult:
	return gathering().start(player(), node_id, tier_id, now, ids)


func finish(now: int) -> ActivityReplies.GatherResult:
	return gathering().finish(player(), now)


## No módulo (`with_module`): abre um dono `player` pela porta, com ID novo do gerador do mundo, e leva `tools` ferramentas do mercado do povoado A por `request_transfer_goods`. A primeira é a que o nó de madeira pede (`tool_good()`, o machado de pedra; o mercado tem poucos) e as demais são LASTRO de peso (`BALLAST`, o `tool` genérico, 29 no mercado), para os testes que enchem a mochila. Devolve o ID do dono.
func open_player(tools: int = 1) -> int:
	var owner_id: int = runner.world.context.ids.next_id()
	if not module.request_open_owner(owner_id, KIND_PLAYER).ok:
		push_error("ResourceRig: o jogador não abriu pela porta.")
	if tools > 0 and not move(market_id(), owner_id, tool_good(), 1).ok:
		push_error("ResourceRig: a ferramenta da madeira não passou do mercado para o jogador.")
	if tools > 1 and not move(market_id(), owner_id, BALLAST, tools - 1).ok:
		push_error("ResourceRig: o lastro de ferramentas não passou do mercado para o jogador.")
	return owner_id


## No módulo: abre um jogador com `tools` ferramentas e parte a coleta no nó (patamar `TIER`); devolve o ID do jogador.
func gather_start(tools: int = 1, node_id: String = WOOD) -> int:
	var owner_id: int = open_player(tools)
	var started: ActivityReplies.ActivityResult = module.request_start_gather(owner_id, node_id, TIER)
	if not started.result.ok:
		push_error("ResourceRig: a coleta não partiu: %s" % started.result.message)
	return owner_id


## O bem da ferramenta do nó de madeira, dos dados: o nó pede machado nível 1 (`tool_kind` e `min_tool_level`, S6b), então é o bem desse tipo e desse nível (o machado de pedra); um nó que pedisse um bem exato (`tool_good_id`) daria esse.
func tool_good() -> String:
	var node: ResourceNodeDef = ResourceNodeBook.definition_in(definitions, WOOD)
	if not node.tool_good_id.is_empty():
		return node.tool_good_id
	for good: GoodDef in definitions.goods:
		if good.tool_kind == node.tool_kind and good.tool_level == node.min_tool_level:
			return good.id
	return ""


## O jogador do estado montado à mão leva `units` ferramentas no total: UMA é a que o nó de madeira pede (`tool_good()`) e as demais são o lastro `BALLAST` (o mesmo peso 2 do machado de pedra), para encher a mochila como as 29 ferramentas de peso 2 de antes.
func equip_wood_tools(units: int) -> void:
	equip(tool_good(), 1)
	if units > 1:
		equip(BALLAST, units - 1)


## O mercado do povoado A do módulo (no jogo novo tem 29 ferramentas).
func market_id() -> int:
	return module.peek_market_of("test_settlement_a").market_id


## Move bens pela porta (`request_transfer_goods`), tudo ou nada.
func move(from_id: int, to_id: int, good_id: String, units: int) -> Result:
	return module.request_transfer_goods(from_id, to_id, good_id, units)


## O dono do nó aberto no módulo, lido do save (`NO_ID` se o nó nunca abriu).
func node_owner(node_id: String) -> int:
	var block: Dictionary = module.serialize()
	if not block.has("resource_nodes"):
		return IdGenerator.NO_ID
	var nodes: Dictionary = block["resource_nodes"]
	var entry: Dictionary = nodes[node_id]
	return int(entry["owner_id"])


## Quantas unidades do bem o dono carrega, pela consulta do módulo.
func held(owner_id: int, good_id: String) -> int:
	for row: Dictionary in module.peek_inventory(owner_id).rows:
		if row["good_id"] == good_id:
			return int(row["quantity"])
	return 0


## Os bytes do bloco `economy` do módulo (chaves em ordem).
func module_bytes() -> String:
	return JSON.stringify(module.serialize(), "", true, true)


## No módulo: assina o `GoodsGathered` do mundo e devolve a lista que enche (os eventos só chegam depois de `runner.run_steps`).
func listen_gathered() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	runner.world.context.events.subscribe("GoodsGathered", func(event: SimEvent) -> void: seen.append(event))
	return seen


## Os cinco campos do `GoodsGathered`, na ordem do evento.
static func event_fields(event: SimEvent) -> Array:
	var gathered: GoodsGathered = event as GoodsGathered
	return [gathered.owner_id, gathered.node_id, gathered.good_id, gathered.quantity, gathered.difficulty]


func _good(node_id: String) -> String:
	return ResourceNodeBook.definition_in(definitions, node_id).good_id
