class_name GameModules
extends RefCounted
## Módulos do mundo do JOGO (LW-048): a lista de quem entra no `SimulationRunner` fica só aqui. O `SimulationHost` a usa ao
## iniciar um jogo novo e os testes de integração a usam para montar o MESMO mundo (por isso é uma função única, pequena).
## Hoje o personagem, o `world` (LW-097c; o estado de rota), a `economy` (LW-088a; só a casca, sem comportamento) e o `npc` (LW-057), módulos registrados no `World` NESSA ordem (o `world` vem logo depois do personagem; a `economy` vem antes do `npc`,
## que vai abrir as contas dela; LW-150 C-2b: o `combat` vem depois do `npc`, só quando há os catálogos de itens e habilidades do `character_setup`), e o serviço de interação com pontos de interesse (LW-049; conteúdo, sem estado
## salvo, por isso NÃO é registrado no `World` e não muda o save); cada módulo novo do jogo é criado aqui e em mais nenhum lugar. LW-160d1: o adaptador da coleta (`GatherSkillAdapter`, DEC-246) liga o `GoodsGathered` da economia ao `request_use_skill` do `character`; não tem estado salvo (por isso NÃO é registrado no `World`) e fica no campo `gather_skill_adapter`, para o dono do jogo poder chamar `release()`. LW-148 T5b1: o adaptador da forja (`ForgeDeliveryAdapter`, DEC-246 emendada) cumpre a porta de entrega do item forjado e é ligado à `economy` por `set_forge_delivery_port`; também não tem estado salvo e fica no campo `forge_delivery_adapter`. LW-148c C5-T4: o adaptador da venda (`ItemSaleAdapter`, DEC-246 emendada) cumpre a porta de venda do equipamento e é ligado à `economy` por `set_item_sale_port`; também sem estado salvo, no campo `item_sale_adapter`. O que vem de `data/` (o terreno)
## entra pelo construtor do módulo, sem global nem autoload. Contrato: docs/modules/app.md.

## Nome do módulo `world` (LW-097c), registrado depois do `character` e antes da `economy`; também é a chave dele no save.
const WORLD_NAME: String = "world"
## Nome do módulo no mundo (é a chave dele no save).
const CHARACTER_NAME: String = "character"
## Nome do módulo `economy` (LW-088a), registrado depois do `character` e antes do `npc`; também é a chave dele no save.
const ECONOMY_NAME: String = "economy"
## Nome do módulo `npc` (LW-057), registrado depois da `economy`; também é a chave dele no save.
const NPC_NAME: String = "npc"
## Nome do módulo `combat` (LW-150, tarefa C-2b), registrado depois do `npc`; também é a chave dele no save (que ele omite enquanto está vazio).
const COMBAT_NAME: String = "combat"

var result: Result = Result.success()
## Os nove só valem se `result.ok` (os seis módulos e serviços e os três adaptadores); `combat` é nulo sem os catálogos do `character_setup`.
var world: WorldModule
var character: CharacterModule
var economy: EconomyModule
var npc: NpcModule
var combat: CombatModule
var interaction: InteractionService
## O adaptador da coleta (LW-160d1): guarda a assinatura do `GoodsGathered`; `release()` a cancela.
var gather_skill_adapter: GatherSkillAdapter
## O adaptador da forja (LW-148 T5b1; DEC-246 emendada): cumpre a `ForgeDeliveryPort` da economia, que o guarda num campo (`set_forge_delivery_port`); este campo existe para os testes e o dono do jogo poderem vê-lo, a economia não depende dele.
var forge_delivery_adapter: ForgeDeliveryAdapter
## O adaptador da venda de equipamento (LW-148c C5-T4; DEC-246 emendada): cumpre a `ItemSalePort` da economia, que o guarda num campo (`set_item_sale_port`); este campo existe para os testes e o dono do jogo poderem vê-lo, a economia não depende dele.
var item_sale_adapter: ItemSaleAdapter


## Registra no `runner` (ainda não iniciado) os módulos do jogo, com o terreno e os pontos de interesse já carregados (`points` pode
## ser vazio: toda interação então dá "ponto desconhecido"). `npc_setup` (LW-067): os dados do `npc` já lidos (NpcSetup); sem ele, ou com
## `result` de falha, o `npc` nasce sem definições e sem nenhum NPC (o comportamento dos testes que não precisam de população). Terreno nulo
## ou runner já iniciado: falha tratada em `result`, sem módulo nenhum registrado. `economy_setup` (LW-090c): os dados da economia já lidos (EconomySetup); sem ele a `economy` nasce sem definições (sem bens e sem mercados, como a casca), porque o NPC ainda não usa a economia e criar os mercados gastaria os primeiros IDs do `core` (a ligação do jogo é da LW-093); com um EconomySetup de falha, falha tratada em `result`.
## `world_setup` (LW-097c): as rotas já lidas e o sinal de build de desenvolvimento (WorldSetup); sem ele o `world` nasce sem rotas, mas é registrado (tem o bloco dele no save). LW-098d3: a `economy` (com `economy_setup`) recebe esse `world` pelo construtor, a porta de rotas da caravana (economy.md, 9.2); sem `world_setup` ele é o `world` vazio e nenhuma caravana acha caminho.
## `character_setup` (LW-147 e LW-148, ligação): os catálogos de habilidades e de itens já lidos (CharacterSetup); com ele o `character` os recebe, e a capacidade de carga é a `weight_capacity` do tipo de dono do jogador nas definições da `economy_setup` (sem a economia, ou sem esse tipo, -1: o módulo não confere o peso). Sem ele (ou nulo) o `character` nasce como antes, sem catálogos: `request_use_skill`, `request_create_item` e `peek_inventory` recusam. LW-149b: com `places` no setup ele traz também as origens e o kit inicial, que o `character` recebe (nulos = o personagem de antes). Com `result` de falha, falha tratada em `result` (o código e a mensagem do setup) ANTES de registrar qualquer módulo.
static func register(runner: SimulationRunner, terrain: TerrainData, points: Array[PointOfInterest] = [], npc_setup: NpcSetup = null, economy_setup: EconomySetup = null, world_setup: WorldSetup = null, character_setup: CharacterSetup = null) -> GameModules:
	var modules: GameModules = GameModules.new()
	if terrain == null:
		modules.result = Result.failure("GAME_MODULES_NO_TERRAIN", "GameModules.register: terreno nulo; esperado um TerrainData carregado para o módulo '%s'." % CHARACTER_NAME)
		return modules
	# LW-150 C-2b: os dados do combate são lidos antes de registrar qualquer módulo, conferidos contra os itens e as habilidades do jogo; sem esses catálogos não há combate.
	var combat_items: CombatDefsLoader.ItemRefs = null
	var combat_data: CombatDefsLoader.LoadResult = null
	if character_setup != null and character_setup.result.ok and character_setup.items != null and character_setup.skills != null:
		combat_items = _combat_item_refs(character_setup.items)
		combat_data = CombatDefsLoader.load_dir(CombatDefsLoader.DEFAULT_DIR, combat_items, _skill_ids(character_setup.skills))
		if not combat_data.result.ok:
			modules.result = combat_data.result
			return modules
	var character_module: CharacterModule = CharacterModule.new(terrain)
	if character_setup != null:
		if not character_setup.result.ok:
			modules.result = character_setup.result
			return modules
		var forge: ForgeDataLoader.LoadResult = character_setup.forge
		character_module = CharacterModule.new(terrain, character_setup.skills, character_setup.items, _player_capacity(economy_setup), character_setup.origins, character_setup.kit, forge.recipes if forge != null else null, forge.tiers if forge != null else null)
	var registered: Result = runner.register_module(CHARACTER_NAME, character_module)
	if not registered.ok:
		modules.result = registered
		return modules
	modules.character = character_module
	var world_module: WorldModule = WorldModule.new()
	if world_setup != null:
		if not world_setup.result.ok:
			modules.result = world_setup.result
			return modules
		world_module = WorldModule.new(world_setup.routes, world_setup.is_development_build, world_setup.provinces, world_setup.cultures)
	registered = runner.register_module(WORLD_NAME, world_module)
	if not registered.ok:
		modules.result = registered
		return modules
	modules.world = world_module
	var economy_module: EconomyModule = EconomyModule.new()
	if economy_setup != null:
		if not economy_setup.result.ok:
			modules.result = economy_setup.result
			return modules
		economy_module = EconomyModule.new(false, economy_setup.definitions, world_module)
	registered = runner.register_module(ECONOMY_NAME, economy_module)
	if not registered.ok:
		modules.result = registered
		return modules
	modules.economy = economy_module
	var npc_module: NpcModule = NpcModule.new()
	if npc_setup != null and npc_setup.result.ok:
		npc_module = NpcModule.new(npc_setup.need_defs, npc_setup.routine, npc_setup.definitions, economy_module)
	registered = runner.register_module(NPC_NAME, npc_module)
	if not registered.ok:
		modules.result = registered
		return modules
	modules.npc = npc_module
	if combat_data != null:
		var combat_module: CombatModule = CombatModule.new(CombatCatalog.new(combat_data), combat_items, character_module)
		registered = runner.register_module(COMBAT_NAME, combat_module)
		if not registered.ok:
			modules.result = registered
			return modules
		modules.combat = combat_module
	modules.interaction = InteractionService.new(points, runner.world.context)
	modules.gather_skill_adapter = GatherSkillAdapter.new(runner.world.context.events, character_module)
	# LW-148 T5b1: a porta de entrega do item forjado (síncrona, DENTRO do `request_finish_craft`) entra pelo setter da economia; o load real monta módulos novos por este mesmo `register`, então a porta volta ligada.
	modules.forge_delivery_adapter = ForgeDeliveryAdapter.new(character_module)
	economy_module.set_forge_delivery_port(modules.forge_delivery_adapter)
	# LW-148c C5-T4: a porta de venda do equipamento (o `can_take` e o `take`, síncronos, DENTRO do `request_sell_item`) entra pelo setter da economia, como a da forja; o load real monta módulos novos por este mesmo `register`, então a porta volta ligada.
	modules.item_sale_adapter = ItemSaleAdapter.new(character_module)
	economy_module.set_item_sale_port(modules.item_sale_adapter)
	return modules


## Id do item de arma e de armadura -> linha do combate, para o carregador conferir e o módulo traduzir o equipamento (o carregador do combate não conhece as classes de item; AGENTS 5.1).
static func _combat_item_refs(items: ItemDefsLoader.LoadResult) -> CombatDefsLoader.ItemRefs:
	var refs: CombatDefsLoader.ItemRefs = CombatDefsLoader.ItemRefs.new(CharacterSetup.DEFAULT_DIR.path_join(ItemDefsLoader.ITEMS_FILE))
	for def: ItemDef in items.items:
		if def.slot == ItemDef.SLOT_WEAPON:
			refs.weapons[def.id] = def.combat_def_id
		else:
			refs.armors[def.id] = def.combat_def_id
	return refs


static func _skill_ids(skills: SkillDefsLoader.LoadResult) -> Array[String]:
	var ids: Array[String] = []
	for def: SkillDef in skills.skills:
		ids.append(def.id)
	return ids


## A capacidade de carga do personagem (LW-148): a `weight_capacity` do tipo de dono do jogador nas definições da economia, a mesma do inventário de mercadorias dele. Sem a economia (ou com ela inválida, que `register` aponta adiante) ou sem esse tipo: `CharacterModule.NO_CAPACITY`, o módulo não confere o peso.
static func _player_capacity(economy_setup: EconomySetup) -> int:
	if economy_setup == null or not economy_setup.result.ok:
		return CharacterModule.NO_CAPACITY
	for kind: OwnerKindDef in economy_setup.definitions.kinds:
		if kind.id == ContractTemplateLoader.KIND_PLAYER:
			return kind.weight_capacity
	return CharacterModule.NO_CAPACITY
