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


## Experimento comida (05/12/2026, worktree `exp-comida`). H = quem pode pagar compra a comida no mercado do povoado quando vai comer (o MESMO fluxo do `buy`, com o `Ledger`); a refeição grátis do `FoodStub` sobra só para quem não tem saldo
## ou quando o mercado não tem comida (e para a mochila sem espaço, contada à parte). Contadores: só contam com `counting` ligado (só o script de medição liga) e nada do jogo os lê.
static var counting: bool = false
static var meters: Dictionary[String, int] = {}

## DIAGNÓSTICO dos locais parados (05/12/2026, `tests/manual/diag_locais.gd`): só leitura e contagem, desligado por padrão; nada do jogo lê estes valores e nada deles muda o estado.
static var diag: bool = false
static var diag_counts: Dictionary[String, int] = {}


## Experimento consumo (06/12/2026, worktree `exp-comida`). J = o morador com saldo acima de uma reserva compra, de tempos em tempos, bens que NÃO são comida (lenha = `wood`, tecido = `fabric`, ferramenta = `tool`) no mercado do PRÓPRIO povoado,
## pelo mesmo fluxo do `buy` (`request_trade` + `Ledger`), e o bem é consumido (destruído com o motivo `consumed`, como a refeição): nenhuma moeda é criada nem destruída (a moeda vai do morador ao caixa do mercado). Intensidade por variável de ambiente,
## em unidades por morador por semana (aceita fração): `LW_J_WOOD`, `LW_J_CLOTH` (o bem `fabric`) e `LW_J_TOOL`; sem a variável, a taxa do bem é 0. `LW_J_RESERVE_DAYS` = reserva em dias de refeição (padrão 2). Só a flag J liga isto.
const J_GOODS: Array[String] = ["wood", "fabric", "tool"]
const J_ENV_NAMES: Array[String] = ["LW_J_WOOD", "LW_J_CLOTH", "LW_J_TOOL"]
const J_RESERVE_ENV: String = "LW_J_RESERVE_DAYS"
const J_RESERVE_DAYS_DEFAULT: int = 2
## Refeições por dia que a reserva cobre (o medidor mostra cerca de 2,6 por morador por dia).
const J_MEALS_PER_DAY: int = 3
## As taxas ficam em milésimos de unidade por semana; o crédito do morador cresce `taxa x minutos` e uma unidade custa `J_MILLI x J_WEEK_MINUTES` de crédito.
const J_MILLI: int = 1000
const J_WEEK_MINUTES: int = 10080

static var _j_rates: Array[int] = []
static var _j_reserve_days: int = J_RESERVE_DAYS_DEFAULT
static var _j_loaded: bool = false


## A taxa do bem `J_GOODS[index]`, em milésimos de unidade por morador por semana.
static func j_rate_milli(index: int) -> int:
	_load_j()
	return _j_rates[index]


static func j_reserve_days() -> int:
	_load_j()
	return _j_reserve_days


static func _load_j() -> void:
	if _j_loaded:
		return
	_j_loaded = true
	_j_rates.clear()
	for env_name: String in J_ENV_NAMES:
		_j_rates.append(maxi(0, roundi(OS.get_environment(env_name).to_float() * J_MILLI)))
	var days: String = OS.get_environment(J_RESERVE_ENV)
	if not days.is_empty():
		_j_reserve_days = maxi(0, days.to_int())


static func note(key: String, amount: int = 1) -> void:
	if diag:
		diag_counts[key] = int(diag_counts.get(key, 0)) + amount


static func tally(key: String, amount: int = 1) -> void:
	if counting:
		meters[key] = int(meters.get(key, 0)) + amount


static func has(flag: String) -> bool:
	if not _loaded:
		_loaded = true
		for part: String in OS.get_environment("LW_FLAGS").split(",", false):
			_flags[part.strip_edges()] = true
	return _flags.has(flag)
