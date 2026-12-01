class_name SaleRig
extends RefCounted
## Montagem dos testes da venda de equipamento (LW-148c C5-T3; economy.md, 18.12): o mundo do `CraftRig` (economia real, jogador e porta da forja), mais a porta de VENDA como DUPLO (obedece, recusa ou devolve nulo), o `buyback_bp` do arquivo de dados e o `Ledger` duplo que falha na N-ésima transferência (`arm_ledger`). Devolver o tipo errado não é testável: o GDScript não deixa um override tipado devolver outro tipo (erro de leitura, ou erro de execução que vira nulo).

const MODE_OK: String = "ok"
const MODE_FAIL: String = "fail"
const MODE_NULL: String = "null"
const DATA_DIR: String = "res://data/economy"
const ITEM: int = 7001
const VALUE: int = 175
## Conta à mão com o `buyback_bp` vigente (5000): 175 × 5000 / 10000 = 87,5, e o `floor` dá 87.
const PAID: int = 87
const UNKNOWN: int = 999999
## Os códigos do `character` (a economia só os repassa; o teste não importa o módulo).
const REFUSED: String = "CHARACTER_TEST_REFUSAL"
const ITEM_UNKNOWN: String = "CHARACTER_ITEM_UNKNOWN"
const ITEM_NOT_HERE: String = "CHARACTER_ITEM_NOT_HERE"
const ITEM_IN_USE: String = "CHARACTER_ITEM_IN_USE"
const LEDGER_REFUSED: String = "ECON_TEST_LEDGER_REFUSAL"

var craft: CraftRig
var module: EconomyModule
var port: PortDouble
var ledger: RefusingLedger
var player: int = IdGenerator.NO_ID
var market: int = IdGenerator.NO_ID


## A porta de venda como duplo: guarda as peças (dono e valor), recusa o que o `character` recusaria e anota cada chamada e cada venda (o `ItemSold` que ele publicaria).
class PortDouble:
	extends ItemSalePort

	var modes: Dictionary = {}
	var calls: Array[String] = []
	var items: Dictionary[int, int] = {}
	var values: Dictionary[int, int] = {}
	var equipped: Array[int] = []
	var sold: Array[Array] = []

	func add_item(item_id: int, owner_id: int, value: int) -> void:
		items[item_id] = owner_id
		values[item_id] = value

	func can_take(owner_id: int, item_id: int) -> ItemSalePort.CanTakeResult:
		calls.append("can_take")
		var mode: String = _mode("can_take")
		if mode == SaleRig.MODE_NULL:
			return null
		if mode == SaleRig.MODE_FAIL:
			return ItemSalePort.CanTakeResult.new(Result.failure(SaleRig.REFUSED, "PortDouble.can_take: recusa de propósito."))
		var refused: Result = _refusal(owner_id, item_id)
		if refused != null:
			return ItemSalePort.CanTakeResult.new(refused)
		return ItemSalePort.CanTakeResult.new(Result.success(), values[item_id])

	func take(owner_id: int, market_id: int, item_id: int) -> Result:
		calls.append("take")
		var mode: String = _mode("take")
		if mode == SaleRig.MODE_NULL:
			return null
		if mode == SaleRig.MODE_FAIL:
			return Result.failure(SaleRig.REFUSED, "PortDouble.take: falha de propósito.")
		var refused: Result = _refusal(owner_id, item_id)
		if refused != null:
			return refused
		items.erase(item_id)
		sold.append([owner_id, market_id, item_id])
		return Result.success()

	func _refusal(owner_id: int, item_id: int) -> Result:
		if not items.has(item_id):
			return Result.failure(SaleRig.ITEM_UNKNOWN, "PortDouble: a peça %d não existe." % item_id)
		if items[item_id] != owner_id:
			return Result.failure(SaleRig.ITEM_NOT_HERE, "PortDouble: a peça %d não é do dono %d." % [item_id, owner_id])
		if equipped.has(item_id):
			return Result.failure(SaleRig.ITEM_IN_USE, "PortDouble: a peça %d está equipada." % item_id)
		return null

	func _mode(method: String) -> String:
		return str(modes.get(method, SaleRig.MODE_OK))


## O `Ledger` que anota cada transferência pedida (na mesma lista de chamadas da porta) e falha ou devolve nulo na N-ésima (`modes`: N, de 1, para o modo).
class RefusingLedger:
	extends Ledger

	var modes: Dictionary = {}
	var transfers: Array[Array] = []
	var calls: Array[String] = []

	func transfer(from_id: int, to_id: int, amount: int, reason: String) -> Result:
		transfers.append([from_id, to_id, amount, reason])
		calls.append("transfer " + reason)
		var mode: String = str(modes.get(transfers.size(), SaleRig.MODE_OK))
		if mode == SaleRig.MODE_NULL:
			return null
		if mode == SaleRig.MODE_FAIL:
			return Result.failure(SaleRig.LEDGER_REFUSED, "RefusingLedger.transfer: recusa de propósito (duplo de teste).")
		return super.transfer(from_id, to_id, amount, reason)


## `buyback_bp` 0 = o do arquivo de dados (o vigente).
static func build(buyback_bp: int = 0) -> SaleRig:
	var rig: SaleRig = _wrap(CraftRig.build())
	if buyback_bp > 0:
		rig.set_buyback(buyback_bp)
	return rig


## Um mundo NOVO carregado do bloco salvo (a montagem liga a porta de novo, como no jogo).
static func build_from(block: Dictionary, player_id: int) -> SaleRig:
	return _wrap(CraftRig.build_from(block, CraftRig.START, player_id))


static func _wrap(world: CraftRig) -> SaleRig:
	var rig: SaleRig = SaleRig.new()
	rig.craft = world
	rig.module = world.module
	rig.player = world.player
	rig.market = world.res.market_id()
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(DATA_DIR)
	if not loaded.result.ok:
		push_error("SaleRig: buyback_params.json não carregou: %s" % loaded.result.message)
	world.res.definitions.buyback_params = loaded.params
	rig.port = PortDouble.new()
	rig.port.add_item(ITEM, rig.player, VALUE)
	rig.module.set_item_sale_port(rig.port)
	return rig


func release() -> void:
	craft.release()


func state() -> EconomyState:
	return craft.state()


func set_buyback(buyback_bp: int) -> void:
	craft.res.definitions.buyback_params = BuybackParams.new({"id": BuybackParams.ROW_ID, "buyback_bp": buyback_bp})


func drop_buyback() -> void:
	craft.res.definitions.buyback_params = null


## Troca o `Ledger` vivo pelo duplo, com a mesma contabilidade.
func arm_ledger() -> RefusingLedger:
	var live: EconomyState = state()
	var armed: RefusingLedger = RefusingLedger.new(live.book, live.record_history)
	armed.calls = port.calls
	if not armed.load_from(live.ledger.serialize()).ok:
		push_error("SaleRig: o Ledger duplo não carregou a cópia.")
	live.ledger = armed
	ledger = armed
	return armed


func sell(item_id: int = ITEM) -> SaleReplies.SellResult:
	return module.request_sell_item(market, player, item_id)


func quote(item_id: int = ITEM) -> SaleReplies.SaleQuote:
	return module.peek_sale_quote(market, player, item_id)


func balance(owner_id: int) -> int:
	return state().ledger.balance_of(owner_id)


## [saldo do mercado, saldo do jogador].
func balances() -> Array[int]:
	return [balance(market), balance(player)]


## Arranjo: deixa o mercado com `amount`, passando a diferença de ou para o jogador (antes do `arm_ledger`).
func set_market_balance(amount: int) -> void:
	var spare: int = balance(market) - amount
	if spare == 0:
		return
	var from_id: int = market if spare > 0 else player
	var to_id: int = player if spare > 0 else market
	if not state().ledger.transfer(from_id, to_id, absi(spare), Ledger.REASON_TRADE).ok:
		push_error("SaleRig: não deu para deixar o mercado com %d." % amount)


func total_money() -> int:
	return module.peek_conservation().sum


func moved(reason: String) -> int:
	for row: Dictionary in module.peek_ledger_totals().rows:
		if str(row["reason"]) == reason:
			return int(row["moved"])
	return 0


## Despacha a fila de eventos e devolve quantos havia.
func dispatch_events() -> int:
	return craft.res.runner.world.context.events.dispatch()


## O bloco salvo (texto) e o hash do mundo: iguais = nada mudou.
func snapshot() -> Array[String]:
	return [JSON.stringify(module.serialize()), craft.world_hash()]
