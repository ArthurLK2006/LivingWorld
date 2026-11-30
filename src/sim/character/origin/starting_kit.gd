class_name StartingKit
extends RefCounted
## O kit inicial que o `CharacterModule` entrega a quem nasce (LW-149b; docs/modules/character.md, E6): a carga do `StartingKitLoader` (LW-149a) já conferida, na ordem do arquivo. UM kit só, igual em toda origem (o contrato proíbe kit por origem). SÓ LEITURA depois de montado. Sem carga (nula: `present` falso) ninguém recebe item; com carga que NÃO serve, `problem` diz por quê e todo nascimento é recusado. `check` faz a conferência de ANTES de mexer no estado (tudo ou nada).

## Chegou uma carga de kit ao módulo (boa ou ruim)? Falso = o módulo de antes, que nasce sem item.
var present: bool = false
## Motivo de a carga entregue não servir (vazio = serve, ou não há carga).
var problem: String = ""
## As linhas na ordem do arquivo (vazio se não há carga, se ela não serve ou se o kit é vazio).
var entries: Array[KitEntry] = []


## `loaded` é opcional: nulo = sem kit.
func _init(loaded: StartingKitLoader.LoadResult = null) -> void:
	if loaded == null:
		return
	present = true
	if not loaded.result.ok:
		problem = "kit inicial inválido (%s: %s)" % [loaded.result.code, loaded.result.message]
		return
	entries.assign(loaded.entries)


## Confere, SEM mexer em nada, que o kit pode nascer com o catálogo de itens e a capacidade dados (`capacity` negativa = o módulo não confere o peso): carga que serve, catálogo de itens usável, todo item do kit no catálogo, qualidade na faixa e o peso TOTAL dentro da capacidade (o limite exato passa, um a mais não). Sucesso ou a falha tratada (`CHARACTER_DATA_INVALID` ou `CHARACTER_TOO_HEAVY`). Sem kit é sucesso.
func check(items: ItemCatalog, capacity: int) -> Result:
	if not present:
		return Result.success()
	if not problem.is_empty():
		return Result.failure(CharacterModule.CODE_DATA_INVALID, "CharacterModule.request_spawn: kit inicial indisponível (%s)." % problem)
	if entries.is_empty():
		return Result.success()
	if not items.problem.is_empty():
		return Result.failure(CharacterModule.CODE_DATA_INVALID, "CharacterModule.request_spawn: o kit inicial precisa do catálogo de itens, indisponível (%s)." % items.problem)
	var total: int = 0
	for entry: KitEntry in entries:
		var def: ItemDef = items.def_of(entry.item_def_id)
		if def == null:
			return Result.failure(CharacterModule.CODE_DATA_INVALID, "CharacterModule.request_spawn: a linha '%s' do kit cita o item '%s', que não consta do catálogo de itens; esperado um de %s." % [entry.id, entry.item_def_id, str(items.known_ids())])
		if entry.count < StartingKitLoader.MIN_COUNT or entry.quality < ItemRule.QUALITY_MIN or entry.quality > ItemRule.QUALITY_MAX:
			return Result.failure(CharacterModule.CODE_DATA_INVALID, "CharacterModule.request_spawn: a linha '%s' do kit tem quantidade %d e qualidade %d; esperado %d ou mais e de %d a %d." % [entry.id, entry.count, entry.quality, StartingKitLoader.MIN_COUNT, ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX])
		total += entry.count * def.weight
	if capacity >= 0 and not ItemRule.fits_capacity(0, total, capacity):
		return Result.failure(CharacterModule.CODE_TOO_HEAVY, "CharacterModule.request_spawn: o kit inicial pesa %d e a capacidade é %d (o limite exato passa, um a mais não)." % [total, capacity])
	return Result.success()
