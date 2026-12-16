class_name GameAppNode
extends Node
## Script do autoload `GameApp` (arquitetura 4.3): ciclo de vida do aplicativo. Por enquanto
## inicia um mundo de desenvolvimento (com o terreno lido e os módulos do jogo, LW-048), trata a ação de pausa e cria e guarda a ponte
## com a apresentação (peek_bridge). Não guarda estado do mundo. A apresentação pede a ponte por aqui (decisão D1 de Arthur,
## 06/11/2026: sem autoload novo). O texto de estado da tela saiu na LW-051: o HUD (presentation) lê a hora e o ritmo pela ponte.

## Provisórios até existirem a tela de novo jogo e o versionamento (Fase 0).
const DEFAULT_WORLD_SEED: int = 1
const GAME_VERSION: String = "0.0.1-dev"
## [HIP] Hora em que o jogo NOVO começa (LW-042b): 05:45, uns 7 minutos antes de a claridade começar a subir (cerca de 5h52; o sol nasce às 6h na
## apresentação, `DayNightCycle.SUNRISE_HOUR`), para o amanhecer aparecer logo ao abrir o jogo. Carregar um save restaura o tempo salvo.
const NEW_GAME_START_MINUTE: int = 345
## Pasta dos arquivos de terreno lidos na primeira chamada de peek_bridge().
const TERRAIN_DIR: String = "res://data/world"
## Pasta dos arquivos de dados do `npc` (necessidades, ações, ofícios, parâmetros, provisórios e população), lida no `_ready` (LW-067).
const NPC_DATA_DIR: String = "res://data"

## Pasta lida por peek_bridge(). Pública só para o teste de falha trocá-la; mudar depois da primeira chamada
## não recarrega nada.
var terrain_dir: String = TERRAIN_DIR

var _host: SimulationHostNode
var _bridge: SimBridge
## Terreno lido uma vez só (no _ready do jogo ou na primeira peek_bridge dos testes); nulo se não carregou.
var _terrain: TerrainData
var _is_terrain_loaded: bool = false
## Locais dos assentamentos (LW-074), lidos no `_ready` do autoload e entregues à ponte; vazio num GameApp criado à mão (testes).
var _places: Array[Place] = []
## Assentamentos lidos junto com os locais; o `npc` (LW-067) monta com eles o serviço de consultas do `world`.
var _settlements: Array[Settlement] = []
## Pasta do slot de teste do salvar e carregar rápido (LW-176a). Pública só para o teste trocá-la por uma temporária: o jogo usa a padrão, fora dos salvamentos normais.
var dev_save_directory: String = DevQuickSave.DEFAULT_DIRECTORY
## Aviso do último salvar ou carregar rápido que a apresentação ainda não mostrou: `{"key": chave de texto, "values": valores}`; vazio se não há.
var _dev_notice: Dictionary = {}


func _ready() -> void:
	var host: SimulationHostNode = get_node_or_null("/root/SimulationHost") as SimulationHostNode
	if host == null:
		push_error("GameApp: autoload SimulationHost não encontrado.")
		return
	bind_host(host)
	start_default_game(host)


## Lê os dados e começa o jogo novo padrão no `host` dado: semente DEFAULT_WORLD_SEED e hora NEW_GAME_START_MINUTE. Saiu do `_ready` para o teste
## usar um host próprio, sem reiniciar o mundo dos autoloads.
func start_default_game(host: SimulationHostNode) -> void:
	_places = _load_places()
	host.start_new_game(DEFAULT_WORLD_SEED, _terrain_or_load(), _load_points(), _load_npc_setup(), NEW_GAME_START_MINUTE, _load_economy_setup(), _load_world_setup(), _load_character_setup())


func bind_host(host: SimulationHostNode) -> void:
	_host = host


## Ponte da apresentação com a simulação: cria a ponte com o host já ligado e o MESMO terreno que o mundo do jogo usa; as chamadas
## seguintes devolvem a MESMA instância. O terreno (arquivo de cerca de 2,3 MB, cerca de 0,45 s para ler) é lido uma só vez: no
## _ready do autoload, porque o módulo do personagem precisa dele antes de o jogo começar (LW-048), ou aqui, na primeira chamada,
## quando o GameApp é criado à mão (testes). Terreno que não carrega não derruba o jogo: push_error com o motivo e ponte sem terreno,
## cujas consultas falham com BRIDGE_NO_TERRAIN.
func peek_bridge() -> SimBridge:
	if _bridge == null:
		_bridge = SimBridge.new(_host, _terrain_or_load(), _places, _host.npc if _host != null else null)
	return _bridge


## Lê o terreno na primeira chamada e guarda o resultado (inclusive a falha, para o erro aparecer uma vez só).
func _terrain_or_load() -> TerrainData:
	if not _is_terrain_loaded:
		_is_terrain_loaded = true
		_terrain = _load_terrain()
	return _terrain


## Pontos de interesse de terrain_dir (LW-049), conferidos contra o mapa do terreno já lido; lista vazia (depois de push_error) se o arquivo
## não carregar ou se não houver terreno: o jogo segue, sem pontos para interagir.
func _load_points() -> Array[PointOfInterest]:
	var terrain: TerrainData = _terrain_or_load()
	if terrain == null:
		return []
	var loaded: PointOfInterestLoader.LoadResult = PointOfInterestLoader.load_dir(terrain_dir, terrain)
	if not loaded.result.ok:
		push_error("GameApp: pontos de interesse não carregados de '%s': %s" % [terrain_dir, loaded.result.message])
		return []
	return loaded.points


## Locais dos assentamentos de terrain_dir (LW-074); lista vazia (depois de push_error) se não carregarem ou se não houver terreno.
func _load_places() -> Array[Place]:
	var terrain: TerrainData = _terrain_or_load()
	if terrain == null:
		return []
	var loaded: SettlementLoader.LoadResult = SettlementLoader.load_dir(terrain_dir, terrain)
	if not loaded.result.ok:
		push_error("GameApp: assentamentos e locais não carregados de '%s': %s" % [terrain_dir, loaded.result.message])
		return []
	_settlements = loaded.settlements
	return loaded.places


## Dados do `npc` de NPC_DATA_DIR (LW-067), com o serviço de locais montado dos assentamentos já lidos; nulo (depois de push_error) se não
## carregarem, e o jogo segue sem NPCs. Sem assentamentos e locais (não carregaram, e o motivo já foi registrado) não há onde pôr NPCs:
## nulo, sem erro novo.
func _load_npc_setup() -> NpcSetup:
	if _settlements.is_empty() or _places.is_empty():
		return null
	var setup: NpcSetup = NpcSetup.from_dir(NPC_DATA_DIR, SettlementService.new(_settlements, _places), OS.is_debug_build())
	if not setup.result.ok:
		push_error("GameApp: dados do npc não carregados de '%s': %s" % [NPC_DATA_DIR, setup.result.message])
		return null
	return setup


## Rotas de terrain_dir (LW-097c) para o módulo `world`, conferidas contra os assentamentos já lidos; nulo (depois de push_error) se não carregarem,
## e o jogo segue com o módulo sem rotas. Sem assentamentos (o motivo já foi registrado) não há entre o que ligar: nulo, sem erro novo.
func _load_world_setup() -> WorldSetup:
	if _settlements.is_empty():
		return null
	var setup: WorldSetup = WorldSetup.from_dir(terrain_dir, _settlements, OS.is_debug_build())
	if not setup.result.ok:
		push_error("GameApp: rotas não carregadas de '%s': %s" % [terrain_dir, setup.result.message])
		return null
	return setup


## Dados da economia de `EconomySetup.DEFAULT_DIR` (LW-093): bens, tipos de dono, mercados, preços e produção; nulo (depois de push_error) se não carregarem, e o jogo segue com a economia sem definições.
func _load_economy_setup() -> EconomySetup:
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR, OS.is_debug_build())
	if not setup.result.ok:
		push_error("GameApp: dados da economia não carregados de '%s': %s" % [EconomySetup.DEFAULT_DIR, setup.result.message])
		return null
	return setup


## Dados do personagem de `CharacterSetup.DEFAULT_DIR` (LW-147, LW-148 e LW-149b): habilidades, itens e, com os locais já lidos (`_places`), as origens e o kit inicial; nulo (depois de push_error) se não carregarem, e o jogo segue sem os catálogos (os comandos de habilidade e de item recusam, como antes).
func _load_character_setup() -> CharacterSetup:
	var setup: CharacterSetup = CharacterSetup.from_dir(CharacterSetup.DEFAULT_DIR, _places)
	if not setup.result.ok:
		push_error("GameApp: dados do personagem não carregados de '%s': %s" % [CharacterSetup.DEFAULT_DIR, setup.result.message])
		return null
	return setup


## Terreno de terrain_dir, ou nulo (depois de push_error) se não carregar. Sem `quit`: o GameApp também roda
## dentro de testes e ferramentas.
func _load_terrain() -> TerrainData:
	var loaded: TerrainLoader.LoadResult = TerrainLoader.load_dir(terrain_dir)
	if not loaded.result.ok:
		push_error("GameApp.peek_bridge: terreno não carregado de '%s': %s" % [terrain_dir, loaded.result.message])
		return null
	return loaded.terrain


func toggle_pause() -> void:
	if _host == null or _host.runner == null:
		return
	var clock: SimClock = _host.runner.world.context.clock
	var outcome: Result = _host.request_pause(not clock.is_paused())
	if not outcome.ok:
		push_error("GameApp.toggle_pause: %s" % outcome.message)


## Trata a AÇÃO de pausa (InputActions.PAUSE, tecla no project.godot); sem tecla fixa. Devolve verdadeiro se o evento
## era dela e foi consumido. O nome é histórico: vale para qualquer evento que o InputMap ligue à ação. Repetição não conta.
func handle_key(event: InputEvent) -> bool:
	if not event.is_action_pressed(InputActions.PAUSE):
		return false
	toggle_pause()
	return true


## Trata as AÇÕES de salvar e carregar rápido (InputActions.QUICK_SAVE e QUICK_LOAD; sem tecla fixa), SÓ em build de desenvolvimento (LW-176a): `is_development_build` entra por
## parâmetro (quem chama lê `OS.is_debug_build()`; a simulação nunca lê `OS`) e fora dele nada acontece. Devolve verdadeiro se o evento era de uma das duas e foi consumido.
func handle_dev_key(event: InputEvent, is_development_build: bool) -> bool:
	match DevQuickSave.request_for(event, is_development_build):
		DevQuickSave.Request.SAVE:
			quick_save()
			return true
		DevQuickSave.Request.LOAD:
			quick_load()
			return true
	return false


## Salva o mundo vivo no slot de teste e deixa o aviso do resultado para a tela, inclusive a falha (nada é gravado se o jogo não pode ser capturado agora).
func quick_save() -> Result:
	var outcome: Result = DevQuickSave.new(dev_save_directory, GAME_VERSION).save(_host.runner if _host != null else null)
	_post_dev_result(outcome, DevQuickSave.KEY_SAVED, DevQuickSave.KEY_SAVE_FAILED)
	return outcome


## Carrega o slot de teste: tudo é validado num runner novo antes de o mundo vivo ser trocado (`_adopt_saved_game`); qualquer falha deixa o jogo como estava e vira aviso.
func quick_load() -> Result:
	var outcome: Result = DevQuickSave.new(dev_save_directory, GAME_VERSION).load(_adopt_saved_game)
	_post_dev_result(outcome, DevQuickSave.KEY_LOADED, DevQuickSave.KEY_LOAD_FAILED)
	return outcome


## Deixa um aviso para a apresentação mostrar (chave de texto e valores); o GameApp não conhece UI, a tela o pega com `take_dev_notice()`.
func post_dev_notice(text_key: String, values: Dictionary = {}) -> void:
	_dev_notice = {"key": text_key, "values": values}


## Entrega o aviso pendente (e o esquece); vazio se não há.
func take_dev_notice() -> Dictionary:
	var notice: Dictionary = _dev_notice
	_dev_notice = {}
	return notice


## O aviso do resultado. A falha de INTEGRIDADE do mundo (trava de salvar, emenda 2 do contrato 4) mostra a frase fixa `KEY_BLOCKED_INTEGRITY`, sem valores: o detalhe técnico vai só para o log.
## O save de uma versão com menos bens negociados do que os dados atuais (`EconomyCodes.SAVE_GOODS_CHANGED`) faz o mesmo com `KEY_SAVE_GOODS_CHANGED`; o `push_warning` leva ao log o detalhe que a frase não traz.
func _post_dev_result(outcome: Result, ok_key: String, failed_key: String) -> void:
	if outcome.ok:
		post_dev_notice(ok_key)
	elif outcome.code == DevQuickSave.CODE_BLOCKED_INTEGRITY:
		post_dev_notice(DevQuickSave.KEY_BLOCKED_INTEGRITY)
	elif outcome.code == EconomyCodes.SAVE_GOODS_CHANGED:
		push_warning(outcome.message)
		post_dev_notice(DevQuickSave.KEY_SAVE_GOODS_CHANGED)
	else:
		post_dev_notice(failed_key, {"reason": outcome.message})


## Entrega o save lido ao host com os dados de um jogo novo (lidos de novo, como em `start_default_game`; terreno e locais já lidos são reaproveitados). Só se o host trocou o mundo:
## a ponte, que guarda o `npc` do mundo antigo, é invalidada e a cena atual recarrega, parada desde já, para as vistas nascerem do mundo novo.
func _adopt_saved_game(payload: Dictionary) -> Result:
	if _host == null:
		return Result.failure(SimulationHostNode.CODE_NO_GAME, "GameApp.quick_load: nenhum host de simulação ligado; esperado bind_host antes.")
	var loaded: Result = _host.load_game(payload, _terrain_or_load(), _load_points(), _load_npc_setup(), _load_economy_setup(), _load_world_setup(), _load_character_setup())
	if loaded.ok:
		_bridge = null
		_reload_scene()
	return loaded


## Recarrega a cena atual, PARADA desde já (nenhum nó dela relata mais nada ao mundo novo). Sem árvore ou sem cena (GameApp criado à mão, testes): nada.
func _reload_scene() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var scene: Node = get_tree().current_scene
	var previous_mode: Node.ProcessMode = scene.process_mode
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	if get_tree().reload_current_scene() != OK:
		scene.process_mode = previous_mode


func _unhandled_input(event: InputEvent) -> void:
	if handle_key(event) or handle_dev_key(event, OS.is_debug_build()):
		get_viewport().set_input_as_handled()
