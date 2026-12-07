class_name SolvencyCells
extends RefCounted
## As colunas de solvência do `tools/measure_economy --solvency` (régua P29, PROPOSTA). Só LÊ: não cria nada, não muda o estado do jogo e não tem regra de jogo; guarda apenas a memória das paradas e a contagem das folhas, que são dela.
## As células, na ordem de `columns()` e de `row()`: `money_market_<x>`, UMA por povoado (o caixa do mercado dele, a MESMA conta que `money_market` soma; `<x>` é a última letra do ID do povoado, como em `food_market_<x>`);
## `sites_idle_max_days` (a maior sequência de linhas diárias seguidas em que um local de produção foi visto PARADO, contando a linha de agora; 0 se todos rodam); `sites_idle_over_7d` (quantos locais têm sequência acima de `IDLE_LIMIT_DAYS`);
## `posts_paid_hours` (ACUMULADO desde que a classe nasceu: as horas de folha de posto de serviço pagas, um `WagesPaid` por posto e por hora; os `WagesPaid` dos locais de produção NÃO contam).
## A parada é a que o jogo mostra na hora da linha (as 05:45 do `measure_economy`), não a de cada hora do dia. A folha é acumulada pela assinatura do `WagesPaid`: a classe tem de nascer antes do primeiro passo do jogo para ouvir tudo.

## O limite PROPOSTO da régua P29 (item 5): um local parado por mais de 7 linhas seguidas conta em `sites_idle_over_7d`. O número está no NOME da coluna: mudar o limite exige mudar o nome também.
const IDLE_LIMIT_DAYS: int = 7
const COLUMN_MONEY_MARKET: String = "money_market_"
const COLUMN_IDLE_MAX: String = "sites_idle_max_days"
const COLUMN_IDLE_OVER: String = "sites_idle_over_7d"
const COLUMN_POSTS_PAID: String = "posts_paid_hours"

var _economy: EconomyModule
var _settlements: Array[String] = []
## Os IDs dos postos de serviço (lidos uma vez): é por eles que o `WagesPaid` de posto se distingue do de local de produção.
var _post_ids: Dictionary[int, bool] = {}
## Local de produção parado agora: o dia da primeira linha em que foi visto parado. Quem volta a rodar sai daqui.
var _stopped_since: Dictionary[int, int] = {}
var _posts_paid_hours: int = 0


## `settlements`: os povoados em ordem, os mesmos que o medidor descobriu. `events`: o barramento do mundo (`world.context.events`), onde a classe assina o `WagesPaid`.
func _init(economy: EconomyModule, settlements: Array[String], events: EventBus) -> void:
	_economy = economy
	_settlements.assign(settlements)
	for settlement_id: String in _settlements:
		for post: EconomyReplies.PostQuery in economy.peek_posts_of(settlement_id).posts:
			_post_ids[post.workplace_id] = true
	events.subscribe(NpcModule.WAGES_PAID_EVENT_TYPE, _on_wages_paid)


## Os nomes das colunas, na ordem de `row()`: o `measure_economy` os põe no FIM do cabeçalho.
func columns() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for settlement_id: String in _settlements:
		names.append(COLUMN_MONEY_MARKET + settlement_id.right(1))
	names.append_array(PackedStringArray([COLUMN_IDLE_MAX, COLUMN_IDLE_OVER, COLUMN_POSTS_PAID]))
	return names


## As células do dia `day` (o dia da linha). A parada de um local é `day` menos o primeiro dia em que a linha o viu parado, mais 1: para a conta ser exata, chame uma vez por dia (como o medidor faz), porque uma retomada entre duas chamadas passa despercebida. Chamar duas vezes no mesmo dia, sem passo no meio, dá o mesmo resultado.
func row(day: int) -> PackedStringArray:
	var cells: PackedStringArray = PackedStringArray()
	for settlement_id: String in _settlements:
		cells.append(str(_economy.peek_balance(_economy.peek_market_of(settlement_id).market_id).balance))
	cells.append_array(_idle_cells(day))
	cells.append(str(_posts_paid_hours))
	return cells


## Atualiza a memória das paradas com o estado de agora e devolve a maior sequência e quantos locais passam do limite.
func _idle_cells(day: int) -> PackedStringArray:
	var longest: int = 0
	var over_limit: int = 0
	for settlement_id: String in _settlements:
		for site: EconomyReplies.SiteQuery in _economy.peek_sites_of(settlement_id).sites:
			var streak: int = _streak_of(site, day)
			longest = maxi(longest, streak)
			over_limit += int(streak > IDLE_LIMIT_DAYS)
	return PackedStringArray([str(longest), str(over_limit)])


## Quantas linhas seguidas, a de agora incluída, o local foi visto parado; 0 se roda agora (e a memória dele se apaga).
func _streak_of(site: EconomyReplies.SiteQuery, day: int) -> int:
	if site.running:
		_stopped_since.erase(site.workplace_id)
		return 0
	if not _stopped_since.has(site.workplace_id):
		_stopped_since[site.workplace_id] = day
	return day - _stopped_since[site.workplace_id] + 1


func _on_wages_paid(event: SimEvent) -> void:
	var paid: WagesPaid = event as WagesPaid
	if paid != null and _post_ids.has(paid.workplace_id):
		_posts_paid_hours += 1
