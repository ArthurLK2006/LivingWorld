extends GutTest
## O apresentador do quadro da oficina (`Workshop2Presenter`): as frases e o estado de cada cartão, a partir de uma leitura que uma ponte falsa devolve. Nenhuma regra de jogo é conferida aqui: só que o cartão diz o que a leitura diz, e que o botão só liga quando o painel de hoje ligaria e o material basta.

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


func before_each() -> void:
	var loaded: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(loaded.result.ok, "os textos carregam")
	_texts = loaded.texts


func test_a_known_recipe_with_enough_material_is_ready_and_shows_its_rows() -> void:
	var card: Workshop2CardData = _cards([_entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])[0]
	assert_eq([card.recipe_id, card.item_id, card.title, card.make_text], [SWORD, SWORD_ITEM, "Espada", "Fabricar"])
	assert_eq([card.state, card.reason], [Workshop2CardData.State.READY, ""])
	assert_eq(_column(card, true), ["Qualidade", "Metal 3", "Tempo"])
	assert_eq(_column(card, false), ["Comum (30)", "você tem 6", "20 min"])
	assert_eq([card.rows[0].icon_id, card.rows[1].icon_id, card.rows[2].icon_id], ["", METAL, ""], "só o material tem figura")


func test_a_known_recipe_without_enough_material_says_how_much_is_missing() -> void:
	var said: Array[String] = []
	for held: int in [0, 1, 2]:
		var card: Workshop2CardData = _cards([_entry(SWORD, SWORD_ITEM, NEEDED, held, true)])[0]
		assert_eq(card.state, Workshop2CardData.State.LACKS, "tem %d" % held)
		said.append(card.reason)
	assert_eq(said, ["Faltam 3 de Metal", "Faltam 2 de Metal", "Falta 1 de Metal"], "no singular só quando falta um")


func test_a_locked_recipe_says_only_the_tier_never_the_instructor_or_its_price() -> void:
	for held: int in [0, 99]:
		var card: Workshop2CardData = _cards([_entry(ARMOR, ARMOR_ITEM, 4, held, false, "professional", 400)])[0]
		assert_eq(card.state, Workshop2CardData.State.LOCKED, "travada mesmo com %d de material" % held)
		assert_eq(card.reason, "Precisa do patamar Profissional em Forja")
		assert_false(card.reason.to_lower().contains("instrutor") or card.reason.contains("400"), "nada de preço nem de instrutor")


func test_a_locked_recipe_without_a_tier_has_no_sentence_instead_of_a_broken_one() -> void:
	var card: Workshop2CardData = _cards([_entry(ARMOR, ARMOR_ITEM, 4, 0, false, "")])[0]
	assert_eq([card.state, card.reason], [Workshop2CardData.State.LOCKED, ""])


func test_a_session_in_progress_blocks_the_known_cards_with_todays_progress_line() -> void:
	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = [_entry(SWORD, SWORD_ITEM, NEEDED, 6, true), _entry(ARMOR, ARMOR_ITEM, 4, 0, false, "professional")]
	var model: WorkshopViewModel = _model(entries, _active_session())
	assert_eq(model.percent(), 50, "a sessão de teste está na metade")
	var cards: Array[Workshop2CardData] = Workshop2Presenter.cards(model, _texts, false)
	assert_eq([cards[0].state, cards[0].reason], [Workshop2CardData.State.BLOCKED, "Fabricando Espada… 50%"])
	assert_eq(cards[1].state, Workshop2CardData.State.LOCKED, "a travada continua travada")


func test_a_paused_game_blocks_without_inventing_a_reason() -> void:
	for held: int in [0, 6]:
		var card: Workshop2CardData = Workshop2Presenter.cards(_model([_entry(SWORD, SWORD_ITEM, NEEDED, held, true)]), _texts, true)[0]
		assert_eq([card.state, card.reason], [Workshop2CardData.State.BLOCKED, ""], "tem %d" % held)


func test_an_unavailable_reading_gives_no_cards() -> void:
	assert_eq(Workshop2Presenter.cards(WorkshopViewModel.new(), _texts, false).size(), 0, "modelo que nunca leu")
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_false(model.refresh(null, 1), "sem ponte")
	assert_eq(Workshop2Presenter.cards(model, _texts, false).size(), 0, "leitura que falhou")


func test_the_cards_keep_the_order_of_the_reading() -> void:
	var cards: Array[Workshop2CardData] = _cards([_entry(ARMOR, ARMOR_ITEM, 4, 0, false, "professional"), _entry(SWORD, SWORD_ITEM, NEEDED, 6, true)])
	assert_eq([cards[0].recipe_id, cards[1].recipe_id], [ARMOR, SWORD])


func test_the_button_turns_on_only_when_todays_panel_would_and_the_material_is_enough() -> void:
	for known: bool in [false, true]:
		for busy: bool in [false, true]:
			for paused: bool in [false, true]:
				for held: int in [0, 2, NEEDED, 5]:
					var model: WorkshopViewModel = _model([_entry(SWORD, SWORD_ITEM, NEEDED, held, known)], _active_session() if busy else null)
					var card: Workshop2CardData = Workshop2Presenter.cards(model, _texts, paused)[0]
					var panel_turns_on: bool = known and not busy and not paused
					assert_eq(card.state == Workshop2CardData.State.READY, panel_turns_on and held >= NEEDED, "conhecida=%s ocupada=%s pausada=%s tem=%d" % [known, busy, paused, held])


func test_the_card_turns_every_state_into_a_disabled_button_with_its_reason() -> void:
	var entries: Array[BridgePlayerCraftingReplies.RecipeEntry] = [_entry(SWORD, SWORD_ITEM, NEEDED, 6, true), _entry("forge_short", SWORD_ITEM, 4, 1, true), _entry(ARMOR, ARMOR_ITEM, 4, 0, false, "professional", 400)]
	for data: Workshop2CardData in _cards(entries):
		var card: Workshop2Card = add_child_autofree(Workshop2Card.new()) as Workshop2Card
		card.theme = Inventory2Theme.build()
		card.show_recipe(data)
		var can_make: bool = data.state == Workshop2CardData.State.READY
		assert_eq(card.make_button().disabled, not can_make, data.recipe_id)
		assert_eq((card.find_child("Wk2Reason", true, false) as Label).visible, not can_make, "o motivo aparece quando o botão apaga: %s" % data.recipe_id)


func _entry(recipe_id: String, item_id: String, quantity: int, held: int, known: bool, tier: String = "apprentice", instructor_price: int = 0) -> BridgePlayerCraftingReplies.RecipeEntry:
	var record: Dictionary = {"id": recipe_id, "item_def_id": item_id, "good_id": METAL, "quantity": quantity, "quality": 30, "station_kind": "workshop", "duration_minutes": 20, "difficulty": 20, "milestone_tier": tier, "instructor_occupation_id": "artisan" if instructor_price > 0 else "", "instructor_price": instructor_price}
	var how_known: String = RecipeLearned.SOURCE_MILESTONE if known else ForgeRule.KNOWN_BY_NONE
	return BridgePlayerCraftingReplies.RecipeEntry.new(RecipeView.new(ForgeRecipeDef.new(record), how_known, 30, "common"), held)


## A sessão na metade: começou no minuto 100, acaba no 120 e faltam 10.
func _active_session() -> BridgePlayerCraftingReplies.CraftViewReply:
	return BridgePlayerCraftingReplies.CraftViewReply.new(Result.success(), true, SWORD, SWORD_ITEM, METAL, NEEDED, 100, 120, 10)


func _model(entries: Array[BridgePlayerCraftingReplies.RecipeEntry], session: BridgePlayerCraftingReplies.CraftViewReply = null) -> WorkshopViewModel:
	var bridge: FakeBridge = FakeBridge.new()
	bridge.entries = entries
	if session != null:
		bridge.session = session
	var model: WorkshopViewModel = WorkshopViewModel.new()
	assert_true(model.refresh(bridge, 1), "a leitura falsa vale")
	return model


func _cards(entries: Array[BridgePlayerCraftingReplies.RecipeEntry]) -> Array[Workshop2CardData]:
	return Workshop2Presenter.cards(_model(entries), _texts, false)


## A coluna da esquerda (títulos das linhas) ou a da direita (valores) de um cartão.
func _column(card: Workshop2CardData, captions: bool) -> Array[String]:
	var column: Array[String] = []
	for row: Workshop2CardData.Row in card.rows:
		column.append(row.caption if captions else row.value)
	return column
