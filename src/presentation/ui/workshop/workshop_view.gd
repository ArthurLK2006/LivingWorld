class_name WorkshopView
extends CanvasLayer
## A interface da OFICINA do jogador (LW-148 T6; contrato em docs/modules/presentation.md): liga o `WorkshopViewModel` (dados) ao `WorkshopLayout` (nós, criados EM CÓDIGO como os da `MarketView`; o estilo é o `MarketTheme`, posto SÓ no `Control` raiz) e escreve os textos (só por chave, `UiText`). Tem DUAS partes: o PAINEL da oficina (lista de receitas com um botão Fabricar por receita CONHECIDA, a linha da
## habilidade de forja, a mochila de equipamentos e o resultado do último pedido) e a CAIXA de estado no topo (a barra "Fabricando Espada… 40%" com o tempo que falta e o aviso do resultado). O padrão é o do MERCADO para abrir e fechar (a tecla perto da oficina abre o painel pela `InteractionView`; com ele aberto os nós de `frozen` ficam parados, a `InteractionView` fica bloqueada pela cena e `ui_cancel`, `interact` ou o botão fecham) e o da COLETA
## para o resto: o Fabricar PARTE a sessão, FECHA o painel e fica só a barra; com a sessão pronta a mesma tecla (`activate`) CONCLUI; afastar-se cancela (a ponte cancela) e a tela avisa. É a ÚNICA que envia `request_start_craft` e `request_finish_craft`; NÃO tem regra de jogo, receita, alcance nem distância: se uma receita é CONHECIDA, quanto se tem do material e a qualidade são o que a ponte devolveu, e a recusa é a `text_key` da resposta. Com o relógio
## da simulação PAUSADO nada é enviado (o tempo é o da simulação). Fica sem lista e com "indisponível" quando a leitura falha. A mensagem de "cancelada" aparece quando a sessão SOME sem a conclusão da própria tela (o relógio nunca anda para trás num mesmo jogo: se ele recuou, o mundo foi trocado por um load e não se avisa). Nasce escondida; `setup` só uma vez.

## Valores [HIP]: a camada (acima da coleta, abaixo do mercado), de quanto em quanto tempo se lê a ponte (s) e quanto tempo o aviso fica na tela (s).
const LAYER_INDEX: int = 6
const REFRESH_INTERVAL_S: float = 0.25
const NOTICE_SECONDS: float = 5.0
## A ação padrão do Godot que fecha o painel (a outra é `InputActions.INTERACT`, como no mercado).
const ACTION_CANCEL: StringName = &"ui_cancel"
## "Ainda não li o relógio" (os minutos de simulação nunca são negativos).
const NO_MINUTE: int = -1
const ROOT_NAME: String = "WorkshopRoot"
## O que separa os detalhes de uma receita e os itens da linha da mochila.
const DETAIL_SEPARATOR: String = " · "
## Chaves de texto usadas aqui (as frases moram em data/text/pt_br.json; as respostas da ponte trazem a delas em `text_key`).
const KEY_TITLE: String = "ui.craft.title"
const KEY_SKILL: String = "ui.craft.skill"
const KEY_TIER: String = "ui.craft.tier.%s"
const KEY_MATERIAL: String = "ui.craft.material"
const KEY_DURATION: String = "ui.craft.duration"
const KEY_QUALITY: String = "ui.craft.quality"
const KEY_OUTPUT: String = "ui.craft.output"
const KEY_MAKE: String = "ui.craft.make"
const KEY_LOCKED: String = "ui.craft.locked"
const KEY_LOCKED_INSTRUCTOR: String = "ui.craft.locked_instructor"
const KEY_PROGRESS: String = "ui.craft.progress"
const KEY_REMAINING: String = "ui.craft.remaining"
const KEY_REMAINING_ONE: String = "ui.craft.remaining_one"
const KEY_PACK: String = "ui.craft.pack"
const KEY_PACK_ITEM: String = "ui.craft.pack_item"
const KEY_PACK_ITEM_EQUIPPED: String = "ui.craft.pack_item_equipped"
const KEY_PACK_EMPTY: String = "ui.craft.pack_empty"
const KEY_CANCELLED: String = "ui.craft.cancelled"
const KEY_UNAVAILABLE: String = "ui.craft.unavailable"
const KEY_CLOSE: String = "ui.craft.close"
const KEY_HINTS: String = "ui.craft.hints"
const KEY_FINISHED_PLAIN: String = "craft.finished_plain"
const KEY_FINISHED_GOOD: String = "craft.finished_good"
const KEY_ITEM_NAME: String = "item.%s.name"
const KEY_QUALITY_TIER: String = "quality_tier.%s.name"
const KEY_GOOD_NAME: String = "good.%s.name"

## Saem uma vez cada vez que o painel abre e fecha (a cena bloqueia e libera a `InteractionView` com eles).
signal opened
signal closed

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _frozen: Array[Node] = []
var _previous_modes: Dictionary[Node, Node.ProcessMode] = {}
var _layout: WorkshopLayout = WorkshopLayout.new()
var _model: WorkshopViewModel = WorkshopViewModel.new()
var _rows: Dictionary[String, WorkshopLayout.RecipeNodes] = {}
var _refresh_left_s: float = 0.0
var _notice_left_s: float = 0.0
## Se na leitura anterior havia sessão e o minuto de simulação dela: é o que separa a sessão CANCELADA (sumiu sem a conclusão da tela) da troca de mundo (o relógio recuou).
var _was_active: bool = false
var _last_minute: int = NO_MINUTE
var _is_paused: bool = false


func _init() -> void:
	layer = LAYER_INDEX
	visible = false


func _ready() -> void:
	set_process(false)


## Liga a tela à ponte, aos textos, ao jogador (`actor_id`) e aos nós que ficam parados enquanto o painel está aberto (`frozen`; a cena passa o `PlayerBody` e a câmera), cria os nós e lê a ponte já uma vez. Ponte ou textos nulos: push_error e falso.
func setup(bridge: SimBridge, texts: UiText, actor_id: int, frozen: Array[Node]) -> bool:
	if bridge == null or texts == null:
		push_error("WorkshopView.setup: ponte ou textos nulos; esperado os dois.")
		return false
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_frozen.assign(frozen)
	var root: Control = Control.new()
	root.name = ROOT_NAME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = MarketTheme.build()
	add_child(root)
	_layout.build(root)
	_layout.title.text = _texts.get_text(KEY_TITLE)
	_layout.close_button.text = _texts.get_text(KEY_CLOSE)
	_layout.close_button.pressed.connect(close)
	visible = true
	set_process(true)
	refresh()
	return true


func is_open() -> bool:
	return _layout.panel != null and _layout.panel.visible


## A tecla perto da oficina (a `InteractionView` a avisa): com a sessão PRONTA (lida agora) CONCLUI; senão abre o painel.
func activate() -> void:
	if _bridge == null:
		return
	refresh()
	if _model.is_done():
		finish_craft()
	else:
		open()


## Abre o painel: para os nós de `frozen` (guarda o `process_mode` de cada um), mostra, limpa a linha de resultado, refaz a leitura e dá o foco ao primeiro botão Fabricar ativo (ou ao Fechar). Já aberto ou sem `setup`: nada acontece.
func open() -> void:
	if _bridge == null or is_open():
		return
	for node: Node in _frozen:
		if is_instance_valid(node):
			_previous_modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_layout.panel.visible = true
	_layout.result.text = ""
	_layout.hints.text = _texts.get_text(KEY_HINTS, {"cancel_key": _key_of(ACTION_CANCEL), "interact_key": _key_of(InputActions.INTERACT)})
	refresh()
	_focus_first()
	opened.emit()


## Fecha o painel: devolve o `process_mode` guardado a cada nó de `frozen`, esconde e emite `closed`. Fechado, não faz nada. A sessão em andamento não é tocada.
func close() -> void:
	if not is_open():
		return
	_layout.panel.visible = false
	for node: Node in _previous_modes:
		if is_instance_valid(node):
			node.process_mode = _previous_modes[node]
	_previous_modes.clear()
	closed.emit()


## Refaz a leitura (modelo, barra, receitas, habilidade e mochila). Se a sessão que estava andando SUMIU sem a conclusão da tela, e o relógio não recuou, avisa o cancelamento (`ui.craft.cancelled`). Leitura que falha: sem lista e com "indisponível" no painel.
func refresh() -> void:
	if _bridge == null:
		return
	_refresh_left_s = REFRESH_INTERVAL_S
	var is_valid: bool = _model.refresh(_bridge, _actor_id)
	var clock_went_back: bool = _read_clock()
	if is_valid and _was_active and not _model.is_active() and not clock_went_back:
		_show_notice(_texts.get_text(KEY_CANCELLED))
	_was_active = is_valid and _model.is_active()
	if is_valid:
		_show()
	else:
		_show_unavailable()


## Passa o tempo (s): a cada `REFRESH_INTERVAL_S` lê a ponte de novo; depois de `NOTICE_SECONDS` o aviso some.
func tick(delta_seconds: float) -> void:
	_refresh_left_s -= delta_seconds
	if _refresh_left_s <= 0.0:
		refresh()
	if _notice_left_s > 0.0:
		_notice_left_s -= delta_seconds
		if _notice_left_s <= 0.0:
			_layout.notice.visible = false
			_layout.status.visible = _model.is_active()


## Pede PARTIR a fabricação da receita `recipe_id` (o botão Fabricar). Só com o painel aberto, a receita CONHECIDA segundo a ponte (a última leitura) e o relógio andando; senão não envia nada. Dá certo: o painel FECHA e fica a barra, com o texto da resposta no aviso; recusa: o painel continua aberto com o texto da resposta na linha de resultado.
func start_craft(recipe_id: String) -> void:
	var recipe: WorkshopViewModel.RecipeRow = _model.recipe_row(recipe_id)
	if not is_open() or recipe == null or not recipe.is_known or _is_game_paused():
		return
	var reply: BridgePlayerCraftingReplies.StartCraftReply = _bridge.request_start_craft(_actor_id, recipe_id)
	refresh()
	if reply.result.ok:
		close()
	_say(_texts.get_text(reply.text_key))


## Pede CONCLUIR a fabricação (a tecla com a sessão pronta). Só com a sessão pronta na última leitura e o relógio andando; a ponte confere o resto (alcance, material, peso). Mostra a frase da resposta; na conclusão, o item e a qualidade que a mochila acabou de ganhar.
func finish_craft() -> void:
	if not _model.is_done() or _is_game_paused():
		return
	var reply: BridgePlayerCraftingReplies.FinishCraftReply = _bridge.request_finish_craft(_actor_id)
	if reply.result.ok:
		_was_active = false
	refresh()
	_say(_finish_text(reply))


func _process(delta: float) -> void:
	tick(delta)


## `_input` e não `_unhandled_input`, como no mercado: aberto, o painel fecha com `ui_cancel` e `interact` e o evento é dado como tratado; fechado, nada é tocado (a `InteractionView` ainda lê a tecla).
func _input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed(ACTION_CANCEL) or event.is_action_pressed(InputActions.INTERACT)):
		close()
		get_viewport().set_input_as_handled()


## O texto da conclusão: o da resposta (recusa) ou, no sucesso, "Você fabricou: Espada (Comum)." com o item e o patamar da instância mais nova da definição (sem ela, só o item); na receita de BEM (a resposta traz `output_good_id`), "Você fabricou: 3 × Metal." com a quantidade e o bem de saída.
func _finish_text(reply: BridgePlayerCraftingReplies.FinishCraftReply) -> String:
	if not reply.result.ok:
		return _texts.get_text(reply.text_key)
	if not reply.output_good_id.is_empty():
		return _texts.get_text(KEY_FINISHED_GOOD, {"quantity": reply.output_quantity, "good": _good_name(reply.output_good_id)})
	var crafted: WorkshopViewModel.ItemRow = _model.newest_item(reply.item_def_id)
	if crafted == null:
		return _texts.get_text(KEY_FINISHED_PLAIN, {"item": _item_name(reply.item_def_id)})
	return _texts.get_text(reply.text_key, {"item": _item_name(reply.item_def_id), "tier": _tier_name(crafted.quality_tier)})


## A mensagem vai para a linha de resultado do painel se ele está aberto e, senão, para o aviso da caixa de estado.
func _say(text: String) -> void:
	if is_open():
		_layout.result.text = text
	else:
		_show_notice(text)


func _show_notice(text: String) -> void:
	_layout.notice.text = text
	_layout.notice.visible = true
	_layout.status.visible = true
	_notice_left_s = NOTICE_SECONDS


## Pausa do relógio, lida pela ponte; hora indisponível conta como não pausado.
func _is_game_paused() -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	return time.result.ok and time.is_paused


## Lê o relógio: guarda a pausa e devolve se ele RECUOU desde a última leitura (um load trocou o mundo).
func _read_clock() -> bool:
	var time: BridgeReplies.TimeSnapshot = _bridge.peek_time()
	_is_paused = time.result.ok and time.is_paused
	var minute: int = time.total_minutes if time.result.ok else NO_MINUTE
	var went_back: bool = minute != NO_MINUTE and minute < _last_minute
	_last_minute = minute
	return went_back


## Escreve o modelo nos nós: a barra e o tempo só com sessão (o tempo, só enquanto falta); a habilidade e a mochila se a leitura deu certo; uma linha por receita.
func _show() -> void:
	var is_active: bool = _model.is_active()
	_layout.progress.visible = is_active
	_layout.bar.visible = is_active
	_layout.remaining.visible = is_active and not _model.is_done()
	if is_active:
		_layout.progress.text = _texts.get_text(KEY_PROGRESS, {"item": _session_name(), "percent": _model.percent()})
		_layout.bar.value = _model.progress()
		var remaining_key: String = KEY_REMAINING_ONE if _model.remaining_minutes() == 1 else KEY_REMAINING
		_layout.remaining.text = _texts.get_text(remaining_key, {"minutes": _model.remaining_minutes()})
	_layout.status.visible = is_active or _notice_left_s > 0.0
	_layout.skill.visible = _model.has_skill()
	if _model.has_skill():
		var tier_name: String = _texts.get_text(KEY_TIER % _model.skill_tier())
		_layout.skill.text = _texts.get_text(KEY_SKILL, {"tier": tier_name, "level": _model.skill_level(), "points": _model.skill_points()})
	_layout.pack.visible = _model.has_items()
	_layout.pack.text = _pack_text()
	_layout.recipes.visible = true
	_show_recipes()


## A leitura falhou: some a barra, a habilidade, a mochila e a lista (nada de número velho) e o painel aberto diz "indisponível".
func _show_unavailable() -> void:
	for line: Control in [_layout.progress, _layout.bar, _layout.remaining, _layout.skill, _layout.pack, _layout.recipes]:
		line.visible = false
	_layout.status.visible = _notice_left_s > 0.0
	if is_open():
		_layout.result.text = _texts.get_text(KEY_UNAVAILABLE)


## Uma linha por receita, cada uma criada uma vez e depois atualizada no lugar (o foco sobrevive); o botão só fica ativo na receita que a ponte diz CONHECIDA, sem sessão em andamento e com o relógio andando; a travada mostra a dica.
func _show_recipes() -> void:
	var can_make: bool = not _model.is_active() and not _is_paused
	for recipe: WorkshopViewModel.RecipeRow in _model.recipes():
		var nodes: WorkshopLayout.RecipeNodes = _rows.get(recipe.recipe_id) as WorkshopLayout.RecipeNodes
		if nodes == null:
			nodes = _layout.add_recipe_row(recipe.recipe_id)
			nodes.make_button.text = _texts.get_text(KEY_MAKE)
			nodes.make_button.pressed.connect(start_craft.bind(recipe.recipe_id))
			_rows[recipe.recipe_id] = nodes
		nodes.name_label.text = _good_name(recipe.output_good_id) if recipe.produces_good() else _item_name(recipe.item_def_id)
		nodes.details_label.text = _details_text(recipe)
		nodes.hint_label.visible = not recipe.is_known
		if not recipe.is_known:
			nodes.hint_label.text = _locked_text(recipe)
		nodes.make_button.disabled = not recipe.is_known or not can_make


## "Metal 3 (você tem 6) · 20 min · Qualidade: Comum (30)" na receita de item; na de BEM (que não tem qualidade) a linha de saída no lugar dela: "Minério 6 (você tem 6) · 15 min · Produz: 3 × Metal". Só chaves de texto e o separador.
func _details_text(recipe: WorkshopViewModel.RecipeRow) -> String:
	var parts: PackedStringArray = []
	parts.append(_texts.get_text(KEY_MATERIAL, {"good": _good_name(recipe.good_id), "quantity": recipe.quantity, "held": recipe.held}))
	parts.append(_texts.get_text(KEY_DURATION, {"minutes": recipe.duration_minutes}))
	if recipe.produces_good():
		parts.append(_texts.get_text(KEY_OUTPUT, {"quantity": recipe.output_quantity, "good": _good_name(recipe.output_good_id)}))
	else:
		parts.append(_texts.get_text(KEY_QUALITY, {"tier": _tier_name(recipe.quality_tier_preview), "value": recipe.quality_preview}))
	return DETAIL_SEPARATOR.join(parts)


## A dica da receita travada: o patamar que a destrava e, se a ponte diz que há instrutor, o preço dele.
func _locked_text(recipe: WorkshopViewModel.RecipeRow) -> String:
	var values: Dictionary = {"tier": _texts.get_text(KEY_TIER % recipe.milestone_tier), "price": recipe.instructor_price}
	return _texts.get_text(KEY_LOCKED_INSTRUCTOR if recipe.has_instructor() else KEY_LOCKED, values)


## "Na mochila: Espada (Comum, equipada) · Armadura leve (Comum)" (a peça equipada é marcada; sem equipamentos, "Na mochila: nenhum equipamento"): só chaves de texto e o separador.
func _pack_text() -> String:
	var parts: PackedStringArray = []
	for item: WorkshopViewModel.ItemRow in _model.items():
		var key: String = KEY_PACK_ITEM if item.equipped_slot.is_empty() else KEY_PACK_ITEM_EQUIPPED
		parts.append(_texts.get_text(key, {"item": _item_name(item.def_id), "tier": _tier_name(item.quality_tier)}))
	if parts.is_empty():
		parts.append(_texts.get_text(KEY_PACK_EMPTY))
	return _texts.get_text(KEY_PACK, {"items": DETAIL_SEPARATOR.join(parts)})


func _item_name(def_id: String) -> String:
	return _texts.get_text(KEY_ITEM_NAME % def_id)


func _good_name(good_id: String) -> String:
	return _texts.get_text(KEY_GOOD_NAME % good_id)


## O nome do que a sessão em curso entrega: o do bem de saída na sessão de BEM e o do item na de item.
func _session_name() -> String:
	if not _model.output_good_id().is_empty():
		return _good_name(_model.output_good_id())
	return _item_name(_model.item_def_id())


func _tier_name(tier_id: String) -> String:
	return _texts.get_text(KEY_QUALITY_TIER % tier_id)


## O foco vai ao primeiro botão Fabricar ativo ou, se nenhum, ao Fechar.
func _focus_first() -> void:
	for recipe: WorkshopViewModel.RecipeRow in _model.recipes():
		var nodes: WorkshopLayout.RecipeNodes = _rows.get(recipe.recipe_id) as WorkshopLayout.RecipeNodes
		if nodes != null and not nodes.make_button.disabled:
			nodes.make_button.grab_focus()
			return
	_layout.close_button.grab_focus()


## Tecla da ação para a linha de dicas, lida do InputMap (primeira palavra do texto do evento, ex.: "E"), como o mercado faz.
static func _key_of(action: StringName) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return events[0].as_text().get_slice(" ", 0) if not events.is_empty() else "?"
