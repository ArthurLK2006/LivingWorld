class_name SalePage
extends RefCounted
## A PÁGINA da aba "Vender equipamento" da tela de mercado (LW-148c C5-T5; contrato em docs/modules/presentation.md, "Aba de venda de equipamento (LW-148c C5-T5)"; mesmo molde da `ContractsPage`): cria os nós (`SaleLayout`) sob a coluna do painel, liga o `SaleViewModel` (dados), escreve os textos só por chave (`UiText`), preenche a lista das peças do jogador e refaz a consulta quando a `MarketView` manda (`refresh`, no ritmo de 1 s da tela, SÓ com a página
## visível NA ÁRVORE, e uma vez ao mostrá-la: `set_shown`), PRESERVANDO a escolha (por `item_id`) e o foco. NÃO abre nem fecha a tela, NÃO lê o relógio e NÃO envia pedido nenhum: só CONSULTA a ponte (`peek_sale_offers`, pelo modelo). Quem ENVIA `request_sell_item` é a `MarketView`, ouvindo `sell_requested`, e a resposta volta por `show_reply` (a única que escreve na linha de resultado; a
## página só mostra o texto da CHAVE que a ponte devolveu, nunca decide sucesso ou falha). NENHUMA regra de jogo aqui: "equipada", valor e fundos são da ponte (`sellable`, `refusal_key`, `item_value`, `paid`); a linha não vendável mostra o motivo e o botão Vender fica DESATIVADO. O botão Vender NÃO chama a ponte: só abre a confirmação (`SaleConfirm`) e só o "Vender" dela, UMA vez, faz a página emitir `sell_requested`.

## Chaves de texto da página (as frases moram em data/text/pt_br.json). O nome da peça e o da faixa são as MESMAS chaves da oficina e da mochila (`WorkshopView`): "Espada (Comum)" é `pack_item`.
const KEY_TITLE: String = "ui.sale.title"
const KEY_FUNDS: String = "ui.market.funds"
const KEY_MARKET_FUNDS: String = "ui.sale.market_funds"
const KEY_QUALITY: String = "ui.sale.quality"
const KEY_SELL: String = "ui.sale.sell"
const KEY_EMPTY: String = "ui.sale.empty"
const KEY_UNAVAILABLE: String = "ui.sale.unavailable"
const KEY_HINTS: String = "ui.sale.hints"
const KEY_CLOSE: String = "ui.market.close"
const KEY_ITEM_NAME: String = WorkshopView.KEY_ITEM_NAME
const KEY_QUALITY_TIER: String = WorkshopView.KEY_QUALITY_TIER
const KEY_PACK_ITEM: String = WorkshopView.KEY_PACK_ITEM
## O título de cada coluna da lista.
const COLUMN_KEYS: Dictionary[int, String] = {
	SaleLayout.COLUMN_ITEM: "ui.sale.column_item",
	SaleLayout.COLUMN_TIER: "ui.sale.column_tier",
	SaleLayout.COLUMN_VALUE: "ui.sale.column_value",
	SaleLayout.COLUMN_PAID: "ui.sale.column_paid",
	SaleLayout.COLUMN_STATUS: "ui.sale.column_status",
}

## Sai quando o botão "Fechar" da página é apertado; quem fecha a tela é a `MarketView`.
signal close_requested
## Sai UMA vez quando o "Vender" do painel de confirmação é apertado, trazendo a peça perguntada; quem ENVIA o pedido é a `MarketView`, nunca a página.
signal sell_requested(item_id: int)

var _bridge: SimBridge
var _texts: UiText
var _actor_id: int = IdGenerator.NO_ID
var _market_id: int = IdGenerator.NO_ID
var _is_paused: bool = false
var _funds: int = 0
var _is_unavailable: bool = false
var _layout: SaleLayout = SaleLayout.new()
var _confirm: SaleConfirm = SaleConfirm.new()
var _model: SaleViewModel = SaleViewModel.new()
var _rows: Dictionary[int, SaleViewModel.Row] = {}
var _chosen: int = IdGenerator.NO_ID
var _asked: int = IdGenerator.NO_ID
var _asked_name: String = ""


## Cria os nós da página sob `parent` (a coluna do painel do mercado, onde ela é IRMÃ das outras páginas e nasce ESCONDIDA), escreve os textos e liga os cliques. Chamar uma vez. Fechar usa o texto `ui.market.close`.
func setup(bridge: SimBridge, texts: UiText, actor_id: int, parent: Control) -> void:
	_bridge = bridge
	_texts = texts
	_actor_id = actor_id
	_layout.build(parent)
	_confirm.build(_layout.page, _texts)
	_layout.title.text = _texts.get_text(KEY_TITLE)
	for column: int in COLUMN_KEYS:
		_layout.list.set_column_title(column, _texts.get_text(COLUMN_KEYS[column]))
	_layout.sell_button.text = _texts.get_text(KEY_SELL)
	_layout.close_button.text = _texts.get_text(KEY_CLOSE)
	_layout.hints.text = _texts.get_text(KEY_HINTS)
	_layout.sell_button.pressed.connect(_ask)
	_layout.close_button.pressed.connect(close_requested.emit)
	_layout.list.item_selected.connect(_choose)
	_confirm.confirmed.connect(_on_confirmed)
	_confirm.cancelled.connect(_refocus)
	_update_actions()


## Abre a página: apaga a linha de resultado (o `refresh` que vem em seguida a refaz se a consulta falhar).
func open() -> void:
	_layout.result.text = ""
	_is_unavailable = false


## Mostra ou esconde a página. Só `visible` muda: nenhum nó muda de pai. Ao MOSTRAR, com a tela aberta (visível na árvore), refaz a consulta na hora (a lista nunca aparece velha); esconder fecha o painel de confirmação sozinho (o `hidden` dele), sem enviar.
func set_shown(is_shown: bool) -> void:
	_layout.page.visible = is_shown
	if is_shown and _layout.page.is_visible_in_tree():
		_reload()


## A lista que recebe o foco quando a página é escolhida.
func main_list() -> Tree:
	return _layout.list


## Esc (`ui_cancel`) e `interact` só cancelam o painel de confirmação aberto: devolve verdadeiro se ele estava aberto e cancelou. A `MarketView` o chama no início do `_input` e, com verdadeiro, cede a vez: a tela só fecha com o painel já fechado.
func consume_cancel(event: InputEvent) -> bool:
	return _confirm.consume_cancel(event)


## Guarda o mercado, o relógio e o dinheiro do jogador (`funds`, o que a aba de mercado já leu) e, com a página visível na árvore, refaz a consulta das ofertas e a lista, PRESERVANDO a escolha (por `item_id`) e o foco. Falhou (sem jogo ou sem conta): lista vazia, sem número da leitura anterior, e `ui.sale.unavailable` na linha de resultado. `is_paused` é o relógio pausado, lido pela
## `MarketView` como faz para Comprar e Vender: pausado, o Vender fica desativado e o painel de confirmação aberto se FECHA sozinho, sem enviar. Os outros motivos (a peça sumiu, o mercado perdeu os fundos) NÃO fecham o painel: a ponte recusa o pedido e o texto da recusa aparece.
func refresh(market_id: int, is_paused: bool, funds: int) -> void:
	_market_id = market_id
	_is_paused = is_paused
	_funds = funds
	if _layout.page.is_visible_in_tree():
		_reload()
	_confirm.keep_if(not _is_paused)


## Escreve a resposta de um pedido na linha de resultado: o texto da `text_key` que a ponte devolveu, com a peça (nome e nível, como foi perguntada) e o que o mercado pagou. SÓ escreve: quem envia o pedido é a `MarketView`.
func show_reply(reply: BridgePlayerSalesReplies.SellItemReply) -> void:
	_layout.result.text = _texts.get_text(reply.text_key, {"item": _asked_name, "paid": reply.paid})
	_is_unavailable = false
	_asked_name = ""


func _reload() -> void:
	var is_valid: bool = _model.refresh(_bridge, _actor_id, _market_id)
	var listed: Array[SaleViewModel.Row] = _model.rows()
	_rows.clear()
	for row: SaleViewModel.Row in listed:
		_rows[row.item_id] = row
	if not _rows.has(_chosen):
		_chosen = listed[0].item_id if not listed.is_empty() else IdGenerator.NO_ID
	_layout.funds.text = _texts.get_text(KEY_FUNDS, {"funds": _funds}) if is_valid else ""
	_layout.market_funds.text = _texts.get_text(KEY_MARKET_FUNDS, {"funds": _model.market_funds()}) if is_valid else ""
	if is_valid:
		_fill_list(listed)
		if _is_unavailable:
			_layout.result.text = ""
			_is_unavailable = false
	else:
		_layout.list.clear()
		_layout.result.text = _texts.get_text(KEY_UNAVAILABLE)
		_is_unavailable = true
	_update_actions()


## O ÚNICO lugar que decide o botão Vender: só com a linha escolhida VENDÁVEL (o que a ponte disse) e o relógio andando.
func _update_actions() -> void:
	var row: SaleViewModel.Row = _rows.get(_chosen) as SaleViewModel.Row
	_layout.sell_button.disabled = _is_paused or row == null or not row.sellable


## O clique em Vender NÃO vende: abre a confirmação com a peça ESCOLHIDA e o que o mercado paga por ela, só se o botão está ativo (o clique de verdade nem chega num botão desativado, mas o sinal `pressed` pode ser emitido à mão).
func _ask() -> void:
	var row: SaleViewModel.Row = _rows.get(_chosen) as SaleViewModel.Row
	if _layout.sell_button.disabled or row == null:
		return
	_asked = row.item_id
	_asked_name = _label_of(row)
	_confirm.open(row.item_id, {"item": _asked_name, "paid": row.paid})


## O "Vender" do painel: só repassa a peça que foi perguntada, UMA vez (a segunda emissão do sinal, sem nova pergunta, não passa).
func _on_confirmed(item_id: int) -> void:
	if item_id != _asked or item_id == IdGenerator.NO_ID:
		return
	_asked = IdGenerator.NO_ID
	sell_requested.emit(item_id)


## O painel fechou por Voltar, Esc ou `interact`: o `SaleConfirm` já devolveu o foco a quem o tinha; se ninguém o tinha (ou quem tinha não aparece mais), ele vai ao botão Vender da linha (ou, desligado, à lista da aba), então o teclado nunca fica sem foco.
func _refocus() -> void:
	if _layout.page.get_viewport().gui_get_focus_owner() != null:
		return
	var target: Control = _layout.sell_button
	if _layout.sell_button.disabled:
		target = _layout.list
	if target.is_visible_in_tree():
		target.grab_focus()


## A linha que acabou de ser escolhida passa a ser A escolhida.
func _choose() -> void:
	var item: TreeItem = _layout.list.get_selected()
	if item == null:
		return
	_chosen = int(item.get_metadata(SaleLayout.COLUMN_ITEM))
	_update_actions()


## Refaz a lista: uma linha por peça (o `item_id` fica no metadado da primeira coluna) e a escolhida volta a ser escolhida; lista vazia mostra a mensagem da chave, numa linha que não se escolhe. [LIM] Refazer a lista reinicia a rolagem (aceito, como na de contratos: a escolha e o foco sobrevivem).
func _fill_list(rows: Array[SaleViewModel.Row]) -> void:
	var tree: Tree = _layout.list
	tree.clear()
	var root: TreeItem = tree.create_item()
	if rows.is_empty():
		var note: TreeItem = tree.create_item(root)
		note.set_text(SaleLayout.COLUMN_ITEM, _texts.get_text(KEY_EMPTY))
		note.set_expand_right(SaleLayout.COLUMN_ITEM, true)
		for column: int in SaleLayout.COLUMN_COUNT:
			note.set_selectable(column, false)
		return
	for row: SaleViewModel.Row in rows:
		var item: TreeItem = tree.create_item(root)
		item.set_metadata(SaleLayout.COLUMN_ITEM, row.item_id)
		item.set_text(SaleLayout.COLUMN_ITEM, _texts.get_text(KEY_ITEM_NAME % row.def_id))
		item.set_text(SaleLayout.COLUMN_TIER, _texts.get_text(KEY_QUALITY, {"tier": _tier_name_of(row), "value": row.quality}))
		if row.has_numbers():
			item.set_text(SaleLayout.COLUMN_VALUE, str(row.item_value))
			item.set_text(SaleLayout.COLUMN_PAID, str(row.paid))
		if not row.sellable and not row.refusal_key.is_empty():
			item.set_text(SaleLayout.COLUMN_STATUS, _texts.get_text(row.refusal_key))
		if row.item_id == _chosen:
			item.select(SaleLayout.COLUMN_ITEM)


## "Espada (Comum)": o nome e a faixa pelas chaves da oficina.
func _label_of(row: SaleViewModel.Row) -> String:
	return _texts.get_text(KEY_PACK_ITEM, {"item": _texts.get_text(KEY_ITEM_NAME % row.def_id), "tier": _tier_name_of(row)})


func _tier_name_of(row: SaleViewModel.Row) -> String:
	return _texts.get_text(KEY_QUALITY_TIER % row.quality_tier)
