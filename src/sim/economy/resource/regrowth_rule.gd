class_name RegrowthRule
extends RefCounted
## A regra da regeneração PREGUIÇOSA dos nós de recurso (LW-160b2; docs/modules/economy.md, 18.10): função pura, só inteiros, sem relógio, sem sorteio e sem tick. Quem chama passa o minuto de simulação; o resultado depende SÓ desse minuto e do estado do nó, nunca da cadência do passo: materializar em vários minutos ou de uma vez dá o mesmo estoque e o mesmo `last_regrow_minute` (teste com passos de 1, 60 e 180 minutos).
## A conta é a do contrato: `periodos = floor_div(agora - last_regrow_minute, regrow_minutes)`; `criar = min(periodos * regrow_units, max_stock - estoque)`; o relógio do nó avança `periodos * regrow_minutes` (o RESTO de tempo não se perde) e, com o estoque cheio depois disso, vai a `agora`: estoque cheio NÃO acumula tempo (o relógio do nó nunca anda para trás: vai ao MAIOR entre `last_regrow_minute` e `agora`, e os dois só diferem se `agora` vier antes do relógio do nó, o que o relógio da simulação não faz). `regrow_minutes` vem do carregador (1 ou mais), então a divisão nunca é por zero.

## O "nenhum" de `next_regrow_minute`: com o estoque cheio não há próxima unidade. Todo minuto de simulação válido é 0 ou mais, então o -1 não se confunde com um minuto.
const NONE: int = -1


## O que a regra faz de um nó num minuto: as unidades a criar, o novo `last_regrow_minute` e o estoque DEPOIS de criar (o projetado, que a consulta mostra sem gravar nada).
class Outcome:
	extends RefCounted

	var units: int
	var last_regrow_minute: int
	var stock: int

	func _init(created_units: int, new_last_regrow_minute: int, new_stock: int) -> void:
		units = created_units
		last_regrow_minute = new_last_regrow_minute
		stock = new_stock


## A conta do contrato sobre o estoque de agora (`stock`), o relógio do nó (`last_regrow_minute`) e o minuto do comando (`now`). O relógio de um nó NUNCA anda para trás: `now` antes do `last_regrow_minute` dá zero períodos (nunca negativo) e, mesmo com o estoque cheio, deixa o relógio onde está.
static func apply(stock: int, last_regrow_minute: int, now: int, max_stock: int, regrow_units: int, regrow_minutes: int) -> Outcome:
	var periods: int = maxi(0, IntMath.floor_div(now - last_regrow_minute, regrow_minutes))
	var units: int = mini(periods * regrow_units, maxi(0, max_stock - stock))
	var new_stock: int = stock + units
	var new_last: int = last_regrow_minute + periods * regrow_minutes
	if new_stock >= max_stock:
		new_last = maxi(last_regrow_minute, now)
	return Outcome.new(units, new_last, new_stock)


## O minuto da próxima unidade, lido do resultado da regra (o estoque e o relógio de DEPOIS dela), ou `NONE` se o estoque está cheio.
static func next_regrow_minute(outcome: Outcome, max_stock: int, regrow_minutes: int) -> int:
	return NONE if outcome.stock >= max_stock else outcome.last_regrow_minute + regrow_minutes
