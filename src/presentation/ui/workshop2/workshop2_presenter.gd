class_name Workshop2Presenter
extends RefCounted
## Traduz a leitura da oficina (`WorkshopViewModel`, a MESMA da tela de hoje) nos cartões do quadro de receitas: as frases, as linhas e o ESTADO de cada cartão. Sem nó e sem regra de jogo: só compara o que a ponte já devolveu (a receita é conhecida? quanto há do material? há sessão?) para o jogador ver, ANTES de apertar, por que o botão Fabricar está apagado.
## A receita travada diz só o patamar que a destrava: preço de instrutor e outras formas de aprender não são anunciados (DEC-243; P26).

const KEY_CARD_QUALITY: String = "ui.craft.card_quality"
const KEY_CARD_QUALITY_VALUE: String = "ui.craft.card_quality_value"
const KEY_CARD_MATERIAL: String = "ui.craft.card_material"
const KEY_CARD_TIME: String = "ui.craft.card_time"
const KEY_CARD_HELD: String = "ui.craft.card_held"
const KEY_NEEDS_TIER: String = "ui.craft.needs_tier"
const KEY_MISSING: String = "ui.craft.missing"
const KEY_MISSING_ONE: String = "ui.craft.missing_one"


## Um cartão por receita, na ordem da leitura; nenhum se a leitura falhou (a tela diz "indisponível", como a de hoje).
static func cards(model: WorkshopViewModel, texts: UiText, is_paused: bool) -> Array[Workshop2CardData]:
	var made: Array[Workshop2CardData] = []
	if not model.is_valid():
		return made
	for recipe: WorkshopViewModel.RecipeRow in model.recipes():
		made.append(card(recipe, model, texts, is_paused))
	return made


static func card(recipe: WorkshopViewModel.RecipeRow, model: WorkshopViewModel, texts: UiText, is_paused: bool) -> Workshop2CardData:
	var data: Workshop2CardData = Workshop2CardData.new()
	data.recipe_id = recipe.recipe_id
	data.item_id = recipe.item_def_id
	data.title = _item_name(recipe.item_def_id, texts)
	data.make_text = texts.get_text(WorkshopView.KEY_MAKE)
	data.rows = _rows(recipe, texts)
	_decide_state(data, recipe, model, texts, is_paused)
	return data


## A ordem importa: travada primeiro (não adianta falar do material de uma receita que o jogador não conhece), depois ocupada (sessão andando ou pronta, com a frase de progresso de hoje), pausada, falta de material e, por fim, pronta. O botão só liga em PRONTA: é o que o painel de hoje faz, mais a falta de material, que hoje só aparece depois de apertar.
static func _decide_state(data: Workshop2CardData, recipe: WorkshopViewModel.RecipeRow, model: WorkshopViewModel, texts: UiText, is_paused: bool) -> void:
	if not recipe.is_known:
		data.state = Workshop2CardData.State.LOCKED
		if not recipe.milestone_tier.is_empty():
			data.reason = texts.get_text(KEY_NEEDS_TIER, {"tier": texts.get_text(WorkshopView.KEY_TIER % recipe.milestone_tier)})
	elif model.is_active():
		data.state = Workshop2CardData.State.BLOCKED
		data.reason = texts.get_text(WorkshopView.KEY_PROGRESS, {"item": _item_name(model.item_def_id(), texts), "percent": model.percent()})
	elif is_paused:
		data.state = Workshop2CardData.State.BLOCKED
	elif recipe.held < recipe.quantity:
		data.state = Workshop2CardData.State.LACKS
		var missing: int = recipe.quantity - recipe.held
		data.reason = texts.get_text(KEY_MISSING_ONE if missing == 1 else KEY_MISSING, {"amount": missing, "good": _good_name(recipe.good_id, texts)})


## Qualidade, material (o bem, a quantidade pedida e quanto o jogador tem) e tempo, nessa ordem.
static func _rows(recipe: WorkshopViewModel.RecipeRow, texts: UiText) -> Array[Workshop2CardData.Row]:
	var quality_tier: String = texts.get_text(WorkshopView.KEY_QUALITY_TIER % recipe.quality_tier_preview)
	var material: String = texts.get_text(KEY_CARD_MATERIAL, {"good": _good_name(recipe.good_id, texts), "quantity": recipe.quantity})
	var rows: Array[Workshop2CardData.Row] = []
	rows.append(Workshop2CardData.Row.new(texts.get_text(KEY_CARD_QUALITY), texts.get_text(KEY_CARD_QUALITY_VALUE, {"tier": quality_tier, "value": recipe.quality_preview})))
	rows.append(Workshop2CardData.Row.new(material, texts.get_text(KEY_CARD_HELD, {"held": recipe.held}), recipe.good_id))
	rows.append(Workshop2CardData.Row.new(texts.get_text(KEY_CARD_TIME), texts.get_text(WorkshopView.KEY_DURATION, {"minutes": recipe.duration_minutes})))
	return rows


static func _item_name(def_id: String, texts: UiText) -> String:
	return texts.get_text(WorkshopView.KEY_ITEM_NAME % def_id)


static func _good_name(good_id: String, texts: UiText) -> String:
	return texts.get_text(WorkshopView.KEY_GOOD_NAME % good_id)
