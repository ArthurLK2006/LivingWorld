class_name ItemCatalog
extends RefCounted
## O catálogo de itens que o `CharacterModule` consulta (LW-148 parte 2a): a carga do `ItemDefsLoader` (parte 1) já conferida, com as definições por id e as faixas da qualidade. SÓ LEITURA depois de montado. Sem carga (nula) ou com carga inválida, `problem` diz por que não há catálogo; texto vazio = há, e o comando e a consulta de itens do módulo ficam disponíveis.

## Motivo de o módulo não ter um catálogo usável (vazio = tem).
var problem: String = "o módulo não recebeu o catálogo de itens"
var _defs: Dictionary[String, ItemDef] = {}
var _tiers: Array[ItemDef.QualityTier] = []


## `loaded` é opcional: nulo = sem catálogo.
func _init(loaded: ItemDefsLoader.LoadResult = null) -> void:
	if loaded == null:
		return
	if not loaded.result.ok:
		problem = "catálogo de itens inválido (%s: %s)" % [loaded.result.code, loaded.result.message]
		return
	for def: ItemDef in loaded.items:
		_defs[def.id] = def
	_tiers.assign(loaded.tiers)
	problem = ""


## A definição do item, ou nulo se não consta do catálogo.
func def_of(def_id: String) -> ItemDef:
	var def: ItemDef = _defs.get(def_id)
	return def


## O id da faixa da qualidade (as de `quality_tiers.json`); vazio se a qualidade está fora de 1 a 100.
func tier_of(quality: int) -> String:
	return ItemRule.tier_of_quality(_tiers, quality)


## A faixa inteira da qualidade (a mesma busca de `tier_of`; traz o `value_bp`); nula se a qualidade não tem faixa.
func tier_row_of(quality: int) -> ItemDef.QualityTier:
	return ItemRule.tier_row_of_quality(_tiers, quality)


## Os ids das definições conhecidas, em ordem crescente (para as mensagens).
func known_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_defs.keys())
	ids.sort()
	return ids
