class_name Workshop2View
extends WorkshopView
## A oficina do jogo: o QUADRO DE RECEITAS (formato B) no estilo do Livro do mercador, com um cartão por receita, e o acompanhamento no alto com Cancelar e Concluir. Herda a leitura, a partida, a conclusão, o abrir e fechar
## e o aviso de afastamento da `WorkshopView` (que volta com `LW_WORKSHOP_CLASSIC=1`); as frases dos cartões são as do `Workshop2Presenter`. Cancelar é o pedido que a ponte já oferece, só de fabricação. Sem regra de jogo.

const KEY_CANCEL: String = "ui.craft.cancel"
const KEY_CANCEL_NOTE: String = "ui.craft.cancel_note"
const KEY_CANCELLED_BY_PLAYER: String = "ui.craft.cancelled_by_player"
const KEY_READY: String = "ui.craft.ready"
const KEY_READY_NOTE: String = "ui.craft.ready_note"
const KEY_FINISH: String = "ui.craft.finish"
const KEY_CARD_HINTS: String = "ui.craft.card_hints"

var _cards: Dictionary[String, Workshop2Card] = {}
## O que cada cartão mostra agora: só se refaz o cartão quando isto muda.
var _shown: Dictionary[String, String] = {}


func _init() -> void:
	super()
	_layout = Workshop2Layout.new()


func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if not super(bridge, texts, actor_id, frozen):
		return false
	_board().cancel_button.text = texts.get_text(KEY_CANCEL)
	_board().finish_button.text = texts.get_text(KEY_FINISH)
	_board().cancel_button.pressed.connect(cancel_craft)
	_board().finish_button.pressed.connect(finish_craft)
	return true


func card_of(recipe_id: String) -> Workshop2Card:
	return _cards.get(recipe_id) as Workshop2Card


func open() -> void:
	var was_open: bool = is_open()
	super()
	if is_open() and not was_open:
		_layout.hints.text = _texts.get_text(KEY_CARD_HINTS, {"cancel_key": _key_of(ACTION_CANCEL), "interact_key": _key_of(InputActions.INTERACT)})


## Fechado o quadro, o acompanhamento volta na hora.
func close() -> void:
	var was_open: bool = is_open()
	super()
	if was_open:
		refresh()


## O botão Cancelar do acompanhamento. Com o relógio pausado nada é enviado; recusado, nada muda.
func cancel_craft() -> void:
	if not _model.is_active() or _is_game_paused() or not _bridge.request_cancel_craft(_actor_id).ok:
		return
	# Foi o jogador que cancelou: o aviso de "você se afastou" da base não vale para esta.
	_was_active = false
	refresh()
	_say(_texts.get_text(KEY_CANCELLED_BY_PLAYER))


func _show() -> void:
	super()
	var is_active: bool = _model.is_active()
	var is_done: bool = is_active and _model.is_done()
	if is_done:
		_layout.progress.text = _texts.get_text(KEY_READY, {"item": _item_name(_model.item_def_id())})
	_board().note.visible = is_active
	_board().buttons.visible = is_active
	if is_active:
		_board().note.text = _texts.get_text(KEY_READY_NOTE if is_done else KEY_CANCEL_NOTE)
	_board().finish_button.visible = is_done
	_board().finish_button.disabled = _is_paused
	_board().cancel_button.disabled = _is_paused
	# Com o quadro aberto o acompanhamento ficaria meio escondido atrás dele: o cartão da receita já diz o que se fabrica.
	_layout.status.visible = _layout.status.visible and not is_open()


func _show_recipes() -> void:
	for data: Workshop2CardData in Workshop2Presenter.cards(_model, _texts, _is_paused):
		var card: Workshop2Card = card_of(data.recipe_id)
		if card == null:
			card = _board().add_card(data.recipe_id)
			card.make_pressed.connect(start_craft)
			_cards[data.recipe_id] = card
		var values: Array = data.rows.map(func(row: Workshop2CardData.Row) -> String: return row.value)
		var digest: String = str([data.state, data.reason, data.title, values])
		if _shown.get(data.recipe_id, "") != digest:
			_shown[data.recipe_id] = digest
			card.show_recipe(data)


## O foco vai ao primeiro Fabricar ligado ou, se nenhum, ao Fechar.
func _focus_first() -> void:
	for recipe: WorkshopViewModel.RecipeRow in _model.recipes():
		var card: Workshop2Card = card_of(recipe.recipe_id)
		if card != null and not card.make_button().disabled:
			card.make_button().grab_focus()
			return
	_layout.close_button.grab_focus()


func _board() -> Workshop2Layout:
	return _layout as Workshop2Layout
