class_name CraftRig
extends RefCounted
## Ajudante dos testes da sessão de produção (LW-148 T2b; docs/modules/economy.md, 18.11): o módulo REAL (data/economy) num runner, um jogador com metal, a PORTA DUPLO (chaves para falhar em cada um dos 4 métodos, inclusive devolvendo NULO) e o estoque que ACEITA o `check_destroy` e RECUSA a destruição de propósito. O dono do teste chama `release()`.
## Os dois duplos escrevem no MESMO `calls`, então a ORDEM dos passos (`can_deliver`, `deliver`, `destroy`, `undo_deliver`, `record_use`) é conferida de uma vez. O estoque duplo só entra (`arm`) DEPOIS de o relógio andar: o mundo fica com um estoque cópia do original, e o que anda no tick (mercados, produção) falaria com o antigo.
## O jogo montado ainda não lê `forgeable_goods.json` (a `EconomySetup` é da T5): `_assemble` carrega a lista REAL do dado nas definições ANTES de o módulo carregar qualquer save (a carga confere o bem da sessão contra ela).

const START: int = 1000
const METAL: String = "metal"
const RECIPE: String = "recipe_test_sword"
const ITEM: String = "item_test_sword"
const HELD: int = 6
const QUANTITY: int = 3
const MINUTES: int = 30
const FIRST_ITEM_ID: int = 5000
## A falha de propósito da porta duplo: o código que ela devolve (o do `character`, repassado sem reescrever).
const REFUSED: String = "CHARACTER_TOO_HEAVY"
const MODE_OK: String = "ok"
const MODE_FAIL: String = "fail"
## O resultado NULO: o que um erro de execução dentro da porta real devolve (o GDScript não tem exceção).
const MODE_NULL: String = "null"
## Só do `deliver`: ok, mas sem um `item_id` válido.
const MODE_NO_ID: String = "no_id"

var res: ResourceRig
var module: EconomyModule
var port: PortDouble
var store: RefusingStore
var player: int = IdGenerator.NO_ID


## A porta de entrega DUPLO: cada método tem um modo (`modes["deliver"] = MODE_FAIL`), conta as chamadas em `calls`, guarda as instâncias vivas (`items`), os usos (`uses`), os `item_id` entregues e desfeitos e o `goods_weight_after` que recebeu.
class PortDouble:
	extends ForgeDeliveryPort

	var modes: Dictionary = {}
	var calls: Array[String] = []
	var items: Array[int] = []
	var uses: int = 0
	var next_id: int = CraftRig.FIRST_ITEM_ID
	var weights: Array[int] = []
	var delivered_ids: Array[int] = []
	var undone_ids: Array[int] = []

	func can_deliver(_owner_id: int, _item_def_id: String, goods_weight_after: int) -> Result:
		calls.append("can_deliver")
		weights.append(goods_weight_after)
		var mode: String = _mode("can_deliver")
		if mode == CraftRig.MODE_NULL:
			return null
		if mode == CraftRig.MODE_FAIL:
			return Result.failure(CraftRig.REFUSED, "PortDouble.can_deliver: recusa de propósito.")
		return Result.success()

	func deliver(_owner_id: int, _item_def_id: String) -> ForgeDeliveryPort.DeliverResult:
		calls.append("deliver")
		var mode: String = _mode("deliver")
		if mode == CraftRig.MODE_NULL:
			return null
		if mode == CraftRig.MODE_FAIL:
			return ForgeDeliveryPort.DeliverResult.new(Result.failure(CraftRig.REFUSED, "PortDouble.deliver: falha de propósito."))
		if mode == CraftRig.MODE_NO_ID:
			return ForgeDeliveryPort.DeliverResult.new(Result.success(), IdGenerator.NO_ID)
		next_id += 1
		items.append(next_id)
		delivered_ids.append(next_id)
		return ForgeDeliveryPort.DeliverResult.new(Result.success(), next_id)

	func undo_deliver(_owner_id: int, item_id: int) -> Result:
		calls.append("undo_deliver")
		undone_ids.append(item_id)
		var mode: String = _mode("undo_deliver")
		if mode == CraftRig.MODE_NULL:
			return null
		if mode == CraftRig.MODE_FAIL:
			return Result.failure(CraftRig.REFUSED, "PortDouble.undo_deliver: falha de propósito.")
		items.erase(item_id)
		return Result.success()

	func record_use(_owner_id: int, _item_def_id: String) -> Result:
		calls.append("record_use")
		var mode: String = _mode("record_use")
		if mode == CraftRig.MODE_NULL:
			return null
		if mode == CraftRig.MODE_FAIL:
			return Result.failure(CraftRig.REFUSED, "PortDouble.record_use: falha de propósito.")
		uses += 1
		return Result.success()

	func _mode(method: String) -> String:
		return str(modes.get(method, CraftRig.MODE_OK))


## O estoque duplo: aceita o `check_destroy` (herdado) e, com `refuse` ligado, RECUSA a destruição (nada muda); com `return_null` ligado devolve NULO sem mudar nada (o que um erro de execução dentro do estoque real devolve: o GDScript não tem exceção); toda chamada do `destroy` entra no `calls` da porta.
class RefusingStore:
	extends GoodsStore

	var refuse: bool = false
	var return_null: bool = false
	var calls: Array[String] = []

	func destroy(owner_id: int, good_id: String, quantity: int, reason: String) -> Result:
		calls.append("destroy")
		if return_null:
			return null
		if refuse:
			return Result.failure(EconomyCodes.DATA_INVALID, "RefusingStore.destroy: recusa de propósito (duplo de teste).")
		return super.destroy(owner_id, good_id, quantity, reason)


## O módulo com a porta duplo ligada, um jogador `player` aberto e `held_amount` de metal na mochila (motivo `game_start`: só o cenário do teste).
static func build(held_amount: int = HELD) -> CraftRig:
	var rig: CraftRig = CraftRig.new()
	rig.res = _assemble(START, {})
	rig.module = rig.res.module
	rig.port = PortDouble.new()
	rig.module.set_forge_delivery_port(rig.port)
	rig.player = rig.res.open_player(0)
	if not rig.state().goods.create(rig.player, METAL, held_amount, GoodsStore.REASON_GAME_START).ok:
		push_error("CraftRig: %d de '%s' não couberam na mochila do jogador." % [held_amount, METAL])
	return rig


## Um módulo novo, no minuto `minute`, que CARREGA o `block` do save de um jogador `player_id` (a porta duplo entra depois da carga).
static func build_from(block: Dictionary, minute: int, player_id: int) -> CraftRig:
	var rig: CraftRig = CraftRig.new()
	rig.res = _assemble(minute, block)
	rig.module = rig.res.module
	rig.port = PortDouble.new()
	rig.module.set_forge_delivery_port(rig.port)
	rig.player = player_id
	return rig


## O `ResourceRig.with_module` com a lista REAL de `forgeable_goods.json` nas definições antes do módulo e da carga do `block`.
static func _assemble(minute: int, block: Dictionary) -> ResourceRig:
	var assembled: ResourceRig = ResourceRig.build()
	var forgeable: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(EconomySetup.DEFAULT_DIR, assembled.definitions.goods, assembled.definitions.kinds)
	if not forgeable.result.ok:
		push_error("CraftRig: forgeable_goods.json não carregou: %s" % forgeable.result.message)
	assembled.definitions.forgeable_goods = forgeable.entries
	assembled.module = EconomyModule.new(false, assembled.definitions)
	assembled.runner = SimulationRunner.new(ResourceRig.SEED, minute)
	if not assembled.runner.register_module("economy", assembled.module).ok:
		push_error("CraftRig: módulo 'economy' não registrado.")
	assembled.runner.start_new_game()
	if not block.is_empty():
		var restored: Result = assembled.module.on_load(block)
		if not restored.ok:
			push_error("CraftRig: o bloco não carregou: %s" % restored.message)
	return assembled


func release() -> void:
	res.release()


func state() -> EconomyState:
	return module._state


## O hash do mundo inteiro (a economia está nele).
func world_hash() -> String:
	return res.runner.world.state_hash()


func held(good_id: String = METAL) -> int:
	return res.held(player, good_id)


## Parte a sessão com os números do kit (3 de metal, 30 minutos).
func start() -> ActivityReplies.ActivityResult:
	return module.request_start_craft(player, RECIPE, METAL, QUANTITY, ITEM, MINUTES)


## Parte, anda até o minuto do fim e arma o estoque duplo.
func start_and_wait() -> void:
	if not start().result.ok:
		push_error("CraftRig: a sessão não partiu.")
	res.runner.run_steps(MINUTES)
	arm()


## Troca o estoque do módulo por uma cópia que recusa a destruição quando `refuse` liga (e registra todo `destroy` no `calls` da porta).
func arm() -> RefusingStore:
	var live: EconomyState = state()
	var armed: RefusingStore = RefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	armed.calls = port.calls
	if not armed.load_from(live.goods.serialize()).ok:
		push_error("CraftRig: o estoque duplo não carregou a cópia.")
	live.goods = armed
	store = armed
	return armed


func finish() -> ActivityReplies.CraftResult:
	return module.request_finish_craft(player)


## O total do metal destruído com o motivo `forged`, lido do save do módulo.
func forged_total() -> int:
	var goods: Dictionary = module.serialize().get("goods", {})
	var destroyed: Dictionary = goods.get("destroyed", {})
	var by_reason: Dictionary = destroyed.get(METAL, {})
	return int(by_reason.get("forged", 0))


## Assina o `GoodsForged` do mundo e devolve a lista que enche (os eventos só chegam depois de `runner.run_steps`).
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	res.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen


## Os quatro campos do `GoodsForged`, na ordem do evento.
static func forged_fields(event: SimEvent) -> Array:
	var forged: GoodsForged = event as GoodsForged
	return [forged.owner_id, forged.good_id, forged.quantity, forged.item_def_id]
