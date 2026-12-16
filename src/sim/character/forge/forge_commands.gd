class_name ForgeCommands
extends RefCounted
## As consultas e os comandos da FABRICAÇÃO do `character` (LW-148 T3; docs/modules/character.md, E10 e a nota de 01/12/2026), tirados do `CharacterModule` para ele caber no teto de linhas (AGENTS 5.2). O módulo continua sendo a API pública: os métodos de fabricação dele delegam para cá, depois de conferir o que é dele (módulo pronto, ator, catálogo de itens, receitas e a habilidade `forging`). Este colaborador SÓ guarda o que não muda depois da montagem (os catálogos e a capacidade); o estado do ator e o que depende do módulo (o barramento, o `_add_item`, o `request_use_skill`) chegam a CADA chamada, porque o `on_load` substitui os personagens e o `setup` troca o contexto. Nada aqui guarda referência ao módulo nem a eles (sem ciclo).

## A habilidade da fabricação: a sexta linha de `skills.json`.
const SKILL_FORGING: String = "forging"

var _forge: ForgeCatalog
var _items: ItemCatalog
## A capacidade de carga; negativa (`CharacterModule.NO_CAPACITY`) = não confere o peso.
var _carry_capacity: int


func _init(forge: ForgeCatalog, items: ItemCatalog, carry_capacity: int) -> void:
	_forge = forge
	_items = items
	_carry_capacity = carry_capacity


## `peek_recipes`: as receitas com o que o ator sabe delas, na ordem do arquivo (`tier` é a consulta de `forging` que o módulo fez). Só consulta.
func recipes(state: CharacterState, tier: SkillQuery) -> RecipeListQuery:
	if not tier.result.ok:
		return RecipeListQuery.new(tier.result, [] as Array[RecipeView])
	var views: Array[RecipeView] = []
	for recipe: ForgeRecipeDef in _forge.recipes():
		var quality: int = ForgeRule.quality_of(recipe, _forge.bonus_of(tier.tier))
		views.append(RecipeView.new(recipe, ForgeRule.known_by(recipe, tier.tier, state.learned_recipes), quality, _items.tier_of(quality)))
	return RecipeListQuery.new(Result.success(), views)


## `peek_craft_plan`: o plano se o ator conhece a receita e a instância nova cabe entre as dele (só a parte do `character` da capacidade, E1). Só consulta.
func craft_plan(actor_id: int, state: CharacterState, recipe_id: String, tier: SkillQuery) -> CraftPlanQuery:
	if not tier.result.ok:
		return CraftPlanQuery.new(tier.result)
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	if recipe == null:
		return CraftPlanQuery.new(Result.failure(CharacterModule.CODE_RECIPE_UNKNOWN, "CharacterModule.peek_craft_plan: ator %d, receita '%s' desconhecida; esperada uma de %s." % [actor_id, recipe_id, str(_forge.known_ids())]))
	if ForgeRule.known_by(recipe, tier.tier, state.learned_recipes) == ForgeRule.KNOWN_BY_NONE:
		return CraftPlanQuery.new(Result.failure(CharacterModule.CODE_RECIPE_LOCKED, "CharacterModule.peek_craft_plan: ator %d ainda não conhece a receita '%s' (patamar de %s '%s', marco '%s'; instrutor '%s')." % [actor_id, recipe_id, SKILL_FORGING, tier.tier, recipe.milestone_tier, recipe.instructor_occupation_id]))
	# A receita de BEM não cria instância: não há o que caber entre as do ator (o peso do bem é da economia).
	var fits: Result = Result.success() if recipe.produces_good() else _fit("peek_craft_plan", actor_id, state, recipe, 0)
	return CraftPlanQuery.new(fits, recipe if fits.ok else null)


## `peek_can_create_forged_item`: só confere (a receita do item, a habilidade `forging` e a dificuldade da receita, o peso dos bens e a capacidade); NÃO reconfere se a receita é conhecida. Não escreve nada.
func can_create(actor_id: int, state: CharacterState, item_def_id: String, goods_weight_after: int, skill: SkillQuery) -> Result:
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return _no_recipe_for("peek_can_create_forged_item", actor_id, item_def_id)
	if not skill.result.ok:
		return skill.result
	if recipe.difficulty < 0 or goods_weight_after < 0:
		return Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.peek_can_create_forged_item: ator %d, item '%s', dificuldade %d e peso dos bens %d; esperado 0 ou mais nos dois." % [actor_id, item_def_id, recipe.difficulty, goods_weight_after])
	return _fit("peek_can_create_forged_item", actor_id, state, recipe, goods_weight_after)


## `request_create_forged_item`: confere tudo e só então cria a instância pelo `add_item` do módulo (a capacidade, o ID novo e a escrita), com a qualidade da receita mais o bônus do patamar de `skill` (lido ANTES de qualquer uso). Não registra uso.
func create(actor_id: int, state: CharacterState, item_def_id: String, skill: SkillQuery, add_item: Callable) -> ForgedItemResult:
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return ForgedItemResult.new(_no_recipe_for("request_create_forged_item", actor_id, item_def_id))
	if not skill.result.ok:
		return ForgedItemResult.new(skill.result)
	var quality: int = ForgeRule.quality_of(recipe, _forge.bonus_of(skill.tier))
	var created: ItemCreateResult = add_item.call("request_create_forged_item", actor_id, state, item_def_id, _items.def_of(item_def_id), quality)
	if not created.result.ok:
		return ForgedItemResult.new(created.result)
	return ForgedItemResult.new(Result.success(), created.item_id, quality, _items.tier_of(quality))


## `request_retract_forged_item`: apaga SÓ a instância pedida, se ela é do ator, é a de MAIOR `item_id` dele (a criação que se desfaz é a que acabou de acontecer, e os IDs só crescem) e não está equipada. Uma recusa não altera o estado.
func retract(actor_id: int, state: CharacterState, item_id: int) -> Result:
	if not state.items.has(item_id):
		return Result.failure(CharacterModule.CODE_ITEM_NOT_HERE, "CharacterModule.request_retract_forged_item: o item %d não é do ator %d; nada foi apagado." % [item_id, actor_id])
	var ids: Array[int] = InventoryRule.sorted_ids(state.items)
	if item_id != ids[ids.size() - 1]:
		return Result.failure(CharacterModule.CODE_ITEM_NOT_NEWEST, "CharacterModule.request_retract_forged_item: o item %d não é a instância mais nova do ator %d (a mais nova é a %d); só se desfaz a criação que acabou de acontecer; nada foi apagado." % [item_id, actor_id, ids[ids.size() - 1]])
	if state.equipped.values().has(item_id):
		return Result.failure(CharacterModule.CODE_ITEM_IN_USE, "CharacterModule.request_retract_forged_item: o item %d do ator %d está equipado; nada foi apagado." % [item_id, actor_id])
	state.items.erase(item_id)
	return Result.success()


## `request_record_forging_use`: UM uso de `forging` com a dificuldade da receita do item, pelo `request_use_skill` do módulo (`use_skill`), que publica `SkillImproved` e `RecipeLearned`.
func record_use(actor_id: int, item_def_id: String, use_skill: Callable) -> Result:
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return _no_recipe_for("request_record_forging_use", actor_id, item_def_id)
	var used: SkillUseResult = use_skill.call(actor_id, SKILL_FORGING, recipe.difficulty)
	return used.result


## `peek_can_record_recipe_use` (receita de BEM, 18.14, R17): só confere, para o `request_record_recipe_use` não poder falhar depois: a receita existe e é de bem, a habilidade `forging` existe no catálogo (`skill`, a consulta do módulo), a dificuldade da receita e `goods_weight_after` (o peso dos bens do dono DEPOIS da conclusão, já com a saída; quem o calcula é a economia) são 0 ou mais, e o peso das instâncias do ator mais `goods_weight_after` cabe na capacidade (a mesma conta do item; a receita de bem não cria instância). NÃO reconfere se a receita é conhecida (é a conferência do início da sessão). Não escreve nada.
func can_record_recipe_use(actor_id: int, state: CharacterState, recipe_id: String, goods_weight_after: int, skill: SkillQuery) -> Result:
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	var refused: Result = _refusal_unless_good_recipe("peek_can_record_recipe_use", actor_id, recipe_id, recipe)
	if not refused.ok:
		return refused
	if not skill.result.ok:
		return skill.result
	if recipe.difficulty < 0 or goods_weight_after < 0:
		return Result.failure(CharacterModule.CODE_INVALID_VALUE, "CharacterModule.peek_can_record_recipe_use: ator %d, receita '%s', dificuldade %d e peso dos bens %d; esperado 0 ou mais nos dois." % [actor_id, recipe_id, recipe.difficulty, goods_weight_after])
	return _fit("peek_can_record_recipe_use", actor_id, state, recipe, goods_weight_after)


## `request_record_recipe_use` (receita de BEM): UM uso de `forging` com a dificuldade da receita, pelo `request_use_skill` do módulo (`use_skill`), que publica `SkillImproved` e `RecipeLearned`; o mesmo registro do uso por item. A receita de item e a inexistente são recusadas antes, sem registrar nada.
func record_recipe_use(actor_id: int, recipe_id: String, use_skill: Callable) -> Result:
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	var refused: Result = _refusal_unless_good_recipe("request_record_recipe_use", actor_id, recipe_id, recipe)
	if not refused.ok:
		return refused
	var used: SkillUseResult = use_skill.call(actor_id, SKILL_FORGING, recipe.difficulty)
	return used.result


## `request_learn_recipe`: o instrutor ensina uma receita ensinável e ainda não conhecida (nem por marco, nem por instrutor); grava em `learned_recipes` e publica `RecipeLearned` (`instructor`). Uma recusa não altera o estado nem publica.
func learn(events: EventBus, actor_id: int, state: CharacterState, recipe_id: String, skill: SkillQuery) -> Result:
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	if recipe == null:
		return Result.failure(CharacterModule.CODE_RECIPE_UNKNOWN, "CharacterModule.request_learn_recipe: ator %d, receita '%s' desconhecida; esperada uma de %s." % [actor_id, recipe_id, str(_forge.known_ids())])
	if not ForgeRule.is_teachable(recipe):
		return Result.failure(CharacterModule.CODE_RECIPE_NOT_TEACHABLE, "CharacterModule.request_learn_recipe: ator %d, a receita '%s' não tem instrutor; esperada uma receita com `instructor_occupation_id`." % [actor_id, recipe_id])
	if not skill.result.ok:
		return skill.result
	var known_by: String = ForgeRule.known_by(recipe, skill.tier, state.learned_recipes)
	if known_by != ForgeRule.KNOWN_BY_NONE:
		return Result.failure(CharacterModule.CODE_RECIPE_KNOWN, "CharacterModule.request_learn_recipe: ator %d já conhece a receita '%s' (por '%s'); o instrutor não ensina de novo." % [actor_id, recipe_id, known_by])
	state.learned_recipes.append(recipe_id)
	events.publish(RecipeLearned.new(actor_id, recipe_id, RecipeLearned.SOURCE_INSTRUCTOR))
	return Result.success()


## Depois de um uso de `forging` que SUBIU o nível (o gancho do `request_use_skill`): publica `RecipeLearned` (`milestone`) para cada receita cujo marco o patamar acabou de atingir (não valia no patamar de antes e vale no de depois) e que o ator ainda não aprendeu por instrutor (uma vez por ator e receita). Nunca para a de marco Aprendiz (vale desde o nível 0); sem catálogo de receitas a lista é vazia e nada sai. Nada é gravado: o marco é derivado do patamar.
func publish_reached(events: EventBus, actor_id: int, state: CharacterState, def: SkillDef, level_before: int, level_after: int) -> void:
	for recipe: ForgeRecipeDef in ForgeRule.reached_between(_forge.recipes(), SkillRule.tier_of(def, level_before), SkillRule.tier_of(def, level_after)):
		if not state.learned_recipes.has(recipe.id):
			events.publish(RecipeLearned.new(actor_id, recipe.id, RecipeLearned.SOURCE_MILESTONE))


## O item não tem receita de fabricação.
func _no_recipe_for(caller: String, actor_id: int, item_def_id: String) -> Result:
	return Result.failure(CharacterModule.CODE_RECIPE_UNKNOWN, "CharacterModule.%s: ator %d, o item '%s' não tem receita de fabricação; receitas: %s." % [caller, actor_id, item_def_id, str(_forge.known_ids())])


## Sucesso se a receita existe e é de BEM; senão a falha tratada: `CHARACTER_RECIPE_UNKNOWN` (não existe) ou `CHARACTER_RECIPE_NO_GOOD_OUTPUT` (é de item: o uso dela se registra pelo item).
func _refusal_unless_good_recipe(caller: String, actor_id: int, recipe_id: String, recipe: ForgeRecipeDef) -> Result:
	if recipe == null:
		return Result.failure(CharacterModule.CODE_RECIPE_UNKNOWN, "CharacterModule.%s: ator %d, receita '%s' desconhecida; esperada uma de %s." % [caller, actor_id, recipe_id, str(_forge.known_ids())])
	if not recipe.produces_good():
		return Result.failure(CharacterModule.CODE_RECIPE_NO_GOOD_OUTPUT, "CharacterModule.%s: ator %d, a receita '%s' faz o item '%s', não um bem; esperada uma receita com `output_good_id`." % [caller, actor_id, recipe_id, recipe.item_def_id])
	return Result.success()


## A parte da capacidade que é do `character` (E1): o que a receita cria cabe entre as instâncias do ator, contando também `goods_weight` (o peso dos bens que a economia mantém; 0 quando a consulta não o conhece). Sem capacidade configurada sempre cabe (a ponte confere). A receita de item cria a instância do item (o peso da definição); a de BEM não cria instância (peso 0: a saída já está contada em `goods_weight`, e o peso do bem novo é da economia). Só lê.
func _fit(caller: String, actor_id: int, state: CharacterState, recipe: ForgeRecipeDef, goods_weight: int) -> Result:
	if _carry_capacity < 0:
		return Result.success()
	var new_weight: int = 0
	var made: String = ""
	if recipe.produces_good():
		made = "a receita de bem '%s' não cria instância (a saída '%s' já está contada nos bens)" % [recipe.id, recipe.output_good_id]
	else:
		new_weight = _items.def_of(recipe.item_def_id).weight
		made = "o item '%s' pesa %d" % [recipe.item_def_id, new_weight]
	var carried: int = InventoryRule.total_weight(state.items) + goods_weight
	if ItemRule.fits_capacity(carried, new_weight, _carry_capacity):
		return Result.success()
	return Result.failure(CharacterModule.CODE_TOO_HEAVY, "CharacterModule.%s: ator %d, %s e ele já carrega %d (instâncias e bens); a capacidade é %d (o limite exato passa, um a mais não)." % [caller, actor_id, made, carried, _carry_capacity])
