class_name Gather2CardData
extends RefCounted
## O que o cartão da coleta mostra (cartão no canto, escolhido por Arthur em 08/12/2026): só o id da imagem, a fração da barra e frases já prontas, sem regra de jogo. Quem monta o cartão decide o momento e escreve as frases; o cartão só desenha.

## O momento. COLLECTING é a coleta andando (com barra e botão de parar); DELIVERED é o resultado da entrega e STOPPED é a coleta cancelada (o jogador parou ou se afastou): nos dois últimos não há barra nem botão.
enum Moment { COLLECTING, DELIVERED, STOPPED }

var moment: Moment = Moment.COLLECTING
## O id da imagem do bem (o mesmo do inventário); vazio quando não há imagem a mostrar (a coleta cancelada).
var good_id: String = ""
var title: String = ""
## A linha logo abaixo do nome: o que falta e quanto rende; na entrega, o que o jogador leva e o peso.
var lead: String = ""
## O quanto já andou, de 0.0 a 1.0; só vale com `moment` COLLECTING.
var progress: float = 0.0
## As linhas de baixo: o estoque do ponto e, na entrega, a linha da perícia.
var notes: Array[String] = []
## O texto do botão de parar; só aparece com `moment` COLLECTING.
var stop_text: String = ""
