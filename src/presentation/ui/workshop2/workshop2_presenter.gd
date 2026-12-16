class_name Workshop2Presenter
extends RefCounted
## Traduz a leitura da oficina (`WorkshopViewModel`, a MESMA da tela de hoje) nas receitas da oficina no estilo B: as frases, as linhas e o ESTADO de cada uma. Sem nó e sem regra de jogo: só compara o que a leitura já diz.
## A receita travada diz só o patamar que a destrava: preço de instrutor e outras formas de aprender não são anunciados (DEC-243; P26).
## O que a receita FAZ é a peça (`item_def_id`) ou, quando a leitura da Economia traz, um bem em quantidade (`output_good_id` e `output_quantity`): esses campos são lidos pelo nome, num só lugar (`_output_of`), para a tela já mostrar "Produz: 2 × Barra" quando eles chegarem sem depender deles até lá.

const KEY_PRODUCES: String = "ui.craft.produces"
const KEY_READY: String = "ui.craft.ready"
const KEY_CARD_QUALITY: String = "ui.craft.card_quality"
const KEY_CARD_QUALITY_VALUE: String = "ui.craft.card_quality_value"
const KEY_CARD_MATERIAL: String = "ui.craft.card_material"
const KEY_CARD_TIME: String = "ui.craft.card_time"
const KEY_CARD_HELD: String = "ui.craft.card_held"
const KEY_NEEDS_TIER: String = "ui.craft.needs_tier"
const KEY_MISSING: String = "ui.craft.missing"
const KEY_MISSING_ONE: String = "ui.craft.missing_one"
const PROP_OUTPUT_GOOD: StringName = &"output_good_id"
const PROP_OUTPUT_QUANTITY: StringName = &"output_quantity"


## O que a receita faz: a figura, o nome e a quantidade.
class Output:
	extends RefCounted
	var image_id: String = ""
	var name: String = ""
	var quantity: int = 1


## Uma receita por linha da leitura, na ordem dela; nenhuma se a leitura falhou (a tela diz "indisponível", como a de hoje).
static func recipes(model: WorkshopViewModel, texts: UiText, is_paused: bool) -> Array[Workshop2RecipeData]:
	var made: Array[Workshop2RecipeData] = []
	if not model.is_valid():
		return made
	for row: WorkshopViewModel.RecipeRow in model.recipes():
		made.append(recipe(row, model, texts, is_paused))
	return made


static func recipe(row: WorkshopViewModel.RecipeRow, model: WorkshopViewModel, texts: UiText, is_paused: bool) -> Workshop2RecipeData:
	var data: Workshop2RecipeData = Workshop2RecipeData.new()
	var output: Output = _output_of(row, texts)
	data.recipe_id = row.recipe_id
	data.image_id = output.image_id
	data.title = output.name
	data.produces = texts.get_text(KEY_PRODUCES, {"quantity": output.quantity, "name": output.name})
	data.make_text = texts.get_text(WorkshopView.KEY_MAKE)
	data.inputs = _inputs(row, texts)
	data.facts = _facts(row, texts)
	data.is_current = model.is_active() and row.recipe_id == model.recipe_id()
	data.is_done = data.is_current and model.is_done()
	_decide_state(data, row, model, texts, is_paused)
	return data


## A receita com que o quadro abre: a que está sendo feita (o detalhe mostra o andamento), senão a primeira que dá para fazer, senão a primeira; vazio se não há receita.
static func first_choice(options: Array[Workshop2RecipeData]) -> String:
	for data: Workshop2RecipeData in options:
		if data.is_current:
			return data.recipe_id
	for data: Workshop2RecipeData in options:
		if data.state == Workshop2RecipeData.State.READY:
			return data.recipe_id
	return options[0].recipe_id if not options.is_empty() else ""


## A ordem importa: travada primeiro (não adianta falar do material de uma receita que o jogador não conhece), depois ocupada (sessão andando ou pronta, com a frase de progresso de hoje), pausada, falta de material e, por fim, pronta.
static func _decide_state(data: Workshop2RecipeData, row: WorkshopViewModel.RecipeRow, model: WorkshopViewModel, texts: UiText, is_paused: bool) -> void:
	if not row.is_known:
		data.state = Workshop2RecipeData.State.LOCKED
		if not row.milestone_tier.is_empty():
			data.reason = texts.get_text(KEY_NEEDS_TIER, {"tier": texts.get_text(WorkshopView.KEY_TIER % row.milestone_tier)})
	elif model.is_active():
		data.state = Workshop2RecipeData.State.BLOCKED
		var item: String = _item_name(model.item_def_id(), texts)
		data.reason = texts.get_text(KEY_READY, {"item": item}) if model.is_done() else texts.get_text(WorkshopView.KEY_PROGRESS, {"item": item, "percent": model.percent()})
	elif is_paused:
		data.state = Workshop2RecipeData.State.BLOCKED
	elif row.held < row.quantity:
		data.state = Workshop2RecipeData.State.LACKS
		var missing: int = row.quantity - row.held
		data.reason = texts.get_text(KEY_MISSING_ONE if missing == 1 else KEY_MISSING, {"amount": missing, "good": _good_name(row.good_id, texts)})


## O material que a receita gasta (hoje um só): o bem e a quantidade pedida, quanto o jogador tem e a figura do bem.
static func _inputs(row: WorkshopViewModel.RecipeRow, texts: UiText) -> Array[Workshop2RecipeData.Row]:
	var caption: String = texts.get_text(KEY_CARD_MATERIAL, {"good": _good_name(row.good_id, texts), "quantity": row.quantity})
	var held: String = texts.get_text(KEY_CARD_HELD, {"held": row.held})
	var inputs: Array[Workshop2RecipeData.Row] = []
	inputs.append(Workshop2RecipeData.Row.new(caption, held, row.good_id, row.held < row.quantity))
	return inputs


## Qualidade e tempo, nessa ordem.
static func _facts(row: WorkshopViewModel.RecipeRow, texts: UiText) -> Array[Workshop2RecipeData.Row]:
	var tier: String = texts.get_text(WorkshopView.KEY_QUALITY_TIER % row.quality_tier_preview)
	var facts: Array[Workshop2RecipeData.Row] = []
	facts.append(Workshop2RecipeData.Row.new(texts.get_text(KEY_CARD_QUALITY), texts.get_text(KEY_CARD_QUALITY_VALUE, {"tier": tier, "value": row.quality_preview})))
	facts.append(Workshop2RecipeData.Row.new(texts.get_text(KEY_CARD_TIME), texts.get_text(WorkshopView.KEY_DURATION, {"minutes": row.duration_minutes})))
	return facts


## A saída: o bem em quantidade quando a leitura traz (`output_good_id`), senão a peça (uma).
static func _output_of(row: WorkshopViewModel.RecipeRow, texts: UiText) -> Output:
	var made: Output = Output.new()
	var good: Variant = row.get(PROP_OUTPUT_GOOD)
	if good is String and not (good as String).is_empty():
		var quantity: Variant = row.get(PROP_OUTPUT_QUANTITY)
		made.image_id = good as String
		made.name = _good_name(made.image_id, texts)
		made.quantity = maxi(1, quantity as int) if quantity is int else 1
		return made
	made.image_id = row.item_def_id
	made.name = _item_name(row.item_def_id, texts)
	return made


static func _item_name(def_id: String, texts: UiText) -> String:
	return texts.get_text(WorkshopView.KEY_ITEM_NAME % def_id)


static func _good_name(good_id: String, texts: UiText) -> String:
	return texts.get_text(WorkshopView.KEY_GOOD_NAME % good_id)
