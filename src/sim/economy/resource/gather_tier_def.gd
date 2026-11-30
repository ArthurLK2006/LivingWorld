class_name GatherTierDef
extends RefCounted
## Definição de um patamar de rendimento da coleta (LW-160b1; docs/modules/economy.md, 18.10, e docs/fase-5/dados.md): conteúdo de `data/economy/gather_tiers.json`, SÓ LEITURA depois de montado (o `GatherTierLoader` valida e cria). O `id` é o do patamar da habilidade (`apprentice`, `professional`, `master`; os ids
## são constantes de `SkillRule` e a economia NÃO importa o `character`: o teste de dados confere a igualdade) e `yield_bp` é o multiplicador do rendimento em pontos-base (10000 = 100%). Valores [HIP], só em dados. Nada usa a definição ainda.

var id: String
var yield_bp: int


func _init(tier_id: String, tier_yield_bp: int) -> void:
	id = tier_id
	yield_bp = tier_yield_bp
