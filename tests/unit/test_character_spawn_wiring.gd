extends GutTest
## LW-149b (ligação, docs/modules/character.md, E6): a ponte repassa a origem, o `CharacterSetup` lê as origens e o kit SÓ com os locais do `world`, o `GameModules.register` entrega os dois ao `character` (e dado quebrado é UMA falha tratada ANTES de registrar módulo algum) e o jogo REAL (`GameAppNode.start_default_game`, os dados reais) faz nascer o personagem na origem padrão com o kit, sem tocar na economia. Sem locais o setup é o de antes.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 149
const START_MINUTE: int = 1000
const ORIGIN_FIELD: String = "origin_field"
const ORIGIN_CITY: String = "origin_city"
const ORIGIN_ROAD: String = "origin_road"
const SWORD: String = "item_sword"
const LIGHT: String = "item_armor_light"
## O kit aprovado por Arthur (28/11/2026): espada e armadura leve, qualidade 30; o peso é 4 + 6.
const KIT_QUALITY: int = 30
const KIT_WEIGHT: int = 10

var _terrain: TerrainData
var _places: Array[Place] = []
var _runners: Array[SimulationRunner] = []
var _hosts: Array[SimulationHostNode] = []
var _nodes: Array[Node] = []
var _temp_dirs: Array[DirAccess] = []


## O jogo REAL montado como o boot do app o monta: o host, o app e a ponte (com os locais do `world`).
class RealGame:
	extends RefCounted

	var host: SimulationHostNode
	var app: GameAppNode
	var bridge: SimBridge


func before_all() -> void:
	var terrain: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(terrain.result.ok, terrain.result.message)
	_terrain = terrain.terrain
	var loaded: SettlementLoader.LoadResult = SettlementLoader.load_dir(WORLD_DIR, _terrain)
	assert_true(loaded.result.ok, loaded.result.message)
	_places = loaded.places


func after_each() -> void:
	for runner: SimulationRunner in _runners:
		runner.finish()
	_runners.clear()
	for host: SimulationHostNode in _hosts:
		host.runner.finish()
		host.free()
	_hosts.clear()
	for node: Node in _nodes:
		node.free()
	_nodes.clear()
	for dir: DirAccess in _temp_dirs:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(dir.get_current_dir())
	_temp_dirs.clear()


func _place_position(place_id: String) -> Vector3:
	for place: Place in _places:
		if place.id == place_id:
			return place.position
	assert_true(false, "o local '%s' não existe nos dados do mundo." % place_id)
	return Vector3.ZERO


func _boot_real_game() -> RealGame:
	var game: RealGame = RealGame.new()
	game.host = SimulationHostNode.new()
	game.app = GameAppNode.new()
	_nodes.append(game.host)
	_nodes.append(game.app)
	game.app.bind_host(game.host)
	game.app.start_default_game(game.host)
	_runners.append(game.host.runner)
	game.bridge = game.app.peek_bridge()
	return game


## Um host leve (sem NPCs nem economia) com o `character` montado pelo `GameModules.register` com o setup dado, e a ponte dele.
func _light_bridge(setup: CharacterSetup) -> SimBridge:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	host.start_new_game(SEED, _terrain, [], null, START_MINUTE, null, null, setup)
	return SimBridge.new(host, _terrain, _places)


func _player_kind() -> OwnerKindDef:
	var economy: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, true)
	assert_true(economy.result.ok, economy.result.message)
	for kind: OwnerKindDef in economy.definitions.kinds:
		if kind.id == ContractTemplateLoader.KIND_PLAYER:
			return kind
	return null


func test_the_setup_reads_the_origins_and_the_kit_only_when_given_the_places() -> void:
	var full: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, _places)
	assert_true(full.result.ok, full.result.message)
	assert_eq(full.origins.origins.map(func(origin: OriginDef) -> String: return origin.id), [ORIGIN_FIELD, ORIGIN_CITY, ORIGIN_ROAD], "As três origens, na ordem do arquivo.")
	assert_eq(full.kit.entries.map(func(entry: KitEntry) -> String: return entry.item_def_id), [SWORD, LIGHT], "O kit, na ordem do arquivo.")
	var none: Array[Place] = []
	for plain: CharacterSetup in [CharacterSetup.from_dir(), CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, none)]:
		assert_true(plain.result.ok, plain.result.message)
		assert_eq([plain.origins, plain.kit], [null, null], "Sem locais: nem origens nem kit (o comportamento de antes).")
		assert_not_null(plain.skills, "As habilidades e os itens seguem lidos como antes.")
		assert_not_null(plain.items)


func test_broken_origin_or_kit_data_is_one_handled_failure_and_the_game_does_not_mount() -> void:
	var real_origins: String = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(OriginDefsLoader.ORIGINS_FILE))
	var real_kit: String = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(StartingKitLoader.KIT_FILE))
	var cases: Array[Dictionary] = [
		{"label": "origens com o JSON cortado", "file": OriginDefsLoader.ORIGINS_FILE, "text": real_origins.substr(0, 40), "expect": ["origens"]},
		{"label": "origem com local inexistente", "file": OriginDefsLoader.ORIGINS_FILE, "text": real_origins.replace("b_market_01", "b_nowhere_99"), "expect": ["origens", "b_nowhere_99"]},
		{"label": "origens ausentes", "file": OriginDefsLoader.ORIGINS_FILE, "text": null, "expect": ["origens", OriginDefsLoader.ORIGINS_FILE]},
		{"label": "kit com item inexistente", "file": StartingKitLoader.KIT_FILE, "text": real_kit.replace("item_sword", "item_ghost"), "expect": ["kit", "item_ghost"]},
		{"label": "kit ausente", "file": StartingKitLoader.KIT_FILE, "text": null, "expect": ["kit", StartingKitLoader.KIT_FILE]},
		{"label": "pasta copiada com os arquivos reais", "file": StartingKitLoader.KIT_FILE, "text": real_kit, "expect": []},
	]
	for test_case: Dictionary in cases:
		var label: String = test_case["label"]
		var setup: CharacterSetup = CharacterSetup.from_dir(_character_dir_with(test_case["file"], test_case["text"]), _places)
		var runner: SimulationRunner = SimulationRunner.new(SEED)
		_runners.append(runner)
		var modules: GameModules = GameModules.register(runner, _terrain, [], null, null, null, setup)
		if test_case["expect"].is_empty():
			assert_true(setup.result.ok, "%s: %s" % [label, setup.result.message])
			assert_true(modules.result.ok, "%s: o jogo monta: %s" % [label, modules.result.message])
			continue
		assert_eq(setup.result.code, CharacterSetup.CODE_INVALID, label)
		for fragment: String in test_case["expect"]:
			assert_string_contains(setup.result.message, fragment, label)
		assert_eq(modules.result.code, CharacterSetup.CODE_INVALID, "%s: o jogo não monta com o personagem inválido." % label)
		assert_null(modules.character, "%s: nenhum módulo ficou montado." % label)
		assert_true(runner.register_module(GameModules.CHARACTER_NAME, CharacterModule.new(_terrain)).ok, "%s: o nome `character` segue livre (a falha vem antes de registrar)." % label)


func test_the_bridge_passes_the_origin_on_and_a_game_without_the_places_is_the_one_from_before() -> void:
	var bridge: SimBridge = _light_bridge(CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, _places))
	for pair: Array in [["", ORIGIN_FIELD, "a_home_01"], [ORIGIN_CITY, ORIGIN_CITY, "b_market_01"], [ORIGIN_ROAD, ORIGIN_ROAD, "b_rest_01"]]:
		var reply: BridgeReplies.SpawnCharacterReply = bridge.request_spawn_character(pair[0])
		assert_true(reply.result.ok, reply.result.message)
		var stored: BridgeReplies.CharacterReply = bridge.peek_character(reply.actor_id)
		assert_eq(stored.position, _place_position(pair[2]), "Pedido '%s': nasce no local de %s." % [pair[0], pair[1]])
	var host: SimulationHostNode = _hosts[0]
	var ids_before: Dictionary = host.runner.world.context.ids.serialize()
	var refused: BridgeReplies.SpawnCharacterReply = bridge.request_spawn_character("origin_nope")
	assert_eq([refused.result.code, refused.actor_id, host.runner.world.context.ids.serialize() == ids_before], [CharacterModule.CODE_ORIGIN_UNKNOWN, IdGenerator.NO_ID, true], "Origem inexistente pela ponte: recusa sem gastar ID.")
	var old_bridge: SimBridge = _light_bridge(CharacterSetup.from_dir())
	assert_eq(old_bridge.request_spawn_character("origin_field").result.code, CharacterModule.CODE_ORIGIN_UNKNOWN, "Sem locais no setup não há origens: a origem pedida é recusada.")
	var reply_old: BridgeReplies.SpawnCharacterReply = old_bridge.request_spawn_character()
	assert_true(reply_old.result.ok, reply_old.result.message)
	assert_eq([old_bridge.peek_character(reply_old.actor_id).position, reply_old.actor_id], [_terrain.peek_spawn_point(), IdGenerator.FIRST_ID], "O de antes: no ponto de nascimento do terreno e um ID só.")
	assert_eq(_hosts[1].character.peek_inventory(reply_old.actor_id).items.size(), 0, "Sem kit.")


func test_the_real_game_spawns_the_default_origin_with_the_kit_and_the_economy_is_untouched() -> void:
	var game: RealGame = _boot_real_game()
	assert_not_null(game.host.npc, "É o jogo de verdade: com o terreno e os NPCs.")
	var created_before: int = game.host.economy.peek_conservation().created
	var reply: BridgeReplies.SpawnCharacterReply = game.bridge.request_spawn_character()
	assert_true(reply.result.ok, reply.result.message)
	var actor: int = reply.actor_id
	var stored: CharacterQuery = game.host.character.peek_character(actor)
	assert_eq([stored.origin_id, stored.position], [ORIGIN_FIELD, _place_position("a_home_01")], "A origem padrão, no local `a_home_01`.")
	var inventory: CharacterInventoryQuery = game.host.character.peek_inventory(actor)
	assert_eq(inventory.items.map(func(view: ItemView) -> Array: return [view.def_id, view.quality, view.equipped_slot]), [[SWORD, KIT_QUALITY, ""], [LIGHT, KIT_QUALITY, ""]], "Espada e armadura leve, qualidade 30, sem equipar.")
	var kind: OwnerKindDef = _player_kind()
	assert_eq([inventory.total_weight, inventory.capacity], [KIT_WEIGHT, kind.weight_capacity], "O kit cabe na capacidade do tipo do jogador.")
	assert_eq(game.host.economy.peek_conservation().created, created_before, "O kit não é bem da economia: nenhum dinheiro nasceu no nascimento.")
	assert_true(game.bridge.request_open_player_account(actor).ok, "A conta do jogador abre como antes.")
	assert_eq(game.bridge.peek_player_economy(actor).funds, kind.initial_balance, "Com o dinheiro inicial do tipo e nada além.")
	var conservation: EconomyReplies.ConservationQuery = game.host.economy.peek_conservation()
	assert_eq([conservation.created - created_before, conservation.ok], [kind.initial_balance, true], "O dinheiro do jogador nasceu por um `mint` só, e a conservação fecha.")
	assert_eq(game.host.character.validate(), [] as Array[String], "O `validate` do jogo real está limpo.")


func test_the_real_game_spawns_the_other_origins_and_refuses_an_unknown_one_without_spending_an_id() -> void:
	var game: RealGame = _boot_real_game()
	var character: CharacterModule = game.host.character
	var kits: Array = []
	for pair: Array in [[ORIGIN_CITY, "b_market_01"], [ORIGIN_ROAD, "b_rest_01"]]:
		var reply: BridgeReplies.SpawnCharacterReply = game.bridge.request_spawn_character(pair[0])
		assert_true(reply.result.ok, reply.result.message)
		var stored: CharacterQuery = character.peek_character(reply.actor_id)
		assert_eq([stored.origin_id, stored.position], [pair[0], _place_position(pair[1])], "%s: nasce no local dela." % pair[0])
		kits.append(character.peek_inventory(reply.actor_id).items.map(func(view: ItemView) -> Array: return [view.def_id, view.quality, view.durability, view.weight]))
	assert_eq(kits[0], kits[1], "Cidade e estrada: o mesmo kit.")
	var world: World = game.host.runner.world
	var ids_before: Dictionary = world.context.ids.serialize()
	var hash_before: String = world.state_hash()
	var refused: BridgeReplies.SpawnCharacterReply = game.bridge.request_spawn_character("origin_nope")
	assert_eq([refused.result.code, refused.actor_id], [CharacterModule.CODE_ORIGIN_UNKNOWN, IdGenerator.NO_ID], "Origem inexistente pela ponte do jogo real.")
	assert_eq([world.context.ids.serialize() == ids_before, world.state_hash()], [true, hash_before], "Nenhum ID gasto e o hash do mundo inteiro é o de antes.")


## Pasta temporária com cópias dos arquivos de `data/character`; `text` é o texto novo de `file_name` (nulo: o arquivo não existe na cópia).
func _character_dir_with(file_name: String, text: Variant) -> String:
	var dir: DirAccess = DirAccess.create_temp("lw149")
	_temp_dirs.append(dir)
	var files: Dictionary[String, String] = {}
	for entry: String in DirAccess.get_files_at(CharacterSetup.DEFAULT_DIR):
		if entry.ends_with(".json") and entry != file_name:
			files[entry] = FileAccess.get_file_as_string(CharacterSetup.DEFAULT_DIR.path_join(entry))
	if text != null:
		files[file_name] = str(text)
	for entry: String in files:
		var file: FileAccess = FileAccess.open(dir.get_current_dir().path_join(entry), FileAccess.WRITE)
		file.store_string(files[entry])
		file.close()
	return dir.get_current_dir()
