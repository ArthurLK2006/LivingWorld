extends GutTest
## E3-1 / S2b (contrato 18.14, R15 a R19; docs/modules/economy.md, 18.11): o CICLO DA FABRICAÇÃO COM SAÍDA EM BEM pela PONTE, com o `CharacterModule` REAL e a economia REAL (`CraftGoodsGame`: os dados reais de `data/` mais UMA receita de bem injetada em memória, `forge_ingot`: 2 de minério viram 3 de metal, 9 minutos, dificuldade 20; só `--headless`, sem janela). É o que a tela da oficina chama: `peek_recipes`, ir para junto da oficina, `request_start_craft`, o relógio andar e `request_finish_craft`; tudo o que se confere é lido PELAS LEITURAS DA PONTE e pelos livros da economia. Segue o padrão de `test_craft_cycle_bridge.gd`.
## Prova: a lista de receitas e as respostas da ponte (partida, andamento e conclusão) trazem `output_good_id` e `output_quantity` (vazios e 0 na receita de item); os pontos de `forging` sobem pela dificuldade da receita; o bem de saída aparece na mochila e nenhuma instância nasce; o dinheiro e os bens fecham; a mochila cheia recusa a conclusão sem mudar nada e a sessão fica; cancelar não move bem; e a espada de sempre continua igual ao lado da de bem.

const STARTED_KEY: String = "craft.started"
const FINISHED_KEY: String = "craft.finished"
const TOO_HEAVY_KEY: String = "craft.too_heavy"
const ORE: String = CraftGoodsGame.ORE
const METAL: String = CraftGoodsGame.METAL
const INGOT: String = CraftGoodsGame.INGOT
const SWORD_RECIPE: String = CraftGoodsGame.SWORD_RECIPE
const SWORD: String = CraftGoodsGame.SWORD
## O minério com que o jogo monta (4 x peso 6 = 24 de 60).
const HELD: int = 4

var _game: CraftGoodsGame


func before_each() -> void:
	_game = CraftGoodsGame.mount(HELD)
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou, a receita de bem entrou em memória e o jogador abriu a conta pela ponte.")


func after_each() -> void:
	_game.release()


## Troca o jogo montado por outro com `held_ore` de minério (solta o anterior).
func _remount(held_ore: int) -> void:
	_game.release()
	_game = CraftGoodsGame.mount(held_ore)
	assert_eq(_game.problems, [] as Array[String], "O jogo montou de novo.")


## O jogador vai para junto da oficina (o relato de posição que a tela faz).
func _at_workshop() -> void:
	var moved: Result = _game.go_workshop()
	assert_true(moved.ok, "O jogador vai para junto da oficina. %s" % moved.message)


func test_the_recipe_list_carries_the_goods_output_and_the_item_recipes_stay_empty() -> void:
	var ingot: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(INGOT)
	assert_not_null(ingot, "A receita de bem consta da lista.")
	if ingot == null:
		return
	assert_eq([ingot.item_def_id, ingot.good_id, ingot.quantity, ingot.output_good_id, ingot.output_quantity], ["", ORE, CraftGoodsGame.INGOT_INPUT, METAL, CraftGoodsGame.INGOT_OUTPUT], "A de bem: sem item, com a entrada e a saída em bem.")
	assert_eq([ingot.duration_minutes, ingot.station_kind, ingot.known, ingot.held, ingot.quality_preview, ingot.quality_tier_preview], [CraftGoodsGame.INGOT_MINUTES, "workshop", true, HELD, 0, ""], "Conhecida desde o nível 0, com o minério da mochila e sem qualidade (não cria instância).")
	var sword: BridgePlayerCraftingReplies.RecipeEntry = _game.recipe_entry(SWORD_RECIPE)
	assert_eq([sword.item_def_id, sword.good_id, sword.output_good_id, sword.output_quantity, sword.quality_preview], [SWORD, METAL, "", 0, 30], "A de item de sempre: vazio e 0 na saída em bem.")
	for entry: BridgePlayerCraftingReplies.RecipeEntry in _game.bridge.peek_recipes(_game.player).recipes:
		assert_true(entry.item_def_id.is_empty() != entry.output_good_id.is_empty(), "A receita '%s' tem o item OU o bem, nunca os dois e nunca nenhum." % entry.recipe_id)
		assert_eq(entry.output_good_id.is_empty(), entry.output_quantity == 0, "A quantidade de saída só existe com o bem de saída (%s)." % entry.recipe_id)


func test_a_goods_recipe_runs_through_the_bridge_and_the_output_lands_in_the_bag() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	var funds_before: int = _game.funds()
	_at_workshop()
	var forged: Array[SimEvent] = _game.listen_forged()
	var begin: int = _game.minute()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(INGOT)
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.recipe_id, started.ends_minute, started.text_key, started.output_good_id, started.output_quantity], [INGOT, begin + CraftGoodsGame.INGOT_MINUTES, STARTED_KEY, METAL, CraftGoodsGame.INGOT_OUTPUT], "Partiu, e a resposta diz a saída em bem da receita.")
	var view: BridgePlayerCraftingReplies.CraftViewReply = _game.session()
	assert_eq([view.active, view.recipe_id, view.item_def_id, view.good_id, view.quantity, view.output_good_id, view.output_quantity, view.started_minute, view.ends_minute], [true, INGOT, "", ORE, CraftGoodsGame.INGOT_INPUT, METAL, CraftGoodsGame.INGOT_OUTPUT, begin, begin + CraftGoodsGame.INGOT_MINUTES], "A sessão aberta traz a entrada e a saída em bem.")
	assert_eq([_game.held(ORE), _game.held(METAL), _game.ledger_total("destroyed", ORE, "forged")], [HELD, 0, 0], "Partir não gasta nada: o material só sai na conclusão.")
	_game.wait(CraftGoodsGame.INGOT_MINUTES)
	assert_eq(_game.minute(), begin + CraftGoodsGame.INGOT_MINUTES, "O relógio andou a duração da receita.")
	assert_eq(forged.size(), 0, "Nenhum `GoodsForged` antes de concluir.")
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.recipe_id, done.item_def_id, done.good_id, done.quantity, done.output_good_id, done.output_quantity, done.text_key], [INGOT, "", ORE, CraftGoodsGame.INGOT_INPUT, METAL, CraftGoodsGame.INGOT_OUTPUT, FINISHED_KEY], "Concluiu: a entrada destruída e a saída criada, sem item.")
	assert_eq([_game.held(ORE), _game.held(METAL)], [HELD - CraftGoodsGame.INGOT_INPUT, CraftGoodsGame.INGOT_OUTPUT], "O bem de saída apareceu na mochila e o minério desceu.")
	assert_eq([_game.ledger_total("destroyed", ORE, "forged"), _game.ledger_total("created", METAL, "produced")], [CraftGoodsGame.INGOT_INPUT, CraftGoodsGame.INGOT_OUTPUT], "O razão de bens: `forged` destrói a entrada e `produced` cria a saída.")
	assert_eq(_game.skill(), _game.expected_skill(1), "UM uso de `forging` com a dificuldade da receita de bem (20): nível e pontos são os da regra da habilidade.")
	assert_gt(int(_game.skill()[0]) + int(_game.skill()[1]), 0, "E a perícia de fato subiu.")
	assert_eq(_game.item_ids(), kit_ids, "Nenhuma instância nasceu: a receita de bem não entrega item.")
	assert_false(_game.session().active, "A sessão encerrou.")
	assert_eq(_game.funds(), funds_before, "Fabricar não move dinheiro.")
	assert_eq(_game.broken(), [] as Array[String], "Logo depois de concluir os livros fecham.")
	_game.wait(1)
	assert_eq(forged.size(), 1, "O `GoodsForged` saiu UMA vez.")
	assert_eq(CraftRig.forged_fields(forged[0]), [_game.player, ORE, CraftGoodsGame.INGOT_INPUT, ""], "Com o item vazio: a saída é em bem.")
	assert_eq(_game.broken(), [] as Array[String])
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Um segundo pedido não faz nada.")
	assert_eq([_game.held(ORE), _game.held(METAL)], [HELD - CraftGoodsGame.INGOT_INPUT, CraftGoodsGame.INGOT_OUTPUT])


func test_a_second_goods_cycle_adds_a_second_use_of_the_skill() -> void:
	_at_workshop()
	for cycle: int in 2:
		var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(INGOT)
		assert_true(started.result.ok, started.result.message)
		_game.wait(CraftGoodsGame.INGOT_MINUTES)
		var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
		assert_true(done.result.ok, "Ciclo %d: %s" % [cycle + 1, done.result.message])
	assert_eq([_game.held(ORE), _game.held(METAL)], [HELD - 2 * CraftGoodsGame.INGOT_INPUT, 2 * CraftGoodsGame.INGOT_OUTPUT], "Dois ciclos: o minério desceu 4 e entraram 6 de metal.")
	assert_eq(_game.skill(), _game.expected_skill(2), "DOIS usos de `forging`.")
	assert_eq(_game.broken(), [] as Array[String])


func test_the_item_recipe_through_the_bridge_keeps_its_replies_with_empty_output_fields() -> void:
	var kit_ids: Array[int] = _game.item_ids()
	_game.give(METAL, CraftGoodsGame.SWORD_QUANTITY)
	_at_workshop()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(SWORD_RECIPE)
	assert_true(started.result.ok, started.result.message)
	assert_eq([started.output_good_id, started.output_quantity], ["", 0], "A partida da espada não traz saída em bem.")
	var view: BridgePlayerCraftingReplies.CraftViewReply = _game.session()
	assert_eq([view.item_def_id, view.good_id, view.output_good_id, view.output_quantity], [SWORD, METAL, "", 0], "A sessão da espada também não.")
	_game.wait(CraftGoodsGame.SWORD_MINUTES)
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([done.item_def_id, done.good_id, done.quantity, done.output_good_id, done.output_quantity], [SWORD, METAL, CraftGoodsGame.SWORD_QUANTITY, "", 0], "A conclusão da espada: o item e o material de sempre.")
	assert_eq(_game.item_ids().size(), kit_ids.size() + 1, "UMA espada nova.")
	assert_eq(_game.skill(), _game.expected_skill(1, 20), "UM uso de `forging`, com a dificuldade da espada (20).")
	assert_eq([_game.held(METAL), _game.held(ORE)], [0, HELD], "O metal desceu e o minério ficou.")
	assert_eq(_game.broken(), [] as Array[String])


func test_a_full_bag_refuses_the_goods_finish_through_the_bridge_and_the_session_stays() -> void:
	## 10 de minério pesam 60 (a capacidade); a conclusão (2 de minério viram 3 de metal) pesaria 60 - 12 + 15 = 63, mais as peças do kit.
	_remount(10)
	_at_workshop()
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.start(INGOT)
	assert_true(started.result.ok, "A partida da receita de bem não confere o espaço: só a conclusão. %s" % started.result.message)
	_game.wait(CraftGoodsGame.INGOT_MINUTES)
	var refused: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_eq([refused.result.code, refused.text_key], [CharacterModule.CODE_TOO_HEAVY, TOO_HEAVY_KEY], "O `character` recusa pelo peso: a recusa volta sem reescrever.")
	assert_eq([refused.recipe_id, refused.item_def_id, refused.good_id, refused.quantity, refused.output_good_id, refused.output_quantity], ["", "", "", 0, "", 0], "Na recusa a resposta vem vazia.")
	assert_true(_game.session().active, "A sessão fica.")
	assert_eq([_game.held(ORE), _game.held(METAL), _game.ledger_total("destroyed", ORE, "forged")], [10, 0, 0], "Nada foi gasto nem criado.")
	assert_eq(_game.skill(), _game.expected_skill(0), "Nenhum uso de `forging`.")
	assert_eq(_game.broken(), [] as Array[String])
	## O jogador libera espaço (gasta 8 de minério) e a MESMA sessão conclui.
	assert_true(_game.state().goods.destroy(_game.player, ORE, 8, GoodsStore.REASON_CONSUMED).ok, "O jogador libera espaço.")
	var done: BridgePlayerCraftingReplies.FinishCraftReply = _game.finish()
	assert_true(done.result.ok, done.result.message)
	assert_eq([_game.held(ORE), _game.held(METAL)], [0, CraftGoodsGame.INGOT_OUTPUT], "Concluiu com o espaço liberado.")
	assert_eq(_game.skill(), _game.expected_skill(1), "UM uso de `forging`, só na conclusão que valeu.")
	assert_eq(_game.broken(), [] as Array[String])


func test_cancelling_a_goods_session_through_the_bridge_moves_no_good() -> void:
	_at_workshop()
	assert_true(_game.start(INGOT).result.ok)
	_game.wait(4)
	assert_true(_game.bridge.request_cancel_craft(_game.player).ok, "A ponte cancela a sessão de bem como a de item.")
	assert_false(_game.session().active, "A sessão acabou.")
	assert_eq([_game.held(ORE), _game.held(METAL)], [HELD, 0], "Nenhum bem se moveu.")
	assert_eq([_game.ledger_total("destroyed", ORE, "forged"), _game.ledger_total("created", METAL, "produced")], [0, 0], "O razão não registrou nada.")
	assert_eq(_game.skill(), _game.expected_skill(0), "Nenhum uso de `forging`.")
	assert_eq(_game.finish().result.code, EconomyCodes.NO_ACTIVITY, "Cancelada: nada a concluir.")
	assert_eq(_game.broken(), [] as Array[String])
