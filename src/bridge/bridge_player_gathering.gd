class_name BridgePlayerGathering
extends RefCounted
## O repasse da COLETA do JOGADOR na ponte (LW-160d2; contrato em docs/modules/bridge.md, "Coleta" (B4), e docs/modules/economy.md, 18.10, "Alcance e tempo" e "Consultas novas"). O `SimBridge` só delega para cá. Sem estado e sem regra de jogo: a economia NÃO sabe onde as pessoas estão (18.2),
## então quem junta as peças é a ponte: (1) o ator é um personagem GUARDADO no `character`, e dele vem a posição, nunca da apresentação; (2) o alcance é REGRA do `world` (`InteractionService.peek_within_reach`, a mesma do `request_interact`): a ponte só pergunta, sem constante de alcance nem conta de distância;
## (3) o patamar vem da habilidade `gathering` do `character` e vai à economia como `tier_id`; (4) a ponte CANCELA a atividade quando o jogador sai do alcance. Quem confere ferramenta, estoque, capacidade de peso e a ordem dos erros é a economia. A interface (LW-160e) chama só a ponte.
## Quem confere a ponte sem jogo ou sem `character`, `economy` ou `interaction` é o `SimBridge`, antes de chamar.

## O id da habilidade da coleta (`data/character/skills.json`). A ponte não cita o `app`, então o valor se repete aqui; `tests/unit/test_bridge_player_gathering.gd` confere que é o mesmo do `GatherSkillAdapter.SKILL_ID`.
const SKILL_ID: String = "gathering"
## O tipo da atividade da coleta em `peek_activity` (`ActivityBook.ACTIVITY_GATHER`). A ponte não cita o interior da economia, então o valor se repete aqui; `tests/unit/test_bridge_player_crafting.gd` confere que é o mesmo. Uma sessão de OUTRO tipo (a fabricação) não é coleta para a vista.
const ACTIVITY_KIND: String = "gather"
## Nenhum nó de recurso está no ponto pedido (código da ponte; o ponto de cada nó vem de `resource_nodes.json`).
const CODE_NO_NODE_AT_POINT: String = "BRIDGE_NO_NODE_AT_POINT"


## PARTE a coleta do ator no nó do ponto `poi_id`, na ORDEM do contrato: (1) o ator é um personagem do `character` (senão, o código dele); (2) o nó do ponto, em `peek_resource_nodes` (nenhum: `BRIDGE_NO_NODE_AT_POINT`); (3) o alcance, perguntado ao `world` com a posição GUARDADA: a recusa
## (`INTERACTION_TOO_FAR` e as outras) volta SEM tradução e ANTES de qualquer erro da economia (longe vence mochila vazia e falta de ferramenta); (4) o patamar, lido da habilidade `gathering` (`peek_skill`; a falha dele volta como está, sem "patamar padrão"); (5) `EconomyModule.request_start_gather`.
## Toda recusa não muda nada. A resposta traz sempre a chave do texto.
static func start(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int, poi_id: String) -> BridgePlayerGatheringReplies.StartReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerGatheringReplies.StartReply.new(known.result)
	var listed: ResourceNodeReplies.ResourceNodesQuery = economy.peek_resource_nodes()
	if not listed.result.ok:
		return BridgePlayerGatheringReplies.StartReply.new(listed.result)
	var node: ResourceNodeReplies.ResourceNodeQuery = _node_at(listed.rows, poi_id)
	if node == null:
		return BridgePlayerGatheringReplies.StartReply.new(_no_node_at(poi_id, listed.rows))
	var reach: Result = interaction.peek_within_reach(known.position, poi_id)
	if not reach.ok:
		return BridgePlayerGatheringReplies.StartReply.new(reach)
	var known_skill: SkillQuery = character.peek_skill(actor_id, SKILL_ID)
	if not known_skill.result.ok:
		return BridgePlayerGatheringReplies.StartReply.new(known_skill.result)
	# O peso das peças vai à economia (ela não as conhece), que aplica o limite de carga.
	var started: ActivityReplies.ActivityResult = economy.request_start_gather(actor_id, node.node_id, known_skill.tier, BridgePlayerEconomy.piece_weight(character, actor_id))
	return BridgePlayerGatheringReplies.StartReply.new(started.result, node.node_id, started.ends_minute)


## TERMINA a coleta do ator. (1) O ator é um personagem do `character`. (2) SEM atividade: repasse direto de `EconomyModule.request_finish_gather` (que devolve `ECON_NO_ACTIVITY`). (3) COM atividade: o nó dela (`target_id`) dá o ponto, e o alcance é conferido como no `start`
## (a recusa do `world` volta sem tradução e a atividade CONTINUA); então `request_finish_gather`, que entrega e encerra. A economia confere o resto (fim do tempo, peso).
static func finish(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int) -> BridgePlayerGatheringReplies.FinishReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerGatheringReplies.FinishReply.new(known.result)
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if activity.active:
		var node: ResourceNodeReplies.ResourceNodeQuery = economy.peek_resource_node(activity.target_id)
		if node.result.ok:
			var reach: Result = interaction.peek_within_reach(known.position, node.poi_id)
			if not reach.ok:
				return BridgePlayerGatheringReplies.FinishReply.new(reach)
	var done: ActivityReplies.GatherResult = economy.request_finish_gather(actor_id, BridgePlayerEconomy.piece_weight(character, actor_id))
	return BridgePlayerGatheringReplies.FinishReply.new(done.result, done.quantity, done.good_id, done.delivered_now)


## CANCELA a coleta do ator; as unidades já cumpridas ficam e não há parte (18.10; a resposta da economia diz quanto ainda entrou): o ator é um personagem do `character` (senão, o código dele) e UMA leitura da atividade (`peek_activity`; a falha dela volta como veio). Só com uma COLETA em curso há cancelamento:
## sem atividade, ou com uma FABRICAÇÃO em curso, é sucesso SEM efeito e a fabricação continua (quem a cancela é `request_cancel_craft`).
static func cancel(character: CharacterModule, economy: EconomyModule, actor_id: int) -> Result:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return known.result
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.result.ok:
		return activity.result
	if not activity.active or activity.kind != ACTIVITY_KIND:
		return Result.success()
	return economy.request_cancel_activity(actor_id, BridgePlayerEconomy.piece_weight(character, actor_id))


## Cancela a coleta do ator se o ponto do nó dela NÃO está ao alcance da posição GUARDADA no `character` (nunca a da apresentação); devolve verdadeiro se cancelou. O `SimBridge` chama a cada relato de posição aceito, então é BARATA: sem atividade, uma só pergunta à
## economia (`peek_activity`) e sai, sem consultar nó, sem `world` e sem comando. Atividade cujo nó ou ator não se acha: nada a medir, nada muda (quem recusa depois é o `finish`).
static func cancel_if_out_of_reach(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int) -> bool:
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.active:
		return false
	var known: CharacterQuery = character.peek_character(actor_id)
	var node: ResourceNodeReplies.ResourceNodeQuery = economy.peek_resource_node(activity.target_id)
	if not known.result.ok or not node.result.ok:
		return false
	if interaction.peek_within_reach(known.position, node.poi_id).ok:
		return false
	return economy.request_cancel_activity(actor_id, BridgePlayerEconomy.piece_weight(character, actor_id)).ok


## A coleta em andamento do ator, SÓ LEITURA e em cópia: o que `peek_activity` e `peek_resource_node` dão, sem conta nova de jogo. Ator desconhecido: o código do `character`. Sem atividade, ou com uma sessão de OUTRO tipo (a fabricação não é coleta): `active` falso e os outros campos nos valores iniciais, sem erro.
static func view(character: CharacterModule, economy: EconomyModule, actor_id: int) -> BridgePlayerGatheringReplies.GatherViewReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerGatheringReplies.GatherViewReply.new(known.result)
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.result.ok or not activity.active or activity.kind != ACTIVITY_KIND:
		return BridgePlayerGatheringReplies.GatherViewReply.new(activity.result)
	var node: ResourceNodeReplies.ResourceNodeQuery = economy.peek_resource_node(activity.target_id)
	if not node.result.ok:
		return BridgePlayerGatheringReplies.GatherViewReply.new(node.result)
	# A economia guarda o que FALTA; o total (`quantity`) soma o que já entrou na mochila (`done_quantity`, 18.10).
	var delivered: int = economy.peek_gather_delivered(actor_id)
	var reply: BridgePlayerGatheringReplies.GatherViewReply = BridgePlayerGatheringReplies.GatherViewReply.new(Result.success(), true, activity.target_id, node.poi_id, node.good_id, activity.started_minute, activity.ends_minute, activity.remaining_minutes, activity.quantity + delivered)
	reply.done_quantity = delivered
	return reply


## A habilidade de coleta (`gathering`) do ator, SÓ LEITURA e em cópia (LW-160e): o que `peek_skill` do `character` dá (nível, pontos e o id do patamar), sem conta nova de jogo. Ator desconhecido ou habilidade ausente: a falha do `character`.
static func skill(character: CharacterModule, actor_id: int) -> BridgePlayerGatheringReplies.GatherSkillReply:
	var query: SkillQuery = character.peek_skill(actor_id, SKILL_ID)
	if not query.result.ok:
		return BridgePlayerGatheringReplies.GatherSkillReply.new(query.result)
	return BridgePlayerGatheringReplies.GatherSkillReply.new(Result.success(), query.level, query.points, query.tier)


## Os nós de recurso, SÓ LEITURA: uma linha por nó (`node_id`, `poi_id`, `good_id`, `stock`, `max_stock`, `opened` e o requisito de ferramenta: `tool_kind`, `min_tool_level`, `tool_good_id`), na ordem em que a economia entrega (por `node_id` crescente), para a interface mostrar o estoque perto do ponto.
static func nodes(economy: EconomyModule) -> BridgePlayerGatheringReplies.GatherNodesReply:
	var listed: ResourceNodeReplies.ResourceNodesQuery = economy.peek_resource_nodes()
	if not listed.result.ok:
		return BridgePlayerGatheringReplies.GatherNodesReply.new(listed.result)
	var entries: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	for row: ResourceNodeReplies.ResourceNodeQuery in listed.rows:
		entries.append(BridgePlayerGatheringReplies.GatherNodeEntry.new(row.node_id, row.poi_id, row.good_id, row.stock, row.max_stock, row.opened, row.tool_kind, row.min_tool_level, row.tool_good_id))
	return BridgePlayerGatheringReplies.GatherNodesReply.new(listed.result, entries)


## O nó cujo ponto é `poi_id`, ou nulo se nenhum.
static func _node_at(rows: Array[ResourceNodeReplies.ResourceNodeQuery], poi_id: String) -> ResourceNodeReplies.ResourceNodeQuery:
	for row: ResourceNodeReplies.ResourceNodeQuery in rows:
		if row.poi_id == poi_id:
			return row
	return null


static func _no_node_at(poi_id: String, rows: Array[ResourceNodeReplies.ResourceNodeQuery]) -> Result:
	var known_points: PackedStringArray = PackedStringArray()
	for row: ResourceNodeReplies.ResourceNodeQuery in rows:
		known_points.append(row.poi_id)
	return Result.failure(CODE_NO_NODE_AT_POINT, "BridgePlayerGathering.start: não há nó de recurso no ponto '%s'; esperado o ponto de um dos %d nós (%s)." % [poi_id, rows.size(), ", ".join(known_points)])
