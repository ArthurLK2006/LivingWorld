extends GutTest
## LW-151, tarefa C-3a: o `SimulationHost` faz o encontro do combate andar. O `advance` repassa o tempo REAL do quadro ao `CombatModule` (`request_advance_encounters`) depois do runner, sem janela, com o `character` e o `combat` reais e a ponte real mandando as intenções.
## Confere: o encontro anda com os quadros (inclusive os desiguais); a pausa congela o relógio do módulo e as intenções seguem aceitas; a velocidade 8x não muda o resultado; o alvo caído volta SÓ pelo host (bloco não vazio, sem encontro); um jogo sem o módulo anda como antes; e salvar no meio do golpe e carregar pelo host (`load_game`) adota o `combat` do jogo carregado, com o golpe seguindo igual ao do jogo contínuo.

const WORLD_DIR: String = "res://data/world"
const SEED: int = 1512
const GAME_VERSION: String = "0.0.1-test"
const TARGET: String = "training_target_01"
const SWORD: String = "item_sword"
const SWORD_QUALITY: int = 50
const HEAVY: String = "heavy_strike"
## Dados do combate (data/combat): a vida do alvo de treino e a posição dele (27700, 54200 cm, virado para 270 graus): 2 m à frente é +X; 2 m atrás é -X, onde o dano é maior.
const TARGET_MAX_HP: int = 200
const FRONT_X_M: float = 279.0
const BEHIND_X_M: float = 275.0
const FRONT_Z_M: float = 542.0
## Quadros: o normal de 50 ms; o curto e desigual de 16 ms (125 deles dão 2 s); o longo de 250 ms, para derrubar o alvo (cerca de 50 s de luta por trás).
const FRAME_S: float = 0.05
const FRAMES: int = 40
const SHORT_FRAME_S: float = 0.016
const SHORT_FRAMES: int = 125
const SHORT_TOTAL_MS: int = 2000
const LONG_FRAME_S: float = 0.25
const MAX_LONG_FRAMES: int = 400
const RESPAWN_FRAMES: int = 80
## O golpe especial da espada prepara por 900 ms: aos 330 ms ele está no meio.
const MID_STRIKE_S: float = 0.33
const FAST_SPEED: int = 8

var _terrain: TerrainData
var _character_setup: CharacterSetup
var _codec: JsonSaveCodec = JsonSaveCodec.new()
var _hosts: Array[SimulationHostNode] = []


## Um jogo e quem o comanda: o host, a ponte real e o ator.
class Fight:
	extends RefCounted

	var host: SimulationHostNode
	var bridge: SimBridge
	var actor: int


func before_all() -> void:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(WORLD_DIR)
	assert_true(loaded.result.ok, loaded.result.message)
	_terrain = loaded.terrain
	_character_setup = CharacterSetup.from_dir()
	assert_true(_character_setup.result.ok, _character_setup.result.message)


func after_each() -> void:
	for host: SimulationHostNode in _hosts:
		if host.runner != null:
			host.runner.finish()
		host.free()
	_hosts.clear()


## Jogo só com o personagem e o combate reais; o jogador nasce com a espada equipada em `x_m`, com o alvo de treino selecionado e o ataque automático ligado (tudo pela ponte).
func _fight(x_m: float = FRONT_X_M) -> Fight:
	var fight: Fight = Fight.new()
	fight.host = SimulationHostNode.new()
	_hosts.append(fight.host)
	fight.host.start_new_game(SEED, _terrain, [], null, 0, null, null, _character_setup)
	fight.bridge = SimBridge.new(fight.host, _terrain)
	fight.actor = fight.bridge.request_spawn_character().actor_id
	var sword: ItemCreateResult = fight.host.character.request_create_item(fight.actor, SWORD, SWORD_QUALITY)
	assert_true(sword.result.ok, sword.result.message)
	assert_true(fight.host.character.request_equip(fight.actor, sword.item_id).ok)
	assert_true(fight.bridge.request_report_position(fight.actor, Vector3(x_m, 0.0, FRONT_Z_M), 0.0).ok)
	# O passo entrega o `ItemEquipped`: com evento pendente não se salva.
	fight.host.runner.step_once()
	assert_true(fight.bridge.request_select_target(fight.actor, TARGET).ok)
	assert_true(fight.bridge.request_set_auto_attack(fight.actor, true).ok)
	return fight


func _run(fight: Fight, frames: int, frame_s: float = FRAME_S) -> void:
	for _frame: int in frames:
		fight.host.advance(frame_s)


func _block(fight: Fight) -> Dictionary:
	return fight.host.combat.serialize()


func _clock_ms(fight: Fight) -> int:
	return fight.host.combat.debug_summary()["clock_ms"]


func _hp(fight: Fight) -> int:
	return _block(fight)["targets"][0]["hp"]


func test_the_encounter_walks_with_the_real_time_of_the_frames() -> void:
	var fight: Fight = _fight()
	assert_eq(_clock_ms(fight), 0)
	_run(fight, SHORT_FRAMES, SHORT_FRAME_S)
	assert_eq(_clock_ms(fight), SHORT_TOTAL_MS, "Os quadros de 16 ms somam 2 s no relógio do encontro.")
	assert_lt(_hp(fight), TARGET_MAX_HP, "O ataque automático acertou durante os quadros.")


func test_the_pause_freezes_the_encounter_and_the_intentions_are_still_accepted() -> void:
	var fight: Fight = _fight()
	_run(fight, FRAMES)
	var running: Dictionary = _block(fight)
	assert_gt(_clock_ms(fight), 0)
	assert_true(fight.host.request_pause(true).ok)
	_run(fight, FRAMES)
	assert_eq(_block(fight), running, "Pausado, nada acontece e o relógio do módulo não anda.")
	assert_true(fight.bridge.request_use_skill_in_combat(fight.actor, HEAVY).ok, "Na pausa a intenção é aceita.")
	var accepted: Dictionary = _block(fight)
	assert_ne(accepted, running)
	_run(fight, FRAMES)
	assert_eq(_block(fight), accepted, "O golpe aceito só anda com o relógio.")
	assert_true(fight.host.request_pause(false).ok)
	_run(fight, FRAMES)
	assert_gt(_clock_ms(fight), running["clock"]["now_ms"], "Retomado, o encontro anda.")


func test_the_speed_does_not_change_the_encounter() -> void:
	var normal: Fight = _fight()
	var fast: Fight = _fight()
	assert_true(fast.host.request_speed(FAST_SPEED).ok)
	_run(normal, SHORT_FRAMES, SHORT_FRAME_S)
	_run(fast, SHORT_FRAMES, SHORT_FRAME_S)
	assert_gt(fast.host.runner.world.context.clock.total_minutes(), normal.host.runner.world.context.clock.total_minutes(), "A 8x o mundo andou mais.")
	assert_eq(_block(fast), _block(normal), "O encontro é em tempo real: a velocidade não o altera.")
	assert_lt(_hp(fast), TARGET_MAX_HP)


func test_the_fallen_target_returns_only_through_the_host_with_no_encounter() -> void:
	var fight: Fight = _fight(BEHIND_X_M)
	var combat: CombatModule = fight.host.combat
	var frames: int = 0
	while _hp(fight) > 0 and frames < MAX_LONG_FRAMES:
		fight.host.advance(LONG_FRAME_S)
		frames += 1
	var fallen: Dictionary = _block(fight)
	assert_eq([fallen["encounters"].size(), fallen["combatants"].size(), fallen["targets"].size(), fallen["targets"][0]["hp"]], [0, 0, 1, 0], "O encontro acabou; só o alvo caído ficou no bloco.")
	assert_true(combat.has_state(), "Bloco não vazio, mesmo sem encontro.")
	assert_true(fight.host.request_pause(true).ok)
	_run(fight, RESPAWN_FRAMES)
	assert_eq(_block(fight), fallen, "Pausado, o alvo não volta.")
	assert_true(fight.host.request_pause(false).ok)
	_run(fight, RESPAWN_FRAMES)
	assert_eq(_block(fight), {}, "Sem ninguém lutando, só o host fez o alvo voltar.")
	assert_false(combat.has_state())


## Um jogo novo SEM terreno (sem módulos) no mesmo host não herda o `combat` do anterior: a ponte volta a dizer que não há combate.
func test_a_new_game_without_modules_does_not_keep_the_old_combat() -> void:
	var fight: Fight = _fight()
	assert_not_null(fight.host.combat)
	fight.host.start_new_game(SEED)
	assert_null(fight.host.combat, "O jogo novo sem módulos não pode guardar o combate do jogo anterior.")
	assert_eq(fight.bridge.request_select_target(fight.actor, TARGET).code, SimBridge.CODE_NO_COMBAT)


func test_a_game_without_the_combat_module_still_advances() -> void:
	var host: SimulationHostNode = SimulationHostNode.new()
	_hosts.append(host)
	host.start_new_game(SEED, _terrain)
	assert_null(host.combat)
	assert_eq(host.advance(float(SimClock.DEFAULT_REAL_MS_PER_MINUTE) / SimulationHostNode.MS_PER_SECOND), 1, "O quadro anda como antes.")


func test_a_save_in_the_middle_of_a_strike_loads_through_the_host_and_the_strike_goes_on() -> void:
	var fight: Fight = _fight()
	var continuous: Fight = _fight()
	for each: Fight in [fight, continuous]:
		assert_true(each.bridge.request_use_special(each.actor).ok)
		each.host.advance(MID_STRIKE_S)
	var old_combat: CombatModule = fight.host.combat
	var decoded: DecodedSave = _codec.decode(_codec.encode(fight.host.runner.capture_game(), GAME_VERSION))
	assert_true(decoded.result.ok, decoded.result.message)
	var loaded: Result = fight.host.load_game(decoded.payload, _terrain, [], null, null, null, _character_setup)
	assert_true(loaded.ok, loaded.message)
	assert_not_same(fight.host.combat, old_combat, "O host adotou o `combat` do jogo carregado.")
	assert_eq(_block(fight), _block(continuous))
	for _frame: int in FRAMES:
		fight.host.advance(FRAME_S)
		continuous.host.advance(FRAME_S)
		assert_eq(_block(fight), _block(continuous))
	assert_lt(_hp(fight), TARGET_MAX_HP, "O golpe realmente caiu.")
	assert_eq(fight.host.runner.world.serialize()["modules"]["combat"], _block(fight), "O `combat` do host é o registrado no mundo carregado.")
	assert_true(fight.bridge.request_set_auto_attack(fight.actor, false).ok)
	assert_eq([_block(fight)["combatants"][0]["auto_attack_on"], old_combat.serialize()["combatants"][0]["auto_attack_on"]], [false, true], "A ponte segue o módulo que o host adotou.")
