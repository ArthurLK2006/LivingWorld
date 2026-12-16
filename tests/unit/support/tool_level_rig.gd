extends RefCounted
## Ajudante dos testes da coleta por TIPO e NÍVEL (E4-1; contrato 18.14): a economia REAL (`ResourceRig.build`: `data/economy` num `EconomyState` montado à mão) MAIS bens-ferramenta e nós de teste acrescentados às definições ANTES de criar o estado (o `GoodsStore` monta a tabela de bens na criação). Nada em `data/`: o dado de hoje não tem ferramenta por tipo e nível. Sem `class_name`: os testes o carregam por `preload`.

## Picareta em três níveis, cada um com tempo e bônus DIFERENTES (a escolha da melhor aparece no tempo e no rendimento), e um machado (outro tipo).
const KIND: String = "pickaxe"
const OTHER_KIND: String = "axe"
## Nível 1: tempo cheio (10000) e nenhum bônus. Nível 2: 80% do tempo e +1. Nível 3: 50% do tempo e +2. Machado: 70% e +3.
const PICK_1: String = "pickaxe_lv1"
const PICK_2: String = "pickaxe_lv2"
const PICK_3: String = "pickaxe_lv3"
const AXE_1: String = "axe_lv1"
## Nós de minério (`ore`, rendimento 2, como o de dados) que pedem picareta: nível 1 (10 min, estoque 30), nível 2 (7 min), nível 3 (10 min), nível 1 com estoque 3 (o teto do rendimento) e nível 1 com 1 minuto (o piso da duração).
const NODE_1: String = "node_test_ore_lv1"
const NODE_2: String = "node_test_ore_lv2"
const NODE_3: String = "node_test_ore_lv3"
const NODE_SMALL: String = "node_test_ore_small"
const NODE_QUICK: String = "node_test_ore_quick"
const NODE_YIELD_UNITS: int = 2
## O nó da FORMA ANTIGA (pede o bem exato `tool`, sem tipo e nível), com os valores que o nó real da madeira tinha até a S6b (40 de estoque, 3 por coleta, 5 minutos): desde a S6b nenhum nó real está na forma antiga, e a regra "a forma antiga segue como era" se prova com este.
const NODE_OLD: String = "node_test_wood_old"
const OLD_TOOL: String = "tool"


## O rig de `ResourceRig` (estado montado à mão, sem módulo) com as ferramentas e os nós de teste nas definições e o jogador já aberto.
static func build() -> ResourceRig:
	var rig: ResourceRig = ResourceRig.new()
	var setup: EconomySetup = EconomySetup.from_dir(EconomySetup.DEFAULT_DIR)
	if not setup.result.ok:
		push_error("ToolLevelRig: a economia real não carregou: %s" % setup.result.message)
	rig.definitions = setup.definitions
	rig.definitions.goods.append(_tool(PICK_1, KIND, 1, 10000, 0))
	rig.definitions.goods.append(_tool(PICK_2, KIND, 2, 8000, 1))
	rig.definitions.goods.append(_tool(PICK_3, KIND, 3, 5000, 2))
	rig.definitions.goods.append(_tool(AXE_1, OTHER_KIND, 1, 7000, 3))
	rig.definitions.resource_nodes.append(_node(NODE_1, 1, 30, 10))
	rig.definitions.resource_nodes.append(_node(NODE_2, 2, 30, 7))
	rig.definitions.resource_nodes.append(_node(NODE_3, 3, 30, 10))
	rig.definitions.resource_nodes.append(_node(NODE_SMALL, 1, 3, 10))
	rig.definitions.resource_nodes.append(_node(NODE_QUICK, 1, 30, 1))
	rig.definitions.resource_nodes.append(ResourceNodeDef.new(NODE_OLD, "wood", "poi_%s" % NODE_OLD, 40, 2, 60, 3, 5, 5, OLD_TOOL))
	var rules: TradeRules = rig.definitions.trade_rules if rig.definitions.trade_rules != null else NeutralTradeRules.new()
	rig.state = EconomyState.create(rig.definitions, rules, true)
	rig.player()
	return rig


static func _tool(good_id: String, kind: String, level: int, time_bp: int, bonus: int) -> GoodDef:
	var good: GoodDef = GoodDef.new(good_id, "good.%s.name" % good_id, GoodDef.CATEGORY_TOOL, 30, 2, 0)
	good.tool_kind = kind
	good.tool_level = level
	good.work_time_bp = time_bp
	good.yield_bonus = bonus
	return good


static func _node(node_id: String, min_level: int, stock: int, minutes: int) -> ResourceNodeDef:
	return ResourceNodeDef.new(node_id, "ore", "poi_%s" % node_id, stock, 1, 60, NODE_YIELD_UNITS, minutes, 10, "", KIND, min_level)
