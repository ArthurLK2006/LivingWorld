class_name ForgeTierDef
extends RefCounted
## Definição do bônus de qualidade de um patamar da `forging` (LW-148 T1, contrato 4; docs/fase-5/dados.md, `forge_tiers.json`; docs/modules/economy.md, 18.11): conteúdo de `data/character/forge_tiers.json`, SÓ LEITURA depois de montado (o `ForgeTierLoader` valida e cria). O `id` é o do patamar da habilidade (`apprentice`, `professional`, `master`; constantes de `SkillRule`)
## e `quality_bonus` é o que se soma à `quality` base da receita (o resultado tem teto 100). Valores [HIP], só em dados. Nada usa a definição ainda (a T3 liga ao `CharacterModule`).

var id: String
var quality_bonus: int


func _init(tier_id: String, tier_quality_bonus: int) -> void:
	id = tier_id
	quality_bonus = tier_quality_bonus
