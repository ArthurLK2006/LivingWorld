class_name ForgeableGoodDef
extends RefCounted
## Definição de um bem que um tipo de dono pode forjar (LW-148 T2a; docs/modules/economy.md, 18.3 e 18.11; docs/fase-5/dados.md): conteúdo de `data/economy/forgeable_goods.json`, SÓ LEITURA depois de montado.
## `id` é `forge_<bem>__<tipo de dono>`, `good_id` o bem (de `goods.json`) e `owner_kind_id` o tipo de dono (de `owner_kinds.json`) que pode destruí-lo ao forjar. Quem consulta a lista é o `ForgeGoods`; a economia
## NÃO conhece a receita nem o item (só o `character` os conhece), apenas esta lista fechada em dados. Partida [HIP]: `forge_metal__player`.

var id: String
var good_id: String
var owner_kind_id: String


func _init(entry_id: String, forged_good_id: String, kind_id: String) -> void:
	id = entry_id
	good_id = forged_good_id
	owner_kind_id = kind_id
