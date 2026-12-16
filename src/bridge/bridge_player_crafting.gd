class_name BridgePlayerCrafting
extends RefCounted
## O repasse da FABRICAÇÃO do JOGADOR na ponte (LW-148 T5b2; contrato em docs/modules/economy.md, 18.11, "Quem é dono de quê", "Comandos" e "Estação", e docs/modules/character.md, E10). O `SimBridge` só delega para cá. Sem estado e sem regra de jogo: a economia NÃO sabe onde as pessoas estão nem o que é uma receita,
## então quem junta as peças é a ponte: (1) o ator é um personagem GUARDADO no `character`, e dele vêm a posição e as receitas; (2) a receita (item, bem, quantidade, duração, estação) e se o ator a CONHECE são do `character` (`peek_craft_plan`): a ponte NÃO decide "conhecida", só repassa à economia os NÚMEROS do plano;
## (3) o alcance da oficina é REGRA do `world` (`InteractionService.peek_within_reach`): a ponte só ESCOLHE qual ponto perguntar (o mais perto do tipo da estação da receita) e usa a resposta dele; (4) a ponte CANCELA a sessão quando o jogador sai do alcance. Quem confere o bem, a duração, a ocupação, a porta de entrega e a ordem dos
## erros da conclusão é a economia (`request_start_craft`, `request_finish_craft` e `request_cancel_activity`); a ponte NUNCA chama `request_forge_goods`, que é o passo interno do `finish` dela. A interface (T6) chama só a ponte. Quem confere a ponte sem jogo ou sem `character`, `economy` ou `interaction` é o `SimBridge`, antes de chamar.

## O tipo da atividade da fabricação em `peek_activity` (`ActivityBook.ACTIVITY_CRAFT`). A ponte não cita o interior da economia, então o valor se repete aqui; `tests/unit/test_bridge_player_crafting.gd` confere que é o mesmo.
const ACTIVITY_KIND: String = "craft"
## Não há como achar a estação: nenhum ponto do tipo pedido no mundo (ou a receita da sessão sumiu das do ator). Código da ponte; o ponto vem de `pois.json`.
const CODE_NO_STATION: String = "BRIDGE_NO_STATION"
## O id da habilidade da forja (`data/character/skills.json`). A ponte não cita o interior do `character`, então o valor se repete aqui; `tests/unit/test_bridge_player_items.gd` confere que é o mesmo de `ForgeCommands.SKILL_FORGING`.
const SKILL_ID: String = "forging"


## As receitas do ator para a tela, SÓ LEITURA e em cópias: o que `peek_recipes` do `character` dá (receita, se é conhecida e como, dica de desbloqueio, qualidade de hoje) mais `held`, quanto do bem da receita o jogador TEM (da economia, o mesmo inventário de `peek_player_economy`). Ator desconhecido ou qualquer
## das duas leituras com falha: a falha como veio, SEM lista parcial (nunca um número velho).
static func recipes(character: CharacterModule, economy: EconomyModule, actor_id: int) -> BridgePlayerCraftingReplies.RecipesReply:
	var listed: RecipeListQuery = character.peek_recipes(actor_id)
	if not listed.result.ok:
		return BridgePlayerCraftingReplies.RecipesReply.new(listed.result)
	var owned: BridgePlayerEconomyReplies.PlayerEconomyReply = BridgePlayerEconomy.view(character, economy, actor_id)
	if not owned.result.ok:
		return BridgePlayerCraftingReplies.RecipesReply.new(owned.result)
	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = []
	for recipe: RecipeView in listed.recipes:
		entries.append(BridgePlayerCraftingReplies.RecipeEntry.new(recipe, _held_of(owned.goods, recipe.good_id)))
	return BridgePlayerCraftingReplies.RecipesReply.new(Result.success(), entries)


## PARTE a fabricação da receita `recipe_id`, na ORDEM do contrato: (1) o ator é um personagem do `character` (senão, o código dele); (2) o plano, em `peek_craft_plan` (a receita existe e o ator a CONHECE: `CHARACTER_RECIPE_UNKNOWN` e `CHARACTER_RECIPE_LOCKED` voltam como vieram; a ponte não decide); (3) a oficina: o ponto
## mais perto do tipo da estação do plano, perguntado ao `world` com a posição GUARDADA (a recusa `INTERACTION_TOO_FAR` volta SEM tradução e ANTES de qualquer erro da economia: longe vence falta de material); (4) `EconomyModule.request_start_craft` com os números do plano, inclusive a saída em bem da receita de bem (`output_good_id` e `output_quantity`, vazios e 0 na de item; 18.14). Toda recusa não muda nada.
static func start(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int, recipe_id: String) -> BridgePlayerCraftingReplies.StartCraftReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerCraftingReplies.StartCraftReply.new(known.result, recipe_id)
	var plan: CraftPlanQuery = character.peek_craft_plan(actor_id, recipe_id)
	if not plan.result.ok:
		return BridgePlayerCraftingReplies.StartCraftReply.new(plan.result, recipe_id)
	var reach: Result = _station_in_reach(interaction, known.position, plan.station_kind)
	if not reach.ok:
		return BridgePlayerCraftingReplies.StartCraftReply.new(reach, recipe_id)
	var started: ActivityReplies.ActivityResult = economy.request_start_craft(actor_id, recipe_id, plan.good_id, plan.quantity, plan.item_def_id, plan.duration_minutes, plan.output_good_id, plan.output_quantity)
	return BridgePlayerCraftingReplies.StartCraftReply.new(started.result, recipe_id, started.ends_minute, plan.output_good_id, plan.output_quantity)


## TERMINA a fabricação do ator. (1) O ator é um personagem do `character`. (2) COM sessão `craft`: a estação da receita dela dá o ponto, e o alcance é conferido como no `start` (a recusa do `world` volta sem tradução e a sessão CONTINUA: nada é concluído longe da oficina, e isso vale ANTES da economia; se a estação
## não se acha, a recusa é a falha da leitura ou `BRIDGE_NO_STATION`, nunca "deixa passar"). (3) `EconomyModule.request_finish_craft`, que cria o item, destrói o material e encerra: as falhas dela (`ECON_NO_ACTIVITY`, `ECON_ACTIVITY_NOT_DONE`, `ECON_FORGE_FAILED`, `ECON_INTEGRITY_FAULT`...) voltam SEM reescrever.
static func finish(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int) -> BridgePlayerCraftingReplies.FinishCraftReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerCraftingReplies.FinishCraftReply.new(known.result)
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if activity.active and activity.kind == ACTIVITY_KIND:
		var reach: Result = _session_station_in_reach(character, interaction, actor_id, known.position, activity.target_id)
		if not reach.ok:
			return BridgePlayerCraftingReplies.FinishCraftReply.new(reach)
	var done: ActivityReplies.CraftResult = economy.request_finish_craft(actor_id)
	return BridgePlayerCraftingReplies.FinishCraftReply.new(done.result, done.recipe_id, done.item_def_id, done.good_id, done.quantity, done.output_good_id, done.output_quantity)


## CANCELA a SESSÃO de fabricação do ator sem mover bem nenhum: o ator é um personagem do `character` (senão, o código dele) e UMA leitura da atividade (`peek_activity`; a falha dela volta como veio). Só com sessão `craft` chama `EconomyModule.request_cancel_activity` (idempotente). A economia tem UM cancelar para a coleta e a fabricação, então a ponte
## confere o tipo: sem atividade, ou com uma COLETA em curso, é sucesso SEM efeito e a coleta continua (quem a cancela é `request_cancel_gather`).
static func cancel(character: CharacterModule, economy: EconomyModule, actor_id: int) -> Result:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return known.result
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.result.ok:
		return activity.result
	if not activity.active or activity.kind != ACTIVITY_KIND:
		return Result.success()
	return economy.request_cancel_activity(actor_id)


## Cancela a SESSÃO `craft` do ator se a estação da receita dela NÃO está ao alcance da posição GUARDADA no `character` (nunca a da apresentação); devolve verdadeiro se cancelou. O `SimBridge` lê a atividade UMA vez a cada relato de posição aceito e a passa aqui (`activity`), então sem sessão `craft` a conta é só essa
## comparação. Só a recusa de alcance do `world` (`INTERACTION_TOO_FAR`) cancela: o que não se consegue medir (ator, receita ou estação que não se acham) não muda nada, e quem recusa depois é o `finish`.
static func cancel_if_out_of_reach(character: CharacterModule, economy: EconomyModule, interaction: InteractionService, actor_id: int, activity: ActivityReplies.ActivityQuery) -> bool:
	if not activity.active or activity.kind != ACTIVITY_KIND:
		return false
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return false
	var reach: Result = _session_station_in_reach(character, interaction, actor_id, known.position, activity.target_id)
	if reach.ok or reach.code != InteractionService.CODE_TOO_FAR:
		return false
	return economy.request_cancel_activity(actor_id).ok


## A sessão de fabricação em andamento do ator, SÓ LEITURA e em cópia: o que `peek_activity` da economia dá (receita, quantidade do material, minutos) mais o item e o bem da receita (do `character`: `peek_activity` não os traz). Ator desconhecido: o código do `character`. Sem sessão `craft` (ou só com uma coleta):
## `active` falso e os outros campos nos valores iniciais. Sessão cuja receita o ator não lista mais: `item_def_id` e `good_id` vazios (a ponte não inventa).
static func view(character: CharacterModule, economy: EconomyModule, actor_id: int) -> BridgePlayerCraftingReplies.CraftViewReply:
	var known: CharacterQuery = character.peek_character(actor_id)
	if not known.result.ok:
		return BridgePlayerCraftingReplies.CraftViewReply.new(known.result)
	var activity: ActivityReplies.ActivityQuery = economy.peek_activity(actor_id)
	if not activity.result.ok or not activity.active or activity.kind != ACTIVITY_KIND:
		return BridgePlayerCraftingReplies.CraftViewReply.new(activity.result)
	var listed: RecipeListQuery = character.peek_recipes(actor_id)
	if not listed.result.ok:
		return BridgePlayerCraftingReplies.CraftViewReply.new(listed.result)
	var recipe: RecipeView = _recipe_of(listed.recipes, activity.target_id)
	var item_def_id: String = "" if recipe == null else recipe.item_def_id
	var good_id: String = "" if recipe == null else recipe.good_id
	return BridgePlayerCraftingReplies.CraftViewReply.new(Result.success(), true, activity.target_id, item_def_id, good_id, activity.quantity, activity.started_minute, activity.ends_minute, activity.remaining_minutes, activity.output_good_id, activity.output_quantity)


## A habilidade de forja (`forging`) do ator, SÓ LEITURA e em cópia (LW-148 T6): o que `peek_skill` do `character` dá (nível, pontos e o id do patamar), sem conta nova de jogo. Ator desconhecido ou habilidade ausente: a falha do `character`.
static func skill(character: CharacterModule, actor_id: int) -> BridgePlayerCraftingReplies.CraftSkillReply:
	var query: SkillQuery = character.peek_skill(actor_id, SKILL_ID)
	if not query.result.ok:
		return BridgePlayerCraftingReplies.CraftSkillReply.new(query.result)
	return BridgePlayerCraftingReplies.CraftSkillReply.new(Result.success(), query.level, query.points, query.tier)


## A estação da receita `recipe_id` DA SESSÃO (o `target_id` da atividade `craft`), ao alcance de `position`? A falha de `peek_recipes` volta como veio; receita que o ator não lista: `BRIDGE_NO_STATION`.
static func _session_station_in_reach(character: CharacterModule, interaction: InteractionService, actor_id: int, position: Vector3, recipe_id: String) -> Result:
	var listed: RecipeListQuery = character.peek_recipes(actor_id)
	if not listed.result.ok:
		return listed.result
	var recipe: RecipeView = _recipe_of(listed.recipes, recipe_id)
	if recipe == null:
		return Result.failure(CODE_NO_STATION, "BridgePlayerCrafting: a receita '%s' da sessão do ator %d não está entre as que ele lista; sem ela não se sabe a estação." % [recipe_id, actor_id])
	return _station_in_reach(interaction, position, recipe.station_kind)


## O ponto mais perto de `position` cujo tipo é `station_kind`, perguntado ao `world` (`peek_within_reach`, a MESMA regra do `request_interact`): a resposta dele volta como está. Nenhum ponto desse tipo no mundo: `BRIDGE_NO_STATION`.
static func _station_in_reach(interaction: InteractionService, position: Vector3, station_kind: String) -> Result:
	var station: PointOfInterest = _nearest_point(interaction, position, station_kind)
	if station == null:
		return Result.failure(CODE_NO_STATION, "BridgePlayerCrafting: não há ponto de interesse do tipo '%s' no mundo; esperada a estação da receita." % station_kind)
	return interaction.peek_within_reach(position, station.id)


## O ponto do tipo `kind` mais perto de `position` (distância horizontal, a mesma que o `world` usa; empate fica com o primeiro da lista dele), ou nulo se nenhum. Só ESCOLHE qual ponto perguntar: se está ao alcance, quem decide é o `world`.
static func _nearest_point(interaction: InteractionService, position: Vector3, kind: String) -> PointOfInterest:
	var nearest: PointOfInterest = null
	var nearest_squared: float = INF
	for point: PointOfInterest in interaction.peek_points():
		if point.kind != kind:
			continue
		var squared: float = Vector2(point.position.x - position.x, point.position.z - position.z).length_squared()
		if squared < nearest_squared:
			nearest_squared = squared
			nearest = point
	return nearest


static func _recipe_of(rows: Array[RecipeView], recipe_id: String) -> RecipeView:
	for row: RecipeView in rows:
		if row.recipe_id == recipe_id:
			return row
	return null


## Quanto do bem `good_id` o jogador tem (0 se o inventário não tem a linha), nas linhas copiadas de `peek_player_economy`.
static func _held_of(goods: Array[Dictionary], good_id: String) -> int:
	for row: Dictionary in goods:
		if row["good_id"] == good_id:
			var quantity: int = row["quantity"]
			return quantity
	return 0
