class_name WorkshopViewModel
extends RefCounted
## Os DADOS da interface da oficina do jogador (LW-148 T6; contrato em docs/modules/presentation.md). Sem nó e sem texto: só números e ids, que a `WorkshopView` troca por frases e desenha. `refresh` lê a ponte (`peek_recipes`, `peek_craft`, `peek_craft_skill` e `peek_player_items`) e COPIA o que precisa: nenhuma resposta da ponte é guardada.
## Só lê e NÃO tem regra de jogo: se uma receita é CONHECIDA, quanto do material o jogador TEM e a qualidade prevista são o que a ponte devolveu (o modelo nunca decide nem recalcula); o progresso da sessão é conta de EXIBIÇÃO sobre o que a simulação decidiu (minuto da partida, do fim e quanto falta). Falhou (receitas ou sessão)? O modelo fica VAZIO e inválido: um número da leitura anterior nunca
## aparece como se fosse atual. Quem decide QUANDO atualizar é a tela; o modelo não tem relógio. A habilidade de forja (`peek_craft_skill`) e a lista de equipamentos (`peek_player_items`) são leituras OPCIONAIS: se uma falha o modelo segue válido, só sem aquela parte (`has_skill` ou `has_items` falso, sem número velho).

const PERCENT_FULL: int = 100


## Uma linha por receita (cópia de `RecipeEntry`): o item e o bem do material com a quantidade pedida e quanto o jogador TEM, a duração, se a ponte diz que ele a CONHECE, a dica do que a destrava (patamar e instrutor), a qualidade que a produção teria HOJE (o número e o id do patamar dela) e a saída em BEM (`output_good_id` e `output_quantity`: vazios e 0 na receita de item; na de bem o `item_def_id` é vazio).
class RecipeRow:
	extends RefCounted

	var recipe_id: String
	var item_def_id: String
	var good_id: String
	var quantity: int
	var held: int
	var duration_minutes: int
	var is_known: bool
	var milestone_tier: String
	var instructor_occupation_id: String
	var instructor_price: int
	var quality_preview: int
	var quality_tier_preview: String
	var output_good_id: String
	var output_quantity: int

	func _init(entry: BridgePlayerCraftingReplies.RecipeEntry) -> void:
		recipe_id = entry.recipe_id
		item_def_id = entry.item_def_id
		good_id = entry.good_id
		quantity = entry.quantity
		held = entry.held
		duration_minutes = entry.duration_minutes
		is_known = entry.known
		milestone_tier = entry.locked_hint.milestone_tier
		instructor_occupation_id = entry.locked_hint.instructor_occupation_id
		instructor_price = entry.locked_hint.instructor_price
		quality_preview = entry.quality_preview
		quality_tier_preview = entry.quality_tier_preview
		output_good_id = entry.output_good_id
		output_quantity = entry.output_quantity

	## A dica da receita travada diz que há instrutor que a ensina (a ocupação não é vazia).
	func has_instructor() -> bool:
		return not instructor_occupation_id.is_empty()

	## A receita entrega um BEM (o id do bem de saída não é vazio) em vez de um item.
	func produces_good() -> bool:
		return not output_good_id.is_empty()


## Uma instância de equipamento do jogador (cópia de `PlayerItemEntry`): o id dela, a definição, a qualidade, o id do patamar de qualidade e o slot em que está equipada (vazio = no inventário).
class ItemRow:
	extends RefCounted

	var item_id: int
	var def_id: String
	var quality: int
	var quality_tier: String
	var equipped_slot: String

	func _init(entry: BridgePlayerItemsReplies.PlayerItemEntry) -> void:
		item_id = entry.item_id
		def_id = entry.def_id
		quality = entry.quality
		quality_tier = entry.quality_tier
		equipped_slot = entry.equipped_slot


var _is_valid: bool = false
var _is_active: bool = false
var _recipe_id: String = ""
var _item_def_id: String = ""
var _good_id: String = ""
var _quantity: int = 0
var _output_good_id: String = ""
var _output_quantity: int = 0
var _started_minute: int = 0
var _ends_minute: int = 0
var _remaining_minutes: int = 0
var _progress: float = 0.0
var _percent: int = 0
var _has_skill: bool = false
var _skill_level: int = 0
var _skill_points: int = 0
var _skill_tier: String = ""
var _has_items: bool = false
var _recipes: Array[RecipeRow] = []
var _items: Array[ItemRow] = []


## Refaz o modelo inteiro (nunca soma à leitura anterior) para o jogador `actor_id`. Devolve falso, com o modelo vazio, se a ponte é nula ou se `peek_recipes` ou `peek_craft` falham (sem jogo, sem economia, sem personagem ou ator desconhecido). As receitas vêm na ordem do arquivo; os equipamentos, por `item_id` crescente (como a ponte os entrega).
func refresh(bridge: SimBridge, actor_id: int) -> bool:
	_clear()
	if bridge == null:
		return false
	var listed: BridgePlayerCraftingReplies.RecipesReply = bridge.peek_recipes(actor_id)
	var craft: BridgePlayerCraftingReplies.CraftViewReply = bridge.peek_craft(actor_id)
	if not listed.result.ok or not craft.result.ok:
		return false
	for entry: BridgePlayerCraftingReplies.RecipeEntry in listed.recipes:
		_recipes.append(RecipeRow.new(entry))
	if craft.active:
		_is_active = true
		_recipe_id = craft.recipe_id
		_item_def_id = craft.item_def_id
		_good_id = craft.good_id
		_quantity = craft.quantity
		_output_good_id = craft.output_good_id
		_output_quantity = craft.output_quantity
		_started_minute = craft.started_minute
		_ends_minute = craft.ends_minute
		_remaining_minutes = maxi(craft.remaining_minutes, 0)
		_set_progress(craft.ends_minute - craft.started_minute)
	var skill: BridgePlayerCraftingReplies.CraftSkillReply = bridge.peek_craft_skill(actor_id)
	if skill.result.ok:
		_has_skill = true
		_skill_level = skill.level
		_skill_points = skill.points
		_skill_tier = skill.tier
	var owned: BridgePlayerItemsReplies.PlayerItemsReply = bridge.peek_player_items(actor_id)
	if owned.result.ok:
		_has_items = true
		for entry: BridgePlayerItemsReplies.PlayerItemEntry in owned.items:
			_items.append(ItemRow.new(entry))
	_is_valid = true
	return true


## Verdadeiro só depois de um `refresh` que deu certo (e até o próximo `refresh`); a tela mostra "indisponível" quando é falso.
func is_valid() -> bool:
	return _is_valid


## Há uma sessão de fabricação em andamento (ou já pronta, esperando a conclusão).
func is_active() -> bool:
	return _is_active


## A sessão está pronta para concluir: ativa e sem minutos por esperar.
func is_done() -> bool:
	return _is_active and _remaining_minutes <= 0


## A receita, o item, o bem do material e a quantidade dele da sessão ("" e 0 sem sessão); só para mostrar.
func recipe_id() -> String:
	return _recipe_id


func item_def_id() -> String:
	return _item_def_id


func good_id() -> String:
	return _good_id


func quantity() -> int:
	return _quantity


## A saída em BEM da sessão ("" e 0 sem sessão e na sessão de item, que entrega o `item_def_id`); só para mostrar.
func output_good_id() -> String:
	return _output_good_id


func output_quantity() -> int:
	return _output_quantity


## O minuto de simulação em que a sessão partiu (a identidade dela), o em que termina e quanto falta (0 sem sessão ou já pronta).
func started_minute() -> int:
	return _started_minute


func ends_minute() -> int:
	return _ends_minute


func remaining_minutes() -> int:
	return _remaining_minutes


## O quanto já andou, de 0.0 a 1.0 (1.0 quando não falta nenhum minuto; 0.0 sem sessão), e o mesmo em porcentagem inteira (para o texto; conta de inteiros, sem arredondar para cima).
func progress() -> float:
	return _progress


func percent() -> int:
	return _percent


## A habilidade de forja do jogador: se a leitura deu certo e, então, o nível, os pontos e o id do patamar (`apprentice`, `professional` ou `master`; "" sem a leitura).
func has_skill() -> bool:
	return _has_skill


func skill_level() -> int:
	return _skill_level


func skill_points() -> int:
	return _skill_points


func skill_tier() -> String:
	return _skill_tier


## As receitas, numa CÓPIA da lista (a tela não mexe na do modelo), na ordem do arquivo; vazia se o modelo é inválido. `recipe_row` acha a de `id` (nulo se não há).
func recipes() -> Array[RecipeRow]:
	return _recipes.duplicate()


func recipe_row(id: String) -> RecipeRow:
	for row: RecipeRow in _recipes:
		if row.recipe_id == id:
			return row
	return null


## A leitura dos equipamentos deu certo e, então, a lista por `item_id` crescente, numa CÓPIA; `newest_item` é a instância mais nova (maior `item_id`) da definição `def_id`, ou nula se o jogador não tem nenhuma (a que a conclusão acabou de entregar).
func has_items() -> bool:
	return _has_items


func items() -> Array[ItemRow]:
	return _items.duplicate()


func newest_item(def_id: String) -> ItemRow:
	var newest: ItemRow = null
	for row: ItemRow in _items:
		if row.def_id == def_id and (newest == null or row.item_id > newest.item_id):
			newest = row
	return newest


func _set_progress(span_minutes: int) -> void:
	if _remaining_minutes <= 0:
		_progress = 1.0
		_percent = PERCENT_FULL
	elif span_minutes > 0:
		var elapsed: int = clampi(span_minutes - _remaining_minutes, 0, span_minutes)
		_progress = float(elapsed) / float(span_minutes)
		_percent = floori(float(elapsed * PERCENT_FULL) / float(span_minutes))


func _clear() -> void:
	_is_valid = false
	_is_active = false
	_recipe_id = ""
	_item_def_id = ""
	_good_id = ""
	_quantity = 0
	_output_good_id = ""
	_output_quantity = 0
	_started_minute = 0
	_ends_minute = 0
	_remaining_minutes = 0
	_progress = 0.0
	_percent = 0
	_has_skill = false
	_skill_level = 0
	_skill_points = 0
	_skill_tier = ""
	_has_items = false
	_recipes.clear()
	_items.clear()
