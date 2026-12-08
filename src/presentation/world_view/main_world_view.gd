extends Node3D
## Script da cena principal: entrega a ponte à TerrainView e à DecorationView, faz o PlayerBody nascer, liga a câmera de terceira
## pessoa ao jogador (e o jogador à câmera, que é a referência de direção dele) e informa o foco do terreno: a posição do
## PlayerBody; se ele não nascer, a da câmera, que fica onde a cena a pôs (D1 de Arthur: direto, sem passar pela ponte). Carrega os
## textos de jogo (UiText) e os entrega ao HUD (LW-051) e à InteractionView (LW-050). Cria em código os corpos dos NPCs em S0 (LW-072f), a tela de mercado (LW-106e), a interface da coleta (LW-160e) e as praças dos mercados (ART-2b), e, só com o interruptor `caravans_visible` ligado (nasce DESLIGADO), os corpos das caravanas (LW-099b2b). Sem regra de jogo.

## Árvores e pedras de blockout (LW-043): dados em data/world, só visuais.
const DECORATIONS_PATH: String = "res://data/world/decorations.json"
## Configuração do projeto de onde vem o título do jogo mostrado no HUD.
const GAME_NAME_SETTING: String = "application/config/name"
const PLACE_VIEW_NAME: String = "PlaceBoxesView"
const PLAZA_VIEW_NAME: String = "MarketPlazaView"
const BODIES_VIEW_NAME: String = "NpcBodiesView"
const CARAVANS_VIEW_NAME: String = "CaravanBodiesView"
const BODY_DRIVER_NAME: String = "NpcBodyDriver"
const MARKET_VIEW_NAME: String = "MarketView"
const GATHER_VIEW_NAME: String = "GatherView"
const COMBAT_HUD_NAME: String = "CombatHudView"
const WORKSHOP_VIEW_NAME: String = "WorkshopView"
const INVENTORY_VIEW_NAME: String = "InventoryView"
const DUMMY_VIEW_NAME: String = "TrainingDummyView"
const COMBAT_CONTROLLER_NAME: String = "CombatController"

## Viagem visível dos comerciantes (LW-099b2b): com ele ligado a cena cria a reserva e a vista dos corpos das caravanas (`CaravanBodiesView`); DESLIGADO por padrão (nada é criado nem lido) até Arthur ver o resultado na janela.
@export var caravans_visible: bool = false

@onready var _terrain_view: TerrainView = $TerrainView
@onready var _decoration_view: DecorationView = $DecorationView
@onready var _camera: ThirdPersonCamera = $Camera
@onready var _player: PlayerBody = $PlayerBody
@onready var _hud: HudView = $HUD/StatusLabel
@onready var _interaction_view: InteractionView = $InteractionView
@onready var _prompt_label: Label = $HUD/InteractionPrompt
@onready var _result_label: Label = $HUD/InteractionText
## As caixas provisórias dos locais (LW-074), criadas aqui em código: acompanham o terreno como a decoração.
var _place_view: PlaceBoxesView
## Os textos de jogo, guardados aqui para viverem tanto quanto a cena.
var _texts: UiText
## Os corpos dos NPCs em S0 (LW-072f) e o motorista que os leva até os Intents, criados em código como as caixas dos locais.
var _bodies_view: NpcBodiesView
var _body_driver: NpcBodyDriver
## Os corpos das caravanas (LW-099b2b): só existe com `caravans_visible` ligado e a vista montada (nulo fora disso).
var _caravans_view: CaravanBodiesView
## A tela de mercado (LW-106e), criada em código como as outras views: só existe se o jogador nasceu; a tecla `interact` a abre pela `InteractionView`.
var _market_view: MarketView
## A interface da coleta (LW-160e), criada em código como a tela de mercado: só existe se o jogador nasceu; a tecla `interact` INICIA a coleta pela `InteractionView`.
var _gather_view: GatherView
## A tela do combate (LW-151, C-5), criada em código como a da coleta: só existe se o jogador nasceu; só lê a ponte e não trata entrada nem pega o mouse (o controle é da C-4).
var _combat_hud: CombatHudView
## A interface da oficina (LW-148 T6), criada em código como a da coleta: só existe se o jogador nasceu; a tecla `interact` perto da oficina a aciona pela `InteractionView`.
var _workshop_view: WorkshopView
## A interface da mochila e do equipamento (LW-148b, parte 2), criada em código como a da oficina: só existe se o jogador nasceu; a tecla `inventory_toggle` a abre e fecha (ela mesma lê a tecla, sem passar pela `InteractionView`).
var _inventory_view: InventoryView
## O boneco de treino provisório (LW-151 C-4a), criado em código como as telas: só existe se o jogador nasceu e a leitura do combate responde; fica nulo se o `setup` falha.
var _dummy_view: TrainingDummyView
## O controlador do combate do jogador (LW-151 C-4b), criado em código como as telas: só existe se o boneco existe; o clique esquerdo, as teclas 1 a 4 e o Esc passam por ele, e fica bloqueado com o mercado, a oficina ou a mochila abertos.
var _combat_controller: CombatController
## O painel de depuração de NPC (LW-082g): só existe em build de desenvolvimento (nulo fora dele).
var _npc_inspector: NpcInspectorPanel
## O painel de depuração da economia (LW-108d): só existe em build de desenvolvimento (nulo fora dele).
var _economy_inspector: EconomyInspectorPanel
## O aviso curto do salvar e carregar rápido de desenvolvimento (LW-176a): só existe em build de desenvolvimento (nulo fora dele).
var _dev_quick_notice: DevQuickNotice
## Só informa o foco depois de a TerrainView ter sido ligada a uma ponte.
var _is_terrain_ready: bool = false


func _ready() -> void:
	set_process(false)
	var app: GameAppNode = get_node_or_null("/root/GameApp") as GameAppNode
	if app == null:
		push_error("MainWorldView: autoload GameApp não encontrado; o terreno não será desenhado.")
		return
	_texts = _load_texts()
	var bridge: SimBridge = app.peek_bridge()
	_hud.setup(bridge, _texts, str(ProjectSettings.get_setting(GAME_NAME_SETTING, "")), GameAppNode.GAME_VERSION)
	_terrain_view.chunk_loaded.connect(_decoration_view.set_chunk_visible.bind(true))
	_terrain_view.chunk_unloaded.connect(_decoration_view.set_chunk_visible.bind(false))
	_place_view = PlaceBoxesView.new()
	_place_view.name = PLACE_VIEW_NAME
	add_child(_place_view)
	_place_view.setup(bridge)
	_terrain_view.chunk_loaded.connect(_place_view.set_chunk_visible.bind(true))
	_terrain_view.chunk_unloaded.connect(_place_view.set_chunk_visible.bind(false))
	_setup_market_plazas(bridge)
	_terrain_view.setup(bridge)
	var decorations: DecorationReader.ReadResult = DecorationReader.read_file(DECORATIONS_PATH)
	if decorations.result.ok:
		_decoration_view.setup(bridge, decorations.items)
	else:
		push_error("MainWorldView: %s Nenhuma decoração será desenhada." % decorations.result.message)
	if _player.setup(bridge, _terrain_view, _camera):
		_camera.setup(bridge, _player)
		_interaction_view.setup(bridge, _player, _terrain_view, _texts, _prompt_label, _result_label)
		_setup_market_view(bridge)
		_setup_gather_view(bridge)
		_setup_workshop_view(bridge)
		_setup_inventory_view(bridge)
		_setup_combat_hud(bridge)
		_setup_dummy_view(bridge)
		_setup_combat_controller(bridge)
	_setup_npc_bodies(bridge)
	_interaction_view.set_npc_bodies(_bodies_view)
	_setup_caravans(bridge)
	_terrain_view.set_focus(_focus_position())
	_is_terrain_ready = true
	set_process(true)
	_npc_inspector = NpcInspectorMount.mount(self, bridge, _texts, OS.is_debug_build())
	# Depois do painel de NPC, de propósito: a entrada não tratada chega primeiro ao último nó da árvore, e assim o Shift+Tab é do painel da economia (LW-108d).
	_economy_inspector = EconomyInspectorMount.mount(self, bridge, _texts, OS.is_debug_build())
	_dev_quick_notice = DevQuickNotice.mount(self, app, _texts, OS.is_debug_build())


## As praças dos mercados (ART-2b) no lugar das caixas brancas: criadas em código antes do terreno, como as caixas, e ligadas aos mesmos sinais de chunk; só apresentação.
## `setup` que falha (a view já registrou o motivo): a view é descartada e as caixas de mercado continuam à vista. Se monta, as luzes das praças recebem o fator de luz da rig (o do estado de agora e o de cada estado novo).
func _setup_market_plazas(bridge: SimBridge) -> void:
	var plaza_view: MarketPlazaView = MarketPlazaView.new()
	plaza_view.name = PLAZA_VIEW_NAME
	add_child(plaza_view)
	if not plaza_view.setup(bridge):
		plaza_view.queue_free()
		return
	_place_view.set_kind_hidden(PlacePalette.KIND_MARKET, true)
	_terrain_view.chunk_loaded.connect(plaza_view.set_chunk_visible.bind(true))
	_terrain_view.chunk_unloaded.connect(plaza_view.set_chunk_visible.bind(false))
	var rig: AmbientRig = $AmbientRig
	rig.state_applied.connect(_set_plaza_lamps.bind(plaza_view))
	plaza_view.set_lamp_factor(rig.lamp_factor())


## As luzes dos lampiões e das tochas das praças acompanham a hora (ART-5a): cada estado de luz aplicado pela rig traz o fator delas.
func _set_plaza_lamps(state: DayNightCycle.LightState, plaza_view: MarketPlazaView) -> void:
	plaza_view.set_lamp_factor(state.lamp_factor)


## A tela de mercado (LW-106e): o jogador e a câmera ficam parados enquanto ela está aberta e a `InteractionView` fica bloqueada (sem aviso e sem a tecla), então só a tela lê o `interact`.
## `setup` que falha: a tela é descartada e a cena segue sem ela.
func _setup_market_view(bridge: SimBridge) -> void:
	_market_view = MarketView.new()
	_market_view.name = MARKET_VIEW_NAME
	add_child(_market_view)
	var frozen: Array[Node] = [_player, _camera]
	if not _market_view.setup(bridge, _texts, _player.get_actor_id(), frozen):
		_market_view.queue_free()
		_market_view = null
		return
	_interaction_view.market_requested.connect(_open_market)
	_market_view.closed.connect(_interaction_view.set_blocked.bind(false))


func _open_market(market_id: int) -> void:
	_interaction_view.set_blocked(true)
	if _inventory_view != null:
		_inventory_view.set_blocked(true)
	if _combat_controller != null:
		_combat_controller.set_blocked(true)
	if _combat_hud != null:
		_combat_hud.set_blocked(true)
	_market_view.open(market_id)


## A interface da coleta (LW-160e): a barra de progresso e a linha da mochila, ao lado da tela de mercado (as duas só leem a ponte); a tela se atualiza sozinha no próprio `_process` e a `InteractionView` avisa cada pedido da tecla (`gather_requested`)
## para ela reler a ponte na hora. `setup` que falha: a tela é descartada e a cena segue sem ela.
func _setup_gather_view(bridge: SimBridge) -> void:
	_gather_view = GatherView.new()
	_gather_view.name = GATHER_VIEW_NAME
	add_child(_gather_view)
	if not _gather_view.setup(bridge, _texts, _player.get_actor_id()):
		_gather_view.queue_free()
		_gather_view = null
		return
	_interaction_view.gather_requested.connect(_gather_view.refresh)


## A tela do combate (LW-151, C-5): estamina, habilidades e alvo, só leitura da ponte (`peek_combat_hud`); o controlador (C-4) pede o aviso de recusa pela própria tela. Nunca pega o mouse. Fica por último de propósito: ela some enquanto o mercado, a oficina ou a mochila estão abertos (os mesmos sinais que bloqueiam a `InteractionView`; o mercado só emite `closed`, e o bloqueio dele vem de `_open_market`).
## `setup` que falha: a tela é descartada e a cena segue sem ela.
func _setup_combat_hud(bridge: SimBridge) -> void:
	_combat_hud = CombatHudView.new()
	_combat_hud.name = COMBAT_HUD_NAME
	add_child(_combat_hud)
	if not _combat_hud.setup(bridge, _texts, _player.get_actor_id()):
		_combat_hud.queue_free()
		_combat_hud = null
		return
	if _market_view != null:
		_market_view.closed.connect(_combat_hud.set_blocked.bind(false))
	if _workshop_view != null:
		_workshop_view.opened.connect(_combat_hud.set_blocked.bind(true))
		_workshop_view.closed.connect(_combat_hud.set_blocked.bind(false))
	if _inventory_view != null:
		_inventory_view.opened.connect(_combat_hud.set_blocked.bind(true))
		_inventory_view.closed.connect(_combat_hud.set_blocked.bind(false))


## A interface da oficina (LW-148 T6): o painel (lista de receitas e botão Fabricar) e a barra da fabricação, no padrão do mercado para abrir e fechar: o jogador e a câmera ficam parados enquanto o painel está aberto e a `InteractionView` fica bloqueada (sem aviso e sem a tecla), então só a tela lê o `interact`. A tecla perto da oficina chega pelo sinal da `InteractionView` (`workshop_requested`: abre o painel ou, com a fabricação
## pronta, conclui). `setup` que falha: a tela é descartada e a cena segue sem ela (a oficina vira um ponto comum).
func _setup_workshop_view(bridge: SimBridge) -> void:
	_workshop_view = WorkshopView.new()
	_workshop_view.name = WORKSHOP_VIEW_NAME
	add_child(_workshop_view)
	var frozen: Array[Node] = [_player, _camera]
	if not _workshop_view.setup(bridge, _texts, _player.get_actor_id(), frozen):
		_workshop_view.queue_free()
		_workshop_view = null
		return
	_interaction_view.workshop_requested.connect(_workshop_view.activate)
	_workshop_view.opened.connect(_interaction_view.set_blocked.bind(true))
	_workshop_view.closed.connect(_interaction_view.set_blocked.bind(false))


## A interface da mochila e do equipamento (LW-148b, parte 2): no padrão da oficina, o jogador e a câmera ficam parados enquanto o painel está aberto e a `InteractionView` fica bloqueada (sem aviso e sem a tecla), então o inventário ABERTO impede abrir o mercado e a oficina. No sentido contrário, o mercado e a oficina ABERTOS bloqueiam o inventário (a tecla do inventário não abre por cima): a oficina pelos sinais dela, o mercado por `_open_market` (a `MarketView` só emite `closed`).
## `setup` que falha: a tela é descartada e a cena segue sem ela.
func _setup_inventory_view(bridge: SimBridge) -> void:
	_inventory_view = InventoryView.new()
	_inventory_view.name = INVENTORY_VIEW_NAME
	add_child(_inventory_view)
	var frozen: Array[Node] = [_player, _camera]
	if not _inventory_view.setup(bridge, _texts, _player.get_actor_id(), frozen):
		_inventory_view.queue_free()
		_inventory_view = null
		return
	_inventory_view.opened.connect(_interaction_view.set_blocked.bind(true))
	_inventory_view.closed.connect(_interaction_view.set_blocked.bind(false))
	if _market_view != null:
		_market_view.closed.connect(_inventory_view.set_blocked.bind(false))
	if _workshop_view != null:
		_workshop_view.opened.connect(_inventory_view.set_blocked.bind(true))
		_workshop_view.closed.connect(_inventory_view.set_blocked.bind(false))


## O boneco de treino provisório (LW-151 C-4a): criado em código como as telas, só lê a ponte (`peek_combat_hud`, `peek_height`) e não tem física. `setup` que falha: o boneco é descartado e a cena segue sem ele.
func _setup_dummy_view(bridge: SimBridge) -> void:
	var dummies: TrainingDummyView = TrainingDummyView.new()
	dummies.name = DUMMY_VIEW_NAME
	add_child(dummies)
	if not dummies.setup(bridge):
		dummies.queue_free()
		return
	_dummy_view = dummies


## O controlador do combate do jogador (LW-151 C-4b): clique esquerdo, teclas 1 a 4 e Esc; só lê e pede pela ponte. As recusas dele vão para o aviso do HUD (`show_refusal`), se a tela existe. A entrada fica bloqueada enquanto o mercado, a oficina ou a mochila estão abertos (os mesmos sinais que bloqueiam a `InteractionView`; o mercado só emite `closed`, e o bloqueio dele vem de `_open_market`).
## Sem boneco, ou com `setup` que falha: o boneco e o controlador são descartados e a cena segue sem combate.
func _setup_combat_controller(bridge: SimBridge) -> void:
	if _dummy_view == null:
		return
	_combat_controller = CombatController.new()
	_combat_controller.name = COMBAT_CONTROLLER_NAME
	add_child(_combat_controller)
	if not _combat_controller.setup(bridge, _player.get_actor_id(), _player, _dummy_view):
		_combat_controller.queue_free()
		_combat_controller = null
		_dummy_view.queue_free()
		_dummy_view = null
		return
	if _combat_hud != null:
		_combat_controller.refused.connect(_combat_hud.show_refusal)
	if _market_view != null:
		_market_view.closed.connect(_combat_controller.set_blocked.bind(false))
	if _workshop_view != null:
		_workshop_view.opened.connect(_combat_controller.set_blocked.bind(true))
		_workshop_view.closed.connect(_combat_controller.set_blocked.bind(false))
	if _inventory_view != null:
		_inventory_view.opened.connect(_combat_controller.set_blocked.bind(true))
		_inventory_view.closed.connect(_combat_controller.set_blocked.bind(false))


## Os corpos dos NPCs (LW-072f). A `NpcBodiesView` liga o interruptor de corpos da simulação ao ser ligada à ponte e o motorista é ligado logo em seguida, neste
## mesmo `_ready`: a simulação só avança no `_process` do host, então nenhum Intent aparece sem motorista. Quem avança cada um é ele mesmo (a view reconcilia no
## seu `_process`, o motorista anda no seu `_physics_process`). Ponte que recusa: a view já registrou o motivo (push_error) e nada fica rodando; se só o
## motorista falhar, os corpos são desligados de novo. FIGURAS (ART-12, 7b-2), DESLIGADAS por padrão: só uma área com entrada (`CharacterArea.load_default`: o arquivo local
## `art_samples/character_area.json`; o dado padrão é vazio) liga a fonte da figura e passa a área e `source.make` à view; área vazia (o padrão) = `setup(bridge, terrain)`
## como sempre, sem ler catálogo nem avisar; área inválida = UM aviso e tudo cápsula.
func _setup_npc_bodies(bridge: SimBridge) -> void:
	_bodies_view = NpcBodiesView.new()
	_bodies_view.name = BODIES_VIEW_NAME
	add_child(_bodies_view)
	_body_driver = NpcBodyDriver.new()
	_body_driver.name = BODY_DRIVER_NAME
	add_child(_body_driver)
	var area: CharacterArea = CharacterArea.load_default()
	if not area.failure.is_empty():
		push_warning("MainWorldView: a área das figuras é inválida e todo NPC segue cápsula: %s" % area.failure)
	var source: CharacterFigureSource = _prepare_figures(area)
	var bodies_ready: bool = _bodies_view.setup(bridge, _terrain_view) if source == null else _bodies_view.setup(bridge, _terrain_view, area, source.make)
	if bodies_ready and not _body_driver.setup(bridge, _bodies_view):
		_bodies_view.release()


## Os corpos das caravanas (LW-099b2b), SÓ com `caravans_visible` ligado: lê o dado de apresentação (`data/presentation/caravan_routes.json`) e liga a vista à ponte e ao terreno (que dá o foco do jogador); a vista só lê da ponte
## e cria a própria reserva de corpos. Desligado, nada é criado nem lido. Dado inválido ou `setup` que falha (a view já registrou o motivo): a vista é descartada e a cena segue sem caravanas.
func _setup_caravans(bridge: SimBridge) -> void:
	if not caravans_visible:
		return
	var loaded: CaravanRoutesReader.LoadResult = CaravanRoutesReader.from_file()
	if not loaded.result.ok:
		push_error("MainWorldView: %s As caravanas não serão desenhadas." % loaded.result.message)
		return
	_caravans_view = CaravanBodiesView.new()
	_caravans_view.name = CARAVANS_VIEW_NAME
	add_child(_caravans_view)
	if not _caravans_view.setup(bridge, _terrain_view, loaded.data):
		_caravans_view.queue_free()
		_caravans_view = null


## A fonte das figuras (7b-2) só se a área tem entrada; null = tudo cápsula. Catálogo ou figura que falha: UM aviso com o motivo, e o `make` da fonte devolve null (cápsula).
func _prepare_figures(area: CharacterArea) -> CharacterFigureSource:
	if area.is_empty():
		return null
	var loaded: CharacterCatalog.LoadResult = CharacterFigureSource.load_catalog()
	if not loaded.result.ok:
		push_warning("MainWorldView: o catálogo das figuras falhou: %s" % loaded.result.message)
	var source: CharacterFigureSource = CharacterFigureSource.prepare(area, loaded.catalog)
	for figure_id: String in source.failures:
		push_warning("MainWorldView: a figura '%s' não foi preparada e o NPC dela segue cápsula: %s" % [figure_id, source.failures[figure_id]])
	return source


## Textos de data/text/pt_br.json. Arquivo inválido: push_error com arquivo e chave e textos vazios (cada chave aparece como [chave]).
func _load_texts() -> UiText:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	if not loaded.result.ok:
		push_error("MainWorldView: %s Os textos aparecerão como [chave]." % loaded.result.message)
	return loaded.texts


func _process(_delta: float) -> void:
	if _is_terrain_ready:
		_terrain_view.set_focus(_focus_position())


## De onde o terreno é carregado: do jogador, se ele nasceu; senão da câmera, que ficou onde a cena a pôs.
func _focus_position() -> Vector3:
	return _player.global_position if _player.is_spawned() else _camera.position
