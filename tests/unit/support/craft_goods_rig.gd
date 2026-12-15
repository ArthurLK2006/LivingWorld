class_name CraftGoodsRig
extends RefCounted
## Ajudante dos testes da sessão de produção com SAÍDA EM BEM (E3-1 / S2b; contrato 18.14, R15 a R17; docs/modules/economy.md, 18.11): o módulo REAL da economia (`data/economy`) num runner, um jogador `player` com minério na mochila e a PORTA DUPLO dos dois métodos POR RECEITA (`can_record_recipe_use` e `record_recipe_use`), com chaves para falhar em cada um (inclusive devolvendo NULO).
## Não há receita de bem nos dados reais: o teste injeta o que precisa EM MEMÓRIA. Aqui a lista de `forgeable_goods.json` ganha `ore` para o tipo `player` (a entrada) e a saída é o `metal`, os dois bens reais da economia. A receita em si (`RECIPE`) é só um texto opaco para a economia, que não a conhece. O dono do teste chama `release()`.
## O duplo da porta anota também os quatro métodos do caminho de ITEM (que a receita de bem NUNCA chama) e os faz falhar: se a economia os chamar por engano, o teste vê. Os estoques duplos só entram (`swap_store`) depois de o relógio andar: o mundo fica com uma cópia do estoque original.

const START: int = 1000
const ORE: String = "ore"
const METAL: String = "metal"
const WOOL: String = "wool"
const RECIPE: String = "recipe_test_ingot"
## A receita de teste: 2 de minério (peso 6 cada) viram 1 de metal (peso 5), em 12 minutos.
const QUANTITY: int = 2
const OUTPUT_QUANTITY: int = 1
const MINUTES: int = 12
## Minério na mochila ao montar: 6 x peso 6 = 36 de 60.
const HELD: int = 6
## A falha de propósito da porta duplo: o código que ela devolve (o do `character`, repassado sem reescrever).
const REFUSED: String = "CHARACTER_TOO_HEAVY"
const MODE_OK: String = "ok"
const MODE_FAIL: String = "fail"
## O resultado NULO: o que um erro de execução dentro da porta real devolve (o GDScript não tem exceção).
const MODE_NULL: String = "null"

var res: ResourceRig
var module: EconomyModule
var port: GoodsPortDouble
var player: int = IdGenerator.NO_ID


## A porta de entrega DUPLO: os dois métodos da saída em bem têm um modo (`modes["record_recipe_use"] = MODE_FAIL`), contam as chamadas em `calls`, guardam o `goods_weight_after` (`weights`) e a receita (`recipes`) que receberam.
class GoodsPortDouble:
	extends ForgeDeliveryPort

	var modes: Dictionary = {}
	var calls: Array[String] = []
	var weights: Array[int] = []
	var recipes: Array[String] = []
	var uses: int = 0

	func can_record_recipe_use(_owner_id: int, recipe_id: String, goods_weight_after: int) -> Result:
		calls.append("can_record_recipe_use")
		weights.append(goods_weight_after)
		recipes.append(recipe_id)
		var mode: String = _mode("can_record_recipe_use")
		if mode == CraftGoodsRig.MODE_NULL:
			return null
		if mode == CraftGoodsRig.MODE_FAIL:
			return Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.can_record_recipe_use: recusa de propósito.")
		return Result.success()

	func record_recipe_use(_owner_id: int, recipe_id: String) -> Result:
		calls.append("record_recipe_use")
		recipes.append(recipe_id)
		var mode: String = _mode("record_recipe_use")
		if mode == CraftGoodsRig.MODE_NULL:
			return null
		if mode == CraftGoodsRig.MODE_FAIL:
			return Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.record_recipe_use: falha de propósito.")
		uses += 1
		return Result.success()

	## Os quatro do caminho de ITEM: a receita de bem nunca os chama; se chamar, fica anotado e falha.
	func can_deliver(_owner_id: int, _item_def_id: String, _goods_weight_after: int) -> Result:
		calls.append("can_deliver")
		return Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.can_deliver: a receita de bem não entrega item.")

	func deliver(_owner_id: int, _item_def_id: String) -> ForgeDeliveryPort.DeliverResult:
		calls.append("deliver")
		return ForgeDeliveryPort.DeliverResult.new(Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.deliver: a receita de bem não entrega item."))

	func undo_deliver(_owner_id: int, _item_id: int) -> Result:
		calls.append("undo_deliver")
		return Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.undo_deliver: a receita de bem não entrega item.")

	func record_use(_owner_id: int, _item_def_id: String) -> Result:
		calls.append("record_use")
		return Result.failure(CraftGoodsRig.REFUSED, "GoodsPortDouble.record_use: a receita de bem não entrega item.")

	func _mode(method: String) -> String:
		return str(modes.get(method, CraftGoodsRig.MODE_OK))


## O estoque duplo que RECUSA a CRIAÇÃO (`refuse`) ou devolve NULO (`return_null`) sem mudar nada, e cria normalmente sem as chaves: a conclusão só chega à criação depois de destruir a entrada, então a falha aqui é a FALHA DE INTEGRIDADE.
class CreateRefusingStore:
	extends GoodsStore

	var refuse: bool = false
	var return_null: bool = false

	func create(owner_id: int, good_id: String, quantity: int, reason: String) -> Result:
		if return_null:
			return null
		if refuse:
			return Result.failure(EconomyCodes.DATA_INVALID, "CreateRefusingStore.create: recusa de propósito (duplo de teste).")
		return super.create(owner_id, good_id, quantity, reason)


## O módulo com a porta duplo ligada, um jogador `player` aberto e `held_ore` de minério na mochila (motivo `game_start`: só o cenário do teste).
static func build(held_ore: int = HELD) -> CraftGoodsRig:
	var rig: CraftGoodsRig = CraftGoodsRig.new()
	rig.res = _assemble()
	rig.module = rig.res.module
	rig.port = GoodsPortDouble.new()
	rig.module.set_forge_delivery_port(rig.port)
	rig.player = rig.res.open_player(0)
	rig.give(ORE, held_ore)
	return rig


## Um módulo novo, no minuto `minute`, que CARREGA o `block` do save de um jogador `player_id` (a porta duplo entra depois da carga): o load real do módulo, com a mesma lista de `forgeable_goods` do `build`.
static func build_from(block: Dictionary, minute: int, player_id: int) -> CraftGoodsRig:
	var rig: CraftGoodsRig = CraftGoodsRig.new()
	rig.res = _assemble(minute, block)
	rig.module = rig.res.module
	rig.port = GoodsPortDouble.new()
	rig.module.set_forge_delivery_port(rig.port)
	rig.player = player_id
	return rig


## O `ResourceRig` com a lista REAL de `forgeable_goods.json` (o metal) MAIS `ore` para o tipo `player`, antes de o módulo nascer e de carregar o `block` do save (se houver): a carga confere o bem da sessão contra essa lista.
static func _assemble(minute: int = START, block: Dictionary = {}) -> ResourceRig:
	var assembled: ResourceRig = ResourceRig.build()
	var forgeable: ForgeableGoodLoader.LoadResult = ForgeableGoodLoader.load_dir(EconomySetup.DEFAULT_DIR, assembled.definitions.goods, assembled.definitions.kinds)
	if not forgeable.result.ok:
		push_error("CraftGoodsRig: forgeable_goods.json não carregou: %s" % forgeable.result.message)
	var entries: Array[ForgeableGoodDef] = []
	entries.assign(forgeable.entries)
	entries.append(ForgeableGoodDef.new("forge_ore__player", ORE, ResourceRig.KIND_PLAYER))
	assembled.definitions.forgeable_goods = entries
	assembled.module = EconomyModule.new(false, assembled.definitions)
	assembled.runner = SimulationRunner.new(ResourceRig.SEED, minute)
	if not assembled.runner.register_module("economy", assembled.module).ok:
		push_error("CraftGoodsRig: módulo 'economy' não registrado.")
	assembled.runner.start_new_game()
	if not block.is_empty():
		var restored: Result = assembled.module.on_load(block)
		if not restored.ok:
			push_error("CraftGoodsRig: o bloco não carregou: %s" % restored.message)
	return assembled


func release() -> void:
	res.release()


func state() -> EconomyState:
	return module._state


## O hash do mundo inteiro (a economia está nele).
func world_hash() -> String:
	return res.runner.world.state_hash()


func held(good_id: String = ORE) -> int:
	return res.held(player, good_id)


## Cria `units` do bem na mochila do jogador (motivo `game_start`: só o cenário do teste).
func give(good_id: String, units: int) -> void:
	if not state().goods.create(player, good_id, units, GoodsStore.REASON_GAME_START).ok:
		push_error("CraftGoodsRig: %d de '%s' não couberam na mochila do jogador." % [units, good_id])


## Parte a sessão da receita de teste (por padrão 2 de minério viram 1 de metal, 12 minutos); o item, a saída, a entrada e o id da receita se trocam para as recusas.
func start(output_good_id: String = METAL, output_quantity: int = OUTPUT_QUANTITY, quantity: int = QUANTITY, item_def_id: String = "", good_id: String = ORE, recipe_id: String = RECIPE) -> ActivityReplies.ActivityResult:
	return module.request_start_craft(player, recipe_id, good_id, quantity, item_def_id, MINUTES, output_good_id, output_quantity)


## Parte a sessão e anda até o minuto do fim.
func start_and_wait(output_good_id: String = METAL, output_quantity: int = OUTPUT_QUANTITY, quantity: int = QUANTITY) -> void:
	if not start(output_good_id, output_quantity, quantity).result.ok:
		push_error("CraftGoodsRig: a sessão não partiu.")
	res.runner.run_steps(MINUTES)


func finish() -> ActivityReplies.CraftResult:
	return module.request_finish_craft(player)


func session() -> ActivityReplies.ActivityQuery:
	return module.peek_activity(player)


## Troca o estoque do módulo por `replacement` (uma cópia do atual com o comportamento do duplo).
func swap_store(replacement: GoodsStore) -> void:
	var live: EconomyState = state()
	if not replacement.load_from(live.goods.serialize()).ok:
		push_error("CraftGoodsRig: o estoque duplo não carregou a cópia.")
	live.goods = replacement


func refusing_destroy_store() -> CraftRig.RefusingStore:
	var live: EconomyState = state()
	var armed: CraftRig.RefusingStore = CraftRig.RefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	swap_store(armed)
	return armed


func refusing_create_store() -> CreateRefusingStore:
	var live: EconomyState = state()
	var armed: CreateRefusingStore = CreateRefusingStore.new(live.book, live.definitions.goods, live.definitions.kinds)
	swap_store(armed)
	return armed


## O total destruído (`destroyed`) ou criado (`created`) do bem com o motivo, lido do save do módulo.
func ledger_total(side: String, good_id: String, reason: String) -> int:
	var goods: Dictionary = module.serialize().get("goods", {})
	var by_good: Dictionary = goods.get(side, {})
	var by_reason: Dictionary = by_good.get(good_id, {})
	return int(by_reason.get(reason, 0))


## O dinheiro e os bens fecham (a conservação da economia).
func conserved() -> bool:
	return module.peek_conservation().ok and module.peek_goods_conservation().ok


## Assina o `GoodsForged` do mundo e devolve a lista que enche (os eventos só chegam depois de `runner.run_steps`).
func listen_forged() -> Array[SimEvent]:
	var seen: Array[SimEvent] = []
	res.runner.world.context.events.subscribe("GoodsForged", func(event: SimEvent) -> void: seen.append(event))
	return seen
