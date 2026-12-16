class_name GoodDef
extends RefCounted
## Definição de um bem (LW-089; docs/modules/economy.md, seção 3, e docs/economy/dados.md): conteúdo de `data/economy/goods.json`, SÓ LEITURA depois de montado (o `GoodsLoader` valida e cria). Valor e peso são
## inteiros [HIP] em dados (a calibração é da LW-112). `perishability_days` (0 = não perece) ainda não tem comportamento na Fase 3. `need_id` e `need_relief` só existem no bem de consumo do NPC (o contrato
## manda: `bread` e `grain`): quanto 1 unidade alivia da necessidade, na escala de 0 a 100 do `npc`. A economia NÃO importa o `npc`: `need_id` é só texto, conferido contra as necessidades pelo verificador da LW-093a.

const CATEGORY_FOOD: String = "food"
const CATEGORY_RAW_MATERIAL: String = "raw_material"
const CATEGORY_PROCESSED: String = "processed"
const CATEGORY_TOOL: String = "tool"
## Vocabulário fechado. `weapon`, `luxury` e `magic` são aceitos e RESERVADOS, sem uso na Fase 3 (GDD 12.3).
const CATEGORIES: Array[String] = [CATEGORY_FOOD, CATEGORY_RAW_MATERIAL, CATEGORY_PROCESSED, CATEGORY_TOOL, "weapon", "luxury", "magic"]
## Faixas de segurança [HIP] da ferramenta com tipo e nível (contrato 18.14, R1 a R3): nível de 1 a 9; tempo da coleta em pontos-base, em que 10000 é o tempo cheio (100%) e nunca passa disso; rendimento extra de 0 a 100 unidades.
const MIN_TOOL_LEVEL: int = 1
const MAX_TOOL_LEVEL: int = 9
const FULL_WORK_TIME_BP: int = 10000
const MAX_YIELD_BONUS: int = 100

var id: String
var name_key: String
var category: String
var base_value: int
var weight: int
var perishability_days: int
var need_id: String
var need_relief: int
## Bem de casa (DEC-248; opcional, `household_use`): o morador o compra e gasta sem aliviar necessidade (a lenha). Nunca junto de `need_id`.
var household_use: bool = false
## Bem obtido só pelo jogador (coleta ou fabricação) e pela reposição do mercado, sem cadeia de NPC (contrato 18.14, R21; opcional, `player_sourced`): nenhuma receita de produção de NPC o produz, e o `ProductionLoader` recusa a que o produza. Padrão falso: o bem comum segue exigindo exatamente uma receita.
var player_sourced: bool = false
## Ferramenta com tipo e nível (contrato 18.14, R1; opcional, `tool_kind` e `tool_level` JUNTOS, só na categoria `tool`): o nó de recurso pede um tipo e um nível mínimo. Vazio e 0 = bem sem tipo (o `tool` genérico). Cada par (tipo, nível) pertence a um bem só (R4).
var tool_kind: String = ""
var tool_level: int = 0
## Fração do tempo da coleta com esta ferramenta, em pontos-base (R2): 10000 = 100%, 8000 = 80%. Só em bem com `tool_kind`.
var work_time_bp: int = FULL_WORK_TIME_BP
## Unidades somadas ao rendimento do nó ANTES da faixa da perícia (R3). Só em bem com `tool_kind`.
var yield_bonus: int = 0


func _init(good_id: String, good_name_key: String, good_category: String, value: int, unit_weight: int, days: int, relieved_need_id: String = "", relief: int = 0) -> void:
	id = good_id
	name_key = good_name_key
	category = good_category
	base_value = value
	weight = unit_weight
	perishability_days = days
	need_id = relieved_need_id
	need_relief = relief


## O bem é comida do NPC (alivia uma necessidade)?
func is_consumable() -> bool:
	return not need_id.is_empty()


## O bem é ferramenta com tipo e nível (serve a nó que pede tipo e nível mínimo)? O `tool` genérico, sem tipo, não.
func is_leveled_tool() -> bool:
	return not tool_kind.is_empty()
