extends GutTest
## LW-151, tarefa C-3b: a LEITURA do combate para a tela (`SimBridge.peek_combat_hud`, atrás do `BridgePlayerCombat.hud` e do `CombatModule.peek_hud`), sem janela, com o `character` e o `combat` REAIS (dados de `data/`), num jogo só com os dois.
## Confere o que a tela vê (arma de AGORA, também na pausa; estamina em pontos para baixo; fase e golpe; alvo selecionado; habilidades regulares; alvos de treino com posição e vida) e a regra da leitura: função PURA (toda leitura daqui passa por `_read`, que confere o bloco do save e o contador de IDs antes e depois, também com o jogo pausado), a resposta é cópia (mexer nela não muda o módulo) e, sem módulo, sem jogo ou com ator desconhecido, a ponte recusa com o código certo. Quem faz o relógio andar é o host real (`advance`).

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1513
const TARGET: String = "training_target_01"
const SWORD: String = "item_sword"
const SWORD_QUALITY: int = 50
const HEAVY: String = "heavy_strike"
const UNKNOWN_ACTOR: int = 999999
## Dados do combate (data/combat): o alvo de treino fica em (277 m, 542 m) virado para 270 graus, com 200 de vida; a estamina cheia é 100; as habilidades regulares são as do arquivo menos a especial da espada.
const REGULAR_SKILLS: Array[String] = ["heavy_strike", "quick_strike", "piercing_strike"]
const TARGET_X_M: float = 277.0
const TARGET_Z_M: float = 542.0
const TARGET_FACING_DEG: int = 270
const TARGET_MAX_HP: int = 200
## A distância que encerra o encontro (data/combat: 4000 cm).
const DISENGAGE_M: float = 40.0
## As habilidades vêm de data/combat/combat_skills.json: o teste confere cada linha contra o arquivo.
const SKILLS_FILE: String = "res://data/combat/combat_skills.json"
## Passo do jogo (50 ms): com ele a regeneração da estamina deixa fração de ponto (o estado guarda milésimos).
const STEP_S: float = 0.05
const MILLI_PER_POINT: int = 1000
const MAX_STEPS: int = 100
const STAMINA_MAX: int = 100
## O jogador nasce 2 m à frente (+X) do alvo; 2 m atrás (-X) o dano é maior e o alvo cai em cerca de 50 s.
const FRONT_X_M: float = 279.0
const BEHIND_X_M: float = 275.0
## Quadros de 250 ms (5 passos do encontro): 8 deles (2 s) cobrem o preparo e a recuperação do golpe pesado (700 + 900 ms), e 20 (5 s) passam dos 3 s de volta do alvo.
const FRAME_S: float = 0.25
const FRAME_MS: int = 250
const MAX_FRAMES: int = 400
const RESPAWN_FRAMES: int = 20
const STRIKE_FRAMES: int = 8
const IDLE: int = BridgePlayerCombatReplies.PHASE_IDLE
const PREPARING: int = BridgePlayerCombatReplies.PHASE_PREPARING

var _terrain: TerrainData
var _character_setup: CharacterSetup
var _hosts: Array[SimulationHostNode] = []
var _host: SimulationHostNode
var _bridge: SimBridge
var _actor_id: int = 0


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


## O jogo só com o personagem e o combate reais, com o jogador nascido de punhos, 2 m à frente do alvo de treino.
func before_each() -> void:
	_host = _new_host(_character_setup)
	_bridge = SimBridge.new(_host, _terrain)
	_actor_id = _bridge.request_spawn_character().actor_id
	assert_true(_bridge.request_report_position(_actor_id, Vector3(FRONT_X_M, 0.0, TARGET_Z_M), 0.0).ok)


func after_each() -> void:
	for host: SimulationHostNode in _hosts:
		if host.runner != null:
			host.runner.finish()
		host.free()
	_hosts.clear()


func _new_host(setup: CharacterSetup) -> SimulationHostNode:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	host.start_new_game(SEED, _terrain, [], null, 0, null, null, setup)
	return host


func _equip_sword() -> void:
	var sword: ItemCreateResult = _host.character.request_create_item(_actor_id, SWORD, SWORD_QUALITY)
	assert_true(sword.result.ok, sword.result.message)
	assert_true(_host.character.request_equip(_actor_id, sword.item_id).ok)


## O bloco do combate e o contador de IDs: o que uma leitura não pode mudar.
func _snapshot() -> Array:
	return [_host.combat.serialize(), _host.runner.world.context.ids.serialize()["next_id"]]


## A leitura do jogador, que tem de dar certo e não mudar nada.
func _read() -> BridgePlayerCombatReplies.CombatHudReply:
	var frozen: Array = _snapshot()
	var hud: BridgePlayerCombatReplies.CombatHudReply = _bridge.peek_combat_hud(_actor_id)
	assert_true(hud.result.ok, hud.result.message)
	assert_eq(_snapshot(), frozen, "Ler não muda o bloco do combate nem o contador de IDs.")
	return hud


## O combatente do ator, como o módulo o guarda no save.
func _fighter() -> Dictionary:
	return _host.combat.serialize()["combatants"][0]


## O espaço (`slot`) da peça equipada agora.
func _worn_slot() -> String:
	for view: ItemView in _host.character.peek_inventory(_actor_id).items:
		if not view.equipped_slot.is_empty():
			return view.equipped_slot
	return ""


func _skill_data(skill_id: String) -> Dictionary:
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(SKILLS_FILE)):
		if row["id"] == skill_id:
			return row
	return {}


func _select(with_sword: bool = true) -> void:
	if with_sword:
		_equip_sword()
	assert_true(_bridge.request_select_target(_actor_id, TARGET).ok)


func test_before_any_selection_the_actor_is_rested_free_and_without_target() -> void:
	var hud: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([hud.now_ms, hud.weapon_id, hud.weapon_name_key, hud.special_skill_id], [0, "weapon_fists", "weapon.weapon_fists.name", ""], "Sem arma equipada: punhos, sem especial.")
	assert_eq([hud.stamina, hud.stamina_max, hud.phase, hud.phase_ends_ms, hud.strike_skill_id], [STAMINA_MAX, STAMINA_MAX, IDLE, 0, ""])
	assert_eq([hud.auto_attack_on, hud.auto_next_ms, hud.has_target, hud.target_def_id], [false, 0, false, ""])
	assert_eq([hud.target_hp, hud.target_hp_max, hud.target_alive, hud.target_respawn_at_ms], [0, 0, false, 0])
	assert_eq(hud.skills.map(func(skill: BridgePlayerCombatReplies.HudSkill) -> String: return skill.skill_id), REGULAR_SKILLS, "Na ordem dos dados, sem a especial da espada.")
	for skill: BridgePlayerCombatReplies.HudSkill in hud.skills:
		var data: Dictionary = _skill_data(skill.skill_id)
		assert_eq([skill.name_key, skill.stamina_cost, skill.prepare_ms, skill.recover_ms], [data["name_key"], int(data["stamina_cost"]), int(data["prepare_ms"]), int(data["recover_ms"])], "A linha da habilidade %s é a do arquivo." % skill.skill_id)
	assert_eq(hud.targets.size(), 1)
	assert_eq(hud.disengage_distance_m, DISENGAGE_M, "A tela sabe a que distância o encontro acaba.")
	var target: BridgePlayerCombatReplies.HudTarget = hud.targets[0]
	assert_eq([target.def_id, target.x_m, target.z_m, target.facing_deg], [TARGET, TARGET_X_M, TARGET_Z_M, TARGET_FACING_DEG])
	assert_eq([target.hp, target.hp_max, target.alive, target.respawn_at_ms], [TARGET_MAX_HP, TARGET_MAX_HP, true, 0], "Ainda não nasceu no bloco: de pé e com a vida cheia.")
	assert_false(_host.combat.has_state(), "Ler não cria o alvo nem o encontro.")
	_equip_sword()
	hud = _read()
	assert_eq([hud.weapon_id, hud.weapon_name_key, hud.special_skill_id], ["weapon_sword", "weapon.weapon_sword.name", "sword_power_strike"], "Sem combatente, vale a arma equipada.")


func test_selecting_shows_the_selected_target_and_does_not_attack() -> void:
	_select()
	var hud: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([hud.has_target, hud.target_def_id, hud.target_hp, hud.target_hp_max, hud.target_alive, hud.target_respawn_at_ms], [true, TARGET, TARGET_MAX_HP, TARGET_MAX_HP, true, 0])
	assert_eq([hud.weapon_id, hud.phase, hud.stamina, hud.auto_attack_on], ["weapon_sword", IDLE, STAMINA_MAX, false], "Selecionar não ataca nem gasta.")
	assert_true(_bridge.request_set_auto_attack(_actor_id, true).ok)
	assert_true(_read().auto_attack_on)


func test_a_strike_shows_phase_and_cost_and_the_clock_grows_with_the_host() -> void:
	_select()
	assert_true(_bridge.request_use_skill_in_combat(_actor_id, HEAVY).ok)
	var started: BridgePlayerCombatReplies.CombatHudReply = _read()
	var heavy: BridgePlayerCombatReplies.HudSkill = started.skills[0]
	assert_eq(heavy.skill_id, HEAVY)
	assert_eq([started.phase, started.strike_skill_id, started.phase_ends_ms, started.stamina], [PREPARING, HEAVY, started.now_ms + heavy.prepare_ms, STAMINA_MAX - heavy.stamina_cost], "No meio do golpe: a fase, quando ela acaba e o custo já gasto.")
	_host.advance(FRAME_S)
	var running: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([running.now_ms, running.phase, running.phase_ends_ms], [FRAME_MS, PREPARING, started.phase_ends_ms], "O host real fez o relógio andar; o golpe segue em preparo.")
	for _frame: int in STRIKE_FRAMES - 1:
		_host.advance(FRAME_S)
	var done: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([done.now_ms, done.phase, done.strike_skill_id], [STRIKE_FRAMES * FRAME_MS, IDLE, ""], "Depois do preparo e da recuperação, livre.")
	assert_lt(done.target_hp, TARGET_MAX_HP, "O golpe caiu no alvo selecionado.")
	assert_lt(done.stamina, STAMINA_MAX, "A estamina gasta ainda não voltou toda.")
	assert_eq([done.stamina_max, done.target_hp_max, done.targets[0].hp_max], [STAMINA_MAX, TARGET_MAX_HP, TARGET_MAX_HP], "O máximo não acompanha o valor de agora: a barra precisa dele.")


func test_a_fallen_target_shows_alive_false_and_when_it_comes_back() -> void:
	_select()
	assert_true(_bridge.request_report_position(_actor_id, Vector3(BEHIND_X_M, 0.0, TARGET_Z_M), 0.0).ok)
	assert_true(_bridge.request_set_auto_attack(_actor_id, true).ok)
	var frames: int = 0
	while _bridge.peek_combat_hud(_actor_id).targets[0].alive and frames < MAX_FRAMES:
		_host.advance(FRAME_S)
		frames += 1
	var fallen: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([fallen.targets[0].alive, fallen.targets[0].hp, fallen.has_target, fallen.target_alive], [false, 0, false, false], "O alvo caiu e o encontro acabou.")
	assert_gt(fallen.targets[0].respawn_at_ms, fallen.now_ms, "Volta num instante futuro do relógio do encontro.")
	for _frame: int in RESPAWN_FRAMES:
		_host.advance(FRAME_S)
	var back: BridgePlayerCombatReplies.HudTarget = _read().targets[0]
	assert_eq([back.alive, back.hp, back.respawn_at_ms], [true, TARGET_MAX_HP, 0], "O host fez o alvo voltar.")


## A estamina sai em pontos inteiros, PARA BAIXO: o módulo recusa abaixo do custo, então a tela nunca promete mais do que ele aceita.
func test_the_stamina_is_shown_in_whole_points_rounded_down() -> void:
	_select()
	assert_true(_bridge.request_use_skill_in_combat(_actor_id, HEAVY).ok)
	var steps: int = 0
	while _fighter()["stamina_milli"] % MILLI_PER_POINT == 0 and steps < MAX_STEPS:
		_host.advance(STEP_S)
		steps += 1
	var milli: int = _fighter()["stamina_milli"]
	assert_ne(milli % MILLI_PER_POINT, 0, "Antes de conferir, a estamina tem fração de ponto.")
	assert_eq(_read().stamina, floori(float(milli) / float(MILLI_PER_POINT)), "Para baixo, nunca arredondada para cima.")


## `auto_next_ms` (o instante do próximo ataque automático, do relógio do encontro) só existe depois do primeiro golpe automático.
func test_the_next_auto_attack_instant_is_shown_after_the_first_automatic_hit() -> void:
	_select()
	assert_true(_bridge.request_set_auto_attack(_actor_id, true).ok)
	assert_eq(_read().auto_next_ms, 0, "Ainda não houve golpe automático.")
	_host.advance(FRAME_S)
	var after: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_lt(after.target_hp, TARGET_MAX_HP, "O ataque automático acertou.")
	assert_eq(after.auto_next_ms, _fighter()["auto_next_ms"], "O instante é o do módulo.")
	assert_gt(after.auto_next_ms, after.now_ms, "O próximo golpe automático ainda está no futuro.")


## O módulo só sincroniza o equipamento no avanço do jogo e nas intenções, mas o próximo pedido usaria a arma de AGORA: com o jogo pausado a tela mostra a de agora, nos dois sentidos.
func test_the_weapon_shown_is_the_one_worn_now_even_while_paused() -> void:
	_select(false)
	assert_eq(_fighter()["weapon_id"], "weapon_fists", "Já há combatente, com punhos.")
	assert_true(_host.request_pause(true).ok)
	_equip_sword()
	var armed: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([armed.weapon_id, armed.special_skill_id], ["weapon_sword", "sword_power_strike"], "Equipou na pausa: a tela já mostra a espada.")
	assert_eq(_fighter()["weapon_id"], "weapon_fists", "Ler não sincronizou o registro.")
	assert_true(_host.character.request_unequip(_actor_id, _worn_slot()).ok)
	var bare: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([bare.weapon_id, bare.special_skill_id], ["weapon_fists", ""], "Tirou a espada na pausa: punhos, sem especial.")


func test_the_reply_is_a_copy_and_changing_it_changes_nothing_in_the_module() -> void:
	_select()
	var frozen: Array = _snapshot()
	var hud: BridgePlayerCombatReplies.CombatHudReply = _read()
	hud.stamina = 0
	hud.skills.clear()
	hud.targets[0].hp = 1
	hud.targets.clear()
	assert_eq(_snapshot(), frozen, "Mexer na resposta não muda o módulo.")
	var again: BridgePlayerCombatReplies.CombatHudReply = _read()
	assert_eq([again.stamina, again.skills.size(), again.targets.size(), again.targets[0].hp], [STAMINA_MAX, REGULAR_SKILLS.size(), 1, TARGET_MAX_HP], "A leitura seguinte vem inteira.")


func test_the_reading_works_while_paused_and_the_clock_only_moves_with_the_host() -> void:
	_select()
	_host.advance(FRAME_S)
	assert_true(_host.request_pause(true).ok)
	var paused: BridgePlayerCombatReplies.CombatHudReply = _read()
	_host.advance(FRAME_S)
	assert_eq(_read().now_ms, paused.now_ms, "Pausado, o relógio do encontro não anda, mas a leitura funciona.")
	assert_true(_host.request_pause(false).ok)
	_host.advance(FRAME_S)
	assert_gt(_read().now_ms, paused.now_ms)


func test_an_unknown_actor_a_game_without_combat_and_no_game_are_refused() -> void:
	var unknown: BridgePlayerCombatReplies.CombatHudReply = _bridge.peek_combat_hud(UNKNOWN_ACTOR)
	assert_eq(unknown.result.code, CharacterModule.CODE_UNKNOWN_ACTOR, unknown.result.message)
	assert_eq([unknown.stamina, unknown.has_target, unknown.skills.size(), unknown.targets.size(), unknown.disengage_distance_m], [0, false, 0, 0, 0.0], "Recusada: valores iniciais e listas vazias.")
	assert_eq(_host.combat.peek_hud(UNKNOWN_ACTOR).result.code, CharacterModule.CODE_UNKNOWN_ACTOR, "O módulo recusa igual.")
	var without_catalogs: SimulationHostNode = _new_host(null)
	assert_null(without_catalogs.combat)
	assert_eq(SimBridge.new(without_catalogs, _terrain).peek_combat_hud(_actor_id).result.code, SimBridge.CODE_NO_COMBAT)
	var never_started: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(never_started)
	for host: SimulationHostNode in [null, never_started]:
		var refused: BridgePlayerCombatReplies.CombatHudReply = SimBridge.new(host, _terrain).peek_combat_hud(_actor_id)
		assert_eq([refused.result.code, refused.targets.size()], [SimBridge.CODE_NO_GAME, 0], "Sem host ou com o host ainda sem jogo.")
