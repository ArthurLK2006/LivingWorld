class_name GatherView
extends CanvasLayer
## A interface da COLETA do jogador (LW-160e; contrato em docs/modules/presentation.md): um painel pequeno no canto da tela com a BARRA de progresso da coleta em andamento ("Coletando madeira… 60%"), a linha TEMPORÁRIA da mochila
## ("Mochila: Madeira 6 · Peso: 30 de 60"; a interface de inventário é a LW-148b) e o resultado do último pedido. Liga o `GatherViewModel` (dados) aos nós, criados EM CÓDIGO como os da `MarketView` (a cena não muda), e escreve os
## textos (só por chave, `UiText`). A coleta COMEÇA na `InteractionView` (a tecla `interact` perto do bosque ou da jazida); aqui só se acompanha e se ENTREGA: quando o modelo diz que a coleta acabou, a tela pede `request_finish_gather`
## UMA vez por coleta e mostra o texto da resposta; se a recusa vier (peso demais, longe), NÃO repete sozinha (só a tecla, de novo). Cancelar é sair do alcance (a ponte cancela). NÃO tem regra de jogo, alcance nem distância: só consultas
## e esse pedido, e com o relógio da simulação PAUSADO nada é enviado (a barra não anda: o tempo é o da simulação). Fica escondida sem ponte, sem economia ou sem conta. Mostra também a PROFICIÊNCIA de coleta (`ui.gather.skill`: patamar, nível e pontos, relida a cada leitura: o adaptador sobe a habilidade no passo seguinte à entrega) e,
## quando a coleta SOME antes do minuto do fim que a tela viu, ou depois de uma entrega da tela RECUSADA (peso) em que a mochila não ganhou nada (o jogador se afastou e a ponte cancelou), o aviso `ui.gather.cancelled`, sem entregar nada. Nasce escondida; `setup` só uma vez.

## Valores [HIP]: a camada (acima do HUD, abaixo da tela de mercado), de quanto em quanto tempo se lê a ponte (s), quanto tempo o resultado fica na tela (s) e o desenho do painel (px).
const LAYER_INDEX: int = 5
const REFRESH_INTERVAL_S: float = 0.25
const RESULT_TEXT_SECONDS: float = 5.0
const PANEL_WIDTH_PX: float = 380.0
const PANEL_MARGIN_PX: int = 12
const BAR_HEIGHT_PX: float = 18.0
const BAR_STEP: float = 0.001
## O que separa os itens da linha da mochila.
const ITEM_SEPARATOR: String = " · "
## "Nenhuma coleta tentou entregar ainda" (os minutos de simulação nunca são negativos).
const NO_MINUTE: int = -1
## Nomes fixos dos nós (os testes os procuram por eles).
const ROOT_NAME: String = "GatherRoot"
const PANEL_NAME: String = "GatherPanel"
const PROGRESS_NAME: String = "GatherProgress"
const BAR_NAME: String = "GatherBar"
const PACK_NAME: String = "GatherPack"
const SKILL_NAME: String = "GatherSkill"
const RESULT_NAME: String = "GatherResult"
## Chaves de texto usadas aqui (as frases moram em data/text/pt_br.json).
const KEY_PROGRESS: String = "gather.progress"
const KEY_PACK: String = "gather.pack"
const KEY_PACK_ITEM: String = "gather.pack_item"
const KEY_PACK_EMPTY: String = "gather.pack_empty"
const KEY_PACK_WEIGHT: String = "gather.pack_weight"
const KEY_GOOD_NAME: String = "good.%s.name"
const KEY_SKILL: String = "ui.gather.skill"
const KEY_TIER: String = "ui.gather.tier.%s"
const KEY_CANCELLED: String = "ui.gather.cancelled"
## O código com que a ponte recusa o `finish` de quem não tem coleta (`EconomyCodes.NO_ACTIVITY`, que a apresentação não pode citar: regra B do check_architecture); tests/unit/test_gather_view_guards.gd confere que continua igual.
const CODE_NO_ACTIVITY: String = "ECON_NO_ACTIVITY"

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _model: GatherViewModel = GatherViewModel.new()
var _progress_label: Label
var _bar: ProgressBar
var _pack_label: Label
var _skill_label: Label
var _result_label: Label
var _refresh_left_s: float = 0.0
var _result_left_s: float = 0.0
## O minuto da partida da coleta em que a tela JÁ tentou entregar (`NO_MINUTE` se nenhuma): é o que impede a segunda tentativa sozinha.
var _tried_minute: int = NO_MINUTE
## Se na leitura anterior havia coleta e o minuto do fim dela: é o que separa a coleta CANCELADA (sumiu antes do fim) da entregue (sumiu depois).
var _was_active: bool = false
var _last_ends_minute: int = NO_MINUTE
## A entrega que a tela tentou foi RECUSADA (peso, estoque...; "sem coleta" não conta; volta a falso quando a coleta some) e o peso da mochila na última leitura COM coleta: com a coleta sumida, a recusa só vira aviso de cancelamento se a mochila não teve ganho líquido de peso desde a última leitura com coleta (a tecla que entrega depois da recusa enche a mochila). É uma APROXIMAÇÃO: se a mochila também PERDESSE peso na mesma janela de leitura o aviso apareceria por engano (hoje não há comando de soltar ou consumir; trocar por um sinal explícito da ponte na LW-148b).
var _delivery_refused: bool = false
var _last_weight: int = 0


func _init() -> void:
	layer = LAYER_INDEX
	visible = false


func _ready() -> void:
	set_process(false)


## Liga a tela à ponte, aos textos e ao jogador (`actor_id`) e cria os nós; lê a ponte já uma vez. Ponte ou textos nulos: push_error e falso.
func setup(bridge: SimBridge, texts: UiText, actor_id: int) -> bool:
	if bridge == null or texts == null:
		push_error("GatherView.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_build()
	set_process(true)
	refresh()
	return true


## Refaz a leitura (modelo, barra, mochila) e, se a coleta acabou e a tela ainda não tentou entregá-la, com o relógio andando, a entrega UMA vez. Sem leitura válida (sem jogo, sem economia ou sem conta) a tela se esconde.
func refresh() -> void:
	if _bridge == null:
		return
	_refresh_left_s = REFRESH_INTERVAL_S
	if not _model.refresh(_bridge, _actor_id):
		visible = false
		_was_active = false
		_delivery_refused = false
		return
	visible = true
	if not _model.is_active():
		_tried_minute = NO_MINUTE
	elif _model.is_done() and _model.started_minute() != _tried_minute and not _is_game_paused():
		_tried_minute = _model.started_minute()
		_deliver()
	_notice_cancel()
	_show()


## Passa o tempo (s): a cada `REFRESH_INTERVAL_S` lê a ponte de novo; depois de `RESULT_TEXT_SECONDS` o texto do resultado some.
func tick(delta_seconds: float) -> void:
	_refresh_left_s -= delta_seconds
	if _refresh_left_s <= 0.0:
		refresh()
	if _result_left_s > 0.0:
		_result_left_s -= delta_seconds
		if _result_left_s <= 0.0:
			_result_label.visible = false


func _process(delta: float) -> void:
	tick(delta)


## Entrega a coleta pronta (a ponte confere tudo: ainda perto, peso, estoque) e mostra o texto da resposta; guarda se ela foi RECUSADA (`_delivery_refused`; "sem coleta" não é recusa) e relê o modelo, que já não vê a coleta se deu certo.
func _deliver() -> void:
	var reply: BridgePlayerGatheringReplies.FinishReply = _bridge.request_finish_gather(_actor_id)
	_delivery_refused = not reply.result.ok and reply.result.code != CODE_NO_ACTIVITY
	_show_result(_texts.get_text(GatherViewModel.finish_key(reply)))
	_model.refresh(_bridge, _actor_id)


## Mostra o texto do resultado por `RESULT_TEXT_SECONDS`.
func _show_result(text: String) -> void:
	_result_label.text = text
	_result_label.visible = true
	_result_left_s = RESULT_TEXT_SECONDS


## A coleta que ESTAVA andando e sumiu foi CANCELADA (o jogador se afastou e a ponte cancelou) se sumiu ANTES do minuto do fim que a tela viu, ou se a entrega da tela foi RECUSADA (peso) e a mochila não teve ganho líquido de peso desde a última leitura (aproximação, ver `_delivery_refused`): mostra o aviso e não entrega nada. Sumir depois do fim é a entrega (a da tela ou a da tecla, que enche a mochila), sem aviso.
func _notice_cancel() -> void:
	var is_active: bool = _model.is_active()
	if _was_active and not is_active and (_is_before_minute(_last_ends_minute) or _is_refused_and_empty_handed()):
		_show_result(_texts.get_text(KEY_CANCELLED))
	_was_active = is_active
	if is_active:
		_last_ends_minute = _model.ends_minute()
		_last_weight = _model.weight()
	else:
		_delivery_refused = false


## A entrega da tela foi recusada e a mochila não teve ganho líquido de peso desde a última leitura com coleta (aproximação: a tecla que entregou depois da recusa deixa a mochila mais pesada).
func _is_refused_and_empty_handed() -> bool:
	return _delivery_refused and _model.weight() <= _last_weight


## O relógio da simulação ainda não chegou ao minuto `minute` (hora indisponível: não).
func _is_before_minute(minute: int) -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	return time.result.ok and time.total_minutes < minute


## Pausa do relógio, lida pela ponte; hora indisponível conta como não pausado.
func _is_game_paused() -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	return time.result.ok and time.is_paused


## Escreve o modelo nos nós: a barra e o texto dela só com coleta; a mochila sempre (com a leitura válida).
func _show() -> void:
	var is_active: bool = _model.is_active()
	_progress_label.visible = is_active
	_bar.visible = is_active
	if is_active:
		var good_name: String = _texts.get_text(KEY_GOOD_NAME % _model.good_id())
		_progress_label.text = _texts.get_text(KEY_PROGRESS, {"good": good_name, "percent": _model.percent()})
		_bar.value = _model.progress()
	_pack_label.text = _pack_text()
	_skill_label.visible = _model.has_skill()
	if _model.has_skill():
		var tier_name: String = _texts.get_text(KEY_TIER % _model.skill_tier())
		_skill_label.text = _texts.get_text(KEY_SKILL, {"tier": tier_name, "level": _model.skill_level(), "points": _model.skill_points()})


## "Mochila: Madeira 6 · Minério 2 · Peso: 30 de 60" (sem bens, "Mochila: sem bens · Peso: 10 de 60": o peso conta também as peças): só chaves de texto e o separador.
func _pack_text() -> String:
	var parts: PackedStringArray = []
	for line: GatherViewModel.PackLine in _model.pack():
		parts.append(_texts.get_text(KEY_PACK_ITEM, {"good": _texts.get_text(KEY_GOOD_NAME % line.good_id), "quantity": line.quantity}))
	if parts.is_empty():
		parts.append(_texts.get_text(KEY_PACK_EMPTY))
	parts.append(_texts.get_text(KEY_PACK_WEIGHT, {"weight": _model.weight(), "capacity": _model.capacity()}))
	return _texts.get_text(KEY_PACK, {"goods": ITEM_SEPARATOR.join(parts)})


## O painel no canto de cima à direita (largura fixa: o texto quebra a linha em vez de alargar), sem pegar o mouse.
func _build() -> void:
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = PANEL_NAME
	panel.custom_minimum_size = Vector2(PANEL_WIDTH_PX, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	_progress_label = _add_label(column, PROGRESS_NAME)
	_bar = ProgressBar.new()
	_bar.name = BAR_NAME
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.step = BAR_STEP
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0.0, BAR_HEIGHT_PX)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_bar)
	_pack_label = _add_label(column, PACK_NAME)
	_skill_label = _add_label(column, SKILL_NAME)
	_result_label = _add_label(column, RESULT_NAME)
	_progress_label.visible = false
	_bar.visible = false
	_skill_label.visible = false
	_result_label.visible = false
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, PANEL_MARGIN_PX)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _add_label(parent: Control, label_name: String) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
