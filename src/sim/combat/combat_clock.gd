class_name CombatClock
extends RefCounted
## Relógio do encontro (contrato do `combat`, seções 3 e 16.7): é do módulo e vai no save. `now_ms` só cresce, em passos fixos; `carry_ms` guarda a sobra de `dt` que ainda não completou um passo. A pausa é não chamar o avanço.

const KEYS: Array[String] = ["now_ms", "carry_ms"]

var now_ms: int = 0
var carry_ms: int = 0


func to_dict() -> Dictionary:
	return {"now_ms": now_ms, "carry_ms": carry_ms}


## Dado inválido não muda nada. `step_ms` é o passo dos parâmetros: a sobra é sempre menor que ele.
func from_dict(data: Dictionary, step_ms: int) -> Result:
	if not CombatSaveRead.has_exactly(data, KEYS) \
			or CombatSaveRead.int_in(data, "now_ms", 0, IdGenerator.MAX_ID) == CombatSaveRead.INVALID \
			or CombatSaveRead.int_in(data, "carry_ms", 0, step_ms - 1) == CombatSaveRead.INVALID:
		return Result.failure(CombatDefsLoader.CODE_INVALID, "relógio do encontro inválido: %s" % str(data))
	now_ms = int(data["now_ms"])
	carry_ms = int(data["carry_ms"])
	return Result.success()
