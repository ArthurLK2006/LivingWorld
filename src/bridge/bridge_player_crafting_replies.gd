class_name BridgePlayerCraftingReplies
extends RefCounted
## Tipos de resposta da FABRICAÇÃO do JOGADOR na ponte (LW-148 T5b2; contrato em docs/modules/economy.md, 18.11, e docs/modules/character.md, E10). Como em `BridgePlayerGatheringReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado e sem regra de jogo: é o lugar dos tipos e da tabela das chaves de texto (DEC-036: a resposta traz a CHAVE, nunca o texto). As chaves `craft.*` são o contrato com a interface (T6), que cria os textos em `data/text/pt_br.json`; a ponte não escreve texto nenhum.

## As chaves do texto do sucesso de cada comando e a de reserva da recusa.
const KEY_STARTED: String = "craft.started"
const KEY_FINISHED: String = "craft.finished"
const FALLBACK_KEY: String = "craft.failed"
## A chave de cada recusa que tem texto próprio, pelo código de quem recusou (o `character`, a economia, o `world` ou a ponte). Os outros códigos (receita desconhecida, `ECON_NO_ACTIVITY`, `ECON_NO_DELIVERY`, `ECON_INTEGRITY_FAULT`, ator desconhecido...) usam `FALLBACK_KEY`.
const FAILURE_KEYS: Dictionary[String, String] = {
	CharacterModule.CODE_RECIPE_LOCKED: "craft.locked",
	CharacterModule.CODE_TOO_HEAVY: "craft.too_heavy",
	EconomyCodes.INSUFFICIENT_GOODS: "craft.no_material",
	EconomyCodes.ACTIVITY_BUSY: "craft.busy",
	EconomyCodes.ACTIVITY_NOT_DONE: "craft.not_done",
	EconomyCodes.FORGE_FAILED: "craft.forge_failed",
	InteractionService.CODE_TOO_FAR: "craft.too_far",
	BridgePlayerCrafting.CODE_NO_STATION: "craft.no_station",
}


## A chave do texto da recusa com o código dado (`FALLBACK_KEY` se o código não tem texto próprio).
static func failure_key(code: String) -> String:
	var key: String = FAILURE_KEYS.get(code, FALLBACK_KEY)
	return key


## O que desbloqueia uma receita, COPIADO dos dados dela (a ponte não decide nada): o patamar de `forging` que a conhece sozinha (`milestone_tier`) e o instrutor que a ensina por dinheiro (`instructor_occupation_id`, vazio se nenhum, e `instructor_price`).
class RecipeHint:
	extends RefCounted

	var milestone_tier: String
	var instructor_occupation_id: String
	var instructor_price: int

	func _init(unlocking_tier: String, teaching_occupation_id: String, teaching_price: int) -> void:
		milestone_tier = unlocking_tier
		instructor_occupation_id = teaching_occupation_id
		instructor_price = teaching_price


## Uma linha de `peek_recipes`: a receita (item, bem, quantidade do material, duração e estação), `held` (quanto do bem o jogador TEM agora, lido da economia), se o ator a conhece (`known`) e como (`known_by`: `milestone`, `instructor` ou `none`), a dica do que a destrava e a qualidade
## que a produção teria HOJE (`quality_preview`) com o nível dela (`quality_tier_preview`). Tudo vem do `character` (receita e conhecimento) e da economia (`held`), sem conta nova.
class RecipeEntry:
	extends RefCounted

	var recipe_id: String
	var item_def_id: String
	var good_id: String
	var quantity: int
	var held: int
	var duration_minutes: int
	var station_kind: String
	var known: bool
	var known_by: String
	var locked_hint: RecipeHint
	var quality_preview: int
	var quality_tier_preview: String
	## A saída em BEM da receita (18.14, R15 e R19), copiada da `RecipeView`: vazios e 0 na receita de item (que tem `item_def_id`); na receita de bem o `item_def_id` é vazio.
	var output_good_id: String
	var output_quantity: int

	func _init(recipe: RecipeView, units_held: int) -> void:
		recipe_id = recipe.recipe_id
		item_def_id = recipe.item_def_id
		good_id = recipe.good_id
		quantity = recipe.quantity
		held = units_held
		duration_minutes = recipe.duration_minutes
		station_kind = recipe.station_kind
		known = recipe.known
		known_by = recipe.known_by
		locked_hint = RecipeHint.new(recipe.milestone_tier, recipe.instructor_occupation_id, recipe.instructor_price)
		quality_preview = recipe.quality_preview
		quality_tier_preview = recipe.quality_tier_preview
		output_good_id = recipe.output_good_id
		output_quantity = recipe.output_quantity


## `peek_recipes`: as receitas do ator, SÓ LEITURA e em cópias, na ordem do arquivo do `character` (sem `text_key`: é consulta, não comando). `recipes` só vale se `result.ok`; ator desconhecido ou leitura que falhou (do `character` ou da economia): a falha como veio, nunca um número velho.
class RecipesReply:
	extends RefCounted

	var result: Result
	var recipes: Array[RecipeEntry]

	func _init(reply_result: Result, entries: Array[RecipeEntry] = []) -> void:
		result = reply_result
		recipes = entries


## `peek_craft`: a sessão de fabricação em andamento do ator, SÓ LEITURA e em cópia (sem `text_key`). `active` falso sem sessão `craft` (e então os outros campos ficam nos valores iniciais; uma coleta em curso NÃO é fabricação); com sessão: a receita, o item e o bem dela, a quantidade
## do material, o minuto da partida e o do fim e o que falta até o fim (0 depois dele). Os números da sessão são os de `peek_activity` da economia; `item_def_id` e `good_id` vêm da receita no `character`.
class CraftViewReply:
	extends RefCounted

	var result: Result
	var active: bool
	var recipe_id: String
	var item_def_id: String
	var good_id: String
	var quantity: int
	var started_minute: int
	var ends_minute: int
	var remaining_minutes: int
	## A saída em BEM da sessão (18.14, R16), a que `peek_activity` guardou na partida: vazios e 0 na sessão de item.
	var output_good_id: String
	var output_quantity: int

	func _init(reply_result: Result, is_active: bool = false, id_of_recipe: String = "", id_of_item: String = "", id_of_good: String = "", units: int = 0, minute_started: int = 0, minute_ending: int = 0, minutes_left: int = 0, id_of_output_good: String = "", output_units: int = 0) -> void:
		result = reply_result
		active = is_active
		recipe_id = id_of_recipe
		item_def_id = id_of_item
		good_id = id_of_good
		quantity = units
		started_minute = minute_started
		ends_minute = minute_ending
		remaining_minutes = minutes_left
		output_good_id = id_of_output_good
		output_quantity = output_units


## `peek_craft_skill`: a habilidade de forja (`forging`) do ator, SÓ LEITURA e em cópia (LW-148 T6): o nível, os pontos e o id do patamar (`apprentice`, `professional` ou `master`). Os três só valem se `result.ok`; ator desconhecido ou habilidade ausente: a falha do `character`, nos valores iniciais.
class CraftSkillReply:
	extends RefCounted

	var result: Result
	var level: int
	var points: int
	var tier: String

	func _init(reply_result: Result, current_level: int = 0, current_points: int = 0, current_tier: String = "") -> void:
		result = reply_result
		level = current_level
		points = current_points
		tier = current_tier


## `request_start_craft`: o desfecho de PARTIR a sessão. `ends_minute` (o minuto de simulação em que ela termina) só vale se `result.ok`. `text_key` é SEMPRE a chave do texto a mostrar, nunca o texto: no sucesso, `craft.started`; na recusa, a do código (`FAILURE_KEYS`) ou a de reserva.
class StartCraftReply:
	extends RefCounted

	var result: Result
	var recipe_id: String
	var ends_minute: int
	var text_key: String
	## A saída em BEM da receita (18.14, R16), do plano do `character`: vazios e 0 na receita de item; só valem se `result.ok`.
	var output_good_id: String
	var output_quantity: int

	func _init(reply_result: Result, id_of_recipe: String = "", end_minute: int = 0, id_of_output_good: String = "", output_units: int = 0) -> void:
		result = reply_result
		recipe_id = id_of_recipe
		ends_minute = end_minute
		output_good_id = id_of_output_good
		output_quantity = output_units
		text_key = BridgePlayerCraftingReplies.KEY_STARTED if reply_result.ok else BridgePlayerCraftingReplies.failure_key(reply_result.code)


## `request_finish_craft`: o desfecho de TERMINAR a sessão. `recipe_id`, `item_def_id` (o item entregue, UM por sessão), `good_id` e `quantity` (as unidades do MATERIAL que a conclusão destruiu) só valem se `result.ok`; são os da economia (`CraftResult`). `text_key` como em `StartCraftReply`:
## no sucesso, `craft.finished`; na recusa, a do código (inclusive `ECON_FORGE_FAILED` e `ECON_INTEGRITY_FAULT`, que a ponte repassa sem reescrever) ou a de reserva.
class FinishCraftReply:
	extends RefCounted

	var result: Result
	var recipe_id: String
	var item_def_id: String
	var good_id: String
	var quantity: int
	var text_key: String
	## A saída em BEM que a conclusão criou (18.14, R17), com o motivo `produced`: vazios e 0 na receita de item; na de bem o `item_def_id` é vazio. Só valem se `result.ok`.
	var output_good_id: String
	var output_quantity: int

	func _init(reply_result: Result, crafted_recipe_id: String = "", crafted_item_def_id: String = "", used_good_id: String = "", used_quantity: int = 0, made_good_id: String = "", made_quantity: int = 0) -> void:
		result = reply_result
		recipe_id = crafted_recipe_id
		item_def_id = crafted_item_def_id
		good_id = used_good_id
		quantity = used_quantity
		output_good_id = made_good_id
		output_quantity = made_quantity
		text_key = BridgePlayerCraftingReplies.KEY_FINISHED if reply_result.ok else BridgePlayerCraftingReplies.failure_key(reply_result.code)
