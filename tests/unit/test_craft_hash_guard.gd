extends GutTest
## LW-148 T2b (docs/modules/economy.md, 18.11; DEC-175): um jogo novo SEM produção continua com o MESMO `serialize` e o MESMO `state_hash` (a chave `activities` só aparece depois do `start`; a PORTA e a FALHA DE INTEGRIDADE ficam fora do save), e a linha `gather` salva leva os seis campos de sempre mais a chave da ferramenta (`tool_good_id`, S6b: a madeira é por tipo e nível). Nenhum valor de referência de hash é gravado ou mudado aqui (a guarda inteira de hashes roda no `check_all`).

var _rigs: Array[CraftRig] = []
var _resource_rigs: Array[ResourceRig] = []


func after_each() -> void:
	for rig: CraftRig in _rigs:
		rig.release()
	for resource_rig: ResourceRig in _resource_rigs:
		resource_rig.release()
	_rigs.clear()
	_resource_rigs.clear()


func test_a_new_game_without_crafting_keeps_the_same_save_and_hash_with_the_port_connected() -> void:
	var resource_rig: ResourceRig = ResourceRig.with_module(CraftRig.START)
	_resource_rigs.append(resource_rig)
	var bytes_before: String = resource_rig.module_bytes()
	var hash_before: String = resource_rig.runner.world.state_hash()
	assert_false(resource_rig.module.serialize().has("activities"), "o jogo novo salva sem `activities`")
	resource_rig.module.set_forge_delivery_port(CraftRig.PortDouble.new())
	assert_eq(resource_rig.module_bytes(), bytes_before, "a porta não entra no save")
	assert_eq(resource_rig.runner.world.state_hash(), hash_before, "nem no hash")
	assert_true(resource_rig.module.peek_integrity_fault().is_empty())
	assert_false(resource_rig.module.debug_summary().has("integrity_fault"), "íntegro: o resumo é o de sempre")
	assert_false(bytes_before.contains("integrity"))


func test_activities_appear_only_after_the_start_and_the_gather_line_keeps_its_six_fields_and_adds_the_tool_key() -> void:
	var rig: CraftRig = CraftRig.build()
	_rigs.append(rig)
	assert_false(rig.module.serialize().has("activities"), "sem sessão, sem a chave")
	assert_true(rig.start().result.ok)
	assert_true(rig.module.serialize().has("activities"), "depois do start")
	assert_true(rig.module.request_cancel_activity(rig.player).ok)
	assert_false(rig.module.serialize().has("activities"), "cancelada: a chave some de novo")
	var gather_rig: ResourceRig = ResourceRig.with_module(CraftRig.START)
	_resource_rigs.append(gather_rig)
	var gatherer: int = gather_rig.gather_start()
	var row: Dictionary = gather_rig.module.serialize()["activities"][str(gatherer)]
	assert_eq(row.keys(), ActivityBook.FIELDS + [ActivityBook.KEY_TOOL], "a linha gather salva continua com os seis campos, sem good_id nem item_def_id, e leva a chave da ferramenta (`tool_good_id`, R11): o nó da madeira é por tipo e nível desde a S6b")
