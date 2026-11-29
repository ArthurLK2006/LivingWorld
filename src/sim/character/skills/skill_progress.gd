class_name SkillProgress
extends RefCounted
## O progresso de UMA habilidade de UM personagem (LW-147b; docs/modules/character.md, E6): o nível e os pontos já acumulados rumo ao PRÓXIMO nível (a convenção da `SkillRule`: menos que o custo dele; 0 no teto). Só dados: o `CharacterState` guarda uma linha destas por habilidade JÁ USADA e o `CharacterModule` a atualiza com o que a `SkillRule` calcula.

var level: int
var points: int


func _init(start_level: int, start_points: int) -> void:
	level = start_level
	points = start_points


## Por que (nível, pontos) não servem para a habilidade `def`; texto vazio = servem. A MESMA régua confere o save (`on_load`) e o estado em memória (`validate()`): nível de 0 a `max_level`; pontos de 0 a menos que o custo do nível atual, e 0 no teto (lá não há próximo nível).
static func problem_of(def: SkillDef, checked_level: int, checked_points: int) -> String:
	if checked_level < 0 or checked_level > def.max_level:
		return "nível %d fora da faixa de 0 a %d" % [checked_level, def.max_level]
	if checked_level == def.max_level:
		return "" if checked_points == 0 else "no nível máximo (%d) os pontos devem ser 0 (veio %d)" % [def.max_level, checked_points]
	var cost: int = SkillRule.cost_to_next(def, checked_level)
	if checked_points < 0 or checked_points >= cost:
		return "pontos %d fora da faixa de 0 a %d (o nível %d custa %d)" % [checked_points, cost - 1, checked_level, cost]
	return ""
