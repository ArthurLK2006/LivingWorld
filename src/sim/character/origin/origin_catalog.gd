class_name OriginCatalog
extends RefCounted
## O catálogo de origens que o `CharacterModule` consulta (LW-149b): a carga do `OriginDefsLoader` (LW-149a) já conferida, por id e na ordem do arquivo. SÓ LEITURA depois de montado. Três estados: SEM carga (nula: `present` falso, o módulo de antes da LW-149b, sem origem nenhuma), com carga que NÃO serve (`problem` diz por quê) e com catálogo usável (`present` verdadeiro e `problem` vazio). A origem é só narrativa (DEC-180): daqui sai apenas o local de partida e o id que o estado guarda.

## Chegou uma carga de origens ao módulo (boa ou ruim)? Falso = o módulo de antes, que nasce no ponto do terreno e não guarda origem.
var present: bool = false
## Motivo de a carga entregue não servir (vazio = serve, ou não há carga).
var problem: String = ""
var _defs: Dictionary[String, OriginDef] = {}
var _first: OriginDef = null


## `loaded` é opcional: nulo = sem catálogo.
func _init(loaded: OriginDefsLoader.LoadResult = null) -> void:
	if loaded == null:
		return
	present = true
	if not loaded.result.ok:
		problem = "catálogo de origens inválido (%s: %s)" % [loaded.result.code, loaded.result.message]
		return
	if loaded.origins.is_empty():
		problem = "catálogo de origens vazio; esperada ao menos uma origem"
		return
	for def: OriginDef in loaded.origins:
		_defs[def.id] = def
	_first = loaded.origins[0]


## Há catálogo que serve para escolher uma origem?
func is_usable() -> bool:
	return present and problem.is_empty()


## A origem pedida: o id vazio vale a PRIMEIRA do arquivo (a escolha do jogador vem numa tela futura). Nulo se o id não consta, ou se não há catálogo que sirva.
func pick(origin_id: String) -> OriginDef:
	if not is_usable():
		return null
	if origin_id.is_empty():
		return _first
	var def: OriginDef = _defs.get(origin_id)
	return def


## Por que um `origin_id` NÃO vazio guardado no estado ou no save não serve (vazio = serve): a MESMA régua do `on_load` e do `validate()` do módulo. Sem catálogo que sirva não há como conferir, e o save com `origin` é recusado (como o `items` sem catálogo de itens).
func problem_with(origin_id: String) -> String:
	if not present:
		return "a origem '%s' não pode ser conferida: o módulo não recebeu o catálogo de origens" % origin_id
	if not problem.is_empty():
		return "a origem '%s' não pode ser conferida: origens indisponíveis (%s)" % [origin_id, problem]
	if not _defs.has(origin_id):
		return "origem '%s' desconhecida (conhecidas: %s)" % [origin_id, str(known_ids())]
	return ""


## Os ids das origens conhecidas, em ordem crescente (para as mensagens).
func known_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_defs.keys())
	ids.sort()
	return ids
