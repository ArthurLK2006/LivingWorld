class_name Market2Presenter
extends RefCounted
## As FRASES e os estados que a tela de mercado no estilo B escreve (UI-B4), a partir do `Market2Model`: cada linha das duas listas e a barra de pedido. Só por chave (`UiText`); nenhuma conta de jogo (os números vêm prontos do modelo). Sem nó: a tela só copia o que sai daqui.

## O tom do segundo valor de uma linha: a palavra ("em falta", "não compra", "sem caixa") sempre vem junto, a cor só reforça.
enum Tone { NORMAL, MUTED, WARN }

const KEY_GOOD_NAME: String = "good.%s.name"
const KEY_SHORTAGE: String = "ui.market.shortage"
const KEY_NOT_BUYING: String = "ui.market.not_buying"
const KEY_NO_CASH: String = "ui.market.no_cash"
const KEY_AVERAGE: String = "ui.market.average"
const KEY_FUNDS_CHANGE: String = "ui.market.funds_change"
const KEY_PRICE_RISES: String = "ui.market.price_rises"
const KEY_PRICE_DROPS: String = "ui.market.price_drops"
const KEY_BUY: String = "ui.market.buy"
const KEY_SELL: String = "ui.market.sell"
const KEY_TITLE_OF: String = "ui.market.title_of"
const KEY_SETTLEMENT_NAME: String = "settlement.%s.name"
## Comprando ou vendendo mais de uma unidade, a nota de preço só aparece de 2 em diante.
const NOTE_FROM_QUANTITY: int = 2


## O que uma linha das listas mostra: a imagem e o nome do bem e dois valores (o primeiro é o preço de compra ou o que o jogador leva; o segundo, o estoque ou o que ele recebe).
class Cells:
	extends RefCounted

	var good_id: String = ""
	var image_id: String = ""
	var title: String = ""
	var first: String = ""
	var second: String = ""
	var second_tone: Market2Presenter.Tone = Market2Presenter.Tone.NORMAL


## O que a barra de pedido mostra. `can_act` liga o botão: a cotação deu certo, nenhum aviso barra e o relógio anda. Sem bem escolhido (ou modelo inválido), tudo vazio e o botão desligado.
class Order:
	extends RefCounted

	var good_id: String = ""
	var side: String = ""
	var image_id: String = ""
	var title: String = ""
	var average: String = ""
	var note: String = ""
	var total: String = ""
	var funds_change: String = ""
	var warning: String = ""
	var action_text: String = ""
	var can_act: bool = false


## O título da tela: "Mercado · <povoado>" quando o texto do nome do povoado existe; senão, só "Mercado".
static func title(settlement_id: String, texts: UiText) -> String:
	var key: String = KEY_SETTLEMENT_NAME % settlement_id
	if texts.has_key(key):
		return texts.get_text(KEY_TITLE_OF, {"settlement": texts.get_text(key)})
	return texts.get_text(MarketView.KEY_TITLE)


## A linha da página "O mercado vende": o preço da unidade e o estoque (com "em falta" escrito quando falta).
static func sell_cells(line: Market2Model.Line, texts: UiText) -> Cells:
	var made: Cells = _cells(line.good_id, texts)
	made.first = str(line.ask)
	if line.is_in_shortage:
		made.second = texts.get_text(KEY_SHORTAGE, {"stock": line.stock})
		made.second_tone = Tone.WARN
	else:
		made.second = str(line.stock)
	return made


## A linha da página "Você leva": quanto o jogador leva e o que recebe por UMA unidade; sem preço, a palavra do motivo ("não compra" ou "sem caixa").
static func carry_cells(line: Market2Model.Line, texts: UiText) -> Cells:
	var made: Cells = _cells(line.good_id, texts)
	made.first = str(line.owned)
	if line.refusal.is_empty():
		made.second = str(line.receive)
	else:
		made.second = texts.get_text(KEY_NO_CASH if line.refusal == Market2Model.KEY_MARKET_NO_FUNDS else KEY_NOT_BUYING)
		made.second_tone = Tone.MUTED
	return made


## A barra de pedido de `quantity` unidades de `good_id` no lado `side`. Cotação recusada: sem total nem média, o aviso da recusa e o dinheiro como está. Com aviso (sem dinheiro, sem o bem, mercado sem caixa), o total aparece mas o dinheiro "depois" não.
static func order(model: Market2Model, good_id: String, quantity: int, side: String, texts: UiText, is_paused: bool) -> Order:
	var made: Order = Order.new()
	made.side = side
	made.action_text = texts.get_text(KEY_BUY if side == Market2Model.SIDE_BUY else KEY_SELL)
	var line: Market2Model.Line = model.line_of(good_id)
	if line == null or not model.is_valid():
		return made
	made.good_id = good_id
	made.image_id = good_id
	made.title = texts.get_text(KEY_GOOD_NAME % good_id)
	var verdict: Market2Model.Verdict = model.verdict(good_id, quantity, side)
	made.funds_change = str(model.funds())
	if verdict.quoted:
		made.total = str(verdict.total)
		made.average = texts.get_text(KEY_AVERAGE, {"average": verdict.average})
		made.note = _price_note(line, quantity, side, verdict, texts)
		# Com aviso o pedido não sai: o "depois" seria um número que nunca acontece (até negativo), então fica só o dinheiro de agora.
		if verdict.is_clear():
			made.funds_change = texts.get_text(KEY_FUNDS_CHANGE, {"before": model.funds(), "after": verdict.funds_after})
	if not verdict.warning_key.is_empty():
		made.warning = texts.get_text(verdict.warning_key)
	made.can_act = verdict.is_clear() and not is_paused
	return made


## O aviso de que a conta muda com a quantidade: comprar mais sobe a média acima do preço da unidade; vender mais a derruba abaixo do que se recebe pela primeira.
static func _price_note(line: Market2Model.Line, quantity: int, side: String, verdict: Market2Model.Verdict, texts: UiText) -> String:
	if quantity < NOTE_FROM_QUANTITY:
		return ""
	if side == Market2Model.SIDE_BUY:
		return texts.get_text(KEY_PRICE_RISES) if verdict.average > line.ask else ""
	return texts.get_text(KEY_PRICE_DROPS) if line.receive > 0 and verdict.average < line.receive else ""


static func _cells(good_id: String, texts: UiText) -> Cells:
	var made: Cells = Cells.new()
	made.good_id = good_id
	made.image_id = good_id
	made.title = texts.get_text(KEY_GOOD_NAME % good_id)
	return made
