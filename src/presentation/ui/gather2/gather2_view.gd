class_name Gather2View
extends GatherView
## A coleta do jogo SEM cartão (direção de Arthur de 11/12/2026, indicador I1): uma barra sobre o recurso com o × de parar, o "+N" que sobe com o que entrou na mochila e um aviso curto; fora da coleta não há nada na tela. O "+N" sai só do que o jogador realmente recebeu, e quando a entrega traz menos do que o anunciado um aviso curto diz quanto ficou. Herda de `GatherView` a leitura, a entrega única e o aviso de quando se afasta; o painel anterior volta com `LW_GATHER_CLASSIC=1`.
## [LIM] O "N de M" ao lado da barra aparece só quando a simulação informa a parte já cumprida (`done_quantity` de `peek_gather`, da coleta aos poucos, P55).

const ROOT_UI_NAME: String = "Gather2Root"
const INDICATOR_NAME: String = "Gather2Indicator"
const KEY_SO_FAR: String = "ui.gather.so_far"
const KEY_SHORT: String = "ui.gather.short"
const FIELD_DONE: StringName = &"done_quantity"

var _indicator: ActivityIndicator
## Onde fica cada ponto do mundo (id do ponto → posição).
var _points: Dictionary[String, Vector3] = {}
## A coleta em andamento na última leitura: o início, o bem e quanto dele a mochila tinha. É com isso que se sabe quanto entrou.
var _seen_minute: int = NO_MINUTE
var _seen_good: String = ""
var _seen_held: int = 0


func indicator() -> ActivityIndicator:
	return _indicator


## A câmera da cena, para a barra aparecer sobre o recurso.
func follow(camera: Camera3D) -> void:
	_indicator.follow(camera)


func tick(delta_seconds: float) -> void:
	_refresh_left_s -= delta_seconds
	if _refresh_left_s <= 0.0:
		refresh()
	_indicator.tick(delta_seconds)


func _build() -> void:
	var root: Control = Control.new()
	root.name = ROOT_UI_NAME
	root.theme = Inventory2Theme.build()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_indicator = ActivityIndicator.new()
	_indicator.name = INDICATOR_NAME
	root.add_child(_indicator)
	_indicator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_indicator.stop_pressed.connect(_on_stop_pressed)
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		_points[point.id] = Vector3(point.x, point.y, point.z)


func _deliver() -> void:
	# O que a simulação já pôs na mochila desde a última leitura sobe antes de pedir o resto.
	_gain_what_came_in()
	var planned: int = _model.quantity()
	var reply: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	_delivery_refused = not reply.result.ok and reply.result.code != CODE_NO_ACTIVITY
	_model.refresh(_bridge, _actor_id)
	var key: String = GatherViewModel.finish_key(reply)
	if key == BridgePlayerGatheringReplies.KEY_FINISHED:
		_indicator.hide_message()
		var entered: int = Gather2Presenter.entered_now(reply)
		if entered > 0:
			_gain(reply.good_id, entered)
		# Veio menos do que o anunciado (mochila cheia, ponto esgotado): diz quanto ficou, sem adivinhar a causa.
		if reply.quantity < planned:
			_indicator.show_message(_texts.get_text(KEY_SHORT, {"done": reply.quantity, "quantity": planned}))
		# O que entrou já foi dito: a próxima leitura não conta de novo.
		_forget()
	else:
		# Recusada a entrega, a coleta continua pendente e o aviso fica enquanto ela esperar.
		_indicator.show_message(_texts.get_text(key), 0.0 if _delivery_refused else ActivityIndicator.MESSAGE_SECONDS)


func _on_stop_pressed() -> void:
	# Com o relógio parado nada é enviado (o contrato da coleta).
	if _is_game_paused() or not _bridge.request_cancel_gather(_actor_id).ok:
		return
	_model.refresh(_bridge, _actor_id)
	# Foi o jogador que parou: o aviso de "você se afastou" da base não vale para esta.
	_was_active = false
	_delivery_refused = false
	_gain_what_came_in()
	_indicator.hide_progress()
	_indicator.show_message(_texts.get_text(Gather2Presenter.KEY_STOPPED))


## A base chama isto quando a coleta acaba por afastamento.
func _show_result(text: String) -> void:
	_gain_what_came_in()
	_indicator.show_message(text)


func _show() -> void:
	if not _model.is_active():
		_indicator.hide_progress()
		# Um aviso preso à coleta que não existe mais sai junto.
		if _indicator.is_message_pinned():
			_indicator.hide_message()
		# Se acabou por outro caminho (a tecla entregou), o que entrou ainda é dito.
		_gain_what_came_in()
		return
	var good_id: String = _model.good_id()
	var held: int = _held(good_id)
	if _model.started_minute() != _seen_minute:
		# A recusa de uma entrega feita nesta mesma leitura fica na tela.
		if not (_model.is_done() and _delivery_refused):
			_indicator.hide_message()
	elif held > _seen_held:
		_gain(good_id, held - _seen_held)
	_seen_minute = _model.started_minute()
	_seen_good = good_id
	_seen_held = held
	var poi_id: String = _poi_of(_model.node_id())
	if _points.has(poi_id):
		_indicator.anchor(_points[poi_id])
	# Pausado o × não envia nada: ele some.
	_indicator.show_progress(_model.progress(), not _is_game_paused())
	_indicator.set_count(_so_far())


## Quanto entrou desde a última vez que a coleta foi vista em andamento.
func _gain_what_came_in() -> void:
	if _seen_good.is_empty():
		return
	var came: int = _held(_seen_good) - _seen_held
	if came > 0:
		_gain(_seen_good, came)
	_forget()


func _forget() -> void:
	_seen_minute = NO_MINUTE
	_seen_good = ""
	_seen_held = 0


func _gain(good_id: String, quantity: int) -> void:
	_indicator.gain(Gather2Presenter.gain_text(good_id, quantity, _texts), good_id)


## A parte já cumprida ("1 de 3"), que ainda NÃO está na mochila; vazio quando a simulação não informa.
func _so_far() -> String:
	var done: Variant = _bridge.peek_gather(_actor_id).get(FIELD_DONE)
	if done == null:
		return ""
	return _texts.get_text(KEY_SO_FAR, {"done": int(done), "quantity": _model.quantity()})


func _held(good_id: String) -> int:
	for line: GatherViewModel.PackLine in _model.pack():
		if line.good_id == good_id:
			return line.quantity
	return 0


func _poi_of(node_id: String) -> String:
	for row: GatherViewModel.NodeRow in _model.nodes():
		if row.node_id == node_id:
			return row.poi_id
	return ""
