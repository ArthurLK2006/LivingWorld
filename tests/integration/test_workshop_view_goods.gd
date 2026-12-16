extends GutTest
## S3b (a oficina ANTIGA com receita de BEM): a `WorkshopView` com o jogo REAL (`GameAppNode.start_default_game`: terreno, pontos, economia, `character`, receitas e a porta de entrega reais), a ponte real e os textos reais (`data/text/pt_br.json`), SEM janela, no molde de `test_workshop_view.gd`: o `PlayerBody` real nasce (com o kit), a `InteractionView` e a `WorkshopView` são ligadas como a cena principal as liga e o jogador fica a 2 m da oficina (`poi_workshop_a`)
## com 6 de minério e 3 de metal na mochila (dados do mercado por transferência de depuração). Confere: as duas receitas de bem do jogo (a fundição e a picareta de bronze) aparecem com o NOME DO BEM e a linha "Produz: N × Bem" no lugar de "Qualidade"; o Fabricar da fundição PARTE a sessão e o andamento diz "Fabricando Metal… 0%"; com o relógio no fim a tecla conclui e a linha diz "Você fabricou: 3 × Metal."
## (o metal sobe 3 e o minério cai 6, lidos pela ponte); a picareta termina com "Você fabricou: 1 × Picareta de bronze." e 1 `pickaxe_bronze` na mochila de bens, sem instância nova; com a mochila CHEIA a conclusão de bem diz "Você não consegue carregar mais nada." (a frase da ponte) e a sessão continua; a receita de ITEM (a espada) segue igual (nome, linha "Qualidade", andamento e conclusão); nenhum texto de chave que falta.

const SETTLEMENT: String = "test_settlement_a"
const WORKSHOP_POI: String = "poi_workshop_a"
const SWORD_RECIPE: String = "forge_sword"
const SMELT_RECIPE: String = "forge_smelt_bronze"
const PICKAXE_RECIPE: String = "forge_pickaxe_bronze"
const ORE: String = "ore"
const METAL: String = "metal"
const PICKAXE: String = "pickaxe_bronze"
const HEAVY_ARMOR: String = "item_armor_heavy"
## Os números do jogo (`forge_recipes.json`): a fundição gasta 6 de minério por 3 de metal em 15 minutos; a picareta, 3 de metal por 1 picareta em 20; a espada, 2 de metal em 18.
const HELD_ORE: int = 6
const HELD_METAL: int = 3
const SMELT_ORE: int = 6
const SMELT_METAL: int = 3
const SMELT_MINUTES: int = 15
const PICKAXE_METAL: int = 3
const PICKAXE_MINUTES: int = 20
const SWORD_METAL: int = 2
const SWORD_MINUTES: int = 18
## O kit inicial do jogador: a espada e a armadura leve.
const KIT_ITEMS: int = 2
const BESIDE_M: float = 2.0
## Quatro armaduras pesadas (12 cada) somadas ao kit (10) dão 58 de 60 em instâncias: cabem entre si, mas não com os bens que ficam depois da conclusão.
const HEAVY_ARMORS: int = 4
const ARMOR_QUALITY: int = 30
const HUGE_BUDGET_MS: float = 1.0e9
const COLLISION_FRAMES: int = 4
const BAR_TOLERANCE: float = 0.001
const KEY_FOR_MISSING_TEXT: String = "\\[[a-z_]+(\\.[a-z_]+)+\\]"
## Os textos do catálogo real que o jogador lê (a conta à mão do teste, sem montar frase com as chaves da tela).
const TEXT_STARTED: String = "Você começa a fabricar."
const TEXT_SMELT_NAME: String = "Metal"
const TEXT_PICKAXE_NAME: String = "Picareta de bronze"
const TEXT_SMELT_DETAILS: String = "Minério 6 (você tem 6) · 15 min · Produz: 3 × Metal"
const TEXT_PICKAXE_DETAILS: String = "Metal 3 (você tem 3) · 20 min · Produz: 1 × Picareta de bronze"
const TEXT_SWORD_DETAILS: String = "Metal 2 (você tem %d) · 18 min · Qualidade: Comum (30)"
const TEXT_SMELT_STARTED_BAR: String = "Fabricando Metal… 0%"
const TEXT_SMELT_ALMOST_BAR: String = "Fabricando Metal… 93%"
const TEXT_SMELT_DONE_BAR: String = "Fabricando Metal… 100%"
const TEXT_PICKAXE_STARTED_BAR: String = "Fabricando Picareta de bronze… 0%"
const TEXT_SWORD_STARTED_BAR: String = "Fabricando Espada… 0%"
const TEXT_SMELT_FINISHED: String = "Você fabricou: 3 × Metal."
const TEXT_PICKAXE_FINISHED: String = "Você fabricou: 1 × Picareta de bronze."
const TEXT_SWORD_FINISHED: String = "Você fabricou: Espada (Comum)."
const TEXT_TOO_HEAVY: String = "Você não consegue carregar mais nada."

var _texts: UiText
var _host: SimulationHostNode
var _app: GameAppNode
var _dir: DirAccess
var _bridge: SimBridge
var _terrain_view: TerrainView
var _reference: Node3D
var _body: PlayerBody
var _prompt: Label
var _result: Label
var _interaction: InteractionView
var _workshop: WorkshopView
var _actor_id: int = 0
var _market_id: int = 0


func before_all() -> void:
	var texts: UiText.LoadResult = UiText.from_file(UiText.DEFAULT_PATH)
	assert_true(texts.result.ok, texts.result.message)
	_texts = texts.texts


## O jogo real com o `PlayerBody` nascido (conta aberta, kit, sem bens), a `InteractionView` e a `WorkshopView` ligadas como a cena principal as liga, e o jogador a 2 m da oficina com `HELD_ORE` de minério e `HELD_METAL` de metal. Nenhum quadro de física depois daqui: o corpo só vai aonde o teste o põe.
func before_each() -> void:
	_dir = DirAccess.create_temp("s3b_goods_view")
	_host = SimulationHostNode.new()
	_app = GameAppNode.new()
	_app.bind_host(_host)
	_app.dev_save_directory = _dir.get_current_dir()
	_app.start_default_game(_host)
	_bridge = _app.peek_bridge()
	_terrain_view = TerrainView.new()
	add_child_autofree(_terrain_view)
	_terrain_view.setup(_bridge)
	_terrain_view.set_focus(_point_position(WORKSHOP_POI))
	_terrain_view.process_budget(HUGE_BUDGET_MS)
	for _frame: int in COLLISION_FRAMES:
		await get_tree().physics_frame
	_reference = Node3D.new()
	add_child_autofree(_reference)
	_body = PlayerBody.new()
	add_child_autofree(_body)
	assert_true(_body.setup(_bridge, _terrain_view, _reference))
	_body.set_physics_process(false)
	_actor_id = _body.get_actor_id()
	_market_id = _host.economy.peek_market_of(SETTLEMENT).market_id
	_prompt = Label.new()
	_result = Label.new()
	add_child_autofree(_prompt)
	add_child_autofree(_result)
	_interaction = InteractionView.new()
	add_child_autofree(_interaction)
	assert_true(_interaction.setup(_bridge, _body, _terrain_view, _texts, _prompt, _result))
	_workshop = WorkshopView.new()
	add_child_autofree(_workshop)
	var frozen: Array[Node] = [_body]
	assert_true(_workshop.setup(_bridge, _texts, _actor_id, frozen))
	_interaction.workshop_requested.connect(_workshop.activate)
	_workshop.opened.connect(_interaction.set_blocked.bind(true))
	_workshop.closed.connect(_interaction.set_blocked.bind(false))
	_give(ORE, HELD_ORE)
	_give(METAL, HELD_METAL)
	_stand_beside(WORKSHOP_POI)


func after_each() -> void:
	_app.free()
	_host.runner.finish()
	_host.free()
	for file_name: String in _dir.get_files():
		_dir.remove(file_name)
	DirAccess.remove_absolute(_dir.get_current_dir())


func _text(key: String, values: Dictionary = {}) -> String:
	return _texts.get_text(key, values)


func _label(node_name: String) -> Label:
	return _workshop.find_child(node_name, true, false) as Label


func _button(node_name: String) -> Button:
	return _workshop.find_child(node_name, true, false) as Button


func _make_button(recipe_id: String) -> Button:
	return _button(WorkshopLayout.MAKE_PREFIX + recipe_id)


func _bar() -> ProgressBar:
	return _workshop.find_child(WorkshopLayout.BAR_NAME, true, false) as ProgressBar


func _point_position(poi_id: String) -> Vector3:
	for point: BridgeReplies.PointReply in _bridge.peek_points_of_interest().points:
		if point.id == poi_id:
			return Vector3(point.x, point.y, point.z)
	assert_true(false, "O ponto %s existe nos dados reais." % poi_id)
	return Vector3.ZERO


## Põe o corpo em `position` e relata a posição pela PONTE, sem avançar a física; a `InteractionView` reavalia o alvo.
func _stand_at(position: Vector3) -> void:
	_body.global_position = position
	var reported: Result = _bridge.request_report_position(_actor_id, position, 0.0)
	assert_true(reported.ok, reported.message)
	_interaction.refresh()


func _stand_beside(poi_id: String) -> void:
	_stand_at(_point_position(poi_id) + Vector3(-BESIDE_M, 0.0, 0.0))


## Transferência de depuração da economia: do mercado para a mochila do jogador.
func _give(good_id: String, quantity: int) -> void:
	assert_true(_host.economy.request_transfer_goods(_market_id, _actor_id, good_id, quantity).ok, "%s vai do mercado para a mochila." % good_id)


## Quanto o jogador tem do bem, lido pela PONTE (a mochila de bens).
func _held(good_id: String) -> int:
	for held: Dictionary in _bridge.peek_player_economy(_actor_id).goods:
		if held["good_id"] == good_id:
			return int(held["quantity"])
	return 0


func _items() -> int:
	return _bridge.peek_player_items(_actor_id).items.size()


func _advance(minutes: int) -> void:
	for _minute: int in minutes:
		_host.runner.step_once()


## A tecla perto da oficina (como a `InteractionView` a trata) e o clique no Fabricar da receita.
func _key() -> bool:
	return _interaction.interact()


func _click_make(recipe_id: String) -> void:
	_make_button(recipe_id).pressed.emit()


## O jogador abre o painel e manda fabricar a receita: a sessão parte e o painel fecha.
func _start(recipe_id: String) -> void:
	assert_true(_key(), "A tecla perto da oficina abre o painel.")
	assert_true(_workshop.is_open())
	_click_make(recipe_id)
	assert_false(_workshop.is_open(), "O painel fecha ao partir.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão existe na economia.")


## O relógio chega ao fim da sessão e as duas telas releem a ponte (o aviso vira Concluir).
func _wait_until_ready(minutes: int) -> void:
	_advance(minutes)
	_workshop.refresh()
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir", "Com a sessão pronta o aviso vira Concluir.")


## Nenhum texto na tela (aviso, resultado da tecla e todos os rótulos e botões da oficina) é de chave que falta (`[chave.sem.texto]`).
func _assert_no_missing_text() -> void:
	var regex: RegEx = RegEx.create_from_string(KEY_FOR_MISSING_TEXT)
	var shown: Array[String] = [_prompt.text, _result.text]
	for node: Node in _workshop.find_children("*", "Label", true, false):
		shown.append((node as Label).text)
	for node: Node in _workshop.find_children("*", "Button", true, false):
		shown.append((node as Button).text)
	for text: String in shown:
		assert_null(regex.search(text), "Texto de chave que falta na tela: %s" % text)


func test_the_panel_shows_the_goods_recipes_with_the_good_name_and_the_output_line() -> void:
	var hash_before: String = _host.runner.world.state_hash()
	_workshop.refresh()
	assert_eq(_host.runner.world.state_hash(), hash_before, "Ler as receitas de bem nunca muda o `state_hash`.")
	assert_true(_key(), "A tecla perto da oficina abre o painel.")
	assert_true(_workshop.is_open())
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + SMELT_RECIPE).text, TEXT_SMELT_NAME, "A fundição leva o nome do bem de saída, não um nome em branco.")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SMELT_RECIPE).text, TEXT_SMELT_DETAILS, "O material, a duração e a linha de saída no lugar da qualidade.")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + PICKAXE_RECIPE).text, TEXT_PICKAXE_NAME, "A picareta leva o nome do bem de saída.")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + PICKAXE_RECIPE).text, TEXT_PICKAXE_DETAILS)
	for recipe_id: String in [SMELT_RECIPE, PICKAXE_RECIPE]:
		assert_false(_make_button(recipe_id).disabled, "%s é conhecida e o material está na mochila: botão ativo." % recipe_id)
		assert_false(_label(WorkshopLayout.HINT_PREFIX + recipe_id).visible, "Sem dica na conhecida.")
		assert_false(_label(WorkshopLayout.DETAILS_PREFIX + recipe_id).text.contains("Qualidade"), "Receita de bem não tem a linha de qualidade.")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + SWORD_RECIPE).text, "Espada", "A de item segue com o nome do item.")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % HELD_METAL, "E com a linha de qualidade de sempre.")
	assert_false(_bar().visible, "Sem sessão, sem barra.")
	_assert_no_missing_text()


func test_the_smelt_starts_with_the_good_name_and_the_key_finishes_it_with_the_good_message() -> void:
	_start(SMELT_RECIPE)
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_STARTED, "A frase da resposta, na caixa de estado.")
	assert_true(_bar().visible and _label(WorkshopLayout.PROGRESS_NAME).visible, "A barra aparece com a sessão.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_SMELT_STARTED_BAR, "O andamento diz o nome do bem de saída.")
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam %d min" % SMELT_MINUTES)
	assert_almost_eq(_bar().value, 0.0, BAR_TOLERANCE)
	assert_eq([_held(ORE), _held(METAL)], [HELD_ORE, HELD_METAL], "O material só é gasto na conclusão.")
	_advance(SMELT_MINUTES - 1)
	_workshop.refresh()
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_SMELT_ALMOST_BAR, "O tempo passa pelo relógio do jogo, com o nome do bem.")
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "Faltando um minuto, ainda não é Concluir.")
	_advance(1)
	_workshop.refresh()
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Concluir", "Com a sessão pronta o aviso vira Concluir.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_SMELT_DONE_BAR)
	assert_false(_label(WorkshopLayout.REMAINING_NAME).visible, "Pronta: nada falta.")
	assert_true(_key(), "A tecla conclui.")
	assert_false(_workshop.is_open(), "Concluir não abre o painel.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_SMELT_FINISHED, "A mensagem diz a quantidade e o bem fabricados.")
	assert_false(_bridge.peek_craft(_actor_id).active, "A sessão acabou.")
	assert_false(_bar().visible, "E a barra some.")
	assert_eq([_held(ORE), _held(METAL)], [HELD_ORE - SMELT_ORE, HELD_METAL + SMELT_METAL], "O minério caiu 6 e o metal subiu 3, lidos pela ponte.")
	assert_eq(_items(), KIT_ITEMS, "Nenhuma instância nasceu: a fundição entrega bem, não item.")
	assert_true(_host.economy.peek_goods_conservation().ok and _host.economy.peek_conservation().ok, "Os bens e o dinheiro fecham.")
	_advance(1)
	assert_true(_host.economy.peek_goods_conservation().ok, "E seguem fechando no minuto seguinte.")
	_interaction.refresh()
	assert_eq(_prompt.text, "[E] Oficina", "O aviso volta a Oficina.")
	_assert_no_missing_text()


func test_the_pickaxe_finishes_with_one_pickaxe_in_the_goods_bag_and_no_new_item() -> void:
	assert_eq(_held(PICKAXE), 0, "Sem picareta no começo.")
	_start(PICKAXE_RECIPE)
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_STARTED)
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_PICKAXE_STARTED_BAR, "O andamento diz o nome da picareta.")
	assert_eq(_label(WorkshopLayout.REMAINING_NAME).text, "Faltam %d min" % PICKAXE_MINUTES)
	_wait_until_ready(PICKAXE_MINUTES)
	assert_true(_key(), "A tecla conclui.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_PICKAXE_FINISHED, "A mensagem diz a quantidade e o bem fabricados.")
	assert_eq([_held(PICKAXE), _held(METAL), _held(ORE)], [1, HELD_METAL - PICKAXE_METAL, HELD_ORE], "UMA picareta de bronze na mochila de bens, o metal gasto e o minério intacto.")
	assert_eq(_items(), KIT_ITEMS, "Nenhuma instância nasceu: a picareta é bem, não item.")
	assert_false(_bridge.peek_craft(_actor_id).active, "A sessão acabou.")
	assert_true(_host.economy.peek_goods_conservation().ok and _host.economy.peek_conservation().ok, "Os bens e o dinheiro fecham.")
	_assert_no_missing_text()


## Com as receitas reais a conclusão de bem só ALIVIA o peso dos bens (a fundição troca 36 por 15; a picareta, 15 por 3) e a economia só conta bens (até 60): por isso a recusa de peso vem das INSTÂNCIAS pesadas (a mesma via do teste do item) somadas aos bens que ficam.
func test_a_full_bag_refuses_the_goods_conclusion_with_the_response_text_and_the_session_stays() -> void:
	_start(SMELT_RECIPE)
	_wait_until_ready(SMELT_MINUTES)
	for _armor: int in HEAVY_ARMORS:
		assert_true(_host.character.request_create_item(_actor_id, HEAVY_ARMOR, ARMOR_QUALITY).result.ok, "Armadura pesada na mochila.")
	_workshop.refresh()
	assert_true(_key(), "A tecla tenta concluir.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_TOO_HEAVY, "Não cabe: a frase da ponte, sem texto novo.")
	assert_false(_workshop.is_open(), "Concluir não abre o painel.")
	assert_true(_bridge.peek_craft(_actor_id).active, "A sessão continua.")
	assert_eq([_held(ORE), _held(METAL)], [HELD_ORE, HELD_METAL], "Nada foi gasto nem criado.")
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_SMELT_DONE_BAR, "A barra segue ali, pronta, com o nome do bem.")
	assert_eq(_items(), KIT_ITEMS + HEAVY_ARMORS, "Só as armaduras: nenhuma instância nova da conclusão.")
	assert_true(_host.economy.peek_goods_conservation().ok, "Os bens fecham.")
	_assert_no_missing_text()


func test_an_item_recipe_keeps_its_name_its_quality_line_and_its_messages() -> void:
	assert_true(_key(), "A tecla perto da oficina abre o painel.")
	assert_eq(_label(WorkshopLayout.NAME_PREFIX + SWORD_RECIPE).text, "Espada")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % HELD_METAL, "A linha de qualidade da espada não mudou.")
	_workshop.close()
	_start(SWORD_RECIPE)
	assert_eq(_label(WorkshopLayout.PROGRESS_NAME).text, TEXT_SWORD_STARTED_BAR, "O andamento da espada diz o item.")
	_wait_until_ready(SWORD_MINUTES)
	assert_true(_key(), "A tecla conclui.")
	assert_eq(_label(WorkshopLayout.NOTICE_NAME).text, TEXT_SWORD_FINISHED, "A mensagem da espada: o item e o patamar.")
	assert_eq([_held(METAL), _held(ORE), _items()], [HELD_METAL - SWORD_METAL, HELD_ORE, KIT_ITEMS + 1], "O metal desceu 2, o minério ficou e a espada nova chegou.")
	assert_eq(_label(WorkshopLayout.DETAILS_PREFIX + SWORD_RECIPE).text, TEXT_SWORD_DETAILS % (HELD_METAL - SWORD_METAL), "A linha da espada segue a de sempre, com o número de agora.")
	_assert_no_missing_text()


func test_the_two_new_texts_come_from_the_catalog_with_their_placeholders() -> void:
	assert_eq(_text("ui.craft.output", {"quantity": 3, "good": "Metal"}), "Produz: 3 × Metal")
	assert_eq(_text("craft.finished_good", {"quantity": 1, "good": "Picareta de bronze"}), TEXT_PICKAXE_FINISHED)
