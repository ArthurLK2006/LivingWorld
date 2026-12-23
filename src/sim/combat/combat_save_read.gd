class_name CombatSaveRead
extends RefCounted
## Conferência dos campos que voltam do save do combate. O JSON grava todo número como decimal, por isso um decimal sem fração vale como inteiro; nada é arredondado nem corrigido.

## Resposta de `int_in` para campo inválido. Todas as faixas do combate começam em 0 ou mais, então não se confunde com um valor.
const INVALID: int = -1


## `data` tem as chaves `keys`, todas e só elas.
static func has_exactly(data: Dictionary, keys: Array[String]) -> bool:
	return data.size() == keys.size() and data.has_all(keys)


static func int_in(data: Dictionary, key: String, low: int, high: int) -> int:
	# Variant: valor cru do save (JSON).
	var raw: Variant = data.get(key)
	var is_whole: bool = typeof(raw) == TYPE_INT
	if typeof(raw) == TYPE_FLOAT:
		is_whole = raw == floorf(raw) and absf(raw) <= IdGenerator.MAX_ID
	if not is_whole:
		return INVALID
	var value: int = int(raw)
	return value if value >= low and value <= high else INVALID
