extends GutTest
## LW-148c C5-T1 (docs/modules/economy.md, 18.12; DEC-175): a GUARDA do jogo novo com os dados da venda. Um jogo novo salva e entra no hash exatamente como antes (as mesmas chaves, os mesmos bytes e o mesmo próximo ID de `test_economy_flow_save.gd`), com ou sem `buyback_params` nas definições: o parâmetro é só leitura e não é estado.
## O `state_hash` do mundo também é o mesmo com e sem o parâmetro. Nenhum valor de referência é gravado ou regravado aqui (a guarda inteira de hashes roda no `check_all`); a coluna `value_bp` das faixas é só dado do `character` e não entra em save nem em hash.

const FlowSave = preload("res://tests/unit/test_economy_flow_save.gd")
const DATA_DIR: String = "res://data/economy"


## Um jogo novo da economia com (ou sem) o parâmetro da venda nas definições.
func _new_game(params: BuybackParams) -> NewGame:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(setup.result.ok, setup.result.message)
	setup.definitions.buyback_params = params
	var module: EconomyModule = EconomyModule.new(false, setup.definitions)
	var clock: SimClock = SimClock.new()
	var world: World = World.new(SimContext.new(clock, EventBus.new(clock), WorldRng.new(FlowSave.SEED), IdGenerator.new()))
	assert_true(world.register_module("economy", module).ok)
	world.setup()
	world.post_setup()
	world.on_new_game(FlowSave.SEED)
	var game: NewGame = NewGame.new()
	game.block = module.serialize()
	game.state_hash = world.state_hash()
	game.next_id = world.context.ids.next_id()
	return game


func test_a_new_game_with_the_sale_data_is_byte_for_byte_the_one_before() -> void:
	var loaded: BuybackParamsLoader.LoadResult = BuybackParamsLoader.load_dir(DATA_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	assert_not_null(loaded.params, "O arquivo real existe (senão a guarda não prova nada).")
	var without: NewGame = _new_game(null)
	var with_data: NewGame = _new_game(loaded.params)
	var keys: Array[String] = []
	keys.assign(with_data.block.keys())
	assert_eq(keys, FlowSave.NEW_GAME_KEYS, "as mesmas chaves, na mesma ordem (nenhuma chave nova da venda)")
	assert_eq(JSON.stringify(with_data.block, "", true, true).sha256_text(), FlowSave.NEW_GAME_SHA256, "os mesmos bytes de antes da venda")
	assert_eq(with_data.next_id, FlowSave.NEW_GAME_NEXT_ID, "o parâmetro da venda não gastou nenhum ID")
	assert_eq(with_data.block, without.block, "com e sem o parâmetro, o bloco salvo é o mesmo")
	assert_false(without.state_hash.is_empty(), "o hash existe (senão a igualdade abaixo não prova nada)")
	assert_eq(with_data.state_hash, without.state_hash, "e o hash do mundo também")


## O que um jogo novo da economia produz: o bloco salvo, o hash do mundo e o próximo ID.
class NewGame:
	extends RefCounted

	var block: Dictionary
	var state_hash: String
	var next_id: int
