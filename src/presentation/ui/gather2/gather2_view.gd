class_name Gather2View
extends GatherView
## A coleta do jogo: o CARTÃO NO CANTO de baixo à esquerda (escolhido por Arthur em 08/12/2026), no estilo do Livro do mercador, no lugar do painel anterior (`GatherView`, que volta com `LW_GATHER_CLASSIC=1`). Herda a leitura, a
## regra de entregar UMA vez e o aviso de coleta cancelada; aqui muda o que se vê, mais o botão "Parar" (o cancelamento que a ponte já oferece, só de coleta). Parado não há cartão: a mochila é a do inventário. Sem regra de jogo; as
## frases são as do `Gather2Presenter`. Nada nele pega o mouse nem o teclado, a não ser o botão (só o botão esquerdo): a câmera, o andar e o combate seguem como estão.

const CARD_ROOT_NAME: String = "Gather2Root"
const CARD_NAME: String = "Gather2Card"

var _card: Gather2Card
var _notice_left_s: float = 0.0
## O minuto de partida da coleta a que o aviso na tela se refere: uma coleta NOVA passa por cima do aviso.
var _notice_minute: int = NO_MINUTE


func card() -> Gather2Card:
	return _card


## Como a da base; ao fim do prazo do aviso o cartão volta a mostrar a coleta andando ou some.
func tick(delta_seconds: float) -> void:
	_refresh_left_s -= delta_seconds
	if _refresh_left_s <= 0.0:
		refresh()
	if _notice_left_s > 0.0:
		_notice_left_s -= delta_seconds
		if _notice_left_s <= 0.0:
			_show()


func _build() -> void:
	var root: Control = Control.new()
	root.name = CARD_ROOT_NAME
	root.theme = Inventory2Theme.build()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = Gather2Card.new()
	_card.name = CARD_NAME
	root.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(Gather2Card.EDGE_MARGIN_PX))
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.visible = false
	_card.stop_pressed.connect(_on_stop_pressed)


func _deliver() -> void:
	var minute: int = _model.started_minute()
	var reply: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	_delivery_refused = not reply.result.ok and reply.result.code != CODE_NO_ACTIVITY
	_model.refresh(_bridge, _actor_id)
	_notice(Gather2Presenter.delivered(reply, _model, _texts), minute)


## "Parar": pede o cancelamento à ponte; se ela recusar, o cartão segue como está.
func _on_stop_pressed() -> void:
	var minute: int = _model.started_minute()
	if not _bridge.request_cancel_gather(_actor_id).ok:
		return
	_model.refresh(_bridge, _actor_id)
	# Foi o jogador que parou: o aviso de "cancelada por se afastar" da base não vale para esta.
	_was_active = false
	_delivery_refused = false
	_notice(Gather2Presenter.phrase(Gather2Presenter.KEY_STOPPED, _texts), minute)


## A base manda aqui o aviso de coleta cancelada (o jogador se afastou), já como frase pronta.
func _show_result(text: String) -> void:
	var data: Gather2CardData = Gather2CardData.new()
	data.moment = Gather2CardData.Moment.STOPPED
	data.title = text
	_notice(data, NO_MINUTE)


func _notice(data: Gather2CardData, started_minute: int) -> void:
	_notice_left_s = RESULT_TEXT_SECONDS
	_notice_minute = started_minute
	_card.show_card(data)
	_card.visible = true


## O aviso tem a vez até vencer o prazo, a não ser que uma coleta NOVA tenha começado. A entrega RECUSADA (peso) fica na tela enquanto a coleta continuar pendente: é o que diz por que ela não veio.
func _show() -> void:
	var is_this_one: bool = _model.is_active() and _model.started_minute() == _notice_minute
	var is_new: bool = _model.is_active() and not is_this_one
	if (_notice_left_s > 0.0 and not is_new) or (_delivery_refused and is_this_one):
		return
	_card.visible = _model.is_active()
	if _model.is_active():
		_notice_left_s = 0.0
		_card.show_card(Gather2Presenter.collecting(_model, _texts))
