class_name ForgeCatalog
extends RefCounted
## O catálogo de receitas e de patamares da fabricação que o `CharacterModule` consulta (LW-148 T3; docs/modules/character.md, E10): as cargas do `ForgeRecipeLoader` e do `ForgeTierLoader` (T1) já conferidas e cruzadas com o catálogo de itens. SÓ LEITURA depois de montado. Sem carga (nula), com carga inválida ou incoerente, `problem` diz por que não há catálogo; um catálogo SEM receitas (os arquivos ausentes) serve: só não há o que fabricar. A habilidade `forging` NÃO é conferida aqui: cada consulta e comando a confere (a mesma conferência do `peek_skill`).

## Motivo de o módulo não ter um catálogo de receitas usável (vazio = tem).
var problem: String = "o módulo não recebeu o catálogo de receitas de fabricação"
var _recipes: Array[ForgeRecipeDef] = []
var _by_id: Dictionary[String, ForgeRecipeDef] = {}
var _by_item: Dictionary[String, ForgeRecipeDef] = {}
var _bonus_by_tier: Dictionary[String, int] = {}


## `items` é o catálogo de itens do módulo (para cruzar o `item_def_id` de cada receita); `recipes_loaded` e `tiers_loaded` são opcionais: nulos = sem catálogo.
func _init(items: ItemCatalog, recipes_loaded: ForgeRecipeLoader.LoadResult = null, tiers_loaded: ForgeTierLoader.LoadResult = null) -> void:
	if recipes_loaded == null:
		return
	if tiers_loaded == null:
		problem = "o módulo não recebeu os patamares de qualidade da fabricação"
		return
	if not recipes_loaded.result.ok:
		problem = "receitas de fabricação inválidas (%s: %s)" % [recipes_loaded.result.code, recipes_loaded.result.message]
		return
	if not tiers_loaded.result.ok:
		problem = "patamares de fabricação inválidos (%s: %s)" % [tiers_loaded.result.code, tiers_loaded.result.message]
		return
	var mismatch: String = _mismatch(recipes_loaded.recipes, tiers_loaded.tiers, items)
	if not mismatch.is_empty():
		problem = mismatch
		return
	_recipes.assign(recipes_loaded.recipes)
	for recipe: ForgeRecipeDef in _recipes:
		_by_id[recipe.id] = recipe
		if not recipe.produces_good():
			_by_item[recipe.item_def_id] = recipe
	for tier: ForgeTierDef in tiers_loaded.tiers:
		_bonus_by_tier[tier.id] = tier.quality_bonus
	problem = ""


## As receitas, em cópia e na ordem do arquivo.
func recipes() -> Array[ForgeRecipeDef]:
	var copy: Array[ForgeRecipeDef] = []
	copy.assign(_recipes)
	return copy


## A receita pelo id (`forge_<item>`), ou nulo se não consta.
func recipe_of(recipe_id: String) -> ForgeRecipeDef:
	var recipe: ForgeRecipeDef = _by_id.get(recipe_id)
	return recipe


## A receita que faz o item (a porta de entrega acha a receita por aqui: uma por item), ou nulo se não há.
func recipe_for_item(item_def_id: String) -> ForgeRecipeDef:
	var recipe: ForgeRecipeDef = _by_item.get(item_def_id)
	return recipe


## O bônus de qualidade do patamar (`forge_tiers.json`).
func bonus_of(tier_id: String) -> int:
	var bonus: int = _bonus_by_tier.get(tier_id, 0)
	return bonus


## Os ids das receitas, em ordem crescente (para as mensagens).
func known_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_by_id.keys())
	ids.sort()
	return ids


## O que as cargas não veem (vazio = coerente): há patamares quando há receita, o item de cada receita DE ITEM consta do catálogo de itens (se ele está disponível) e nenhum item tem duas receitas. A receita de BEM (18.14, R15) não cruza com itens: não tem item, e várias podem fazer o mesmo bem.
static func _mismatch(recipe_defs: Array[ForgeRecipeDef], tiers: Array[ForgeTierDef], items: ItemCatalog) -> String:
	if tiers.is_empty() and not recipe_defs.is_empty():
		return "há receitas de fabricação mas nenhum patamar de qualidade (forge_tiers.json ausente?)"
	var maker_of: Dictionary[String, String] = {}
	for recipe: ForgeRecipeDef in recipe_defs:
		if recipe.produces_good():
			continue
		if items.problem.is_empty() and items.def_of(recipe.item_def_id) == null:
			return "receita '%s': o item '%s' não consta do catálogo de itens; esperado um de %s" % [recipe.id, recipe.item_def_id, str(items.known_ids())]
		if maker_of.has(recipe.item_def_id):
			return "as receitas '%s' e '%s' fazem o mesmo item '%s'; esperada uma receita por item" % [maker_of[recipe.item_def_id], recipe.id, recipe.item_def_id]
		maker_of[recipe.item_def_id] = recipe.id
	return ""
