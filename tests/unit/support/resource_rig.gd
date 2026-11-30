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


func _good(node_id: String) -> String:
	return ResourceNodeBook.definition_in(definitions, node_id).good_id
