class_name GatherPointerView
extends VBoxContainer
## A seta da coleta no HUD (achar a coleta; só apresentação): uma linha por tipo de coleta (o bem que o nó dá), com a seta para o ponto mais perto, a figura, o nome e a distância. SEMPRE visível: não há sistema de descoberta. Fica na coluna da ESQUERDA, logo abaixo do texto do HUD (`StatusLabel`): o canto de cima à direita é do painel da coleta (`GatherView`) e o centro de cima, da oficina e dos avisos. Lê a ponte (`peek_points_of_interest` uma vez; `peek_gather_nodes` a cada `CHOICE_INTERVAL_S`), a posição do jogador e a câmera; nenhuma regra de jogo mora aqui e todo texto vem de chaves de data/text/pt_br.json (UiText). A escolha do ponto e as contas são do `GatherPointerModel`; cada linha, da `GatherPointerRow`.

const KEY_GOOD_NAME: String = "good.%s.name"
const KEY_NAME_EMPTY: String = "ui.pointer.name_empty"
const KEY_DISTANCE: String = "ui.pointer.distance"
const KEY_HERE: String = "ui.pointer.here"
## De quanto em quanto tempo o ponto mais perto e o estoque são relidos; o giro da seta e a distância andam a cada quadro.
const CHOICE_INTERVAL_S: float = 0.5
## A coluna da esquerda: a mesma margem do texto do HUD (`StatusLabel`, em x = 16) e o topo logo abaixo das três linhas dele (o teste confere que não se tocam).
const MARGIN_LEFT_PX: float = 16.0
const TOP_PX: float = 112.0
const GAP_PX: int = 4
## O começo do nome de cada linha (termina no id do bem).
const ROW_NAME_PREFIX: String = "PointerRow_"

var _bridge: SimBridge
var _texts: UiText
var _player: Node3D
var _camera: Camera3D
var _points: Array[BridgeReplies.PointReply] = []
var _rows: Array[GatherPointerRow] = []
var _since_choice_s: float = 0.0
var _is_blocked: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP_PX)
	offset_left = MARGIN_LEFT_PX
	offset_top = TOP_PX
	visible = false


## O Godot liga o `_process` sozinho ao entrar na cena: aqui ele só anda com a ponte ligada e sem bloqueio (antes do `setup`, ou depois de um `setup` que falhou, não há o que fazer e a tela não roda à toa).
func _ready() -> void:
	set_process(_bridge != null and not _is_blocked)


## Liga a seta à ponte, aos textos, ao jogador (só a posição) e à câmera (só para onde olha). Lê os pontos UMA vez e já escolhe os alvos. Peça nula ou ponte que falha: push_error e nada aparece (devolve falso).
func setup(bridge: SimBridge, texts: UiText, player: Node3D, camera: Camera3D) -> bool:
	if bridge == null or texts == null or player == null or camera == null:
		push_error("GatherPointerView.setup: ponte, textos, jogador ou câmera nulo; esperado todos.")
		return false
	var reply: BridgeReplies.PointsReply = bridge.peek_points_of_interest()
	if not reply.result.ok:
		push_error("GatherPointerView.setup: pontos de interesse indisponíveis (%s): %s" % [reply.result.code, reply.result.message])
		return false
	_bridge = bridge
	_texts = texts
	_player = player
	_camera = camera
	_points = reply.points
	set_process(not _is_blocked)
	refresh()
	return true


## Bloqueia ou libera a seta; a cena a bloqueia enquanto uma tela cheia (mercado, oficina, mochila) está aberta. Bloqueada, some e não gasta quadro; liberada, relê tudo na hora.
func set_blocked(blocked: bool) -> void:
	_is_blocked = blocked
	if _bridge != null:
		set_process(not blocked)
		if not blocked:
			refresh()
	_refresh_visibility()


func is_blocked() -> bool:
	return _is_blocked


func row_count() -> int:
	return _rows.size()


## A linha do bem, ou nulo se o bem não tem linha.
func row_of(good_id: String) -> GatherPointerRow:
	for row: GatherPointerRow in _rows:
		if row.target != null and row.target.good_id == good_id:
			return row
	return null


## Relê os nós de recurso da ponte (o estoque muda) e escolhe de novo o ponto mais perto de cada bem.
func refresh() -> void:
	_since_choice_s = 0.0
	if _bridge == null:
		return
	var reply: BridgePlayerGatheringReplies.GatherNodesReply = _bridge.peek_gather_nodes()
	var none: Array[BridgePlayerGatheringReplies.GatherNodeEntry] = []
	show_nodes(reply.nodes if reply.result.ok else none)


## Mostra as linhas para estes nós (o que `refresh` faz com a resposta da ponte): uma por bem, refeitas só quando o conjunto de bens muda.
func show_nodes(nodes: Array[BridgePlayerGatheringReplies.GatherNodeEntry]) -> void:
	if not is_inside_tree() or _player == null:
		return
	var targets: Array[GatherPointerModel.Target] = GatherPointerModel.choose(_points, nodes, _player_ground())
	if not _has_rows_for(targets):
		_rebuild(targets)
	for index: int in targets.size():
		_rows[index].show_target(targets[index], _name_of(targets[index]))
	_refresh_visibility()
	_update_rows()


func _process(delta: float) -> void:
	_since_choice_s += delta
	if _since_choice_s >= CHOICE_INTERVAL_S:
		refresh()
	else:
		_update_rows()


## O giro da seta e a distância de cada linha, pela posição do jogador e pelo que a câmera olha agora.
func _update_rows() -> void:
	if _rows.is_empty() or not is_inside_tree():
		return
	var from: Vector2 = _player_ground()
	var forward: Vector2 = GatherPointerModel.forward_of(_camera.global_transform.basis)
	for row: GatherPointerRow in _rows:
		var distance: float = from.distance_to(row.target.position)
		var is_here: bool = distance <= row.target.reach_m
		var text: String = _texts.get_text(KEY_HERE) if is_here else _texts.get_text(KEY_DISTANCE, {"meters": GatherPointerModel.rounded_meters(distance)})
		row.show_state(GatherPointerModel.bearing(from, forward, row.target.position), text, is_here)


func _player_ground() -> Vector2:
	return GatherPointerModel.ground_of(_player.global_position)


func _name_of(target: GatherPointerModel.Target) -> String:
	var good_name: String = _texts.get_text(KEY_GOOD_NAME % target.good_id)
	return good_name if target.has_stock else _texts.get_text(KEY_NAME_EMPTY, {"good": good_name})


func _has_rows_for(targets: Array[GatherPointerModel.Target]) -> bool:
	if _rows.size() != targets.size():
		return false
	for index: int in targets.size():
		if _rows[index].target == null or _rows[index].target.good_id != targets[index].good_id:
			return false
	return true


func _rebuild(targets: Array[GatherPointerModel.Target]) -> void:
	for row: GatherPointerRow in _rows:
		remove_child(row)
		row.queue_free()
	_rows.clear()
	for target: GatherPointerModel.Target in targets:
		var row: GatherPointerRow = GatherPointerRow.new()
		row.name = ROW_NAME_PREFIX + target.good_id
		add_child(row)
		_rows.append(row)


func _refresh_visibility() -> void:
	visible = not _is_blocked and not _rows.is_empty()
