class_name SimBridge
extends RefCounted
## Ponte mínima entre a apresentação e a simulação (arquitetura 6.7; contrato em docs/modules/bridge.md).
## Não é dona de dado nenhum e não tem regra de jogo: repassa consultas somente-leitura, pedidos de
## pausa e velocidade, o nascimento e o relato de posição do personagem (LW-048) e guarda a fila de intenções. NÃO avança a simulação: o SimulationHost já faz
## isso no seu _process (decisão de Arthur de 05/11/2026). As respostas são tipos próprios, com os
## valores copiados, para a apresentação nunca precisar citar tipos de `sim/`. Esses tipos moram em `BridgeReplies`
## (bridge_replies.gd), fora deste arquivo, para ele não passar do limite de tamanho (LW-053B).
## LW-070: repasses finos do protocolo de NPC em S0 (intenções pendentes, resultado e posições do corpo) ao `NpcModule`, que a ponte recebe
## no construtor (opcional), e a entrega do foco do LOD a cada relato de posição do ator. Nenhuma regra de jogo aqui.
## LW-072a: o interruptor de corpos e a consulta dos corpos a manter (os NPCs em S0 que não estão em viagem), para a apresentação desenhar os NPCs.
## LW-108b: três consultas de leitura da economia (`peek_economy_*`) para o painel econômico de depuração; a conta fica em `BridgeEconomyInspect`.
## LW-107b: o quadro de contratos do jogador (`peek_contract_board`, `request_contract_accept` e `request_contract_deliver`); a lógica fica em `BridgePlayerContracts` e só se delega aqui. LW-107f3: também `request_contract_abandon`.
## LW-099b1: `peek_caravan_bodies`, a consulta só de leitura das caravanas para a viagem visível (a conta fica em `BridgeCaravans`; só se delega aqui).
## LW-160d2: a coleta do jogador (`request_start_gather`, `request_finish_gather`, `request_cancel_gather`, `peek_gather` e `peek_gather_nodes`; a lógica fica em `BridgePlayerGathering`, o alcance é regra do `world` e só se delega aqui) e o relato de posição, que cancela a coleta ao sair do alcance.
## LW-148 T5b2: a fabricação do jogador (`peek_recipes`, `peek_craft`, `request_start_craft`, `request_finish_craft` e `request_cancel_craft`; a lógica fica em `BridgePlayerCrafting`, o alcance da oficina é regra do `world` e só se delega aqui) e o relato de posição, que também cancela a sessão ao sair do alcance da oficina.
## LW-148c C5-T4: a venda de equipamento do jogador (`request_sell_item` e `peek_sale_offers`; a lógica fica em `BridgePlayerSales`, o alcance do mercado é regra do `world` e só se delega aqui) e o `_craft_gap`, o preâmbulo "sem jogo ou módulos" que as chamadas de coleta, comércio, contratos, fabricação e venda dividem.
## LW-151 C-3a: as cinco intenções de combate do jogador (`request_select_target`, `request_clear_target`, `request_set_auto_attack`, `request_use_skill_in_combat` e `request_use_special`; o repasse fica em `BridgePlayerCombat`, a regra é do módulo `combat` e a ponte só confere que ele existe: `BRIDGE_NO_COMBAT`). Quem faz o encontro andar é o `SimulationHost`, não a ponte.

const CODE_NO_GAME: String = "BRIDGE_NO_GAME"
const CODE_NO_TERRAIN: String = "BRIDGE_NO_TERRAIN"
const CODE_NULL_INTENT: String = "BRIDGE_NULL_INTENT"
const CODE_INVALID_ACTOR: String = "BRIDGE_INVALID_ACTOR"
## Há jogo iniciado, mas ele não tem o módulo do personagem (começou sem terreno).
const CODE_NO_CHARACTER: String = "BRIDGE_NO_CHARACTER"
## Há jogo iniciado, mas ele não tem o serviço de interação (começou sem terreno).
const CODE_NO_INTERACTION: String = "BRIDGE_NO_INTERACTION"
## A ponte foi criada sem o módulo `npc` (LW-070): as chamadas de NPC falham com este código.
const CODE_NO_NPC: String = "BRIDGE_NO_NPC"
## O desfecho recebido não é um dos quatro de `BridgeReplies.NpcOutcome` (só acontece com conversão forçada de inteiro).
const CODE_INVALID_OUTCOME: String = "BRIDGE_INVALID_OUTCOME"
## Há jogo iniciado, mas ele não tem o módulo da economia (começou sem terreno): as consultas `peek_economy_*` (LW-108b), as chamadas do jogador na economia (LW-105) e `peek_market_in_reach` (LW-106b) falham com este código.
const CODE_NO_ECONOMY: String = "BRIDGE_NO_ECONOMY"
## Há jogo iniciado, mas ele não tem o módulo `combat` (começou sem terreno ou sem os catálogos do personagem): as intenções de combate do jogador (LW-151) falham com este código.
const CODE_NO_COMBAT: String = "BRIDGE_NO_COMBAT"

var _host: SimulationHostNode
var _terrain: TerrainData
## Locais dos assentamentos (LW-074): conteúdo somente leitura, em ordem crescente de id. Não é salvo nem entra no state_hash.
var _places: Array[Place] = []
## Módulo `npc` (LW-070), opcional: sem ele as chamadas de NPC falham com BRIDGE_NO_NPC e o relato de posição não entrega foco.
var _npc: NpcModule
## Intenções na ordem de chegada. É estrutura de apresentação: não é salva nem entra no state_hash.
var _pending_intents: Array[BridgeIntent] = []


## `host` e `terrain` podem ser nulos: as chamadas que dependem deles falham com código, sem derrubar o jogo. `places` é opcional
## (sem ele, `peek_places` devolve lista vazia) e fica guardado em ordem crescente de id. `npc` (LW-070) também é opcional.
func _init(host: SimulationHostNode, terrain: TerrainData, places: Array[Place] = [], npc: NpcModule = null) -> void:
	_host = host
	_terrain = terrain
	_places.assign(places)
	_places.sort_custom(_is_before)
	_npc = npc


## Altura do chão (metros) em (x, z). Fora do mapa ou coordenada não numérica: falha tratada do `world`.
func peek_height(x: float, z: float) -> BridgeReplies.HeightReply:
	if _terrain == null:
		return BridgeReplies.HeightReply.new(_missing_terrain("peek_height"), 0.0)
	var query: TerrainData.HeightQuery = _terrain.peek_height(x, z)
	return BridgeReplies.HeightReply.new(query.result, query.height_m)


func peek_surface(x: float, z: float) -> BridgeReplies.SurfaceReply:
	if _terrain == null:
		return BridgeReplies.SurfaceReply.new(_missing_terrain("peek_surface"), TerrainData.NO_SURFACE_CODE, "")
	var query: TerrainData.SurfaceQuery = _terrain.peek_surface(x, z)
	return BridgeReplies.SurfaceReply.new(query.result, query.surface_code, query.surface_id)


func peek_spawn_point() -> BridgeReplies.SpawnReply:
	if _terrain == null:
		return BridgeReplies.SpawnReply.new(_missing_terrain("peek_spawn_point"), Vector3.ZERO)
	return BridgeReplies.SpawnReply.new(Result.success(), _terrain.peek_spawn_point())


## Formato do terreno (células, tamanho da célula, chunks): é o que a TerrainView precisa para saber quantos
## chunks existem e onde ficam. Valores copiados do TerrainData.
func peek_terrain_layout() -> BridgeReplies.TerrainLayoutReply:
	if _terrain == null:
		return BridgeReplies.TerrainLayoutReply.new(_missing_terrain("peek_terrain_layout"), null)
	return BridgeReplies.TerrainLayoutReply.new(Result.success(), _terrain)


## Cópia da hora simulada e do ritmo no momento da chamada.
func peek_time() -> BridgeReplies.TimeSnapshot:
	var clock: SimClock = _clock()
	if clock == null:
		return BridgeReplies.TimeSnapshot.new(_missing_game("peek_time"), null)
	return BridgeReplies.TimeSnapshot.new(Result.success(), clock)


func request_pause(is_paused: bool) -> Result:
	if _host == null:
		return _missing_game("request_pause")
	return _host.request_pause(is_paused)


## Velocidade de 1 a 8; a faixa é validada pelo relógio e o Result dele é devolvido.
func request_speed(speed: int) -> Result:
	if _host == null:
		return _missing_game("request_speed")
	return _host.request_speed(speed)


## Pontos de interesse do mundo, em CÓPIAS (id, tipo, posição com a altura do terreno, chave de texto e alcance da interação), para a
## apresentação desenhar e detectar o ponto próximo. É só dica visual: quem decide se a interação vale é `request_interact`.
func peek_points_of_interest() -> BridgeReplies.PointsReply:
	var interaction: InteractionService = _interaction()
	if interaction == null:
		return BridgeReplies.PointsReply.new(_missing_interaction("peek_points_of_interest"), [])
	var copies: Array[BridgeReplies.PointReply] = []
	for point: PointOfInterest in interaction.peek_points():
		copies.append(BridgeReplies.PointReply.new(point))
	return BridgeReplies.PointsReply.new(Result.success(), copies)


## TODOS os locais dos assentamentos, em CÓPIAS e em ordem crescente de id (id, assentamento, tipo, posição com a altura do terreno e
## capacidade), para a apresentação desenhar. Não depende do host. Ponte sem terreno: falha `BRIDGE_NO_TERRAIN`; sem locais: lista vazia.
func peek_places() -> BridgeReplies.PlacesReply:
	if _terrain == null:
		return BridgeReplies.PlacesReply.new(_missing_terrain("peek_places"), [])
	var copies: Array[BridgeReplies.PlaceReply] = []
	for place: Place in _places:
		copies.append(BridgeReplies.PlaceReply.new(place))
	return BridgeReplies.PlacesReply.new(Result.success(), copies)


## Pede a interação do ator com o ponto. A posição do ator vem SEMPRE do que está guardado no personagem (o último relato do corpo),
## nunca da apresentação: a simulação confere a distância (alcance de InteractionService.INTERACT_REACH_M). Sucesso: a chave do texto
## do ponto e o evento InteractionPerformed (entregue no próximo passo). Ator desconhecido: falha do personagem; ponto desconhecido
## ou longe demais: falha da interação.
func request_interact(actor_id: int, poi_id: String) -> BridgeReplies.InteractReply:
	var interaction: InteractionService = _interaction()
	if interaction == null:
		return BridgeReplies.InteractReply.new(_missing_interaction("request_interact"), "", "")
	var character: CharacterModule = _character()
	if character == null:
		return BridgeReplies.InteractReply.new(_missing_character("request_interact"), "", "")
	var stored: CharacterQuery = character.peek_character(actor_id)
	if not stored.result.ok:
		return BridgeReplies.InteractReply.new(stored.result, "", "")
	var outcome: InteractionService.InteractionResult = interaction.request_interact(actor_id, stored.position, poi_id)
	return BridgeReplies.InteractReply.new(outcome.result, outcome.poi_id, outcome.text_key)


## Pede ao NPC para conversar com o ator (LW-083d). Como em `request_interact`, a posição do ator vem SEMPRE do que está guardado no personagem, nunca da
## apresentação; o resto é do `npc` (`NpcModule.request_converse`). A resposta traz sempre a chave do texto: a da conversa (`first`, `known`) ou a da recusa, pelo código.
## Sem `npc`: BRIDGE_NO_NPC; sem o personagem ou ator desconhecido: a falha dele. Em todas as falhas a chave é a da recusa ou a genérica.
func request_converse(actor_id: int, npc_id: int) -> BridgeReplies.ConverseReply:
	if _npc == null:
		return BridgeReplies.ConverseReply.new(_missing_npc("request_converse"), "", false)
	var character: CharacterModule = _character()
	if character == null:
		return BridgeReplies.ConverseReply.new(_missing_character("request_converse"), "", false)
	var stored: CharacterQuery = character.peek_character(actor_id)
	if not stored.result.ok:
		return BridgeReplies.ConverseReply.new(stored.result, "", false)
	var outcome: NpcModule.ConverseResult = _npc.request_converse(actor_id, stored.position, npc_id)
	return BridgeReplies.ConverseReply.new(outcome.result, outcome.text_key, outcome.was_promoted)


## Pede o nascimento de um personagem (ID novo). Quem pede é quem guarda o `actor_id`: a ponte não é dona de "o jogador" e pode atender
## vários atores. `actor_id` só vale se `result.ok`. LW-149b: `origin_id` é repassado ao módulo (`CharacterModule.request_spawn`): vazio
## = a origem padrão do jogo com catálogo (a primeira do arquivo) ou o ponto de nascimento do terreno (sem catálogo); desconhecida = recusa
## `CHARACTER_ORIGIN_UNKNOWN`, sem gastar ID. Resposta e códigos são os do módulo.
func request_spawn_character(origin_id: String = "") -> BridgeReplies.SpawnCharacterReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgeReplies.SpawnCharacterReply.new(_missing_character("request_spawn_character"), IdGenerator.NO_ID)
	var spawn: SpawnResult = character.request_spawn(origin_id)
	return BridgeReplies.SpawnCharacterReply.new(spawn.result, spawn.actor_id)


## Repassa ao personagem a posição (metros) e a orientação (radianos) que o corpo físico informa. A simulação nunca devolve posição
## ao corpo: o fluxo é de um sentido só (arquitetura 6.2). Valor não finito, fora do mapa ou ator desconhecido: falha tratada do módulo.
## LW-070: com o relato aceito e a ponte ligada ao `npc`, repassa a ele o FOCO do LOD (`request_set_focus`) com a posição que ficou
## GUARDADA no personagem (como em request_interact), nunca o valor cru. Se o `npc` recusar o foco (ex.: LOD sem parâmetros) a falha dele
## é devolvida, mas o relato do personagem já foi guardado. LW-160d2: com o relato aceito, a coleta em andamento do ator é CANCELADA se a posição guardada saiu do alcance do nó (o retorno e o foco do LOD não mudam). LW-148 T5b2: o mesmo vale para a sessão de fabricação, com o alcance da oficina.
func request_report_position(actor_id: int, position: Vector3, yaw: float) -> Result:
	var character: CharacterModule = _character()
	if character == null:
		return _missing_character("request_report_position")
	var reported: Result = character.report_position(actor_id, position, yaw)
	if reported.ok:
		_cancel_activity_if_out_of_reach(character, actor_id)
	if not reported.ok or _npc == null:
		return reported
	return _npc.request_set_focus(actor_id, character.peek_character(actor_id).position)


## LW-160d2 e LW-148 T5b2: a conta é do `BridgePlayerGathering` (coleta) ou do `BridgePlayerCrafting` (fabricação); aqui só se lê a atividade UMA vez por relato (`peek_activity`) e se escolhe quem mede: sem atividade, sai sem consultar nó, receita nem `world`. Sem economia ou sem pontos de interesse não há o que cancelar.
func _cancel_activity_if_out_of_reach(character: CharacterModule, actor_id: int) -> void:
	var economy: EconomyModule = _economy()
	var interaction: InteractionService = _interaction()
	if economy == null or interaction == null:
		return
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.active:
		return
	if activity.kind == BridgePlayerCrafting.ACTIVITY_KIND:
		BridgePlayerCrafting.cancel_if_out_of_reach(character, economy, interaction, actor_id, activity)
	else:
		BridgePlayerGathering.cancel_if_out_of_reach(character, economy, interaction, actor_id)


## Cópia da posição e da orientação guardadas na simulação para o ator. Ator desconhecido: falha tratada, sem derrubar.
func peek_character(actor_id: int) -> BridgeReplies.CharacterReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgeReplies.CharacterReply.new(_missing_character("peek_character"), Vector3.ZERO, 0.0)
	var query: CharacterQuery = character.peek_character(actor_id)
	return BridgeReplies.CharacterReply.new(query.result, query.position, query.yaw)


## LW-176b: o jogador que o save trouxe (SÓ LEITURA; sem campo novo no save), para o corpo ADOTAR o ator salvo em vez de criar outro depois do F9. A conta é do `BridgeSavedPlayer` (o único personagem do `character`, com a posição X e Z guardada); jogo novo, ambiguidade ou ponte sem o módulo do personagem: falha com código, sem derrubar.
func peek_saved_player() -> BridgeReplies.SavedPlayerReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgeReplies.SavedPlayerReply.new(_missing_character("peek_saved_player"), IdGenerator.NO_ID, 0.0, 0.0)
	return BridgeSavedPlayer.peek(character)


## LW-105: abre a conta de dinheiro e o inventário do jogador na economia (o tipo `player` de `owner_kinds.json`: saldo inicial por `mint` `game_start` e capacidade de peso, [HIP]).
## Idempotente. Só vale para um ator que o `character` conhece (ator desconhecido: o código dele, nada é aberto). A ponte não decide QUANDO: quem guarda o `actor_id` chama.
func request_open_player_account(actor_id: int) -> Result:
	var gap: Result = _craft_gap("request_open_player_account")
	if not gap.ok:
		return gap
	return BridgePlayerEconomy.open_account(_character(), _economy(), actor_id)


## LW-105: o saldo (do `Ledger`), o peso, a capacidade e os bens do jogador, em CÓPIA (`BridgePlayerEconomyReplies.PlayerEconomyReply`). Ator desconhecido ou sem conta aberta: falha tratada.
func peek_player_economy(actor_id: int) -> BridgePlayerEconomyReplies.PlayerEconomyReply:
	var gap: Result = _craft_gap("peek_player_economy")
	if not gap.ok:
		return BridgePlayerEconomyReplies.PlayerEconomyReply.new(gap)
	return BridgePlayerEconomy.view(_character(), _economy(), actor_id)


## LW-105: a ordem de compra (`buy`) ou de venda (`sell`) do jogador num mercado (`BridgePlayerEconomyReplies.SIDE_BUY` e `SIDE_SELL`), atômica, pela `economy`. Só para um ator que o `character` conhece. A resposta traz o
## resultado, a quantidade e o total e SEMPRE a chave do texto (a de compra ou de venda, ou a da recusa pelo código). LW-105d: antes da economia a ponte só COORDENA a proximidade, perguntando ao `world` (`MarketReach`, dono da regra e do alcance) se a posição guardada do jogador está ao alcance do mercado; longe: `PLACE_TOO_FAR` (sem tradução) com a chave `economy.trade.too_far`, sem mudar nada.
func request_trade(actor_id: int, market_id: int, good_id: String, quantity: int, side: String) -> BridgePlayerEconomyReplies.PlayerTradeReply:
	var gap: Result = _craft_gap("request_trade")
	if not gap.ok:
		return BridgePlayerEconomyReplies.PlayerTradeReply.new(gap, 0, 0, side)
	return BridgePlayerEconomy.trade(_character(), _economy(), _places, actor_id, market_id, good_id, quantity, side)


## LW-107h: a cotação de uma ordem do jogador (SÓ LEITURA, SEM exigir alcance; `BridgePlayerEconomyReplies.TradeQuoteReply`), repasse fino do `EconomyModule.peek_quote`: a mesma conta de `request_trade` no mesmo instante, sem executar (não confere fundos nem peso). Só para um ator que o `character` conhece; a recusa, da ponte ou da economia, vai sem tradução e sem chave de texto. Serve só à aba Contratos (a aba Mercado segue sem cotação por quantidade).
func peek_trade_quote(actor_id: int, market_id: int, good_id: String, quantity: int, side: String) -> BridgePlayerEconomyReplies.TradeQuoteReply:
	var gap: Result = _craft_gap("peek_trade_quote")
	if not gap.ok:
		return BridgePlayerEconomyReplies.TradeQuoteReply.new(gap)
	return BridgePlayerEconomy.quote(_character(), _economy(), actor_id, market_id, good_id, quantity, side)


## LW-106b: o mercado ao alcance do jogador (SÓ LEITURA), pela posição GUARDADA no `character`. A ponte só delega: a regra e o alcance são do `world` (`MarketReach`); nenhum ao alcance: `PLACE_TOO_FAR` do `world`, sem tradução.
func peek_market_in_reach(actor_id: int) -> BridgePlayerEconomyReplies.MarketInReachReply:
	var gap: Result = _craft_gap("peek_market_in_reach")
	if not gap.ok:
		return BridgePlayerEconomyReplies.MarketInReachReply.new(gap)
	return BridgePlayerEconomy.market_in_reach(_character(), _economy(), _places, actor_id)


## LW-160d2: PARTE a coleta do jogador no nó do ponto `poi_id` (`BridgePlayerGatheringReplies.StartReply`, com a chave do texto). A ponte só coordena, na ordem do contrato (docs/modules/bridge.md, "Coleta"): ator personagem, nó do ponto, alcance (regra do `world`, pela posição GUARDADA), patamar da habilidade `gathering` e a economia; cada recusa volta como veio.
func request_start_gather(actor_id: int, poi_id: String) -> BridgePlayerGatheringReplies.StartReply:
	var gap: Result = _craft_gap("request_start_gather", true)
	if not gap.ok:
		return BridgePlayerGatheringReplies.StartReply.new(gap)
	return BridgePlayerGathering.start(_character(), _economy(), _interaction(), actor_id, poi_id)


## LW-160d2: TERMINA a coleta do jogador (`BridgePlayerGatheringReplies.FinishReply`): com atividade, confere de novo o alcance (longe: a recusa do `world` e a atividade continua) e entrega pela economia.
func request_finish_gather(actor_id: int) -> BridgePlayerGatheringReplies.FinishReply:
	var gap: Result = _craft_gap("request_finish_gather", true)
	if not gap.ok:
		return BridgePlayerGatheringReplies.FinishReply.new(gap)
	return BridgePlayerGathering.finish(_character(), _economy(), _interaction(), actor_id)


## LW-160d2: CANCELA a coleta do jogador, sem entregar nada (idempotente: sem atividade é sucesso sem efeito). Só para um ator que o `character` conhece.
func request_cancel_gather(actor_id: int) -> Result:
	var gap: Result = _craft_gap("request_cancel_gather")
	if not gap.ok:
		return gap
	return BridgePlayerGathering.cancel(_character(), _economy(), actor_id)


## LW-160d2: a coleta em andamento do jogador (SÓ LEITURA; `BridgePlayerGatheringReplies.GatherViewReply`, em cópia; `active` falso sem atividade).
func peek_gather(actor_id: int) -> BridgePlayerGatheringReplies.GatherViewReply:
	var gap: Result = _craft_gap("peek_gather")
	if not gap.ok:
		return BridgePlayerGatheringReplies.GatherViewReply.new(gap)
	return BridgePlayerGathering.view(_character(), _economy(), actor_id)


## LW-160e: a habilidade de coleta do jogador (SÓ LEITURA; `BridgePlayerGatheringReplies.GatherSkillReply`, em cópia: nível, pontos e patamar), para a interface mostrar a proficiência.
func peek_gather_skill(actor_id: int) -> BridgePlayerGatheringReplies.GatherSkillReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgePlayerGatheringReplies.GatherSkillReply.new(_missing_character("peek_gather_skill"))
	return BridgePlayerGathering.skill(character, actor_id)


## LW-160d2: os nós de recurso (SÓ LEITURA; `BridgePlayerGatheringReplies.GatherNodesReply`, por `node_id`), com o ponto e o estoque, para a interface mostrar o estoque perto do ponto.
func peek_gather_nodes() -> BridgePlayerGatheringReplies.GatherNodesReply:
	var economy: EconomyModule = _economy()
	if economy == null:
		return BridgePlayerGatheringReplies.GatherNodesReply.new(_missing_economy("peek_gather_nodes"))
	return BridgePlayerGathering.nodes(economy)


## LW-148 T5b2: as receitas do jogador (SÓ LEITURA; `BridgePlayerCraftingReplies.RecipesReply`, em cópias): receita, o que o jogador tem do bem (`held`), se conhece (`known`, `known_by`), a dica do que a destrava e a qualidade de hoje. A ponte só junta o `character` e a economia; a leitura que falha volta como veio.
func peek_recipes(actor_id: int) -> BridgePlayerCraftingReplies.RecipesReply:
	var gap: Result = _craft_gap("peek_recipes")
	if not gap.ok:
		return BridgePlayerCraftingReplies.RecipesReply.new(gap)
	return BridgePlayerCrafting.recipes(_character(), _economy(), actor_id)


## LW-148 T5b2: a sessão de fabricação em andamento do jogador (SÓ LEITURA; `BridgePlayerCraftingReplies.CraftViewReply`, em cópia; `active` falso sem sessão `craft`).
func peek_craft(actor_id: int) -> BridgePlayerCraftingReplies.CraftViewReply:
	var gap: Result = _craft_gap("peek_craft")
	if not gap.ok:
		return BridgePlayerCraftingReplies.CraftViewReply.new(gap)
	return BridgePlayerCrafting.view(_character(), _economy(), actor_id)


## LW-148 T5b2: PARTE a fabricação da receita `recipe_id` (`BridgePlayerCraftingReplies.StartCraftReply`, com a chave do texto). A ponte só coordena, na ordem do contrato (docs/modules/economy.md, 18.11): ator personagem, plano e receita conhecida (do `character`), alcance da oficina (regra do `world`, pela posição GUARDADA) e a economia; cada recusa volta como veio.
func request_start_craft(actor_id: int, recipe_id: String) -> BridgePlayerCraftingReplies.StartCraftReply:
	var gap: Result = _craft_gap("request_start_craft", true)
	if not gap.ok:
		return BridgePlayerCraftingReplies.StartCraftReply.new(gap, recipe_id)
	return BridgePlayerCrafting.start(_character(), _economy(), _interaction(), actor_id, recipe_id)


## LW-148 T5b2: TERMINA a fabricação do jogador (`BridgePlayerCraftingReplies.FinishCraftReply`): com sessão, confere de novo o alcance da oficina (longe: a recusa do `world` e a sessão continua, antes da economia) e conclui pela economia, que cria o item, destrói o material e repassa as falhas dela sem reescrever.
func request_finish_craft(actor_id: int) -> BridgePlayerCraftingReplies.FinishCraftReply:
	var gap: Result = _craft_gap("request_finish_craft", true)
	if not gap.ok:
		return BridgePlayerCraftingReplies.FinishCraftReply.new(gap)
	return BridgePlayerCrafting.finish(_character(), _economy(), _interaction(), actor_id)


## LW-148 T5b2: CANCELA a sessão de FABRICAÇÃO do jogador sem mover bem nenhum (idempotente: sem sessão, ou com uma coleta em curso, é sucesso sem efeito e a coleta continua). Só para um ator que o `character` conhece; a economia tem UM cancelar para as duas atividades e a ponte confere o tipo.
func request_cancel_craft(actor_id: int) -> Result:
	var gap: Result = _craft_gap("request_cancel_craft")
	if not gap.ok:
		return gap
	return BridgePlayerCrafting.cancel(_character(), _economy(), actor_id)


## LW-148 T6: a habilidade de forja do jogador (SÓ LEITURA; `BridgePlayerCraftingReplies.CraftSkillReply`, em cópia: nível, pontos e patamar), para a interface mostrar a proficiência (no molde de `peek_gather_skill`).
func peek_craft_skill(actor_id: int) -> BridgePlayerCraftingReplies.CraftSkillReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgePlayerCraftingReplies.CraftSkillReply.new(_missing_character("peek_craft_skill"))
	return BridgePlayerCrafting.skill(character, actor_id)


## LW-148 T6: as instâncias de item do jogador (SÓ LEITURA; `BridgePlayerItemsReplies.PlayerItemsReply`, em cópia e por `item_id`, com o peso total e a capacidade): TODAS as instâncias, forjadas ou não, para a mochila de equipamentos da oficina e, depois, a tela de venda do contrato 5.
func peek_player_items(actor_id: int) -> BridgePlayerItemsReplies.PlayerItemsReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgePlayerItemsReplies.PlayerItemsReply.new(_missing_character("peek_player_items"))
	return BridgePlayerItems.view(character, actor_id)


## LW-148b: o jogador EQUIPA a peça `item_id` (`BridgePlayerEquipmentReplies.EquipReply`: o `Result` do `character` SEM tradução, o slot e a peça que estava nele). A ponte só repassa; a regra (peça do ator, slot da definição, peça quebrada, troca) é do `character`.
func request_equip(actor_id: int, item_id: int) -> BridgePlayerEquipmentReplies.EquipReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgePlayerEquipmentReplies.EquipReply.new(_missing_character("request_equip"))
	return BridgePlayerEquipment.equip(character, actor_id, item_id)


## LW-148b: o jogador DESEQUIPA o slot `slot` (a peça volta à mochila; a mesma `EquipReply`). Repasse fino, como `request_equip`.
func request_unequip(actor_id: int, slot: String) -> BridgePlayerEquipmentReplies.EquipReply:
	var character: CharacterModule = _character()
	if character == null:
		return BridgePlayerEquipmentReplies.EquipReply.new(_missing_character("request_unequip"))
	return BridgePlayerEquipment.unequip(character, actor_id, slot)


## LW-148b: a tela de inventário (SÓ LEITURA; `BridgePlayerEquipmentReplies.InventoryViewReply`, em cópia): peças, bens, lista de slots, peso total e capacidade. Precisa do `character` e da economia (os bens são dela), como `peek_recipes`.
func peek_inventory_view(actor_id: int) -> BridgePlayerEquipmentReplies.InventoryViewReply:
	var gap: Result = _craft_gap("peek_inventory_view")
	if not gap.ok:
		return BridgePlayerEquipmentReplies.InventoryViewReply.new(gap)
	return BridgePlayerEquipment.overview(_character(), _economy(), actor_id)


## LW-107b: o quadro de contratos de entrega do jogador no mercado `market_id` (SÓ LEITURA, sem exigir alcance; `BridgePlayerContractsReplies.ContractBoardReply`, com `now` lido do relógio na mesma consulta). A ponte só delega: a regra e o contrato são da `economy` e a lista, de `BridgePlayerContracts`.
func peek_contract_board(actor_id: int, market_id: int) -> BridgePlayerContractsReplies.ContractBoardReply:
	var gap: Result = _craft_gap("peek_contract_board")
	if not gap.ok:
		return BridgePlayerContractsReplies.ContractBoardReply.new(gap)
	return BridgePlayerContracts.board(_character(), _economy(), _clock().total_minutes(), actor_id, market_id)


## LW-107b: o jogador aceita o contrato de entrega (`BridgePlayerContractsReplies.ContractActionReply`, com a chave do texto). A ponte só delega: os passos (ator, contrato, tipo, alcance do mercado pelo `world`, prazo) e a recusa com `BRIDGE_CONTRACT_EXPIRED` estão em `BridgePlayerContracts`; o comando é da `economy`.
func request_contract_accept(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	var gap: Result = _craft_gap("request_contract_accept")
	if not gap.ok:
		return BridgePlayerContractsReplies.ContractActionReply.new(gap, contract_id)
	return BridgePlayerContracts.accept(_character(), _economy(), _places, _clock().total_minutes(), actor_id, contract_id)


## LW-107b: o jogador entrega o contrato de entrega que aceitou, junto do mercado destino (`BridgePlayerContractsReplies.ContractActionReply`, com a chave do texto). A ponte só delega; os bens, a custódia e o `ContractCompleted` são da `economy`.
func request_contract_deliver(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	var gap: Result = _craft_gap("request_contract_deliver")
	if not gap.ok:
		return BridgePlayerContractsReplies.ContractActionReply.new(gap, contract_id)
	return BridgePlayerContracts.deliver(_character(), _economy(), _places, actor_id, contract_id)


## LW-107f3: o jogador abandona o contrato de entrega que aceitou, de QUALQUER lugar e antes do prazo (`BridgePlayerContractsReplies.ContractActionReply`, com a chave do texto). A ponte só delega; o estado `failed`, o `closed_reason`, a custódia e o `ContractFailed` são da `economy`.
func request_contract_abandon(actor_id: int, contract_id: int) -> BridgePlayerContractsReplies.ContractActionReply:
	var gap: Result = _craft_gap("request_contract_abandon")
	if not gap.ok:
		return BridgePlayerContractsReplies.ContractActionReply.new(gap, contract_id)
	return BridgePlayerContracts.abandon(_character(), _economy(), actor_id, contract_id)


## LW-148c C5-T4: VENDE uma peça do jogador ao mercado `market_id` (`BridgePlayerSalesReplies.SellItemReply`, com a chave do texto `sale.*`). A ponte só coordena, na ordem do contrato (docs/modules/bridge.md, "Venda de equipamento"): ator personagem, alcance do mercado (regra do `world`, pela posição GUARDADA, a mesma do comércio) e a economia, que confere, paga e tira a peça pela porta; cada recusa volta como veio.
func request_sell_item(actor_id: int, market_id: int, item_id: int) -> BridgePlayerSalesReplies.SellItemReply:
	var gap: Result = _craft_gap("request_sell_item")
	if not gap.ok:
		return BridgePlayerSalesReplies.SellItemReply.new(gap, item_id)
	return BridgePlayerSales.sell(_character(), _economy(), _places, actor_id, market_id, item_id)


## LW-148c C5-T4: as ofertas do mercado `market_id` pelas peças do jogador (SÓ LEITURA e em cópias, SEM exigir alcance; `BridgePlayerSalesReplies.SaleOffersReply`): uma linha por peça com o valor e o pago da cotação da economia, ou o motivo da recusa (equipada, mercado sem fundos...), e o saldo do mercado. A leitura que falha volta como veio, sem lista parcial.
func peek_sale_offers(actor_id: int, market_id: int) -> BridgePlayerSalesReplies.SaleOffersReply:
	var gap: Result = _craft_gap("peek_sale_offers")
	if not gap.ok:
		return BridgePlayerSalesReplies.SaleOffersReply.new(gap, market_id)
	return BridgePlayerSales.offers(_character(), _economy(), actor_id, market_id)


## LW-151 C-3a: SELECIONA o alvo de treino `target_def_id` para o ator (R1: selecionar não ataca). A ponte só confere que há `combat` e repassa (`BridgePlayerCombat`): a regra, o alcance e a posição (GUARDADA no `character`) são do módulo; o `Result` volta como veio, e a recusa não muda nada.
func request_select_target(actor_id: int, target_def_id: String) -> Result:
	var combat: CombatModule = _combat()
	if combat == null:
		return _missing_combat("request_select_target")
	return BridgePlayerCombat.select_target(combat, actor_id, target_def_id)


## LW-151 C-3a: SOLTA o alvo do ator (clique no vazio ou Esc; o golpe já iniciado segue). Só repasse, como `request_select_target`.
func request_clear_target(actor_id: int) -> Result:
	var combat: CombatModule = _combat()
	if combat == null:
		return _missing_combat("request_clear_target")
	return BridgePlayerCombat.clear_target(combat, actor_id)


## LW-151 C-3a: LIGA ou desliga o ataque automático do ator (ligar exige o alvo selecionado e de pé). Só repasse.
func request_set_auto_attack(actor_id: int, enabled: bool) -> Result:
	var combat: CombatModule = _combat()
	if combat == null:
		return _missing_combat("request_set_auto_attack")
	return BridgePlayerCombat.set_auto_attack(combat, actor_id, enabled)


## LW-151 C-3a: PEDE a habilidade `skill_id` no alvo selecionado. O `Result` é o do pedido (o golpe cai quando o host faz o encontro andar); dano, vida do alvo e relógio são da leitura da C-3b. Só repasse.
func request_use_skill_in_combat(actor_id: int, skill_id: String) -> Result:
	var combat: CombatModule = _combat()
	if combat == null:
		return _missing_combat("request_use_skill_in_combat")
	return BridgePlayerCombat.use_skill(combat, actor_id, skill_id)


## LW-151 C-3a: PEDE a ação especial da arma equipada do ator (a simulação escolhe o golpe; punhos recusam sem gastar). Só repasse.
func request_use_special(actor_id: int) -> Result:
	var combat: CombatModule = _combat()
	if combat == null:
		return _missing_combat("request_use_special")
	return BridgePlayerCombat.use_special(combat, actor_id)


## Intenções de NPC em S0 que a apresentação ainda não cumpriu (LW-070), em CÓPIAS, em ordem crescente de NPC, com o destino em metros e a
## altura do terreno. A ponte só repassa: quem decide o que é uma intenção é o `npc`. Sem terreno: BRIDGE_NO_TERRAIN; sem `npc`: BRIDGE_NO_NPC.
func peek_pending_npc_intents() -> BridgeReplies.NpcIntentsReply:
	if _terrain == null:
		return BridgeReplies.NpcIntentsReply.new(_missing_terrain("peek_pending_npc_intents"), [])
	if _npc == null:
		return BridgeReplies.NpcIntentsReply.new(_missing_npc("peek_pending_npc_intents"), [])
	var copies: Array[BridgeReplies.NpcIntentReply] = []
	for intent: NpcIntent in _npc.peek_pending_intents():
		var x_m: float = float(intent.destination_cm.x) / TerrainData.CM_PER_METER
		var z_m: float = float(intent.destination_cm.y) / TerrainData.CM_PER_METER
		var ground: TerrainData.HeightQuery = _terrain.peek_height(x_m, z_m)
		if not ground.result.ok:
			return BridgeReplies.NpcIntentsReply.new(ground.result, [])
		copies.append(BridgeReplies.NpcIntentReply.new(intent, Vector3(x_m, ground.height_m, z_m)))
	return BridgeReplies.NpcIntentsReply.new(Result.success(), copies)


## Repassa ao `npc` o resultado que a apresentação devolve de uma intenção (LW-070): o contador da ação que veio na intenção, o desfecho e a
## posição final do corpo em metros. A ponte não decide nada: sucesso, descarte de ação velha e falhas são do `npc` e os códigos dele passam.
func request_report_npc_result(npc_id: int, action_serial: int, outcome: BridgeReplies.NpcOutcome, final_position: Vector3) -> Result:
	if _npc == null:
		return _missing_npc("request_report_npc_result")
	var mapped: NpcActionResult.Outcome = NpcActionResult.Outcome.CANCELLED
	match outcome:
		BridgeReplies.NpcOutcome.ARRIVED:
			mapped = NpcActionResult.Outcome.ARRIVED
		BridgeReplies.NpcOutcome.DONE:
			mapped = NpcActionResult.Outcome.DONE
		BridgeReplies.NpcOutcome.BLOCKED:
			mapped = NpcActionResult.Outcome.BLOCKED
		BridgeReplies.NpcOutcome.CANCELLED:
			mapped = NpcActionResult.Outcome.CANCELLED
		_:
			return Result.failure(CODE_INVALID_OUTCOME, "SimBridge.request_report_npc_result: desfecho %d desconhecido; esperado ARRIVED, DONE, BLOCKED ou CANCELLED (BridgeReplies.NpcOutcome)." % outcome)
	return _npc.request_report_npc_result(NpcActionResult.new(npc_id, action_serial, mapped, final_position))


## Repassa ao `npc` as posições dos corpos em S0, em lote (NPC -> posição em metros; o corpo relata no máximo a cada 6 quadros de física
## [HIP]). Cada posição vale por si: as válidas valem mesmo se outra do lote for recusada, e a falha devolvida é a da primeira recusada.
func request_report_npc_positions(positions: Dictionary[int, Vector3]) -> Result:
	if _npc == null:
		return _missing_npc("request_report_npc_positions")
	return _npc.request_report_npc_positions(positions)


## Repassa ao `npc` se a apresentação tem corpos para os NPCs em S0 (LW-072a). Sem corpos o `npc` mantém todos em S1; o jogo nasce sem eles e a
## apresentação os liga. A ponte não decide nada: o Result do `npc` volta como está. Sem `npc`: BRIDGE_NO_NPC.
func request_set_bodies_available(available: bool) -> Result:
	if _npc == null:
		return _missing_npc("request_set_bodies_available")
	return _npc.request_set_bodies_available(available)


## Os corpos que a apresentação deve manter agora (LW-072a): os NPCs em S0, em CÓPIAS e em ordem crescente de NPC, com a posição em metros
## (x e z do LOD, y = altura do terreno). Lista vazia enquanto não há corpos ou ninguém está perto. A apresentação CONSULTA a cada quadro (sem
## sinal); quem decide quem está em S0 é o LOD do `npc`. Sem terreno: BRIDGE_NO_TERRAIN; sem `npc`: BRIDGE_NO_NPC.
## O NPC em VIAGEM não tem corpo: quem tem caravana na economia (`peek_caravan(id).found`, o mesmo critério do `npc` para "em trânsito") fica de fora, porque a posição lógica dele
## continua no mercado de partida até a chegada e um corpo ali seria um fantasma parado na praça (quem desenha a caravana é a LW-099). Só filtra esta CONSULTA: o LOD, a posição
## lógica e a economia do NPC não mudam, e na chegada o corpo volta pelo LOD. Sem economia (sem host, sem jogo ou jogo sem o módulo): a lista é o conjunto S0 inteiro, como antes.
func peek_npc_bodies() -> BridgeReplies.NpcBodiesReply:
	if _terrain == null:
		return BridgeReplies.NpcBodiesReply.new(_missing_terrain("peek_npc_bodies"), [])
	if _npc == null:
		return BridgeReplies.NpcBodiesReply.new(_missing_npc("peek_npc_bodies"), [])
	var economy: EconomyModule = _economy()
	var copies: Array[BridgeReplies.NpcBodyReply] = []
	for npc_id: int in _npc.lod.s0_ids():
		if economy != null and economy.peek_caravan(npc_id).found:
			continue
		var spot_m: Vector2 = Vector2(_npc.lod.position_of(npc_id)) / TerrainData.CM_PER_METER
		var ground: TerrainData.HeightQuery = _terrain.peek_height(spot_m.x, spot_m.y)
		if not ground.result.ok:
			return BridgeReplies.NpcBodiesReply.new(ground.result, [])
		copies.append(BridgeReplies.NpcBodyReply.new(npc_id, Vector3(spot_m.x, ground.height_m, spot_m.y)))
	return BridgeReplies.NpcBodiesReply.new(Result.success(), copies)


## Enfileira uma intenção. Recusa intenção nula e ator sem ID válido. Nada a consome ainda.
func submit_intent(intent: BridgeIntent) -> Result:
	if intent == null:
		return Result.failure(CODE_NULL_INTENT, "SimBridge.submit_intent: intenção nula; esperado um BridgeIntent.")
	if intent.actor_id <= IdGenerator.NO_ID:
		return Result.failure(CODE_INVALID_ACTOR, "SimBridge.submit_intent: actor_id %d inválido; esperado um ID maior que %d." % [intent.actor_id, IdGenerator.NO_ID])
	_pending_intents.append(intent)
	return Result.success()


## Entrega as intenções pendentes na ordem de chegada e esvazia a fila.
func take_pending_intents() -> Array[BridgeIntent]:
	var taken: Array[BridgeIntent] = _pending_intents
	_pending_intents = []
	return taken


func pending_intent_count() -> int:
	return _pending_intents.size()


static func _is_before(first: Place, second: Place) -> bool:
	return first.id < second.id



func _clock() -> SimClock:
	if _host == null or _host.runner == null:
		return null
	return _host.runner.world.context.clock


## Módulo do personagem do jogo atual, ou nulo (sem host, sem jogo ou jogo sem terreno).
func _character() -> CharacterModule:
	if _host == null or _host.runner == null:
		return null
	return _host.character


## Serviço de interação do jogo atual, ou nulo (sem host, sem jogo ou jogo sem terreno).
func _interaction() -> InteractionService:
	if _host == null or _host.runner == null:
		return null
	return _host.interaction


func _missing_interaction(caller: String) -> Result:
	if _host == null or _host.runner == null:
		return _missing_game(caller)
	return Result.failure(CODE_NO_INTERACTION, "SimBridge.%s: o jogo atual não tem pontos de interesse; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno, pontos))." % caller)


func _missing_character(caller: String) -> Result:
	if _host == null or _host.runner == null:
		return _missing_game(caller)
	return Result.failure(CODE_NO_CHARACTER, "SimBridge.%s: o jogo atual não tem o módulo do personagem; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno))." % caller)


func _missing_npc(caller: String) -> Result:
	return Result.failure(CODE_NO_NPC, "SimBridge.%s: a ponte foi criada sem o módulo `npc`; esperado SimBridge.new(host, terreno, locais, módulo npc)." % caller)


## Módulo da economia do jogo atual, ou nulo (sem host, sem jogo ou jogo sem terreno). Como `character` e `interaction`, vem do host a cada chamada.
func _economy() -> EconomyModule:
	if _host == null or _host.runner == null:
		return null
	return _host.economy


func _missing_economy(caller: String) -> Result:
	if _host == null or _host.runner == null:
		return _missing_game(caller)
	return Result.failure(CODE_NO_ECONOMY, "SimBridge.%s: o jogo atual não tem o módulo da economia; esperado um jogo iniciado com terreno (SimulationHost.start_new_game(seed, terreno, ...))." % caller)


## Módulo `combat` do jogo atual, ou nulo (sem host, sem jogo, jogo sem terreno ou sem os catálogos do personagem). Como os outros, vem do host a cada chamada.
func _combat() -> CombatModule:
	if _host == null or _host.runner == null:
		return null
	return _host.combat


func _missing_combat(caller: String) -> Result:
	if _host == null or _host.runner == null:
		return _missing_game(caller)
	return Result.failure(CODE_NO_COMBAT, "SimBridge.%s: o jogo atual não tem o módulo do combate; esperado um jogo iniciado com terreno e com os catálogos do personagem (SimulationHost.start_new_game(seed, terreno, ..., character_setup))." % caller)


## LW-148 T6: a recusa de quem FALTA para a fabricação, na ordem de sempre (personagem, economia e, com `with_interaction`, o serviço de interação), ou sucesso se está tudo: as cinco chamadas da fabricação a dividem em vez de repetir o preâmbulo (as mensagens são as de sempre).
func _craft_gap(caller: String, with_interaction: bool = false) -> Result:
	if _character() == null:
		return _missing_character(caller)
	if _economy() == null:
		return _missing_economy(caller)
	if with_interaction and _interaction() == null:
		return _missing_interaction(caller)
	return Result.success()


func _missing_game(caller: String) -> Result:
	return Result.failure(CODE_NO_GAME, "SimBridge.%s: sem jogo iniciado no SimulationHost; esperado um host com start_new_game já chamado." % caller)


func _missing_terrain(caller: String) -> Result:
	return Result.failure(CODE_NO_TERRAIN, "SimBridge.%s: terreno não carregado; esperado um TerrainData ao criar a ponte." % caller)



# ---------------------------------------------------------------------------------------------------- Inspeção de NPC (LW-082c)
# Consultas só de leitura para o painel de depuração (docs/modules/bridge.md, "Inspeção de NPC"; docs/modules/tools.md). A conta fica em `BridgeNpcInspect`;
# aqui só se confere a ponte sem `npc` ou sem jogo e se delega. Cada resposta traz cópias e nenhuma exige terreno.

## A lista de todos os NPCs, inclusive os mortos e os sem corpo, em ordem crescente de id. Sem `npc`: BRIDGE_NO_NPC.
func peek_npc_roster() -> BridgeInspectReplies.NpcRosterReply:
	if _npc == null:
		return BridgeInspectReplies.NpcRosterReply.new(_missing_npc("peek_npc_roster"))
	return BridgeNpcInspect.roster(_npc)


## O detalhe de um NPC (necessidades, ação, ofício, nível S0 ou S1 e a ação da rotina agora). Sem `npc`: BRIDGE_NO_NPC; sem jogo: BRIDGE_NO_GAME (a hora
## vem do relógio da simulação); NPC inexistente: NPC_UNKNOWN, do `npc`.
func peek_npc_detail(npc_id: int) -> BridgeInspectReplies.NpcDetailReply:
	if _npc == null:
		return BridgeInspectReplies.NpcDetailReply.new(_missing_npc("peek_npc_detail"))
	var clock: SimClock = _clock()
	if clock == null:
		return BridgeInspectReplies.NpcDetailReply.new(_missing_game("peek_npc_detail"))
	return BridgeNpcInspect.detail(_npc, npc_id, clock.hour_of_day())


## Os contadores globais: hora, NPCs por camada e nível, vivos e mortos, Intents pendentes e os problemas do `validate()` do mundo. Sem `npc`:
## BRIDGE_NO_NPC; sem jogo: BRIDGE_NO_GAME. [LIM] o custo do `validate()` do mundo inteiro não foi medido.
func peek_simulation_summary() -> BridgeInspectReplies.SimSummaryReply:
	if _npc == null:
		return BridgeInspectReplies.SimSummaryReply.new(_missing_npc("peek_simulation_summary"))
	var time: BridgeReplies.TimeSnapshot = peek_time()
	if not time.result.ok:
		return BridgeInspectReplies.SimSummaryReply.new(time.result)
	return BridgeNpcInspect.summary(_npc, time, _host.runner.world.validate())


## O rastro de decisão do NPC MARCADO (cópias, do mais antigo ao mais novo). NPC não marcado: NPC_NOT_TRACED, do `npc`, que o painel lê como "sem marca";
## inexistente: NPC_UNKNOWN. Sem `npc`: BRIDGE_NO_NPC.
func peek_npc_trace(npc_id: int) -> BridgeInspectReplies.NpcTraceReply:
	if _npc == null:
		return BridgeInspectReplies.NpcTraceReply.new(_missing_npc("peek_npc_trace"))
	return BridgeNpcInspect.trace(_npc, npc_id)


## As memórias e os traços permanentes do NPC (cópias; só o notável T2 tem registros). Sem `npc`: BRIDGE_NO_NPC; inexistente: NPC_UNKNOWN.
func peek_npc_memories(npc_id: int) -> BridgeInspectReplies.NpcMemoriesReply:
	if _npc == null:
		return BridgeInspectReplies.NpcMemoriesReply.new(_missing_npc("peek_npc_memories"))
	return BridgeNpcInspect.memories(_npc, npc_id)


## As relações do NPC (cópias, em ordem crescente do id da outra pessoa). Sem `npc`: BRIDGE_NO_NPC; inexistente: NPC_UNKNOWN.
func peek_npc_relations(npc_id: int) -> BridgeInspectReplies.NpcRelationsReply:
	if _npc == null:
		return BridgeInspectReplies.NpcRelationsReply.new(_missing_npc("peek_npc_relations"))
	return BridgeNpcInspect.relations(_npc, npc_id)


## COMANDO DE DEPURAÇÃO, a ÚNICA escrita da inspeção (decisão de Arthur, 09/11/2026): marca ou desmarca o NPC para o rastro de decisão. Repassa a
## `request_set_traced` do `npc` e devolve o `Result` dele como está: NPC_DEV_ONLY fora de build de desenvolvimento (e nada muda), NPC_UNKNOWN para NPC
## inexistente. Só mexe no sinalizador volátil de depuração: não é salvo e não entra no `state_hash`. Sem `npc`: BRIDGE_NO_NPC.
func request_set_npc_traced(npc_id: int, is_traced: bool) -> Result:
	if _npc == null:
		return _missing_npc("request_set_npc_traced")
	return _npc.request_set_traced(npc_id, is_traced)


# ---------------------------------------------------------------------------------------------------- Inspeção da economia (LW-108b)
# Consultas só de leitura para o painel econômico de depuração (docs/modules/bridge.md, "Inspeção da economia"; docs/modules/tools.md, "Painel econômico"). A conta fica em
# `BridgeEconomyInspect`; aqui só se confere a ponte sem jogo ou sem economia e se delega. Cada resposta traz cópias e nenhuma exige terreno nem `npc`. Nenhuma escrita.

## O dinheiro (em circulação, criado e destruído), os bens que já tiveram movimento, o livro-razão por motivo, a conferência de cada um e os problemas do `validate()` da economia.
## Sem jogo: BRIDGE_NO_GAME; sem economia: BRIDGE_NO_ECONOMY. [LIM] o custo do `validate()` da economia inteira é medido na LW-108b (relatório).
func peek_economy_overview() -> BridgeEconomyReplies.EconomyOverviewReply:
	var economy: EconomyModule = _economy()
	if economy == null:
		return BridgeEconomyReplies.EconomyOverviewReply.new(_missing_economy("peek_economy_overview"))
	return BridgeEconomyInspect.overview(economy)


## Os mercados (um por assentamento que tem), em ordem crescente de `market_id`: dinheiro da conta e, de cada bem, estoque, alvo, preço, compra, venda e escassez.
## Os assentamentos vêm dos locais que a ponte guarda. Sem jogo: BRIDGE_NO_GAME; sem economia: BRIDGE_NO_ECONOMY.
func peek_economy_markets() -> BridgeEconomyReplies.EconomyMarketsReply:
	var economy: EconomyModule = _economy()
	if economy == null:
		return BridgeEconomyReplies.EconomyMarketsReply.new(_missing_economy("peek_economy_markets"))
	return BridgeEconomyInspect.markets(economy, BridgeEconomyInspect.settlement_ids_of(_places))


## Os locais de produção, em ordem crescente de `site_id`: receita, ofício, equipe, se rodam e o motivo da parada. Sem jogo: BRIDGE_NO_GAME; sem economia: BRIDGE_NO_ECONOMY.
func peek_economy_sites() -> BridgeEconomyReplies.EconomySitesReply:
	var economy: EconomyModule = _economy()
	if economy == null:
		return BridgeEconomyReplies.EconomySitesReply.new(_missing_economy("peek_economy_sites"))
	return BridgeEconomyInspect.sites(economy, BridgeEconomyInspect.settlement_ids_of(_places))


# ---------------------------------------------------------------------------------------------------- Viagem visível (LW-099b1)
# Consulta só de leitura das caravanas, para a apresentação desenhar o comerciante em viagem (contrato da LW-099, seção 6, PROPOSTO no PR #158: docs/economia/contrato-lw-099-viagem-visivel.md). A conta fica em `BridgeCaravans`; aqui só se confere a ponte sem jogo ou sem economia e se delega. Nenhuma escrita, nenhum `request_*`, nenhum evento.

## As caravanas a desenhar agora (todas as da economia: andando, paradas no meio do trecho e paradas num povoado), em CÓPIAS e em ordem crescente de `trader_id`, cada uma com a fração `u` do trecho já pronta (a fração de passo do relógio dentro dela, só para quem anda) e a faixa de carga. A apresentação CONSULTA a cada quadro (sem sinal);
## o ponto no mundo, a altura e o alcance são dela. Não exige terreno nem `npc`. Sem jogo: BRIDGE_NO_GAME; sem economia: BRIDGE_NO_ECONOMY.
func peek_caravan_bodies() -> BridgeReplies.CaravanBodiesReply:
	var economy: EconomyModule = _economy()
	if economy == null:
		return BridgeReplies.CaravanBodiesReply.new(_missing_economy("peek_caravan_bodies"), [])
	return BridgeCaravans.bodies(economy, _clock().step_fraction())
