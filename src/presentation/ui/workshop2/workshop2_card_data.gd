class_name Workshop2CardData
extends RefCounted
## O que UM cartão do quadro de receitas da oficina mostra (oficina B, escolhida por Arthur em 08/12/2026): só ids e frases já prontas, sem regra de jogo. Quem monta o quadro decide o estado a partir do que a ponte devolveu e traz as frases do `UiText`; o cartão só desenha.

## O estado do cartão. Só PRONTA liga o botão: FALTA é material insuficiente, TRAVADA é receita ainda desconhecida e IMPEDIDA é a oficina ocupada, pausada ou indisponível.
enum State { READY, LACKS, LOCKED, BLOCKED }


## Uma linha do cartão: a legenda, o valor e, quando houver, a figura do material ao lado da legenda.
class Row:
	extends RefCounted
	var caption: String
	var value: String
	var icon_id: String

	func _init(caption_text: String, value_text: String, icon: String = "") -> void:
		caption = caption_text
		value = value_text
		icon_id = icon


var recipe_id: String = ""
## O id da imagem do item que a receita faz (o mesmo do inventário).
var item_id: String = ""
var title: String = ""
var rows: Array[Row] = []
var state: State = State.READY
## Por que o botão está apagado; vazio quando está ligado.
var reason: String = ""
var make_text: String = ""
