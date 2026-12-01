class_name CharacterModule
extends SimModule
## Estado lógico mínimo do jogador (LW-035; contrato em docs/modules/character.md): identidade,
## posição e orientação de cada personagem, num Dictionary indexado por actor_id (o módulo não
## supõe um jogador só). O corpo físico é da apresentação; aqui fica só a posição lógica.
## O terreno entra pelo construtor e só é consultado: a regra de "dentro do mapa" é do world.
## LW-147b: aqui também mora o progresso das habilidades por uso (nível e pontos por ator). O catálogo
## delas (LW-147a) entra pelo construtor, opcional; quem chama `request_use_skill` são os adaptadores
## do `app` e o `combat` (DEC-246): o módulo não ouve eventos de outros módulos.
## LW-148 parte 2a: aqui também moram as INSTÂNCIAS de item de cada ator (o "inventário": estado, criação, consulta e save). O catálogo de itens (LW-148 parte 1) e a capacidade de carga entram pelo construtor, opcionais.
## LW-149b: aqui também se aplica a ORIGEM e o KIT INICIAL quando o personagem nasce (`request_spawn`): o catálogo de origens e o kit (LW-149a) entram pelo construtor, opcionais. A origem é só narrativa: ela define o local de partida e o id guardado; o kit é um só, igual em toda origem.

const CODE_NOT_READY: String = "CHARACTER_NOT_READY"
const CODE_UNKNOWN_ACTOR: String = "CHARACTER_UNKNOWN_ACTOR"
const CODE_OUT_OF_BOUNDS: String = "CHARACTER_OUT_OF_BOUNDS"
const CODE_INVALID_VALUE: String = "CHARACTER_INVALID_VALUE"
const CODE_INVALID_SAVE: String = "CHARACTER_INVALID_SAVE"
const CODE_NO_ID: String = "CHARACTER_NO_ID"
const CODE_DUPLICATE_ID: String = "CHARACTER_DUPLICATE_ID"
## Códigos dos itens (LW-148 partes 2a e 2b; docs/modules/character.md, E7).
const CODE_ITEM_UNKNOWN: String = "CHARACTER_ITEM_UNKNOWN"
const CODE_TOO_HEAVY: String = "CHARACTER_TOO_HEAVY"
const CODE_ITEM_NOT_HERE: String = "CHARACTER_ITEM_NOT_HERE"
const CODE_SLOT_INVALID: String = "CHARACTER_SLOT_INVALID"
## Códigos do nascimento (LW-149b; docs/modules/character.md, E6): a origem pedida não existe; o catálogo de origens ou o kit não servem (é também o código dos carregadores de dados).
const CODE_ORIGIN_UNKNOWN: String = "CHARACTER_ORIGIN_UNKNOWN"
const CODE_DATA_INVALID: String = "CHARACTER_DATA_INVALID"
## Códigos da fabricação (LW-148 T3; docs/modules/character.md, E10): receita inexistente, receita que o ator ainda não conhece, receita já conhecida (o instrutor não cobra duas vezes), receita sem instrutor e instância equipada (não pode ser desfeita).
const CODE_RECIPE_UNKNOWN: String = "CHARACTER_RECIPE_UNKNOWN"
const CODE_RECIPE_LOCKED: String = "CHARACTER_RECIPE_LOCKED"
const CODE_RECIPE_KNOWN: String = "CHARACTER_RECIPE_KNOWN"
const CODE_RECIPE_NOT_TEACHABLE: String = "CHARACTER_RECIPE_NOT_TEACHABLE"
const CODE_ITEM_IN_USE: String = "CHARACTER_ITEM_IN_USE"
## A habilidade da fabricação: a sexta linha de `skills.json`.
const SKILL_FORGING: String = "forging"
## `carry_capacity` negativo: o módulo não confere o peso (a ponte o confere antes; E1).
const NO_CAPACITY: int = -1
## Orientação de quem acaba de nascer, em radianos. [HIP]
const SPAWN_YAW: float = 0.0
const KEY_CHARACTERS: String = "characters"
const KEY_POSITION: String = "position"
const KEY_YAW: String = "yaw"
## A chave OPCIONAL do save de cada ator (só existe se ele já usou alguma habilidade) e os dois campos de cada habilidade.
const KEY_SKILLS: String = "skills"
const KEY_LEVEL: String = "level"
const KEY_POINTS: String = "points"
## A chave OPCIONAL do save de cada ator com a origem (só existe se ele nasceu com uma; LW-149b).
const KEY_ORIGIN: String = "origin"
## Números da posição salva: um por eixo (x, y, z).
const POSITION_AXES: int = 3
## O maior inteiro que o decimal do JSON guarda sem perda (2^53 - 1).
const MAX_SAFE_INTEGER: int = 9007199254740991

var _terrain: TerrainData
var _ctx: SimContext
## Motivo de o terreno não servir (vazio = serve). Calculado uma vez em setup(), porque
## TerrainData.validate() varre a grade inteira e não pode rodar a cada comando.
var _terrain_problem: String = "setup() ainda não foi chamado"
## O catálogo das habilidades (por id) e o nível inicial dos dados. Sem catálogo, ou com carga inválida, os dois comandos de habilidade recusam com o motivo em `_skills_problem` (vazio = há catálogo).
var _skill_defs: Dictionary[String, SkillDef] = {}
var _starting_skill_level: int = 0
var _skills_problem: String = "o módulo não recebeu o catálogo de habilidades"
var _characters: Dictionary[int, CharacterState] = {}
## O catálogo dos itens (`problem` não vazio = sem catálogo usável) e a capacidade de carga (`NO_CAPACITY` = o módulo não confere o peso).
var _items: ItemCatalog
var _carry_capacity: int = NO_CAPACITY
## As origens (`present` falso = o módulo de antes) e o kit inicial que quem nasce recebe (LW-149b).
var _origins: OriginCatalog
var _kit: StartingKit
## As receitas de fabricação e os bônus de patamar (LW-148 T3; `problem` não vazio = sem catálogo usável).
var _forge: ForgeCatalog


## `skill_catalog`, `item_catalog`, `carry_capacity`, `origin_catalog` e `starting_kit` são opcionais: sem eles o módulo é o de antes, sem habilidades, itens, origens nem kit (só o jogo montado pelo `app` com os dados os recebe). `carry_capacity` negativo = o módulo não confere o peso (a ponte o confere antes, E1). `origin_catalog` e `starting_kit` (LW-149b): nulo = como antes; carga de falha = o módulo recusa o nascimento com o motivo, sem travar.
func _init(terrain: TerrainData, skill_catalog: SkillDefsLoader.LoadResult = null, item_catalog: ItemDefsLoader.LoadResult = null, carry_capacity: int = NO_CAPACITY, origin_catalog: OriginDefsLoader.LoadResult = null, starting_kit: StartingKitLoader.LoadResult = null, forge_recipes: ForgeRecipeLoader.LoadResult = null, forge_tiers: ForgeTierLoader.LoadResult = null) -> void:
	_terrain = terrain
	_items = ItemCatalog.new(item_catalog)
	_origins = OriginCatalog.new(origin_catalog)
	_kit = StartingKit.new(starting_kit)
	# LW-148 T3: `forge_recipes` e `forge_tiers` (os leitores da T1) também são opcionais: nulos = o módulo de antes, sem receitas; a carga que não serve (ou que não bate com os itens) faz as consultas e os comandos da fabricação recusarem com o motivo, sem travar.
	_forge = ForgeCatalog.new(_items, forge_recipes, forge_tiers)
	_carry_capacity = carry_capacity if carry_capacity >= 0 else NO_CAPACITY
	if skill_catalog == null:
		return
	if not skill_catalog.result.ok:
		_skills_problem = "catálogo de habilidades inválido (%s: %s)" % [skill_catalog.result.code, skill_catalog.result.message]
		return
	for def: SkillDef in skill_catalog.skills:
		_skill_defs[def.id] = def
	_starting_skill_level = skill_catalog.starting_level
	_skills_problem = ""


func setup(ctx: SimContext) -> void:
	_ctx = ctx
	if _terrain == null:
		_terrain_problem = "terreno ausente (nulo)"
		return
	var problems: Array[String] = _terrain.validate()
	_terrain_problem = "" if problems.is_empty() else "terreno inválido: %s" % problems[0]


## Cria um personagem novo (ID novo de ctx.ids). Sem catálogo de origens e com `origin_id` vazio é o nascimento de sempre: no ponto de nascimento do terreno, sem origem. Com catálogo (LW-149b; docs/modules/character.md, E6) `origin_id` vazio vale a PRIMEIRA origem do arquivo (a escolha do jogador vem numa tela futura) e o ator nasce na `start_position` dela, com o `origin_id` guardado; a origem é só narrativa: nada mais muda por causa dela. Se há kit inicial (um só, igual em toda origem), o kit INTEIRO entra no inventário (cada instância com `item_id` novo, na ordem do arquivo; nada é equipado). Recusa módulo sem `setup`, origem desconhecida (`CHARACTER_ORIGIN_UNKNOWN`; também `origin_id` não vazio sem catálogo), catálogo de origens ou kit que não servem (`CHARACTER_DATA_INVALID`) e kit mais pesado que a capacidade (`CHARACTER_TOO_HEAVY`; o limite exato passa). TUDO OU NADA: a conferência vem ANTES de mexer; uma recusa não cria ator nem item, não gasta ID e não muda o estado. Se mesmo assim algo falhar no meio (contador de IDs esgotado), o ator e os itens desta chamada são desfeitos.
func request_spawn(origin_id: String = "") -> SpawnResult:
	var status: Result = _ready_status("request_spawn")
	if not status.ok:
		return SpawnResult.new(status, IdGenerator.NO_ID)
	var refusal: Result = _spawn_refusal(origin_id)
	if not refusal.ok:
		return SpawnResult.new(refusal, IdGenerator.NO_ID)
	var origin: OriginDef = _origins.pick(origin_id)
	var actor_id: int = _ctx.ids.next_id()
	if actor_id == IdGenerator.NO_ID:
		return SpawnResult.new(Result.failure(CODE_NO_ID, "CharacterModule.request_spawn: o contador de IDs esgotou; não há ID novo."), IdGenerator.NO_ID)
	if _characters.has(actor_id):
		return SpawnResult.new(Result.failure(CODE_DUPLICATE_ID, "CharacterModule.request_spawn: o ID novo %d já pertence a um personagem (save inconsistente); nada foi sobrescrito." % actor_id), IdGenerator.NO_ID)
	var state: CharacterState = CharacterState.new(_terrain.peek_spawn_point() if origin == null else origin.start_position, SPAWN_YAW)
	if origin != null:
		state.origin_id = origin.id
	_characters[actor_id] = state
	var given: Result = _give_kit(actor_id, state)
	if not given.ok:
		_characters.erase(actor_id)
		return SpawnResult.new(given, IdGenerator.NO_ID)
	return SpawnResult.new(Result.success(), actor_id)


## Informa a posição e a orientação atuais. Recusa valor não finito e posição fora do mapa; uma
## recusa não altera o estado. A altura Y só precisa ser finita (o personagem pode estar no ar).
func report_position(actor_id: int, pos: Vector3, yaw: float) -> Result:
	var status: Result = _ready_status("report_position")
	if not status.ok:
		return status
	if not _characters.has(actor_id):
		return _unknown_actor("report_position", actor_id)
	if not pos.is_finite() or not is_finite(yaw):
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.report_position: ator %d, valor não finito (posição %s, yaw %s); esperado números finitos." % [actor_id, str(pos), str(yaw)])
	var ground: TerrainData.HeightQuery = _terrain.peek_height(pos.x, pos.z)
	if not ground.result.ok:
		return Result.failure(CODE_OUT_OF_BOUNDS, "CharacterModule.report_position: ator %d, posição %s recusada pelo terreno (%s: %s)" % [actor_id, str(pos), ground.result.code, ground.result.message])
	var state: CharacterState = _characters[actor_id]
	state.position = pos
	state.yaw = yaw
	return Result.success()


## Registra UM uso da habilidade (LW-147b): soma o ganho (a `SkillRule`, números em dados) aos pontos do ator e sobe os níveis que eles pagarem. `difficulty` usa a escala do nível (0 ou mais; acima do `max_level` vale o `max_level`). Publica `SkillImproved` UMA vez se o uso subiu o nível (mesmo que tenha subido vários); só ganhar pontos não publica. Recusa módulo sem `setup`, ator inexistente, módulo sem catálogo, habilidade desconhecida e dificuldade negativa; uma recusa não altera o estado.
func request_use_skill(actor_id: int, skill_id: String, difficulty: int) -> SkillUseResult:
	var status: Result = _ready_status("request_use_skill")
	if not status.ok:
		return SkillUseResult.new(status, 0, 0, false)
	var access: Result = _skill_access("request_use_skill", actor_id, skill_id)
	if not access.ok:
		return SkillUseResult.new(access, 0, 0, false)
	if difficulty < 0:
		return SkillUseResult.new(Result.failure(CODE_INVALID_VALUE, "CharacterModule.request_use_skill: ator %d, habilidade '%s', dificuldade %d negativa; esperado 0 ou mais (a escala do nível)." % [actor_id, skill_id, difficulty]), 0, 0, false)
	var state: CharacterState = _characters[actor_id]
	var before: SkillProgress = _progress_of(state, skill_id)
	var outcome: SkillRule.Outcome = SkillRule.apply_use(_skill_defs[skill_id], before.level, before.points, difficulty)
	state.skills[skill_id] = SkillProgress.new(outcome.level, outcome.points)
	var leveled_up: bool = outcome.levels_gained > 0
	if leveled_up:
		_ctx.events.publish(SkillImproved.new(actor_id, skill_id, before.level, outcome.level))
		# LW-148 T3: um uso de `forging` que subiu o nível pode ter aberto receitas por marco (E10): `RecipeLearned`, DEPOIS do `SkillImproved`.
		if skill_id == SKILL_FORGING:
			_publish_reached_recipes(actor_id, state, _skill_defs[skill_id], before.level, outcome.level)
	return SkillUseResult.new(Result.success(), outcome.level, outcome.points, leveled_up)


## Posição e orientação atuais, em cópia. ID inexistente devolve falha tratada.
func peek_character(actor_id: int) -> CharacterQuery:
	if not _characters.has(actor_id):
		return CharacterQuery.new(_unknown_actor("peek_character", actor_id), Vector3.ZERO, 0.0)
	var state: CharacterState = _characters[actor_id]
	return CharacterQuery.new(Result.success(), state.position, state.yaw, state.origin_id)


## Nível, pontos e patamar da habilidade, em cópia (LW-147b). Habilidade nunca usada: o nível inicial dos dados e 0 pontos. Ator inexistente, módulo sem catálogo e habilidade desconhecida devolvem falha tratada. Só consulta: nunca cria linha no estado.
func peek_skill(actor_id: int, skill_id: String) -> SkillQuery:
	var access: Result = _skill_access("peek_skill", actor_id, skill_id)
	if not access.ok:
		return SkillQuery.new(access, 0, 0, "")
	var progress: SkillProgress = _progress_of(_characters[actor_id], skill_id)
	return SkillQuery.new(Result.success(), progress.level, progress.points, SkillRule.tier_of(_skill_defs[skill_id], progress.level))


## [PROPOSTA, API nova da LW-148 parte 2a: não consta da tabela E7; é a base comum do kit inicial (LW-149) e da forja (contrato 4)] Cria UMA instância de item em poder do ator: `item_id` novo de `ctx.ids`, durabilidade e peso da definição, sem marca de origem. Recusa módulo sem `setup`, ator inexistente, módulo sem catálogo de itens, definição desconhecida (`CHARACTER_ITEM_UNKNOWN`), qualidade fora de 1 a 100, peso que passa da capacidade quando ela está configurada (`CHARACTER_TOO_HEAVY`; o limite exato passa, um a mais não) e ID esgotado; uma recusa não altera o estado nem gasta ID (a única exceção é `CHARACTER_DUPLICATE_ID`: o contador devolveu um ID já ocupado, save inconsistente; o ID é consumido e nada é sobrescrito, como no `request_spawn`).
func request_create_item(actor_id: int, def_id: String, quality: int) -> ItemCreateResult:
	var status: Result = _ready_status("request_create_item")
	if not status.ok:
		return ItemCreateResult.new(status, IdGenerator.NO_ID)
	var access: Result = _item_access("request_create_item", actor_id)
	if not access.ok:
		return ItemCreateResult.new(access, IdGenerator.NO_ID)
	var def: ItemDef = _items.def_of(def_id)
	if def == null:
		return ItemCreateResult.new(Result.failure(CODE_ITEM_UNKNOWN, "CharacterModule.request_create_item: ator %d, definição '%s' desconhecida; esperada uma de %s." % [actor_id, def_id, str(_items.known_ids())]), IdGenerator.NO_ID)
	if quality < ItemRule.QUALITY_MIN or quality > ItemRule.QUALITY_MAX:
		return ItemCreateResult.new(Result.failure(CODE_INVALID_VALUE, "CharacterModule.request_create_item: ator %d, qualidade %d fora da faixa de %d a %d." % [actor_id, quality, ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX]), IdGenerator.NO_ID)
	return _add_item("request_create_item", actor_id, _characters[actor_id], def_id, def, quality)


## Equipa a instância `item_id` do ator no slot da DEFINIÇÃO (`weapon` ou `armor`; LW-148 parte 2b, E2). Recusa módulo sem `setup`, ator inexistente, módulo sem catálogo de itens, item que não é do ator (`CHARACTER_ITEM_NOT_HERE`) e item inoperante (durabilidade zero, `CHARACTER_INVALID_VALUE`; vale também para o quebrado que já está equipado). Equipar o que já está equipado é sucesso sem efeito e sem evento. [PROPOSTA, o contrato não diz] Com o slot ocupado por OUTRO item há TROCA: o antigo continua no inventário (o peso não muda). Publica `ItemEquipped` só quando algo mudou; uma recusa não altera o estado nem publica.
func request_equip(actor_id: int, item_id: int) -> Result:
	var access: Result = _ready_item_access("request_equip", actor_id)
	if not access.ok:
		return access
	var outcome: EquipmentRule.EquipOutcome = EquipmentRule.equip(actor_id, _characters[actor_id], item_id, _items)
	if outcome.changed:
		_ctx.events.publish(ItemEquipped.new(item_id, actor_id, outcome.slot))
	return outcome.result


## Tira o item do slot (`weapon` ou `armor`; LW-148 parte 2b, E2): ele volta ao inventário (continua em `items`; o peso não muda). Slot inválido: `CHARACTER_SLOT_INVALID`; slot vazio: `CHARACTER_ITEM_NOT_HERE`; módulo sem `setup`, ator inexistente e módulo sem catálogo, como em `request_equip`. Sem evento (o contrato não cataloga um); uma recusa não altera o estado.
func request_unequip(actor_id: int, slot: String) -> Result:
	var access: Result = _ready_item_access("request_unequip", actor_id)
	if not access.ok:
		return access
	return EquipmentRule.unequip(actor_id, _characters[actor_id], slot)


## Gasta `amount` da durabilidade da instância, equipada ou não (LW-148 parte 2b, E2; quem chama é o `combat`). Devolve a durabilidade depois do desgaste e se ele a levou a zero: nesse caso publica `ItemBroken` UMA vez (desgastar de novo o que já está em zero é sucesso sem efeito e sem evento). O item quebrado continua onde estava, mantém o peso e não equipa de novo. Recusa item que não é do ator (`CHARACTER_ITEM_NOT_HERE`) e `amount` menor que 1 (`CHARACTER_INVALID_VALUE`), além dos casos de `request_equip`; uma recusa não altera o estado nem publica.
func request_wear_item(actor_id: int, item_id: int, amount: int) -> ItemWearResult:
	var access: Result = _ready_item_access("request_wear_item", actor_id)
	if not access.ok:
		return ItemWearResult.new(access, 0, false)
	var worn: ItemWearResult = EquipmentRule.wear(actor_id, _characters[actor_id], item_id, amount)
	if worn.broken:
		_ctx.events.publish(ItemBroken.new(item_id, actor_id))
	return worn


## As instâncias do ator, em cópia e em ordem crescente de `item_id` (LW-148 parte 2a): cada uma com `quality_tier` (as faixas do catálogo), `rarity` (da definição) e `equipped_slot` (o slot em que está equipada, `weapon` ou `armor`; texto vazio = no inventário; LW-148 parte 2b, [PROPOSTA pequena]), mais o peso total (que soma também as equipadas) e a capacidade configurada (`NO_CAPACITY` se não há). Ator inexistente e módulo sem catálogo de itens devolvem falha tratada. Só consulta: nunca cria linha no estado.
func peek_inventory(actor_id: int) -> CharacterInventoryQuery:
	var access: Result = _item_access("peek_inventory", actor_id)
	if not access.ok:
		return CharacterInventoryQuery.new(access, [] as Array[ItemView], 0, _carry_capacity)
	var state: CharacterState = _characters[actor_id]
	return CharacterInventoryQuery.new(Result.success(), InventoryRule.views_of(state, _items), InventoryRule.total_weight(state.items), _carry_capacity)


## [PROPOSTA, LW-148 T3; docs/modules/character.md, E10] As receitas de fabricação com o que o ator sabe delas, em cópia e na ordem do arquivo: `known` e `known_by` (`milestone`, `instructor` ou `none`), o que a ponte mostra (item, bem, quantidade, duração, estação, marco, instrutor e preço) e a qualidade que a produção teria HOJE (`quality_preview` e o nível dela em `quality_tier_preview`: a mesma conta da criação). Ator inexistente, módulo sem catálogo de itens ou de receitas e sem a habilidade `forging` devolvem falha tratada. Só consulta: nunca cria linha no estado.
func peek_recipes(actor_id: int) -> RecipeListQuery:
	var access: Result = _forge_access("peek_recipes", actor_id)
	var tier: SkillQuery = _skill_query("peek_recipes", actor_id, SKILL_FORGING) if access.ok else SkillQuery.new(access, 0, 0, "")
	if not tier.result.ok:
		return RecipeListQuery.new(tier.result, [] as Array[RecipeView])
	var learned: Array[String] = _characters[actor_id].learned_recipes
	var views: Array[RecipeView] = []
	for recipe: ForgeRecipeDef in _forge.recipes():
		var quality: int = ForgeRule.quality_of(recipe, _forge.bonus_of(tier.tier))
		views.append(RecipeView.new(recipe, ForgeRule.known_by(recipe, tier.tier, learned), quality, _items.tier_of(quality)))
	return RecipeListQuery.new(Result.success(), views)


## [PROPOSTA, LW-148 T3; E10] O plano que a ponte passa à economia (`item_def_id`, `good_id`, `quantity`, `duration_minutes`, `station_kind` e a `difficulty`), se o ator pode começar a receita: `CHARACTER_RECIPE_UNKNOWN` (receita inexistente), `CHARACTER_RECIPE_LOCKED` (ele ainda não a conhece) ou `CHARACTER_TOO_HEAVY` (a instância nova não cabe entre as instâncias que ele já carrega: só a PARTE do `character` da capacidade, E1; a conferência global, com os bens, é da ponte). Só consulta.
func peek_craft_plan(actor_id: int, recipe_id: String) -> CraftPlanQuery:
	var access: Result = _forge_access("peek_craft_plan", actor_id)
	var tier: SkillQuery = _skill_query("peek_craft_plan", actor_id, SKILL_FORGING) if access.ok else SkillQuery.new(access, 0, 0, "")
	if not tier.result.ok:
		return CraftPlanQuery.new(tier.result)
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	if recipe == null:
		return CraftPlanQuery.new(Result.failure(CODE_RECIPE_UNKNOWN, "CharacterModule.peek_craft_plan: ator %d, receita '%s' desconhecida; esperada uma de %s." % [actor_id, recipe_id, str(_forge.known_ids())]))
	var state: CharacterState = _characters[actor_id]
	if ForgeRule.known_by(recipe, tier.tier, state.learned_recipes) == ForgeRule.KNOWN_BY_NONE:
		return CraftPlanQuery.new(Result.failure(CODE_RECIPE_LOCKED, "CharacterModule.peek_craft_plan: ator %d ainda não conhece a receita '%s' (patamar de %s '%s', marco '%s'; instrutor '%s')." % [actor_id, recipe_id, SKILL_FORGING, tier.tier, recipe.milestone_tier, recipe.instructor_occupation_id]))
	var fits: Result = _forge_fit("peek_craft_plan", actor_id, state, recipe, 0)
	return CraftPlanQuery.new(fits, recipe if fits.ok else null)


## [PROPOSTA, LW-148 T3; E10 e a nota de 01/12/2026] PORTA de entrega (chamada só pelo adaptador do `app`): só CONFERE se a instância forjada do item pode ser criada, e NÃO escreve nada (nem estado, nem uso de habilidade, nem evento). Confere o módulo pronto, o ator (`CHARACTER_UNKNOWN_ACTOR`), a receita do item (`CHARACTER_RECIPE_UNKNOWN`), a habilidade `forging` no catálogo e a dificuldade da receita (0 ou mais), para o `request_record_forging_use` não poder falhar depois (`CHARACTER_INVALID_VALUE`), e a CAPACIDADE: o peso das instâncias, mais o da nova, mais `goods_weight_after` (o peso dos bens do dono DEPOIS de os materiais serem destruídos; 0 ou mais) dentro da capacidade (`CHARACTER_TOO_HEAVY`; o limite exato passa, um a mais não). NÃO reconfere se a receita é conhecida (é a conferência do início da sessão; a receita não se esquece).
func peek_can_create_forged_item(actor_id: int, item_def_id: String, goods_weight_after: int) -> Result:
	var access: Result = _ready_forge_access("peek_can_create_forged_item", actor_id)
	if not access.ok:
		return access
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return _no_recipe_for("peek_can_create_forged_item", actor_id, item_def_id)
	var skill: SkillQuery = _skill_query("peek_can_create_forged_item", actor_id, SKILL_FORGING)
	if not skill.result.ok:
		return skill.result
	if recipe.difficulty < 0 or goods_weight_after < 0:
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.peek_can_create_forged_item: ator %d, item '%s', dificuldade %d e peso dos bens %d; esperado 0 ou mais nos dois." % [actor_id, item_def_id, recipe.difficulty, goods_weight_after])
	return _forge_fit("peek_can_create_forged_item", actor_id, _characters[actor_id], recipe, goods_weight_after)


## [PROPOSTA, LW-148 T3; E10 e a nota de 01/12/2026] PORTA de entrega (só o adaptador do `app` chama): cria UMA instância forjada do item (`def_id`, durabilidade cheia e peso da definição, SEM marca de origem) com a qualidade da receita mais o bônus do patamar de `forging` lido AGORA (teto 100; sem sorteio) e devolve o `item_id`, a qualidade e o nível dela. NÃO registra uso de habilidade (é o `request_record_forging_use`, depois que a economia destruiu o material). Confere TUDO antes de criar (módulo pronto, ator, receita do item, habilidade `forging` para ler o patamar e a capacidade das instâncias, E1) e, se algo falhar, nada muda nem gasta ID; códigos como os do `peek_can_create_forged_item`.
func request_create_forged_item(actor_id: int, item_def_id: String) -> ForgedItemResult:
	var access: Result = _ready_forge_access("request_create_forged_item", actor_id)
	if not access.ok:
		return ForgedItemResult.new(access)
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return ForgedItemResult.new(_no_recipe_for("request_create_forged_item", actor_id, item_def_id))
	var skill: SkillQuery = _skill_query("request_create_forged_item", actor_id, SKILL_FORGING)
	if not skill.result.ok:
		return ForgedItemResult.new(skill.result)
	var quality: int = ForgeRule.quality_of(recipe, _forge.bonus_of(skill.tier))
	var created: ItemCreateResult = _add_item("request_create_forged_item", actor_id, _characters[actor_id], item_def_id, _items.def_of(item_def_id), quality)
	if not created.result.ok:
		return ForgedItemResult.new(created.result)
	return ForgedItemResult.new(Result.success(), created.item_id, quality, _items.tier_of(quality))


## [PROPOSTA, LW-148 T3; nota de 01/12/2026] PORTA de entrega (só o adaptador do `app` chama, só quando a economia não conseguiu destruir o material): DESFAZ a criação, apagando SÓ a instância `item_id`, se ela existir, for do ator (`CHARACTER_ITEM_NOT_HERE`) e não estiver equipada (`CHARACTER_ITEM_IN_USE`). Uma recusa não altera o estado. O contador global de IDs NÃO volta: um ID nunca é reaproveitado.
func request_retract_forged_item(actor_id: int, item_id: int) -> Result:
	var access: Result = _ready_item_access("request_retract_forged_item", actor_id)
	if not access.ok:
		return access
	var state: CharacterState = _characters[actor_id]
	if not state.items.has(item_id):
		return Result.failure(CODE_ITEM_NOT_HERE, "CharacterModule.request_retract_forged_item: o item %d não é do ator %d; nada foi apagado." % [item_id, actor_id])
	if state.equipped.values().has(item_id):
		return Result.failure(CODE_ITEM_IN_USE, "CharacterModule.request_retract_forged_item: o item %d do ator %d está equipado; nada foi apagado." % [item_id, actor_id])
	state.items.erase(item_id)
	return Result.success()


## [PROPOSTA, LW-148 T3; nota de 01/12/2026] PORTA de entrega (só o adaptador do `app` chama, DEPOIS de a economia destruir o material): registra UM uso de `forging` com a dificuldade da receita do item, pelo `request_use_skill` (que pode publicar `SkillImproved` e `RecipeLearned`). Recusa módulo sem `setup`, ator inexistente, módulo sem receitas e item sem receita (`CHARACTER_RECIPE_UNKNOWN`); o resto (habilidade ausente, dificuldade negativa) o `peek_can_create_forged_item` já conferiu e o `request_use_skill` recusa. Uma recusa não altera o estado.
func request_record_forging_use(actor_id: int, item_def_id: String) -> Result:
	var access: Result = _ready_forge_access("request_record_forging_use", actor_id)
	if not access.ok:
		return access
	var recipe: ForgeRecipeDef = _forge.recipe_for_item(item_def_id)
	if recipe == null:
		return _no_recipe_for("request_record_forging_use", actor_id, item_def_id)
	return request_use_skill(actor_id, SKILL_FORGING, recipe.difficulty).result


## [PROPOSTA, LW-148 T3; E10] O INSTRUTOR ensina: grava a receita em `learned_recipes` do ator e publica `RecipeLearned` (`instructor`). Só receita ensinável (com instrutor, senão `CHARACTER_RECIPE_NOT_TEACHABLE`) e ainda não conhecida (por marco ou por instrutor: `CHARACTER_RECIPE_KNOWN`, para a ponte não cobrar duas vezes); receita inexistente é `CHARACTER_RECIPE_UNKNOWN`. A cobrança e a conferência do NPC são da ponte. Uma recusa não altera o estado nem publica.
func request_learn_recipe(actor_id: int, recipe_id: String) -> Result:
	var access: Result = _ready_forge_access("request_learn_recipe", actor_id)
	if not access.ok:
		return access
	var recipe: ForgeRecipeDef = _forge.recipe_of(recipe_id)
	if recipe == null:
		return Result.failure(CODE_RECIPE_UNKNOWN, "CharacterModule.request_learn_recipe: ator %d, receita '%s' desconhecida; esperada uma de %s." % [actor_id, recipe_id, str(_forge.known_ids())])
	if not ForgeRule.is_teachable(recipe):
		return Result.failure(CODE_RECIPE_NOT_TEACHABLE, "CharacterModule.request_learn_recipe: ator %d, a receita '%s' não tem instrutor; esperada uma receita com `instructor_occupation_id`." % [actor_id, recipe_id])
	var skill: SkillQuery = _skill_query("request_learn_recipe", actor_id, SKILL_FORGING)
	if not skill.result.ok:
		return skill.result
	var state: CharacterState = _characters[actor_id]
	var known_by: String = ForgeRule.known_by(recipe, skill.tier, state.learned_recipes)
	if known_by != ForgeRule.KNOWN_BY_NONE:
		return Result.failure(CODE_RECIPE_KNOWN, "CharacterModule.request_learn_recipe: ator %d já conhece a receita '%s' (por '%s'); o instrutor não ensina de novo." % [actor_id, recipe_id, known_by])
	state.learned_recipes.append(recipe_id)
	_ctx.events.publish(RecipeLearned.new(actor_id, recipe_id, RecipeLearned.SOURCE_INSTRUCTOR))
	return Result.success()


## IDs viram texto (assim o JSON guarda chaves) e entram em ordem crescente do número. As chaves "skills", "items", "equipped" e "origin" só entram para quem já usou alguma habilidade, já tem algum item, já equipou algum ou nasceu com uma origem: um jogo novo sem personagem, e o módulo sem catálogo de origens, serializam (e entram no hash) como antes da LW-147b, da LW-148 e da LW-149b.
func serialize() -> Dictionary:
	var saved: Dictionary = {}
	for actor_id: int in _sorted_ids():
		var state: CharacterState = _characters[actor_id]
		var entry: Dictionary = {KEY_POSITION: [state.position.x, state.position.y, state.position.z], KEY_YAW: state.yaw}
		if not state.skills.is_empty():
			entry[KEY_SKILLS] = _serialize_skills(state)
		if not state.learned_recipes.is_empty():
			entry[LearnedRecipesRule.KEY_LEARNED_RECIPES] = LearnedRecipesRule.serialize(state.learned_recipes)
		if not state.items.is_empty():
			entry[InventoryRule.KEY_ITEMS] = InventoryRule.serialize(state.items)
		if not state.equipped.is_empty():
			entry[EquipmentRule.KEY_EQUIPPED] = EquipmentRule.serialize(state.equipped)
		if not state.origin_id.is_empty():
			entry[KEY_ORIGIN] = state.origin_id
		saved[str(actor_id)] = entry
	return {KEY_CHARACTERS: saved}


## Confere tudo antes de alterar o estado: se algo for inválido, o estado fica como estava.
func on_load(data: Dictionary) -> Result:
	# Variant: valor cru do save (JSON); o tipo é conferido na linha seguinte.
	var raw_characters: Variant = data.get(KEY_CHARACTERS)
	if typeof(raw_characters) != TYPE_DICTIONARY:
		return _invalid_save("campo '%s' ausente ou não é um objeto (veio %s)" % [KEY_CHARACTERS, type_string(typeof(raw_characters))])
	var entries: Dictionary = raw_characters
	var keys: Array = entries.keys()
	keys.sort()
	var loaded: Dictionary[int, CharacterState] = {}
	var owner_of: Dictionary[int, int] = {}
	for key: Variant in keys:
		var actor_id: int = _read_actor_id(str(key))
		if actor_id == IdGenerator.NO_ID:
			return _invalid_save("chave de ator '%s' inválida; esperado um inteiro de %d a %d" % [str(key), IdGenerator.FIRST_ID, IdGenerator.MAX_ID])
		if loaded.has(actor_id):
			return _invalid_save("o ator %d aparece duas vezes (chave '%s')" % [actor_id, str(key)])
		var state: CharacterState = _read_state(entries[key])
		if state == null:
			return _invalid_save("ator %d: esperado {%s: [x, y, z], %s} com números finitos" % [actor_id, KEY_POSITION, KEY_YAW])
		var skills_problem: String = _read_skills(entries[key], state)
		if not skills_problem.is_empty():
			return _invalid_save("ator %d: %s" % [actor_id, skills_problem])
		var recipes_problem: String = LearnedRecipesRule.load_into(entries[key], state, _forge)
		if not recipes_problem.is_empty():
			return _invalid_save("ator %d: %s" % [actor_id, recipes_problem])
		var origin_problem: String = _read_origin(entries[key], state)
		if not origin_problem.is_empty():
			return _invalid_save("ator %d: %s" % [actor_id, origin_problem])
		var items_problem: String = InventoryRule.load_into(entries[key], state.items, _items, _carry_capacity, actor_id, owner_of)
		if items_problem.is_empty():
			items_problem = EquipmentRule.load_into(entries[key], state, _items)
		if not items_problem.is_empty():
			return _invalid_save("ator %d: %s" % [actor_id, items_problem])
		loaded[actor_id] = state
	_characters = loaded
	return Result.success()


## Problemas do estado (lista vazia se estiver tudo certo). Posição fora do mapa é apontada aqui,
## não recusada em on_load. As habilidades passam pela mesma régua do on_load (`_skill_problem`); os itens também (`InventoryRule.problems_of`: item em dois atores, valores fora da faixa e peso acima da capacidade) e o equipamento (`EquipmentRule.problems_of`: slot inválido, item de outro dono ou de outro slot e o mesmo item em dois slots). A origem guardada (LW-149b) passa pela mesma régua do `on_load` (`OriginCatalog.problem_with`: desconhecida, ou sem catálogo para conferir).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not _terrain_problem.is_empty():
		problems.append("terreno indisponível: %s" % _terrain_problem)
	var owner_of: Dictionary[int, int] = {}
	for actor_id: int in _sorted_ids():
		var state: CharacterState = _characters[actor_id]
		if actor_id < IdGenerator.FIRST_ID or actor_id > IdGenerator.MAX_ID:
			problems.append("personagem %d: ID fora da faixa [%d, %d]." % [actor_id, IdGenerator.FIRST_ID, IdGenerator.MAX_ID])
		if not state.position.is_finite() or not is_finite(state.yaw):
			problems.append("personagem %d: valor não finito (posição %s, yaw %s)." % [actor_id, str(state.position), str(state.yaw)])
		elif _terrain_problem.is_empty() and not _terrain.peek_height(state.position.x, state.position.z).result.ok:
			problems.append("personagem %d: posição %s fora do mapa." % [actor_id, str(state.position)])
		for skill_id: String in _sorted_text_keys(state.skills):
			var skill_problem: String = _skill_problem(skill_id, state.skills[skill_id])
			if not skill_problem.is_empty():
				problems.append("personagem %d: %s." % [actor_id, skill_problem])
		for recipe_problem: String in LearnedRecipesRule.problems_of(state.learned_recipes, _forge):
			problems.append("personagem %d: %s." % [actor_id, recipe_problem])
		if not state.origin_id.is_empty():
			var origin_problem: String = _origins.problem_with(state.origin_id)
			if not origin_problem.is_empty():
				problems.append("personagem %d: %s." % [actor_id, origin_problem])
		for item_problem: String in InventoryRule.problems_of(actor_id, state.items, _items, _carry_capacity, owner_of):
			problems.append("personagem %d: %s." % [actor_id, item_problem])
		for equipment_problem: String in EquipmentRule.problems_of(state.items, state.equipped, _items):
			problems.append("personagem %d: %s." % [actor_id, equipment_problem])
	return problems


func debug_summary() -> Dictionary:
	return {"count": _characters.size(), "actor_ids": _sorted_ids(), "terrain_ready": _terrain_problem.is_empty()}


## Nunca visitar o Dictionary pela ordem natural (muda depois de carregar um save).
func _sorted_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_characters.keys())
	ids.sort()
	return ids


## As chaves de texto (ids de habilidade) em ordem crescente, pelo mesmo motivo.
static func _sorted_text_keys(source: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	ids.assign(source.keys())
	ids.sort()
	return ids


func _ready_status(caller: String) -> Result:
	if _terrain_problem.is_empty():
		return Result.success()
	return Result.failure(CODE_NOT_READY, "CharacterModule.%s: módulo não está pronto (%s)." % [caller, _terrain_problem])


func _unknown_actor(caller: String, actor_id: int) -> Result:
	return Result.failure(CODE_UNKNOWN_ACTOR, "CharacterModule.%s: o ator %d não existe; esperado um ID devolvido por request_spawn (há %d personagem(ns))." % [caller, actor_id, _characters.size()])


func _invalid_save(detail: String) -> Result:
	return Result.failure(CODE_INVALID_SAVE, "CharacterModule.on_load: %s." % detail)


## O que os dois comandos de habilidade pedem antes de tudo: o ator existe, há catálogo e a habilidade consta nele. Sucesso ou a falha tratada.
func _skill_access(caller: String, actor_id: int, skill_id: String) -> Result:
	if not _characters.has(actor_id):
		return _unknown_actor(caller, actor_id)
	if not _skills_problem.is_empty():
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: habilidades indisponíveis (%s)." % [caller, _skills_problem])
	if not _skill_defs.has(skill_id):
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: ator %d, habilidade '%s' desconhecida; esperada uma de %s." % [caller, actor_id, skill_id, str(_sorted_text_keys(_skill_defs))])
	return Result.success()


## O que o comando e a consulta de itens pedem antes de tudo: o ator existe e há catálogo de itens. Sucesso ou a falha tratada.
func _item_access(caller: String, actor_id: int) -> Result:
	if not _characters.has(actor_id):
		return _unknown_actor(caller, actor_id)
	if not _items.problem.is_empty():
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: itens indisponíveis (%s)." % [caller, _items.problem])
	return Result.success()


## O que as consultas e os comandos da fabricação pedem antes de tudo (LW-148 T3): o ator existe, há catálogo de itens e o catálogo de receitas serve. Sucesso ou a falha tratada.
func _forge_access(caller: String, actor_id: int) -> Result:
	var access: Result = _item_access(caller, actor_id)
	if not access.ok:
		return access
	if not _forge.problem.is_empty():
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: receitas de fabricação indisponíveis (%s)." % [caller, _forge.problem])
	return Result.success()


## O mesmo para os COMANDOS e para a conferência da porta (LW-148 T3): antes de tudo o módulo pronto (`setup`).
func _ready_forge_access(caller: String, actor_id: int) -> Result:
	var status: Result = _ready_status(caller)
	return _forge_access(caller, actor_id) if status.ok else status


## Nível, pontos e patamar da habilidade, a conta do `peek_skill` com o nome de quem chama nas mensagens (LW-148 T3). Só lê.
func _skill_query(caller: String, actor_id: int, skill_id: String) -> SkillQuery:
	var access: Result = _skill_access(caller, actor_id, skill_id)
	if not access.ok:
		return SkillQuery.new(access, 0, 0, "")
	var progress: SkillProgress = _progress_of(_characters[actor_id], skill_id)
	return SkillQuery.new(Result.success(), progress.level, progress.points, SkillRule.tier_of(_skill_defs[skill_id], progress.level))


## O item não tem receita de fabricação (LW-148 T3).
func _no_recipe_for(caller: String, actor_id: int, item_def_id: String) -> Result:
	return Result.failure(CODE_RECIPE_UNKNOWN, "CharacterModule.%s: ator %d, o item '%s' não tem receita de fabricação; receitas: %s." % [caller, actor_id, item_def_id, str(_forge.known_ids())])


## A parte da capacidade que é do `character` (LW-148 T3; E1): o item da receita cabe entre as instâncias do ator, contando também `goods_weight` (o peso dos bens que a economia mantém; 0 quando a consulta não o conhece). Sem capacidade configurada sempre cabe (a ponte confere). Só lê.
func _forge_fit(caller: String, actor_id: int, state: CharacterState, recipe: ForgeRecipeDef, goods_weight: int) -> Result:
	if _carry_capacity < 0:
		return Result.success()
	var def: ItemDef = _items.def_of(recipe.item_def_id)
	var carried: int = InventoryRule.total_weight(state.items) + goods_weight
	if ItemRule.fits_capacity(carried, def.weight, _carry_capacity):
		return Result.success()
	return Result.failure(CODE_TOO_HEAVY, "CharacterModule.%s: ator %d, o item '%s' pesa %d e ele já carrega %d (instâncias e bens); a capacidade é %d (o limite exato passa, um a mais não)." % [caller, actor_id, recipe.item_def_id, def.weight, carried, _carry_capacity])


## Depois de um uso de `forging` que SUBIU o nível (LW-148 T3; E10): publica `RecipeLearned` (`milestone`) para cada receita cujo marco o patamar acabou de atingir (não valia no patamar de antes e vale no de depois) e que o ator ainda não aprendeu por instrutor (uma vez por ator e receita). Nunca para a de marco Aprendiz (vale desde o nível 0). Sem catálogo de receitas não há o que publicar. Nada é gravado: o marco é derivado do patamar.
func _publish_reached_recipes(actor_id: int, state: CharacterState, def: SkillDef, level_before: int, level_after: int) -> void:
	if not _forge.problem.is_empty():
		return
	var reached: Array[ForgeRecipeDef] = ForgeRule.reached_between(_forge.recipes(), SkillRule.tier_of(def, level_before), SkillRule.tier_of(def, level_after))
	for recipe: ForgeRecipeDef in reached:
		if not state.learned_recipes.has(recipe.id):
			_ctx.events.publish(RecipeLearned.new(actor_id, recipe.id, RecipeLearned.SOURCE_MILESTONE))


## O que os comandos de equipamento pedem antes de tudo: o módulo pronto (`setup`), o ator existe e há catálogo de itens. Sucesso ou a falha tratada.
func _ready_item_access(caller: String, actor_id: int) -> Result:
	var status: Result = _ready_status(caller)
	return _item_access(caller, actor_id) if status.ok else status


## O que o nascimento confere ANTES de mexer no estado (LW-149b): a origem e o kit. Sucesso ou a falha tratada. Sem catálogo de origens só o `origin_id` vazio passa; carga de origens que não serve recusa com o motivo.
func _spawn_refusal(origin_id: String) -> Result:
	if not _origins.present:
		if not origin_id.is_empty():
			return Result.failure(CODE_ORIGIN_UNKNOWN, "CharacterModule.request_spawn: origem '%s' pedida, mas o módulo não recebeu o catálogo de origens." % origin_id)
	elif not _origins.problem.is_empty():
		return Result.failure(CODE_DATA_INVALID, "CharacterModule.request_spawn: origens indisponíveis (%s)." % _origins.problem)
	elif _origins.pick(origin_id) == null:
		return Result.failure(CODE_ORIGIN_UNKNOWN, "CharacterModule.request_spawn: origem '%s' desconhecida; esperada uma de %s." % [origin_id, str(_origins.known_ids())])
	return _kit.check(_items, _carry_capacity)


## Entrega o kit inicial ao ator que acaba de nascer (LW-149b): para cada linha, `count` instâncias com a qualidade da linha, cada uma pelo MESMO caminho do `request_create_item` (`_add_item`), na ordem do arquivo; nada é equipado. Devolve a primeira falha (quem chama desfaz o ator). Sem kit é sucesso.
func _give_kit(actor_id: int, state: CharacterState) -> Result:
	for entry: KitEntry in _kit.entries:
		var def: ItemDef = _items.def_of(entry.item_def_id)
		for index: int in entry.count:
			var created: ItemCreateResult = _add_item("request_spawn", actor_id, state, entry.item_def_id, def, entry.quality)
			if not created.result.ok:
				return created.result
	return Result.success()


## O trecho de `request_create_item` que o kit inicial reaproveita (LW-149b): a capacidade, o ID novo e a instância no inventário de `state` (o ator `actor_id`). NÃO confere ator, catálogo nem qualidade (quem chama já conferiu) e NÃO equipa. `caller` só entra nas mensagens. A única recusa que gasta ID é a de ID duplicado.
func _add_item(caller: String, actor_id: int, state: CharacterState, def_id: String, def: ItemDef, quality: int) -> ItemCreateResult:
	var carried: int = InventoryRule.total_weight(state.items)
	if _carry_capacity >= 0 and not ItemRule.fits_capacity(carried, def.weight, _carry_capacity):
		return ItemCreateResult.new(Result.failure(CODE_TOO_HEAVY, "CharacterModule.%s: ator %d, o item '%s' pesa %d e ele já carrega %d; a capacidade é %d (o limite exato passa, um a mais não)." % [caller, actor_id, def_id, def.weight, carried, _carry_capacity]), IdGenerator.NO_ID)
	var item_id: int = _ctx.ids.next_id()
	if item_id == IdGenerator.NO_ID:
		return ItemCreateResult.new(Result.failure(CODE_NO_ID, "CharacterModule.%s: o contador de IDs esgotou; não há ID novo." % caller), IdGenerator.NO_ID)
	if InventoryRule.is_taken(_characters, item_id):
		return ItemCreateResult.new(Result.failure(CODE_DUPLICATE_ID, "CharacterModule.%s: o ID novo %d já pertence a um item (save inconsistente); nada foi sobrescrito." % [caller, item_id]), IdGenerator.NO_ID)
	state.items[item_id] = ItemInstance.new(item_id, def_id, quality, def.durability_max, def.weight)
	return ItemCreateResult.new(Result.success(), item_id)


## O progresso do ator na habilidade: a linha do estado, ou (nunca usada) o nível inicial dos dados com 0 pontos. Quem chama só LÊ o resultado; só o `request_use_skill` grava.
func _progress_of(state: CharacterState, skill_id: String) -> SkillProgress:
	if state.skills.has(skill_id):
		return state.skills[skill_id]
	return SkillProgress.new(_starting_skill_level, 0)


## Por que o progresso de `skill_id` não serve (vazio = serve): habilidade fora do catálogo, nível fora de 0 a `max_level` ou pontos fora de 0 a menos que o custo do nível. O `on_load` e o `validate()` usam esta mesma conferência.
func _skill_problem(skill_id: String, progress: SkillProgress) -> String:
	var def: SkillDef = _skill_defs.get(skill_id)
	if def == null:
		return "habilidade '%s' desconhecida (conhecidas: %s)" % [skill_id, str(_sorted_text_keys(_skill_defs))]
	var problem: String = SkillProgress.problem_of(def, progress.level, progress.points)
	return "" if problem.is_empty() else "habilidade '%s': %s" % [skill_id, problem]


## As habilidades usadas do ator no formato do save, em ordem crescente de id.
func _serialize_skills(state: CharacterState) -> Dictionary:
	var saved: Dictionary = {}
	for skill_id: String in _sorted_text_keys(state.skills):
		var progress: SkillProgress = state.skills[skill_id]
		saved[skill_id] = {KEY_LEVEL: progress.level, KEY_POINTS: progress.points}
	return saved


## ID de ator a partir do texto da chave; NO_ID se não for um inteiro na faixa válida.
func _read_actor_id(key_text: String) -> int:
	if not key_text.is_valid_int():
		return IdGenerator.NO_ID
	var value: int = key_text.to_int()
	return value if value >= IdGenerator.FIRST_ID and value <= IdGenerator.MAX_ID else IdGenerator.NO_ID


## Estado a partir de um registro salvo; null se faltar campo, houver tipo errado ou valor não finito.
## `raw_entry` é Variant porque vem cru do JSON; o tipo é conferido logo abaixo.
func _read_state(raw_entry: Variant) -> CharacterState:
	if typeof(raw_entry) != TYPE_DICTIONARY:
		return null
	var entry: Dictionary = raw_entry
	# Variant: lista crua do JSON; o tipo e o tamanho são conferidos na linha seguinte.
	var raw_position: Variant = entry.get(KEY_POSITION)
	if typeof(raw_position) != TYPE_ARRAY or raw_position.size() != POSITION_AXES:
		return null
	var axes: Array = raw_position
	var position: Vector3 = Vector3(_to_number(axes[0]), _to_number(axes[1]), _to_number(axes[2]))
	var yaw: float = _to_number(entry.get(KEY_YAW))
	# Vector3 tem 32 bits: um decimal enorme, finito em 64 bits, vira infinito aqui e é recusado.
	if not position.is_finite() or not is_finite(yaw):
		return null
	return CharacterState.new(position, yaw)


## Lê a chave opcional "skills" do registro de um ator para dentro de `state` (que `_read_state` acabou de montar). Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da LW-147b). `raw_entry` já é um objeto (conferido por `_read_state`); o resto é Variant porque vem cru do JSON.
func _read_skills(raw_entry: Variant, state: CharacterState) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_SKILLS):
		return ""
	var raw_skills: Variant = entry[KEY_SKILLS]
	if typeof(raw_skills) != TYPE_DICTIONARY:
		return "'%s' deve ser um objeto {habilidade: {%s, %s}} (veio %s)" % [KEY_SKILLS, KEY_LEVEL, KEY_POINTS, type_string(typeof(raw_skills))]
	var saved: Dictionary = raw_skills
	var skill_ids: Array[String] = []
	for key: Variant in saved.keys():
		skill_ids.append(str(key))
	skill_ids.sort()
	for skill_id: String in skill_ids:
		var raw_progress: Variant = saved.get(skill_id)
		var fields: Dictionary = raw_progress if typeof(raw_progress) == TYPE_DICTIONARY else {}
		if not _is_int_like(fields.get(KEY_LEVEL)) or not _is_int_like(fields.get(KEY_POINTS)):
			return "habilidade '%s': esperado {%s, %s} com números inteiros" % [skill_id, KEY_LEVEL, KEY_POINTS]
		var progress: SkillProgress = SkillProgress.new(int(fields[KEY_LEVEL]), int(fields[KEY_POINTS]))
		var problem: String = _skill_problem(skill_id, progress)
		if not problem.is_empty():
			return problem
		state.skills[skill_id] = progress
	return ""


## Lê a chave opcional "origin" do registro de um ator para dentro de `state` (LW-149b). Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da LW-149b). Recusa o que não é texto não vazio e a origem que o catálogo não confere (desconhecida, ou o módulo sem catálogo: `OriginCatalog.problem_with`, a mesma régua do `validate()`). `raw_entry` já é um objeto (conferido por `_read_state`); o resto é Variant porque vem cru do JSON.
func _read_origin(raw_entry: Variant, state: CharacterState) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_ORIGIN):
		return ""
	# Variant: valor cru do JSON; o tipo é conferido na linha seguinte.
	var raw_origin: Variant = entry[KEY_ORIGIN]
	if typeof(raw_origin) != TYPE_STRING or str(raw_origin).is_empty():
		return "'%s' deve ser o id de uma origem, um texto não vazio (veio %s)" % [KEY_ORIGIN, "texto vazio" if typeof(raw_origin) == TYPE_STRING else type_string(typeof(raw_origin))]
	var origin_id: String = str(raw_origin)
	var problem: String = _origins.problem_with(origin_id)
	if not problem.is_empty():
		return problem
	state.origin_id = origin_id
	return ""


## O JSON devolve todo número como decimal: vale inteiro, ou decimal sem fração dentro da faixa exata. `raw_value` é Variant porque vem cru do JSON.
static func _is_int_like(raw_value: Variant) -> bool:
	if typeof(raw_value) == TYPE_INT:
		return true
	if typeof(raw_value) != TYPE_FLOAT:
		return false
	var number: float = raw_value
	return is_finite(number) and number == floorf(number) and absf(number) <= float(MAX_SAFE_INTEGER)


## Número vindo do save (JSON dá decimal; teste pode dar inteiro); qualquer outra coisa vira NaN.
## `raw_value` é Variant porque vem cru do JSON.
func _to_number(raw_value: Variant) -> float:
	if typeof(raw_value) != TYPE_FLOAT and typeof(raw_value) != TYPE_INT:
		return NAN
	var number: float = raw_value
	return number
