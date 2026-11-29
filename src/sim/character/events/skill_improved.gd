class_name SkillImproved
extends SimEvent
## Fato: uma habilidade de um personagem SUBIU de nível (LW-147b; docs/modules/character.md, E6). Publicado pelo `character` UMA vez por uso que sobe o nível: um uso que sobe vários níveis é UM evento, com o nível anterior e o novo; um uso que só rende pontos não publica nada. Carga pequena: o ator, a habilidade e os dois níveis. `cause_id` é preenchido pelo EventBus. Catalogado em docs/events.md.

var actor_id: int
var skill_id: String
var previous_level: int
var level: int


func _init(improved_actor_id: int, improved_skill_id: String, old_level: int, new_level: int) -> void:
	super("SkillImproved")
	actor_id = improved_actor_id
	skill_id = improved_skill_id
	previous_level = old_level
	level = new_level
