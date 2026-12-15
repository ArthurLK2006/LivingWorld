class_name ForgeRule
extends RefCounted
## A regra PURA da fabricação do `character` (LW-148 T3; docs/modules/character.md, E10), sem estado: quando uma receita é conhecida (marco e instrutor), quais receitas um uso acabou de abrir e qual a qualidade da instância. Funções estáticas em INTEIROS (AGENTS 4.11). O patamar de `forging` vem de `SkillRule.tier_of`; a ordem dos patamares (Aprendiz < Profissional < Mestre) é `ForgeTierLoader.TIER_ORDER`.

## `known_by` de quem ainda não conhece a receita (as outras duas formas são os `RecipeLearned.SOURCE_*`).
const KNOWN_BY_NONE: String = "none"
## A "qualidade" da receita de bem, que não cria instância: fora da faixa de 1 a 100 (sem faixa).
const NO_QUALITY: int = 0


## A posição do patamar na ordem Aprendiz < Profissional < Mestre; -1 se o id não é um patamar.
static func tier_rank(tier_id: String) -> int:
	return ForgeTierLoader.TIER_ORDER.find(tier_id)


## O MARCO: o patamar atual é IGUAL OU MAIOR que o `milestone_tier` da receita. Marco vazio (ou que não é patamar) nunca vale.
static func milestone_reached(recipe: ForgeRecipeDef, current_tier: String) -> bool:
	var needed: int = tier_rank(recipe.milestone_tier)
	return needed >= 0 and tier_rank(current_tier) >= needed


## Só ensina a receita que tem o ofício de um instrutor.
static func is_teachable(recipe: ForgeRecipeDef) -> bool:
	return not recipe.instructor_occupation_id.is_empty()


## Como o ator conhece a receita: `instructor` (ela consta de `learned`), `milestone` (o patamar atual atingiu o marco) ou `none`. As duas formas só valem juntas quando o instrutor veio primeiro (depois do marco ele recusa por já conhecida): vale o primeiro motivo, o instrutor.
static func known_by(recipe: ForgeRecipeDef, current_tier: String, learned: Array[String]) -> String:
	if learned.has(recipe.id):
		return RecipeLearned.SOURCE_INSTRUCTOR
	if milestone_reached(recipe, current_tier):
		return RecipeLearned.SOURCE_MILESTONE
	return KNOWN_BY_NONE


## As receitas cujo marco um uso ACABOU de atingir: não valia no patamar de antes e vale no de depois, na ordem de `recipes`. Quem já valia (a de marco Aprendiz, que vale desde o nível 0) não entra.
static func reached_between(recipes: Array[ForgeRecipeDef], tier_before: String, tier_after: String) -> Array[ForgeRecipeDef]:
	var reached: Array[ForgeRecipeDef] = []
	for recipe: ForgeRecipeDef in recipes:
		if not milestone_reached(recipe, tier_before) and milestone_reached(recipe, tier_after):
			reached.append(recipe)
	return reached


## A qualidade da instância: `quality` da receita mais o bônus do patamar (lido ANTES do uso), com teto em `ItemRule.QUALITY_MAX`. Sem sorteio: o mesmo pedido dá o mesmo resultado. A receita de BEM (18.14) não cria instância: sem qualidade (`NO_QUALITY`, que não tem faixa).
static func quality_of(recipe: ForgeRecipeDef, tier_bonus: int) -> int:
	if recipe.produces_good():
		return NO_QUALITY
	return mini(ItemRule.QUALITY_MAX, recipe.quality + tier_bonus)
