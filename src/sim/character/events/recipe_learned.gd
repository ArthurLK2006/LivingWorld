class_name RecipeLearned
extends SimEvent
## Fato: um ator PASSOU A CONHECER uma receita de fabricação (LW-148 T3; docs/modules/character.md, E10; docs/events.md). Publicado pelo `character` UMA vez por ator e receita: por MARCO (o patamar de `forging` subiu e atingiu o `milestone_tier` da receita, dentro do `request_use_skill`) ou por INSTRUTOR (`request_learn_recipe`). Nunca para a receita conhecida desde o início (a espada, marco `apprentice`). Carga pequena:

## A receita passou a ser conhecida porque o patamar de `forging` atingiu o marco dela.
const SOURCE_MILESTONE: String = "milestone"
## A receita foi ensinada por um instrutor (`request_learn_recipe`).
const SOURCE_INSTRUCTOR: String = "instructor"

var actor_id: int
var recipe_id: String
var source: String


func _init(learner_id: int, learned_recipe_id: String, learned_source: String) -> void:
	super("RecipeLearned")
	actor_id = learner_id
	recipe_id = learned_recipe_id
	source = learned_source
