class_name BuybackParams
extends RefCounted
## O parâmetro da venda de equipamento ao mercado (LW-148c C5-T1; `data/economy/buyback_params.json`, uma linha; docs/modules/economy.md, 18.5 e 18.12), SÓ LEITURA depois de montado. `buyback_bp` é a fração do valor do item que o mercado paga, em pontos-base (10000 = o valor inteiro): de 1 a 10000, sem zero (com 0 o "mínimo 1" da 18.5 ainda pagaria 1 moeda);
## 5000 [HIP], decidido por Arthur em 01/12/2026 (o mercado paga a metade). Vem SÓ do dado: nenhum valor padrão no código. INERTE até a C5-T3 (a venda) e a C5-T4 (a fiação no `EconomySetup`): hoje só os testes o montam. Moldes: `FlowParams` e `CaravanParams`.

## O `id` da única linha do arquivo.
const ROW_ID: String = "buyback"

## Os pontos-base do valor do item que o mercado paga: 1 a 10000.
var buyback_bp: int


## `record`: a linha de `buyback_params.json` já validada (a coluna presente e inteira, na faixa).
func _init(record: Dictionary) -> void:
	buyback_bp = record["buyback_bp"]


## A linha no formato do arquivo: reescrita e relida pelo carregador, dá o mesmo objeto (como no vizinho `FlowParams`).
func to_record() -> Dictionary:
	return {"id": ROW_ID, "buyback_bp": buyback_bp}
