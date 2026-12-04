extends GutTest
## LW-148c C5-T4 (revisão independente, item 3): o `_craft_gap` do `SimBridge` é o preâmbulo "sem jogo ou sem módulos" de 20 comandos (a coleta, o comércio, os contratos, a fabricação e a venda). Antes da C5-T4 cada comando repetia as conferências na mão; nenhum teste fixava o TEXTO da falha nem o NOME de quem chama. Esta é a rede que prova que trocar as repetições pelo helper não mudou NENHUMA mensagem: o código da falha, a ordem das conferências (personagem, economia e, na coleta e na fabricação, a interação) e a mensagem inteira, com o nome do comando, são os de sempre.
## Os textos abaixo são os que o `SimBridge` produz desde antes do helper (o `main` anterior à C5-T4 os produz iguais; o teste passa nas duas árvores para os 18 comandos que já existiam).

const WORLD_DIR: String = "res://data/world"
const SEED: int = 148
## As mensagens de sempre; `%s` é o nome do comando que falhou.
const MSG_NO_GAME: String = "SimBridge.%s: sem jogo iniciado no SimulationHost; esperado um host com start_new_game já chamado."
const MSG_NO_CHARACTER: String = "SimBridge.%s: o jogo atual não tem o módulo do personagem; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno))."
const MSG_NO_ECONOMY: String = "SimBridge.%s: o jogo atual não tem o módulo da economia; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno, ...))."
const MSG_NO_INTERACTION: String = "SimBridge.%s: o jogo atual não tem pontos de interesse; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno, pontos))."
## Os comandos que TAMBÉM exigem o serviço de interação (a coleta e a fabricação: ele é conferido por último).
const NEEDS_INTERACTION: Array[String] = ["request_start_gather", "request_finish_gather", "request_start_craft", "request_finish_craft"]
const EXPECTED_COMMANDS: int = 20

var _hosts: Array[SimulationHostNode] = []
var _terrain: TerrainData
var _economy_setup: EconomySetup
var _character_setup: CharacterSetup


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_economy_setup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	assert_true(_economy_setup.result.ok, _economy_setup.result.message)
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


func after_each() -> void:
	for host: SimulationHostNode in _hosts:
		if host.runner != null:
			host.runner.finish()
		host.free()
	_hosts.clear()


## Os 20 comandos, cada um chamado com argumentos quaisquer (a falta de módulo é conferida ANTES de olhar os argumentos).
func _calls(bridge: SimBridge) -> Dictionary[String, Callable]:
	var calls: Dictionary[String, Callable] = {}
	calls["request_open_player_account"] = func() -> Variant: return bridge.request_open_player_account(1)
	calls["peek_player_economy"] = func() -> Variant: return bridge.peek_player_economy(1)
	calls["request_trade"] = func() -> Variant: return bridge.request_trade(1, 2, "good", 1, "buy")
	calls["peek_trade_quote"] = func() -> Variant: return bridge.peek_trade_quote(1, 2, "good", 1, "buy")
	calls["peek_market_in_reach"] = func() -> Variant: return bridge.peek_market_in_reach(1)
	calls["request_start_gather"] = func() -> Variant: return bridge.request_start_gather(1, "point")
	calls["request_finish_gather"] = func() -> Variant: return bridge.request_finish_gather(1)
	calls["request_cancel_gather"] = func() -> Variant: return bridge.request_cancel_gather(1)
	calls["peek_gather"] = func() -> Variant: return bridge.peek_gather(1)
	calls["peek_recipes"] = func() -> Variant: return bridge.peek_recipes(1)
	calls["peek_craft"] = func() -> Variant: return bridge.peek_craft(1)
	calls["request_start_craft"] = func() -> Variant: return bridge.request_start_craft(1, "recipe")
	calls["request_finish_craft"] = func() -> Variant: return bridge.request_finish_craft(1)
	calls["request_cancel_craft"] = func() -> Variant: return bridge.request_cancel_craft(1)
	calls["peek_contract_board"] = func() -> Variant: return bridge.peek_contract_board(1, 2)
	calls["request_contract_accept"] = func() -> Variant: return bridge.request_contract_accept(1, 2)
	calls["request_contract_deliver"] = func() -> Variant: return bridge.request_contract_deliver(1, 2)
	calls["request_contract_abandon"] = func() -> Variant: return bridge.request_contract_abandon(1, 2)
	calls["request_sell_item"] = func() -> Variant: return bridge.request_sell_item(1, 2, 3)
	calls["peek_sale_offers"] = func() -> Variant: return bridge.peek_sale_offers(1, 2)
	return calls


## Os nomes dos comandos da tabela, como `Array[String]` (o `keys()` do dicionário não garante o tipo).
func _names(calls: Dictionary[String, Callable]) -> Array[String]:
	var names: Array[String] = []
	for command: String in calls:
		names.append(command)
	return names


## O `Result` de qualquer resposta da ponte (algumas são o próprio `Result`; as outras o trazem no campo `result`).
func _result_of(reply: Variant) -> Result:
	if reply is Result:
		return reply
	return (reply as Object).get("result") as Result


func _host(started: bool) -> SimulationHostNode:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	if started:
		host.start_new_game(5)
	return host


## Confere, para cada comando dado, o código e a mensagem INTEIRA (com o nome do comando).
func _expect_all(calls: Dictionary[String, Callable], names: Array[String], code: String, template: String, label: String) -> void:
	for command: String in names:
		var failed: Result = _result_of(calls[command].call())
		assert_false(failed.ok, "%s: %s falha" % [label, command])
		assert_eq([failed.code, failed.message], [code, template % command], "%s: %s" % [label, command])


func test_the_table_covers_the_twenty_commands_that_share_the_preamble() -> void:
	var calls: Dictionary[String, Callable] = _calls(SimBridge.new(_host(false), null))
	assert_eq(calls.size(), EXPECTED_COMMANDS)
	for command: String in NEEDS_INTERACTION:
		assert_true(calls.has(command), command)


func test_without_a_game_every_command_fails_with_no_game_and_its_own_name() -> void:
	var calls: Dictionary[String, Callable] = _calls(SimBridge.new(_host(false), null))
	_expect_all(calls, _names(calls), SimBridge.CODE_NO_GAME, MSG_NO_GAME, "sem jogo")


func test_with_a_game_but_no_character_every_command_fails_with_no_character() -> void:
	var calls: Dictionary[String, Callable] = _calls(SimBridge.new(_host(true), null))
	_expect_all(calls, _names(calls), SimBridge.CODE_NO_CHARACTER, MSG_NO_CHARACTER, "sem personagem")


func test_with_a_character_but_no_economy_every_command_fails_with_no_economy() -> void:
	var host: SimulationHostNode = _host(true)
	host.character = CharacterModule.new(null)
	var calls: Dictionary[String, Callable] = _calls(SimBridge.new(host, null))
	_expect_all(calls, _names(calls), SimBridge.CODE_NO_ECONOMY, MSG_NO_ECONOMY, "sem economia")


## Com o personagem e a economia, só a coleta e a fabricação ainda exigem o serviço de interação: a falta dele é a ÚLTIMA conferência.
func test_with_character_and_economy_but_no_interaction_only_the_interaction_commands_fail_with_it() -> void:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	host.start_new_game(SEED, _terrain, [], null, 0, _economy_setup, null, _character_setup)
	assert_not_null(host.character, "o jogo de apoio tem o personagem")
	assert_not_null(host.economy, "e a economia")
	host.interaction = null
	var calls: Dictionary[String, Callable] = _calls(SimBridge.new(host, null))
	_expect_all(calls, NEEDS_INTERACTION, SimBridge.CODE_NO_INTERACTION, MSG_NO_INTERACTION, "sem interação")


## LW-148b: os 3 comandos do inventário seguem o MESMO padrão de falha limpa (código e mensagem inteira, com o nome do comando). `request_equip` e `request_unequip` só precisam do personagem; `peek_inventory_view` também da economia (os bens são dela). A tabela do preâmbulo acima NÃO muda.
func _inventory_calls(bridge: SimBridge) -> Dictionary[String, Callable]:
	var calls: Dictionary[String, Callable] = {}
	calls["request_equip"] = func() -> Variant: return bridge.request_equip(1, 2)
	calls["request_unequip"] = func() -> Variant: return bridge.request_unequip(1, "weapon")
	calls["peek_inventory_view"] = func() -> Variant: return bridge.peek_inventory_view(1)
	return calls


func test_the_inventory_commands_without_a_game_fail_with_no_game_and_their_own_name() -> void:
	var calls: Dictionary[String, Callable] = _inventory_calls(SimBridge.new(_host(false), null))
	assert_eq(calls.size(), 3)
	_expect_all(calls, _names(calls), SimBridge.CODE_NO_GAME, MSG_NO_GAME, "sem jogo")


func test_the_inventory_commands_with_a_game_but_no_character_fail_with_no_character() -> void:
	var calls: Dictionary[String, Callable] = _inventory_calls(SimBridge.new(_host(true), null))
	_expect_all(calls, _names(calls), SimBridge.CODE_NO_CHARACTER, MSG_NO_CHARACTER, "sem personagem")


## Sem a economia só a LEITURA recusa (os bens vêm dela); equipar e desequipar não a usam, e a recusa que volta é a do `character`, como veio.
func test_the_inventory_view_alone_needs_the_economy_while_equip_and_unequip_pass_through() -> void:
	var host: SimulationHostNode = _host(true)
	host.character = CharacterModule.new(null)
	var calls: Dictionary[String, Callable] = _inventory_calls(SimBridge.new(host, null))
	_expect_all(calls, ["peek_inventory_view"] as Array[String], SimBridge.CODE_NO_ECONOMY, MSG_NO_ECONOMY, "sem economia")
	var direct: Dictionary[String, Result] = {"request_equip": host.character.request_equip(1, 2), "request_unequip": host.character.request_unequip(1, "weapon")}
	for command: String in direct:
		var refused: Result = _result_of(calls[command].call())
		assert_false(refused.ok, command)
		assert_eq([refused.code, refused.message], [direct[command].code, direct[command].message], "%s: a recusa é a do `character`, sem tradução." % command)
