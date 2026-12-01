class_name LearnedRecipesRule
extends RefCounted
## O estado das receitas aprendidas por INSTRUTOR (`learned_recipes` de cada ator; LW-148 T3; docs/modules/character.md, E10): gravar no save, ler dele e conferir, no molde do `InventoryRule` e do `EquipmentRule`. O MARCO não passa por aqui: é derivado do patamar de `forging` e nunca é salvo.

## A chave OPCIONAL do save de cada ator: só existe depois do primeiro ensino (uma lista vazia nunca é gravada).
const KEY_LEARNED_RECIPES: String = "learned_recipes"


## Os ids no formato do save, em ordem crescente (o save nunca depende da ordem em que se aprendeu).
static func serialize(learned: Array[String]) -> Array:
	var ids: Array[String] = []
	ids.assign(learned)
	ids.sort()
	var saved: Array = []
	saved.assign(ids)
	return saved


## Lê a chave opcional "learned_recipes" do registro de um ator para dentro de `state`. Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da fabricação). `raw_entry` já é um objeto (conferido por `_read_state`); o resto é Variant porque vem cru do JSON. Nada é gravado em `state` se algo falhar.
static func load_into(raw_entry: Variant, state: CharacterState, forge: ForgeCatalog) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_LEARNED_RECIPES):
		return ""
	# Variant: lista crua do JSON; o tipo e cada elemento são conferidos abaixo.
	var raw_ids: Variant = entry[KEY_LEARNED_RECIPES]
	if typeof(raw_ids) != TYPE_ARRAY:
		return "'%s' deve ser uma lista de ids de receita (veio %s)" % [KEY_LEARNED_RECIPES, type_string(typeof(raw_ids))]
	var listed: Array = raw_ids
	var ids: Array[String] = []
	for raw_id: Variant in listed:
		if typeof(raw_id) != TYPE_STRING or str(raw_id).is_empty():
			return "'%s' só aceita ids de receita, textos não vazios (veio %s)" % [KEY_LEARNED_RECIPES, str(raw_id)]
		ids.append(str(raw_id))
	var problems: Array[String] = problems_of(ids, forge)
	if not problems.is_empty():
		return problems[0]
	state.learned_recipes = ids
	return ""


## Problemas da lista de um ator (vazia se está tudo certo): receita repetida, receita que o catálogo não conhece (ou módulo sem catálogo para conferir) e receita sem instrutor (nunca seria ensinada). O `on_load` e o `validate()` usam esta mesma conferência.
static func problems_of(learned: Array[String], forge: ForgeCatalog) -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for recipe_id: String in learned:
		if seen.has(recipe_id):
			problems.append("receita '%s' repetida em '%s'" % [recipe_id, KEY_LEARNED_RECIPES])
			continue
		seen[recipe_id] = true
		var recipe: ForgeRecipeDef = forge.recipe_of(recipe_id)
		if not forge.problem.is_empty():
			problems.append("receita '%s' em '%s', mas o módulo não tem catálogo de receitas para conferir (%s)" % [recipe_id, KEY_LEARNED_RECIPES, forge.problem])
		elif recipe == null:
			problems.append("receita '%s' desconhecida em '%s'; esperada uma de %s" % [recipe_id, KEY_LEARNED_RECIPES, str(forge.known_ids())])
		elif not ForgeRule.is_teachable(recipe):
			problems.append("receita '%s' em '%s' não tem instrutor: nunca seria ensinada" % [recipe_id, KEY_LEARNED_RECIPES])
	return problems
