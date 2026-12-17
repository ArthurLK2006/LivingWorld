extends GutTest
## LW-148 T6: as DUAS leituras novas da ponte, SÓ LEITURA e em cópia, com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia, `character`, receitas e a porta de entrega reais), no molde de `test_bridge_gather_skill.gd`:
## `peek_player_items` (`BridgePlayerItems`: TODAS as instâncias do ator, forjadas ou não, em ordem de `item_id`, com o patamar de qualidade, a durabilidade, o slot em que estão equipadas, o peso total e a capacidade) e `peek_craft_skill` (`BridgePlayerCrafting.skill`: nível, pontos e patamar da habilidade `forging`).
## O jogador do jogo real já nasce com o KIT INICIAL (uma espada e uma armadura leve de qualidade 30, Comum, fora dos slots): a leitura é genérica e o mostra, como mostra qualquer outra instância. Confere: os campos de cada instância contra o `character`, a ordem, o peso e a capacidade; que ler NÃO muda nada (`state_hash` do mundo e `serialize` do `character` iguais antes e depois);
## que a resposta é CÓPIA (mexer nela não mexe no jogo); ator desconhecido e ponte sem jogo recusados, sem valor nenhum na resposta; e que depois de uma fabricação de verdade a espada nova de qualidade 30 (Comum) aparece na lista, depois do kit, e a habilidade de forja subiu um uso.

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const RECIPE: String = "forge_sword"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
const METAL: String = "metal"
const BESIDE_M: float = 2.0
const UNKNOWN_ACTOR: int = 999999
const SWORD_METAL: int = 2
const MAX_STEPS: int = 200
const READS: int = 3
const COMMON: int = 30
const WELL_MADE: int = 55
const EXCELLENT: int = 85
## O peso do kit (`items.json`: a espada pesa 4 e a armadura leve, 6).
const KIT_WEIGHT: int = 10
## O kit inicial como a leitura o mostra: definição, qualidade, patamar e slot (vazio).
const KIT_FIELDS: Array = [["item_sword", 30, "common", ""], ["item_armor_light", 30, "common", ""]]
## Os patamares de `forge_tiers.json`, do menor ao maior.
const TIERS: Array[String] = ["apprentice", "professional", "master"]

var _host: SimulationHostNode
var _app: GameAppNode
var _bridge: SimBridge
var _actor_id: int = 0
var _workshop_position: Vector3


func after_each() -> void:
	if _host == null:
		return
	_app.free()
	if _host.runner != null:
		_host.runner.finish()
	_host.free()
	_host = null


## O jogo real com o jogador nascido (com o kit inicial), a conta aberta e a 2 m da oficina, SEM metal.
func _open_game() -> void:
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	var spawned: BridgeReplies.SpawnCharacterReply = _bridge.request_spawn_character()
	assert_true(spawned.result.ok, spawned.result.message)
	_actor_id = spawned.actor_id
	assert_true(_bridge.request_open_player_account(_actor_id).ok)
	for point: PointOfInterest in _host.interaction.peek_points():
		if point.id == WORKSHOP_POI:
			_workshop_position = point.position
	assert_true(_bridge.request_report_position(_actor_id, _workshop_position + Vector3(-BESIDE_M, 0.0, 0.0), 0.0).ok, "O jogador começa junto à oficina.")


## Cria uma instância pelo `character` (a mesma chamada que a conclusão da forja usa) e devolve o `item_id`.
func _create(def_id: String, quality: int) -> int:
	var created: ItemCreateResult = _host.character.request_create_item(_actor_id, def_id, quality)
	assert_true(created.result.ok, created.result.message)
	return created.item_id


func _advance_to(minute: int) -> void:
	for _step: int in MAX_STEPS:
		if _host.runner.world.context.clock.total_minutes() >= minute:
			return
		_host.runner.step_once()
	assert_true(false, "O relógio chegou ao minuto %d." % minute)


## Uma fabricação de verdade pela ponte: 2 de metal vêm do mercado, a espada parte, o tempo passa e ela termina.
func _craft_a_sword() -> void:
	var market_id: int = _host.economy.peek_market_of(SETTLEMENT).market_id
	assert_true(_host.economy.request_transfer_goods(market_id, _actor_id, METAL, SWORD_METAL).ok, "O metal vai do mercado para a mochila.")
	var started: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, RECIPE)
	assert_true(started.result.ok, started.result.message)
	_advance_to(started.ends_minute)
	var finished: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	assert_true(finished.result.ok, finished.result.message)


## O que a leitura entrega de cada instância (definição, qualidade, patamar e slot), em ordem, e os ids dela.
func _fields(reply: BridgePlayerItemsReplies.PlayerItemsReply) -> Array:
	var shown: Array = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in reply.items:
		shown.append([entry.def_id, entry.quality, entry.quality_tier, entry.equipped_slot])
	return shown


func _ids(reply: BridgePlayerItemsReplies.PlayerItemsReply) -> Array[int]:
	var ids: Array[int] = []
	for entry: BridgePlayerItemsReplies.PlayerItemEntry in reply.items:
		ids.append(entry.item_id)
	return ids


func test_the_starting_kit_is_read_as_any_other_instance_with_weight_and_capacity() -> void:
	_open_game()
	var reply: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	assert_true(reply.result.ok, reply.result.message)
	assert_eq(_fields(reply), KIT_FIELDS, "A espada e a armadura leve do kit, qualidade 30 (Comum) e fora dos slots.")
	var inventory: CharacterInventoryQuery = _host.character.peek_inventory(_actor_id)
	assert_eq([reply.total_weight, reply.capacity], [KIT_WEIGHT, inventory.capacity], "O peso do kit e a capacidade (a do `character`).")
	assert_gt(reply.capacity, reply.total_weight, "Cabe mais.")


func test_every_instance_is_read_in_item_id_order_with_tier_slot_weight_and_capacity() -> void:
	_open_game()
	var kit_ids: Array[int] = _ids(_bridge.peek_player_items(_actor_id))
	var first: int = _create(SWORD, EXCELLENT)
	var second: int = _create(LIGHT, WELL_MADE)
	assert_true(_host.character.request_equip(_actor_id, second).ok, "A armadura leve nova fica equipada.")
	var reply: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	assert_true(reply.result.ok, reply.result.message)
	var expected_ids: Array[int] = kit_ids.duplicate()
	expected_ids.append_array([first, second] as Array[int])
	assert_eq(_ids(reply), expected_ids, "Todas as instâncias, por `item_id` crescente (a ordem da criação).")
	assert_eq(_fields(reply), KIT_FIELDS + [[SWORD, EXCELLENT, "excellent", ""], [LIGHT, WELL_MADE, "well_made", "armor"]], "Definição, qualidade, patamar e slot de cada uma (só a armadura nova está equipada).")
	var inventory: CharacterInventoryQuery = _host.character.peek_inventory(_actor_id)
	assert_eq(reply.items.size(), inventory.items.size(), "Nem uma a mais, nem uma a menos que o `character`.")
	for index: int in inventory.items.size():
		assert_eq(reply.items[index].durability, inventory.items[index].durability, "A durabilidade é a do `character`.")
	assert_gt(reply.total_weight, KIT_WEIGHT, "As instâncias novas pesam.")
	assert_eq([reply.total_weight, reply.capacity], [inventory.total_weight, inventory.capacity], "O peso total e a capacidade são os do `character`.")


func test_reading_never_changes_the_game_and_the_reply_is_a_copy() -> void:
	_open_game()
	var hash_before: String = _host.runner.world.state_hash()
	var saved_before: Dictionary = _host.character.serialize()
	var first_read: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	var fields_before: Array = _fields(first_read)
	for _read: int in READS:
		_bridge.peek_player_items(_actor_id)
		_bridge.peek_craft_skill(_actor_id)
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler não muda o `state_hash` do mundo.")
	assert_eq(_host.character.serialize(), saved_before, "Nem o `serialize` do `character`.")
	first_read.items[0].quality = 1
	first_read.items[0].equipped_slot = "weapon"
	first_read.items.clear()
	first_read.total_weight = -5
	var skill: BridgePlayerCraftingReplies.CraftSkillReply = _bridge.peek_craft_skill(_actor_id)
	skill.level = 99
	skill.points = 99
	skill.tier = "master"
	var again: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	assert_eq(_fields(again), fields_before, "Mexer na resposta não mexe no jogo: a leitura seguinte vem intacta.")
	assert_eq(again.total_weight, KIT_WEIGHT)
	var skill_again: BridgePlayerCraftingReplies.CraftSkillReply = _bridge.peek_craft_skill(_actor_id)
	assert_eq([skill_again.level, skill_again.points, skill_again.tier], [0, 0, TIERS[0]], "A habilidade também é cópia.")
	assert_eq(_host.runner.world.state_hash(), hash_before, "E nada disso mudou o mundo.")
	assert_eq(_host.character.serialize(), saved_before)


func test_the_forging_skill_reads_level_points_and_tier_and_rises_after_a_real_craft() -> void:
	_open_game()
	var before: BridgePlayerCraftingReplies.CraftSkillReply = _bridge.peek_craft_skill(_actor_id)
	assert_true(before.result.ok, before.result.message)
	assert_eq([before.level, before.points, before.tier], [0, 0, TIERS[0]], "Quem nunca forjou é aprendiz, nível 0, 0 pontos.")
	var expected: SkillQuery = _host.character.peek_skill(_actor_id, ForgeCommands.SKILL_FORGING)
	assert_eq([before.level, before.points, before.tier], [expected.level, expected.points, expected.tier], "A leitura é a do `character`.")
	var kit_ids: Array[int] = _ids(_bridge.peek_player_items(_actor_id))
	_craft_a_sword()
	var after: BridgePlayerCraftingReplies.CraftSkillReply = _bridge.peek_craft_skill(_actor_id)
	assert_true(after.result.ok, after.result.message)
	assert_gt(after.points, before.points, "A fabricação de verdade sobe a proficiência (um uso).")
	assert_true(TIERS.has(after.tier), "O patamar é um dos ids dos dados.")
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(_actor_id)
	assert_eq(items.items.size(), kit_ids.size() + 1, "A fabricação entregou UMA instância, depois do kit.")
	assert_gt(items.items[kit_ids.size()].item_id, kit_ids[kit_ids.size() - 1], "A nova tem o maior `item_id`.")
	assert_eq(_fields(items), KIT_FIELDS + [[SWORD, COMMON, "common", ""]], "A espada de qualidade 30 (Comum), na mochila e sem estar equipada.")


func test_an_unknown_actor_is_refused_by_both_reads_with_the_character_code() -> void:
	_open_game()
	var items: BridgePlayerItemsReplies.PlayerItemsReply = _bridge.peek_player_items(UNKNOWN_ACTOR)
	assert_false(items.result.ok, "Ator que não existe não tem instâncias.")
	assert_eq(items.result.code, _bridge.peek_craft(UNKNOWN_ACTOR).result.code, "O mesmo código de ator desconhecido das outras consultas do `character`.")
	assert_eq([items.items.size(), items.total_weight, items.capacity], [0, 0, 0], "Recusada: nenhum valor na resposta.")
	var skill: BridgePlayerCraftingReplies.CraftSkillReply = _bridge.peek_craft_skill(UNKNOWN_ACTOR)
	assert_false(skill.result.ok, "Nem habilidade.")
	assert_eq(skill.result.code, items.result.code, "O mesmo código.")
	assert_eq([skill.level, skill.points, skill.tier], [0, 0, ""], "Recusada: nenhum valor na resposta.")


func test_the_bridge_repeats_the_forging_skill_id_of_the_character() -> void:
	assert_eq(BridgePlayerCrafting.SKILL_ID, ForgeCommands.SKILL_FORGING, "A ponte repete o id (não cita o interior do `character`); se ele mudar lá, este teste avisa.")


func test_a_bridge_without_a_game_is_refused_by_both_reads() -> void:
	var bare: SimBridge = SimBridge.new(null, null)
	var items: BridgePlayerItemsReplies.PlayerItemsReply = bare.peek_player_items(UNKNOWN_ACTOR)
	assert_false(items.result.ok, "Sem jogo não há instâncias.")
	assert_eq(items.result.code, bare.peek_craft(UNKNOWN_ACTOR).result.code, "O mesmo código de jogo ausente das outras consultas da fabricação.")
	assert_eq([items.items.size(), items.total_weight, items.capacity], [0, 0, 0], "Recusada: nenhum valor na resposta.")
	var skill: BridgePlayerCraftingReplies.CraftSkillReply = bare.peek_craft_skill(UNKNOWN_ACTOR)
	assert_false(skill.result.ok, "Sem jogo não há habilidade.")
	assert_eq(skill.result.code, items.result.code, "O mesmo código.")
	assert_eq([skill.level, skill.points, skill.tier], [0, 0, ""], "Recusada: nenhum valor na resposta.")
