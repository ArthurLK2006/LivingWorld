class_name SimulationHostNode
extends Node
## Script do autoload `SimulationHost` (arquitetura 4.3): dono do mundo atual. Só repassa o
## tempo de cada quadro ao SimulationRunner, que tem a lógica, e ao módulo `combat`, cujo encontro anda em tempo real (LW-151). O nome da classe difere do
## nome do autoload porque os dois não podem coincidir. Não conhece UI nem cenas.

const MS_PER_SECOND: float = 1000.0
## Teto do tempo real que UM quadro entrega ao encontro do combate (250 ms = 5 passos de 50 ms): uma travada ou a janela arrastada não vira um salto de segundos na luta. O que passa do teto se perde (o encontro é em tempo real e não recupera atraso).
const COMBAT_MAX_FRAME_MS: int = 250
## Código das falhas tratadas dos comandos de ritmo quando ainda não há jogo iniciado.
const CODE_NO_GAME: String = "HOST_NO_GAME"

var runner: SimulationRunner
## Módulo do personagem do mundo atual (LW-048); nulo quando o jogo começou sem terreno. A ponte o usa para repassar nascimento e
## relato de posição. O host só guarda a referência: o dono do dado é o módulo.
var character: CharacterModule
## Serviço de interação com pontos de interesse do mundo atual (LW-049); nulo quando o jogo começou sem terreno.
var interaction: InteractionService
## Módulo `npc` do mundo atual (LW-070a); nulo quando o jogo começou sem terreno. O `GameApp` o entrega à ponte (foco do LOD, Intents e resultados).
var npc: NpcModule
## Módulo `economy` do mundo atual (LW-093); nulo quando o jogo começou sem terreno.
var economy: EconomyModule
## Módulo `combat` do mundo atual (LW-151, C-3a); nulo quando o jogo começou sem terreno ou sem os catálogos do personagem. O host o faz andar a cada quadro (`advance`) e a ponte repassa as intenções do jogador a ele.
var combat: CombatModule
## Fração de milissegundo do tempo real que o encontro ainda não recebeu: um quadro de 1/60 s não tem milissegundos inteiros, e arredondar cada um desviaria o relógio do encontro (+2% a 60 quadros por segundo).
var _combat_carry_ms: float = 0.0


## Cria um mundo novo, encerrando o anterior se houver. Com `terrain`, registra os módulos do jogo (GameModules); sem ele o mundo
## nasce só com o núcleo (testes e ferramentas que não precisam do terreno). `points` são os pontos de interesse já lidos (LW-049).
## `npc_setup` (LW-067): os dados do `npc` já lidos; sem ele o `npc` nasce sem NPCs. Falha de registro: push_error e o mundo segue sem módulos.
## `start_minute` (LW-042b): tempo simulado em que o mundo novo começa, repassado ao `SimulationRunner`; o padrão 0 é 00:00 do dia 1.
## `economy_setup` (LW-093): os dados da economia já lidos; sem ele a `economy` nasce sem definições (sem bens, mercados nem dinheiro inicial), como antes.
## `world_setup` (LW-097c): as rotas já lidas e o sinal de build de desenvolvimento; sem ele o módulo `world` nasce sem rotas.
## `character_setup` (LW-147 e LW-148, ligação): os catálogos de habilidades e de itens já lidos; sem ele o `character` nasce sem catálogos (os comandos de habilidade e de item recusam), como antes.
func start_new_game(world_seed: int, terrain: TerrainData = null, points: Array[PointOfInterest] = [], npc_setup: NpcSetup = null, start_minute: int = 0, economy_setup: EconomySetup = null, world_setup: WorldSetup = null, character_setup: CharacterSetup = null) -> void:
	if runner != null:
		runner.finish()
	_clear_modules()
	runner = SimulationRunner.new(world_seed, start_minute)
	var modules: GameModules = _register_game_modules(runner, terrain, points, npc_setup, economy_setup, world_setup, character_setup)
	if modules != null:
		if modules.result.ok:
			_adopt_modules(modules)
		else:
			push_error("SimulationHost.start_new_game: módulos do jogo não registrados (%s): %s" % [modules.result.code, modules.result.message])
	runner.start_new_game()


## Carrega um save (`payload`, já lido e conferido pelo codec) num runner NOVO, com os módulos registrados como em `start_new_game` (mesmos parâmetros de dados), e SÓ se tudo deu
## certo encerra o runner atual e passa a usar o novo (LW-176a; AGENTS 12.6). Qualquer falha devolve o Result e deixa o mundo atual INTOCADO. Os módulos do host (`character`, `npc`
## etc.) passam a ser os do mundo novo: quem guardou um deles (a ponte do `GameApp`) precisa pedir de novo.
func load_game(payload: Dictionary, terrain: TerrainData = null, points: Array[PointOfInterest] = [], npc_setup: NpcSetup = null, economy_setup: EconomySetup = null, world_setup: WorldSetup = null, character_setup: CharacterSetup = null) -> Result:
	var world_seed: int = runner.world.context.rng.world_seed if runner != null else 0
	var candidate: SimulationRunner = SimulationRunner.new(world_seed)
	var modules: GameModules = _register_game_modules(candidate, terrain, points, npc_setup, economy_setup, world_setup, character_setup)
	if modules != null and not modules.result.ok:
		candidate.finish()
		return Result.failure(modules.result.code, "SimulationHost.load_game: módulos do jogo não registrados: %s" % modules.result.message)
	var loaded: Result = candidate.load_game(payload)
	if not loaded.ok:
		candidate.finish()
		return loaded
	if runner != null:
		runner.finish()
	_clear_modules()
	runner = candidate
	if modules != null:
		_adopt_modules(modules)
	return Result.success()


## Registra os módulos do jogo em `target` (GameModules); sem terreno não há módulos e devolve nulo. Quem chama decide o que fazer com o resultado do registro.
func _register_game_modules(target: SimulationRunner, terrain: TerrainData, points: Array[PointOfInterest], npc_setup: NpcSetup, economy_setup: EconomySetup, world_setup: WorldSetup, character_setup: CharacterSetup) -> GameModules:
	if terrain == null:
		return null
	return GameModules.register(target, terrain, points, npc_setup, economy_setup, world_setup, character_setup)


func _adopt_modules(modules: GameModules) -> void:
	character = modules.character
	interaction = modules.interaction
	npc = modules.npc
	economy = modules.economy
	combat = modules.combat


func _clear_modules() -> void:
	character = null
	interaction = null
	npc = null
	economy = null
	combat = null
	_combat_carry_ms = 0.0


## Avança a simulação conforme o tempo do quadro e, depois dela, o encontro do combate (LW-151, C-3a). Devolve quantos passos rodaram.
func advance(delta_seconds: float) -> int:
	if runner == null:
		return 0
	var steps: int = runner.advance_frame(roundi(delta_seconds * MS_PER_SECOND))
	_advance_combat(delta_seconds)
	return steps


## O encontro anda no tempo REAL do quadro, com o teto `COMBAT_MAX_FRAME_MS` e a fração de milissegundo guardada de um quadro para o outro (o módulo aceita 0 ms): a velocidade (1x a 8x) não o altera, e a pausa é não chamar (o relógio do módulo fica parado; as intenções seguem aceitas). Só com estado no bloco, e não só com encontro: o alvo caído precisa voltar mesmo sem ninguém lutando. Tempo que não é número positivo e finito é ignorado. O que aconteceu (`AttackResult`) é descartado por enquanto; a leitura para a tela é a C-3b.
func _advance_combat(delta_seconds: float) -> void:
	if combat == null or not combat.has_state() or runner.world.context.clock.is_paused() or not is_finite(delta_seconds) or delta_seconds <= 0.0:
		return
	_combat_carry_ms += minf(delta_seconds * MS_PER_SECOND, float(COMBAT_MAX_FRAME_MS))
	var whole_ms: int = floori(_combat_carry_ms)
	_combat_carry_ms -= float(whole_ms)
	combat.request_advance_encounters(whole_ms)


## Pausa ou retoma a simulação. Existe porque a ponte (`bridge`) não pode mexer no relógio
## (regra do `check_architecture`); o nome evita de propósito `set_paused`.
func request_pause(is_paused: bool) -> Result:
	if runner == null:
		return _no_game_failure("request_pause")
	runner.world.context.clock.set_paused(is_paused)
	return Result.success()


## Muda a velocidade (1 a 8x). A faixa é validada pelo SimClock, cujo Result é devolvido como está.
func request_speed(speed: int) -> Result:
	if runner == null:
		return _no_game_failure("request_speed")
	return runner.world.context.clock.set_speed(speed)


func _no_game_failure(caller: String) -> Result:
	return Result.failure(CODE_NO_GAME, "SimulationHost.%s: nenhum jogo iniciado; esperado chamar start_new_game antes." % caller)


func _process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	if runner != null:
		runner.finish()
		runner = null
	character = null
	interaction = null
	npc = null
	combat = null
