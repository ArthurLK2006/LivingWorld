class_name Gather2Presenter
extends RefCounted
## Traduz a leitura da coleta de hoje (`GatherViewModel`, a mesma da `GatherView`) e o resultado da entrega nos dados do cartão da coleta (`Gather2CardData`): as frases (só por chave de texto, `UiText`) e o momento de cada cartão. Sem regra de jogo, sem nó e sem ponte: só lê o modelo que lhe dão.
## Quem decide QUANDO mostrar cada cartão, relê o modelo e entrega a coleta pronta é a tela (a ligação vem depois, em outra fatia).

## As chaves novas do cartão (`data/text/pt_br.json`) e as que a tela de hoje já usa. O estoque tem uma frase por bem (`ui.gather.stock.<bem>`): um bem novo ganha a sua só com uma linha de texto; sem ela vale a geral.
const KEY_REMAINING: String = "ui.gather.remaining"
const KEY_REMAINING_ONE: String = "ui.gather.remaining_one"
const KEY_STOCK: String = "ui.gather.stock.%s"
const KEY_STOCK_OTHER: String = "ui.gather.stock_other"
const KEY_STOP: String = "ui.gather.stop"
const KEY_STOPPED: String = "ui.gather.stopped"
const KEY_RESULT: String = "ui.gather.result"
const KEY_CARRYING: String = "ui.gather.carrying"
const KEY_SKILL: String = "ui.gather.skill"
const KEY_TIER: String = "ui.gather.tier.%s"
const KEY_GOOD_NAME: String = "good.%s.name"
## Falta exatamente isto de minuto: a frase vai para o singular ("falta 1 min").
const ONE_MINUTE: int = 1


## A coleta andando: o nome do material, o que falta e quanto rende, a fração da barra, o estoque do ponto e o botão de parar. O estoque é o do nó que o jogador está coletando; sem esse nó na leitura, a linha não aparece.
static func collecting(model: GatherViewModel, texts: UiText) -> Gather2CardData:
	var data: Gather2CardData = Gather2CardData.new()
	data.moment = Gather2CardData.Moment.COLLECTING
	data.good_id = model.good_id()
	data.title = texts.get_text(KEY_GOOD_NAME % model.good_id())
	var remaining_key: String = KEY_REMAINING_ONE if model.remaining_minutes() == ONE_MINUTE else KEY_REMAINING
	data.lead = texts.get_text(remaining_key, {"minutes": model.remaining_minutes(), "quantity": model.quantity()})
	data.progress = model.progress()
	var node: GatherViewModel.NodeRow = _node_of(model)
	if node != null:
		var stock_key: String = KEY_STOCK % node.good_id
		if not texts.has_key(stock_key):
			stock_key = KEY_STOCK_OTHER
		data.notes = [texts.get_text(stock_key, {"stock": node.stock, "max": node.max_stock})] as Array[String]
	data.stop_text = texts.get_text(KEY_STOP)
	return data


## A entrega: o que veio, o que o jogador leva e o peso (com o modelo relido DEPOIS da entrega) e a linha da perícia. Se a ponte recusou a entrega, ou o ponto já estava vazio, vale a frase de hoje, sem mudança (`GatherViewModel.finish_key`).
static func delivered(reply: BridgePlayerGatheringReplies.FinishReply, model: GatherViewModel, texts: UiText) -> Gather2CardData:
	var key: String = GatherViewModel.finish_key(reply)
	if key != BridgePlayerGatheringReplies.KEY_FINISHED:
		return phrase(key, texts)
	var data: Gather2CardData = Gather2CardData.new()
	data.moment = Gather2CardData.Moment.DELIVERED
	data.good_id = reply.good_id
	var good_name: String = texts.get_text(KEY_GOOD_NAME % reply.good_id)
	data.title = texts.get_text(KEY_RESULT, {"quantity": reply.quantity, "good": good_name})
	data.lead = texts.get_text(KEY_CARRYING, {"held": _held(model, reply.good_id), "weight": model.weight(), "capacity": model.capacity()})
	if model.has_skill():
		var tier_name: String = texts.get_text(KEY_TIER % model.skill_tier())
		data.notes = [texts.get_text(KEY_SKILL, {"tier": tier_name, "level": model.skill_level(), "points": model.skill_points()})] as Array[String]
	return data


## Quanto entrou NAQUELE pedido de entrega. Na coleta uma a uma a resposta traz o total em `quantity` e a parte de agora em `delivered_now`; sem esse campo, é o total.
static func entered_now(reply: Object) -> int:
	var entered: Variant = reply.get(&"delivered_now")
	return int(reply.get(&"quantity")) if entered == null else int(entered)


## O "+N" que sobe do recurso: a quantidade e o nome do bem que entrou na mochila.
static func gain_text(good_id: String, quantity: int, texts: UiText) -> String:
	return texts.get_text(KEY_RESULT, {"quantity": quantity, "good": texts.get_text(KEY_GOOD_NAME % good_id)})


## Um cartão de uma frase só (a coleta cancelada, a recusa de hoje, o ponto vazio), sem imagem, barra nem botão. `key` é a chave da frase: `KEY_STOPPED` para "Coleta cancelada.".
static func phrase(key: String, texts: UiText) -> Gather2CardData:
	var data: Gather2CardData = Gather2CardData.new()
	data.moment = Gather2CardData.Moment.STOPPED
	data.title = texts.get_text(key)
	return data


static func _node_of(model: GatherViewModel) -> GatherViewModel.NodeRow:
	for row: GatherViewModel.NodeRow in model.nodes():
		if row.node_id == model.node_id():
			return row
	return null


static func _held(model: GatherViewModel, good_id: String) -> int:
	for line: GatherViewModel.PackLine in model.pack():
		if line.good_id == good_id:
			return line.quantity
	return 0
