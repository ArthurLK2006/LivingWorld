extends GutTest
## O apresentador da oficina no estilo B (`Workshop2Presenter`): as frases, as linhas e o estado de cada receita, a partir de uma leitura que uma ponte falsa devolve; e a saída em bem, que só aparece quando a leitura da Economia a traz. Nenhuma regra de jogo é conferida aqui: só que a tela repete o que a leitura diz.

const SWORD: String = "forge_sword"
const SWORD_ITEM: String = "item_sword"
const ARMOR: String = "forge_armor_light"
const ARMOR_ITEM: String = "item_armor_light"
const METAL: String = "metal"
const NEEDED: int = 3

var _texts: UiText


## Uma ponte só com as leituras da oficina (as duas opcionais falham: o apresentador não precisa delas).
class FakeBridge:
	extends SimBridge

	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = []
	var session: BridgePlayerCraftingReplies.CraftViewReply = BridgePlayerCraftingReplies.CraftViewReply.new(Result.success())

	func _init() -> void:
		super(null, null)

	func peek_recipes(_actor_id: int) -> BridgePlayerCraftingReplies.RecipesReply:
		return BridgePlayerCraftingReplies.RecipesReply.new(Result.success(), entries)

	func peek_craft(_actor_id: int) -> BridgePlayerCraftingReplies.CraftViewReply:
		return session

	func peek_craft_skill(_actor_id: int) -> BridgePlayerCraftingReplies.CraftSkillReply:
		return BridgePlayerCraftingReplies.CraftSkillReply.new(Result.failure("TEST_NO_SKILL", "sem habilidade"))

	func peek_player_items(_actor_id: int) -> BridgePlayerItemsReplies.PlayerItemsReply:
		return BridgePlayerItemsReplies.PlayerItemsReply.new(Result.failure("TEST_NO_ITEMS", "sem lista"))


## Uma receita como a leitura da Economia a traria: com a saída em bem (o item continua lá).
class GoodRow:
	extends WorkshopViewModel.RecipeRow

	var output_good_id: String = ""
	var output_quantity: int = 0

	func _init(entry: BridgePlayerCraftingReplies.RecipeEntry, good: String, count: int) -> void:
		super(entry)
		output_good_id = good
		output_quantity = count


func before_each() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, "os textos carregam")
	_texts = loaded.texts


func test_a_known_recipe_with_enough_material_is_ready_and_says_what_it_makes_and_costs() -> void:
	var data: Workshop2RecipeData = _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])[0]
	assert_eq([data.recipe_id, data.image_id, data.title, data.produces, data.make_text], [SWORD, SWORD_ITEM, "Espada", "Produz: 1 × Espada", "Fabricar"])
	assert_eq([data.state, data.reason], [Workshop2RecipeData.State.READY, ""])
	assert_eq(data.inputs.size(), 1, "um material")
	assert_eq([data.inputs[0].caption, data.inputs[0].value, data.inputs[0].icon_id, data.inputs[0].is_lacking], ["Metal 3", "você tem 6", METAL, false])
	assert_eq(_column(data.facts, true), ["Qualidade", "Tempo"])
	assert_eq(_column(data.facts, false), ["Comum (30)", "20 min"])
	assert_eq([data.facts[0].icon_id, data.facts[1].icon_id], ["", ""], "dado não leva figura")


func test_a_known_recipe_without_enough_material_says_how_much_is_missing_and_marks_the_material() -> void:
	var said: Array[String] = []
	for held: int in [0, 1, 2]:
		var data: Workshop2RecipeData = _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, held, true)])[0]
		assert_eq(data.state, Workshop2RecipeData.State.LACKS, "tem %d" % held)
		assert_true(data.inputs[0].is_lacking, "o material que falta fica marcado: tem %d" % held)
		said.append(data.reason)
	assert_eq(said, ["Faltam 3 de Metal", "Faltam 2 de Metal", "Falta 1 de Metal"], "no singular só quando falta um")
	assert_false(_recipes([_entry(SWORD, SWORD_ITEM, NEEDED, NEEDED, true)])[0].inputs[0].is_lacking, "com o bastante, nada marcado")


func test_a_locked_recipe_says_only_the_tier_never_the_instructor_or_its_price() -> void:
	for held: int in [0, 99]:
		var data: Workshop2RecipeData = _recipes([_entry(ARMOR, ARMOR_ITEM, 4, held, false, "professional", 400)])[0]
		assert_eq(data.state, Workshop2RecipeData.State.LOCKED, "travada mesmo com %d de material" % held)
		assert_eq(data.reason, "Precisa do patamar Profissional em Forja")
		assert_false(data.reason.to_lower().contains("instrutor") or data.reason.contains("400"), "nada de preço nem de instrutor")


func test_a_locked_recipe_without_a_tier_has_no_sentence_instead_of_a_broken_one() -> void:
	var data: Workshop2RecipeData = _recipes([_entry(ARMOR, ARMOR_ITEM, 4, 0, false, "")])[0]
	assert_eq([data.state, data.reason], [Workshop2RecipeData.State.LOCKED, ""])


func test_a_session_in_progress_blocks_the_known_recipes_and_marks_only_its_own_as_current() -> void:
	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = [_entry(SWORD, SWORD_ITEM, NEEDED, 6, true), _entry(ARMOR, ARMOR_ITEM, 4, 9, true), _entry("forge_locked", ARMOR_ITEM, 4, 0, false, "professional")]
	var model: WorkshopViewModel = _model(entries, _session(10))
	assert_eq(model.percent(), 50, "a sessão de teste está na metade")
	var made: Array[Workshop2RecipeData] = Workshop2Presenter.recipes(model, _texts, false)
	assert_eq([made[0].state, made[0].reason], [Workshop2RecipeData.State.BLOCKED, "Fabricando Espada… 50%"])
	assert_eq(made[1].state, Workshop2RecipeData.State.BLOCKED, "a outra também espera a forja")
	assert_eq(made[2].state, Workshop2RecipeData.State.LOCKED, "a travada continua travada")
	assert_eq([made[0].is_current, made[1].is_current, made[2].is_current], [true, false, false], "só a que está sendo feita é a atual")
	assert_false(made[0].is_done, "faltam 10 minutos")


func test_a_finished_session_marks_its_recipe_as_done() -> void:
	var made: Array[Workshop2RecipeData] = Workshop2Presenter.recipes(_model([_entry(SWORD, SWORD_ITEM, NEEDED, 6, true), _entry(ARMOR, ARMOR_ITEM, 4, 9, true)], _session(0)), _texts, false)
	assert_eq([made[0].is_current, made[0].is_done, made[1].is_done], [true, true, false])
	assert_eq([made[0].reason, made[1].reason], ["Espada: pronta", "Espada: pronta"], "pronta, o motivo não diz mais 100%: a forja tem uma peça esperando")


func test_a_paused_game_blocks_without_inventing_a_reason() -> void:
	for held: int in [0, 6]:
		var data: Workshop2RecipeData = Workshop2Presenter.recipes(_model([_entry(SWORD, SWORD_ITEM, NEEDED, held, true)]), _texts, true)[0]
		assert_eq([data.state, data.reason], [Workshop2RecipeData.State.BLOCKED, ""], "tem %d" % held)


func test_an_unavailable_reading_gives_no_recipes() -> void:
	assert_eq(Workshop2Presenter.recipes(WorkshopViewModel.new(), _texts, false).size(), 0, "modelo que nunca leu")
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_false(model.refresh(null, 1), "sem ponte")
	assert_eq(Workshop2Presenter.recipes(model, _texts, false).size(), 0, "leitura que falhou")


func test_the_recipes_keep_the_order_of_the_reading() -> void:
	var made: Array[Workshop2RecipeData] = _recipes([_entry(ARMOR, ARMOR_ITEM, 4, 0, false, "professional"), _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])
	assert_eq([made[0].recipe_id, made[1].recipe_id], [ARMOR, SWORD])


func test_the_button_turns_on_only_when_todays_panel_would_and_the_material_is_enough() -> void:
	for known: bool in [false, true]:
		for busy: bool in [false, true]:
			for paused: bool in [false, true]:
				for held: int in [0, 2, NEEDED, 5]:
					var model: WorkshopViewModel = _model([_entry(SWORD, SWORD_ITEM, NEEDED, held, known)], _session(10) if busy else null)
					var data: Workshop2RecipeData = Workshop2Presenter.recipes(model, _texts, paused)[0]
					var panel_turns_on: bool = known and not busy and not paused
					assert_eq(data.state == Workshop2RecipeData.State.READY, panel_turns_on and held >= NEEDED, "conhecida=%s ocupada=%s pausada=%s tem=%d" % [known, busy, paused, held])


func test_a_recipe_that_makes_a_good_shows_the_good_its_picture_and_the_quantity() -> void:
	var entry: BridgePlayerCraftingReplies.RecipeEntry = _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)
	var data: Workshop2RecipeData = Workshop2Presenter.recipe(GoodRow.new(entry, METAL, 2), _model([entry]), _texts, false)
	assert_eq([data.image_id, data.title, data.produces], [METAL, "Metal", "Produz: 2 × Metal"], "o bem, não a peça")
	assert_eq(data.state, Workshop2RecipeData.State.READY, "o estado não muda por causa da saída")


func test_a_reading_without_the_output_fields_or_with_empty_ones_falls_back_to_the_item() -> void:
	var entry: BridgePlayerCraftingReplies.RecipeEntry = _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)
	var model: WorkshopViewModel = _model([entry])
	for row: WorkshopViewModel.RecipeRow in [model.recipes()[0], GoodRow.new(entry, "", 0)]:
		var data: Workshop2RecipeData = Workshop2Presenter.recipe(row, model, _texts, false)
		assert_eq([data.image_id, data.produces], [SWORD_ITEM, "Produz: 1 × Espada"], "sem saída em bem, vale a peça")
	assert_eq(Workshop2Presenter.recipe(GoodRow.new(entry, METAL, 0), model, _texts, false).produces, "Produz: 1 × Metal", "quantidade zero vira um")


func test_the_digest_changes_with_anything_shown_and_only_then() -> void:
	var baseline: Workshop2RecipeData = _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])[0]
	assert_eq(baseline.digest(), _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])[0].digest(), "a mesma leitura dá a mesma assinatura")
	assert_ne(baseline.digest(), _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, 5, true)])[0].digest(), "mudou quanto o jogador tem")
	assert_ne(baseline.digest(), _recipes([_entry(SWORD, SWORD_ITEM, NEEDED, 2, true)])[0].digest(), "mudou o estado")


func test_the_digest_covers_every_text_the_screen_writes() -> void:
	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = [_entry(SWORD, SWORD_ITEM, NEEDED, 6, true)]
	var baseline: String = _recipes(entries)[0].digest()
	for field: String in ["recipe_id", "image_id", "title", "produces", "make_text", "reason"]:
		var data: Workshop2RecipeData = _recipes(entries)[0]
		data.set(field, str(data.get(field)) + "x")
		assert_ne(data.digest(), baseline, "mudar %s tem de mudar a assinatura" % field)
	for field: String in ["is_done", "is_current"]:
		var data: Workshop2RecipeData = _recipes(entries)[0]
		data.set(field, not bool(data.get(field)))
		assert_ne(data.digest(), baseline, "mudar %s tem de mudar a assinatura" % field)
	for change: String in ["caption", "value", "icon_id", "lacking", "fact_caption", "fact_value"]:
		var data: Workshop2RecipeData = _recipes(entries)[0]
		match change:
			"caption":
				data.inputs[0].caption += "x"
			"value":
				data.inputs[0].value += "x"
			"icon_id":
				data.inputs[0].icon_id += "x"
			"lacking":
				data.inputs[0].is_lacking = not data.inputs[0].is_lacking
			"fact_caption":
				data.facts[0].caption += "x"
			"fact_value":
				data.facts[1].value += "x"
		assert_ne(data.digest(), baseline, "mudar %s tem de mudar a assinatura" % change)


func test_the_board_opens_on_the_recipe_in_progress_then_the_first_that_can_be_made_then_the_first() -> void:
	var busy: Array[Workshop2RecipeData] = Workshop2Presenter.recipes(_model([_entry(ARMOR, ARMOR_ITEM, 4, 9, true), _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)], _session(10)), _texts, false)
	assert_eq(Workshop2Presenter.first_choice(busy), SWORD, "andando, é a da sessão, mesmo que não seja a primeira da lista")
	var lacking_first: Array[Workshop2RecipeData] = _recipes([_entry(ARMOR, ARMOR_ITEM, 4, 1, true), _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])
	assert_eq(Workshop2Presenter.first_choice(lacking_first), SWORD, "a primeira que dá para fazer, mesmo que não seja a primeira da lista")
	var none: Array[Workshop2RecipeData] = _recipes([_entry(ARMOR, ARMOR_ITEM, 4, 1, true), _entry(SWORD, SWORD_ITEM, NEEDED, 0, true)])
	assert_eq(Workshop2Presenter.first_choice(none), ARMOR, "nenhuma dá: a primeira")
	assert_eq(Workshop2Presenter.first_choice([] as Array[Workshop2RecipeData]), "", "sem receitas, nenhuma")


func _entry(recipe_id: String, item_id: String, quantity: int, held: int, known: bool, tier: String = "apprentice", instructor_price: int = 0) -> BridgePlayerCraftingReplies.RecipeEntry:
	var record: Dictionary = {"id": recipe_id, "item_def_id": item_id, "good_id": METAL, "quantity": quantity, "quality": 30, "station_kind": "workshop", "duration_minutes": 20, "difficulty": 20, "milestone_tier": tier, "instructor_occupation_id": "artisan" if instructor_price > 0 else "", "instructor_price": instructor_price}
	var how_known: String = RecipeLearned.SOURCE_MILESTONE if known else ForgeRule.KNOWN_BY_NONE
	return BridgePlayerCraftingReplies.RecipeEntry.new(RecipeView.new(ForgeRecipeDef.new(record), how_known, 30, "common"), held)


## A sessão da espada: começou no minuto 100, acaba no 120 e faltam `left` minutos (10 = na metade; 0 = pronta).
func _session(left: int) -> BridgePlayerCraftingReplies.CraftViewReply:
	return BridgePlayerCraftingReplies.CraftViewReply.new(Result.success(), true, SWORD, SWORD_ITEM, METAL, NEEDED, 100, 120, left)


func _model(entries: Array[BridgePlayerCraftingReplies.RecipeEntry], session: BridgePlayerCraftingReplies.CraftViewReply = null) -> WorkshopViewModel:
	var bridge: FakeBridge = FakeBridge.new()
	bridge.entries = entries
	if session != null:
		bridge.session = session
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_true(model.refresh(bridge, 1), "a leitura falsa vale")
	return model


func _recipes(entries: Array[BridgePlayerCraftingReplies.RecipeEntry]) -> Array[Workshop2RecipeData]:
	return Workshop2Presenter.recipes(_model(entries), _texts, false)


## A coluna da esquerda (legendas) ou a da direita (valores) das linhas.
func _column(rows: Array[Workshop2RecipeData.Row], captions: bool) -> Array[String]:
	var column: Array[String] = []
	for row: Workshop2RecipeData.Row in rows:
		column.append(row.caption if captions else row.value)
	return column
