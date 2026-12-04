class_name GatherViewModel
extends RefCounted
## Os DADOS da interface da coleta do jogador (LW-160e; contrato em docs/modules/presentation.md). Sem nó e sem texto: só números e ids, que a `GatherView` troca por frases e desenha. `refresh` lê a ponte (`peek_gather`,
## `peek_player_economy` e `peek_gather_nodes`) e COPIA o que precisa: nenhuma resposta da ponte é guardada. Só lê: não escreve nada e não tem regra de jogo (o progresso é conta de EXIBIÇÃO sobre o que a simulação
## decidiu: minuto da partida, do fim e quanto falta). Falhou? O modelo fica VAZIO e inválido: um número da leitura anterior nunca aparece como se fosse atual. Quem decide QUANDO atualizar é a tela; o modelo não tem
## relógio. As linhas da mochila são uma visualização TEMPORÁRIA (a interface de inventário é a LW-148b). A habilidade de coleta (`peek_gather_skill`: patamar, nível e pontos) é uma leitura OPCIONAL: se ela falha o modelo
## segue válido, só sem a linha da proficiência (`has_skill` falso, sem número velho).

## A chave do texto "nada mais para coletar" (da LW-160d2): vale também para um `finish` que deu certo mas entregou 0.
const KEY_NODE_EMPTY: String = "gather.node_empty"
const PERCENT_FULL: int = 100


## Uma linha da mochila: um bem e quanto o jogador tem dele.
class PackLine:
	extends RefCounted

	var good_id: String
	var quantity: int

	func _init(line_good_id: String, line_quantity: int) -> void:
		good_id = line_good_id
		quantity = line_quantity


## Um nó de recurso do mundo (cópia de `GatherNodeEntry`): o ponto dele, o bem e o estoque agora e o cheio.
class NodeRow:
	extends RefCounted

	var node_id: String
	var poi_id: String
	var good_id: String
	var stock: int
	var max_stock: int

	func _init(row_node_id: String, row_poi_id: String, row_good_id: String, row_stock: int, row_max_stock: int) -> void:
		node_id = row_node_id
		poi_id = row_poi_id
		good_id = row_good_id
		stock = row_stock
		max_stock = row_max_stock


var _is_valid: bool = false
var _is_active: bool = false
var _node_id: String = ""
var _good_id: String = ""
var _started_minute: int = 0
var _remaining_minutes: int = 0
var _quantity: int = 0
var _progress: float = 0.0
var _percent: int = 0
var _ends_minute: int = 0
var _has_skill: bool = false
var _skill_level: int = 0
var _skill_points: int = 0
var _skill_tier: String = ""
var _weight: int = 0
var _capacity: int = 0
var _pack: Array[PackLine] = []
var _nodes: Array[NodeRow] = []


## A chave do texto de um `request_finish_gather`: a da resposta, trocada por `KEY_NODE_EMPTY` quando deu certo mas nada foi entregue (`quantity` 0: o nó já estava vazio).
static func finish_key(reply: BridgePlayerGatheringReplies.FinishReply) -> String:
	return KEY_NODE_EMPTY if reply.result.ok and reply.quantity <= 0 else reply.text_key


## Refaz o modelo inteiro (nunca soma à leitura anterior) para o jogador `actor_id`. Devolve falso, com o modelo vazio, se a ponte é nula ou se qualquer das três consultas falha (sem jogo, sem economia, ator que não é o jogador ou
## sem conta). A mochila vem por `good_id` crescente; os nós, como a ponte os entrega (por `node_id` crescente).
func refresh(bridge: SimBridge, actor_id: int) -> bool:
	_clear()
	if bridge == null:
		return false
	var gather: BridgePlayerGatheringReplies.GatherViewReply = bridge.peek_gather(actor_id)
	var player: BridgePlayerEconomyReplies.PlayerEconomyReply = bridge.peek_player_economy(actor_id)
	var node_list: BridgePlayerGatheringReplies.GatherNodesReply = bridge.peek_gather_nodes()
	if not gather.result.ok or not player.result.ok or not node_list.result.ok:
		return false
	var skill: BridgePlayerGatheringReplies.GatherSkillReply = bridge.peek_gather_skill(actor_id)
	if skill.result.ok:
		_has_skill = true
		_skill_level = skill.level
		_skill_points = skill.points
		_skill_tier = skill.tier
	if gather.active:
		_is_active = true
		_ends_minute = gather.ends_minute
		_node_id = gather.node_id
		_good_id = gather.good_id
		_started_minute = gather.started_minute
		_remaining_minutes = maxi(gather.remaining_minutes, 0)
		_quantity = gather.quantity
		_set_progress(gather.ends_minute - gather.started_minute)
	for held: Dictionary in player.goods:
		_pack.append(PackLine.new(str(held["good_id"]), int(held["quantity"])))
	_pack.sort_custom(_line_before)
	_weight = player.carried_weight
	_capacity = player.capacity
	for entry: BridgePlayerGatheringReplies.GatherNodeEntry in node_list.nodes:
		_nodes.append(NodeRow.new(entry.node_id, entry.poi_id, entry.good_id, entry.stock, entry.max_stock))
	_is_valid = true
	return true


## Verdadeiro só depois de um `refresh` que deu certo (e até o próximo `refresh`); a tela se esconde quando é falso.
func is_valid() -> bool:
	return _is_valid


## Há uma coleta em andamento (ou já pronta, esperando a entrega).
func is_active() -> bool:
	return _is_active


## A coleta está pronta para entregar: ativa e sem minutos por esperar.
func is_done() -> bool:
	return _is_active and _remaining_minutes <= 0


## O nó e o bem em coleta ("" sem coleta).
func node_id() -> String:
	return _node_id


func good_id() -> String:
	return _good_id


## O minuto de simulação em que a coleta partiu: a identidade dela (duas coletas seguidas não partem no mesmo minuto).
func started_minute() -> int:
	return _started_minute


func remaining_minutes() -> int:
	return _remaining_minutes


## Quanto a coleta vai render (o que a economia calculou na partida; só para mostrar).
func quantity() -> int:
	return _quantity


## O minuto de simulação em que a coleta termina (0 sem coleta).
func ends_minute() -> int:
	return _ends_minute


## A habilidade de coleta do jogador (LW-160e): se a leitura deu certo e, então, o nível, os pontos e o id do patamar (`apprentice`, `professional` ou `master`; "" sem a leitura).
func has_skill() -> bool:
	return _has_skill


func skill_level() -> int:
	return _skill_level


func skill_points() -> int:
	return _skill_points


func skill_tier() -> String:
	return _skill_tier


## O quanto já andou, de 0.0 a 1.0 (1.0 quando não falta nenhum minuto; 0.0 sem coleta), e o mesmo em porcentagem inteira (para o texto; conta de inteiros, sem arredondar para cima).
func progress() -> float:
	return _progress


func percent() -> int:
	return _percent


## O peso que o jogador carrega e a capacidade dele.
func weight() -> int:
	return _weight


func capacity() -> int:
	return _capacity


## A mochila, por `good_id` crescente, numa CÓPIA da lista (a tela não mexe na do modelo); vazia se o modelo é inválido ou a mochila não tem nada.
func pack() -> Array[PackLine]:
	return _pack.duplicate()


## Os nós de recurso do mundo, numa CÓPIA da lista, e o do ponto `poi_id` (nulo se o ponto não tem nó).
func nodes() -> Array[NodeRow]:
	return _nodes.duplicate()


func node_at_point(poi_id: String) -> NodeRow:
	for row: NodeRow in _nodes:
		if row.poi_id == poi_id:
			return row
	return null


func _set_progress(span_minutes: int) -> void:
	if _remaining_minutes <= 0:
		_progress = 1.0
		_percent = PERCENT_FULL
	elif span_minutes > 0:
		var elapsed: int = clampi(span_minutes - _remaining_minutes, 0, span_minutes)
		_progress = float(elapsed) / float(span_minutes)
		_percent = floori(float(elapsed * PERCENT_FULL) / float(span_minutes))


func _clear() -> void:
	_is_valid = false
	_is_active = false
	_node_id = ""
	_good_id = ""
	_started_minute = 0
	_remaining_minutes = 0
	_quantity = 0
	_progress = 0.0
	_percent = 0
	_ends_minute = 0
	_has_skill = false
	_skill_level = 0
	_skill_points = 0
	_skill_tier = ""
	_weight = 0
	_capacity = 0
	_pack.clear()
	_nodes.clear()


static func _line_before(first: PackLine, second: PackLine) -> bool:
	return first.good_id < second.good_id
