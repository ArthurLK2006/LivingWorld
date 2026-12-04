class_name ExpFlags
extends RefCounted
## EXPERIMENTO E4b (02/12/2026), SÓ no worktree descartável `exp-e4b`: NUNCA vai para o `main`. Interruptores das alternativas de sustentabilidade das cadeias produtivas. `LW_FLAGS` é uma lista separada por vírgula (ex.: "A,B,F");
## sem a variável (ou sem a flag) o comportamento é o do `main`, igual byte a byte. A = só produz se a margem esperada da hora é >= 0 (`ProductionBook._pays_off`); B = folha só da equipe do lote, em rodízio (`ProductionBook._payroll_plan`);
## D = rodízio dos locais (JÁ existe no `main`: LW-094b, regra R, `SupplyRules.rotated_order` com a hora absoluta; esta flag não muda nada); E = só dados (cópia do `data/` do worktree); F = postos de serviço pagos só com o caixa do mercado acima de uma reserva.

## Flag F: a reserva do caixa de cada mercado (20% do caixa inicial de 3000 do tipo `market`, `owner_kinds.json`).
const F_RESERVE: int = 600

static var _flags: Dictionary[String, bool] = {}
static var _loaded: bool = false
## Só para o harness medir (nada do jogo lê): quantas horas a flag A segurou, por local de produção, um lote que o mercado compraria.
static var a_blocked: Dictionary[int, int] = {}


static func has(flag: String) -> bool:
	if not _loaded:
		_loaded = true
		for part: String in OS.get_environment("LW_FLAGS").split(",", false):
			_flags[part.strip_edges()] = true
	return _flags.has(flag)
