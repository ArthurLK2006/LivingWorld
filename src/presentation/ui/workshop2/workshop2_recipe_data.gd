class_name Workshop2RecipeData
extends RefCounted
## O que a oficina (estilo B) mostra de UMA receita: a casa da lista (imagem, nome, marca de estado) e o detalhe (o que faz, o que gasta, qualidade, tempo e por que não dá). Só ids e frases já prontas, sem regra de jogo: quem monta decide o estado a partir da leitura da ponte (`Workshop2Presenter`).

## O estado da receita. Só READY liga o botão: LACKS é material insuficiente, LOCKED é receita ainda desconhecida e BLOCKED é a oficina ocupada ou pausada.
enum State { READY, LACKS, LOCKED, BLOCKED }


## Uma linha do detalhe: a legenda, o valor, a figura do material (vazia = sem figura) e se falta (o valor sai na cor de aviso).
class Row:
	extends RefCounted
	var caption: String
	var value: String
	var icon_id: String
	var is_lacking: bool

	func _init(caption_text: String, value_text: String, icon: String = "", lacking: bool = false) -> void:
		caption = caption_text
		value = value_text
		icon_id = icon
		is_lacking = lacking


var recipe_id: String = ""
## O id da imagem do que é feito (o mesmo do inventário): a peça ou o bem.
var image_id: String = ""
var title: String = ""
## "Produz: 1 × Espada".
var produces: String = ""
## O que a receita gasta, uma linha por material.
var inputs: Array[Row] = []
## Qualidade e tempo.
var facts: Array[Row] = []
var state: State = State.READY
## Por que o botão está apagado; vazio quando está ligado.
var reason: String = ""
var make_text: String = ""
## É a receita que a oficina está fazendo agora (andando ou pronta para concluir).
var is_current: bool = false
var is_done: bool = false


## Uma assinatura de tudo o que a tela escreve: a tela só reescreve a receita quando ela muda (o foco sobrevive às leituras seguidas).
func digest() -> String:
	var lines: Array[String] = []
	for row: Row in inputs + facts:
		lines.append("%s|%s|%s|%s" % [row.caption, row.value, row.icon_id, row.is_lacking])
	return str([recipe_id, image_id, title, produces, state, reason, make_text, is_current, is_done, lines])
