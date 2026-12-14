extends GutTest
## LW-148c C5-T4 (docs/modules/economy.md, 18.12; docs/modules/app.md, A7): a VENDA de equipamento pela ponte no JOGO REAL do app (`SaleAppGame`: dados reais, população de NPCs, o `GameModules.register` ligando a porta; só `--headless`, sem janela), com o F5 e o F9 do MESMO serviço do jogo (`DevQuickSave`).
## (a) Vender conserva o dinheiro (o mercado perde exatamente o que o jogador ganha), tira a peça e publica UM `ItemSold`; o F9 do save de ANTES devolve a peça E o dinheiro (o mesmo jogador) e a venda funciona de novo (a porta volta ligada depois do carregar). (b) O ponto DEPOIS: o save feito depois da venda mantém a peça fora e o dinheiro, e um jogo reaberto do zero a partir dele vende de novo. (c) Peça equipada e mercado sem fundos são recusados sem mudar nada, e a repetição da venda também.
## (d) A FALHA DE INTEGRIDADE DA VENDA (a retirada recusada E o estorno falhando): `ECON_INTEGRITY_FAULT`, a venda E a fabricação ficam bloqueadas, o `validate()` ACUSA, o F5 é RECUSADO com a frase fixa `ui.save.blocked_integrity` SEM arquivo novo (o principal igual byte a byte) e o F9 do último save bom restaura o mundo íntegro. (e) Uma falha de integridade da FABRICAÇÃO também bloqueia a venda.

## Mais recusas do que backups (`SaveStore.DEFAULT_BACKUP_COUNT` = 3): nenhuma pode empurrar o save bom para fora da rotação.
const REFUSALS_BEYOND_BACKUPS: int = 5
const SOME_FUNDS: int = 10
const PORT_CALLS_SALE: Array[String] = ["can_take", "take"]

var _game: SaleAppGame


func before_each() -> void:
	_game = SaleAppGame.mount("lw148ct4_sale")
	_game.open_player()
	assert_eq(_game.problems, [] as Array[String], "O jogo real montou e o jogador abriu a conta pela ponte.")
	assert_true(_game.go_market().ok, "O jogador vai para junto do mercado.")


func after_each() -> void:
	_game.release()


func test_selling_conserves_the_money_removes_the_piece_and_the_f9_of_the_earlier_save_brings_both_back() -> void:
	var sword: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_game.settle()
	var before: Dictionary = _game.snapshot()
	assert_true(_game.f5().ok, "O save de ANTES da venda.")
	var money_before: int = _game.economy().peek_conservation().sum
	var heard: Array[SimEvent] = _game.listen_sold()
	var sold: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword)
	assert_true(sold.result.ok, sold.result.message)
	assert_eq([sold.item_id, sold.item_value, sold.paid, sold.text_key], [sword, SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE, "sale.sold"], "Bem-feito: 200 por 100.")
	assert_eq([_game.funds() - int(before["funds"]), int(before["market_funds"]) - _game.market_funds()], [SaleAppGame.PAID_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "CONSERVAÇÃO: o mercado perdeu exatamente o que o jogador ganhou.")
	assert_eq(_game.economy().peek_conservation().sum, money_before, "Nenhuma moeda nasceu nem sumiu.")
	assert_false(_game.item_ids().has(sword), "A peça SUMIU do jogador.")
	_game.wait(1)
	assert_eq(heard.size(), 1, "O `character` publicou UM `ItemSold`.")
	var event: ItemSold = heard[0] as ItemSold
	assert_eq([event.item_id, event.seller_id, event.market_id], [sword, _game.player, _game.market_id()], "Com a peça, o vendedor e o mercado.")
	assert_eq(_game.broken(), [] as Array[String], "O mundo segue íntegro depois da venda.")
	assert_true(_game.f9().ok, "O F9 do save de antes.")
	assert_eq(_game.snapshot(), before, "A peça E o dinheiro voltaram, e o jogador é o mesmo (a mesma posição, o mesmo relógio).")
	assert_true(_game.item_ids().has(sword), "A peça está de volta.")
	assert_eq(_game.broken(), [] as Array[String])
	var again: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword)
	assert_true(again.result.ok, "Depois do carregar a porta VOLTA LIGADA e a venda funciona: %s" % again.result.message)
	assert_eq([again.item_value, again.paid], [SaleAppGame.VALUE_WELL_MADE, SaleAppGame.PAID_WELL_MADE], "Com os mesmos números.")
	var repeated: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword)
	var funds_after: int = _game.funds()
	assert_eq([repeated.result.ok, repeated.result.code, repeated.paid, repeated.item_value], [false, CharacterModule.CODE_ITEM_UNKNOWN, 0, 0], "Repetir a venda da peça que já saiu é recusado, sem pagar nada.")
	assert_eq(_game.funds(), funds_after, "E o saldo não mexeu.")


func test_a_save_made_after_the_sale_keeps_the_piece_out_and_the_money_even_in_a_game_reopened_from_scratch() -> void:
	var sword: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	var armor: int = _game.add_piece(SaleAppGame.ARMOR, SaleAppGame.QUALITY_COMMON)
	assert_true(_game.sell(sword).result.ok)
	_game.settle()
	var after: Dictionary = _game.snapshot()
	assert_true(_game.f5().ok, "O save DEPOIS da venda.")
	assert_true(_game.sell(armor).result.ok, "Uma segunda venda, depois do save.")
	_game.settle()
	assert_true(_game.f9().ok)
	assert_eq(_game.snapshot(), after, "O F9 volta ao ponto depois da primeira venda: a segunda foi desfeita.")
	assert_true(_game.item_ids().has(armor), "A armadura voltou.")
	assert_false(_game.item_ids().has(sword), "E a espada continua vendida.")
	var reopened: Result = _game.reopen()
	assert_true(reopened.ok, "Um jogo NOVO (outro processo, do zero) carrega o mesmo save: %s" % reopened.message)
	assert_eq(_game.snapshot(), after, "O mesmo jogador, a mesma peça fora, o mesmo dinheiro.")
	var sold: BridgePlayerSalesReplies.SellItemReply = _game.sell(armor)
	assert_true(sold.result.ok, "O jogo reaberto vende pela porta que o `register` ligou: %s" % sold.result.message)
	assert_eq(_game.broken(), [] as Array[String])


func test_an_equipped_piece_and_a_market_without_funds_are_refused_changing_nothing() -> void:
	var worn: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	assert_true(_game.equip(worn).ok)
	var armor: int = _game.add_piece(SaleAppGame.ARMOR, SaleAppGame.QUALITY_COMMON)
	_game.settle()
	var before: Dictionary = _game.snapshot()
	var equipped: BridgePlayerSalesReplies.SellItemReply = _game.sell(worn)
	assert_eq([equipped.result.code, equipped.text_key, equipped.paid], [CharacterModule.CODE_ITEM_IN_USE, "sale.in_use", 0], "A peça EQUIPADA é recusada (pelo `character`), com a chave dela.")
	assert_eq(_game.snapshot(), before, "Nada mudou.")
	var listed: BridgePlayerSalesReplies.SaleOffersReply = _game.offers()
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in listed.offers:
		if entry.item_id == worn:
			assert_eq([entry.sellable, entry.refusal_code, entry.equipped_slot], [false, CharacterModule.CODE_ITEM_IN_USE, "weapon"], "A tela vê a mesma recusa na linha da espada.")
	_game.set_market_funds(SOME_FUNDS)
	_game.settle()
	var poor: Dictionary = _game.snapshot()
	var broke: BridgePlayerSalesReplies.SellItemReply = _game.sell(armor)
	assert_eq([broke.result.code, broke.text_key, broke.paid], [EconomyCodes.MARKET_NO_FUNDS, "sale.market_no_funds", 0], "O mercado sem fundos recusa, com a chave dele.")
	assert_eq(_game.snapshot(), poor, "Nada mudou: nem a peça, nem os dois saldos.")
	_game.set_market_funds(int(before["market_funds"]))
	var sold: BridgePlayerSalesReplies.SellItemReply = _game.sell(armor)
	assert_true(sold.result.ok, "Com os fundos de volta a venda passa: %s" % sold.result.message)
	assert_eq(_game.broken(), [] as Array[String])


func test_the_sale_double_failure_blocks_sale_and_craft_refuses_the_f5_without_a_new_file_and_the_f9_brings_the_good_world_back() -> void:
	var sword: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	var spare: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_WELL_MADE)
	_game.settle()
	var good: Dictionary = _game.snapshot()
	assert_true(_game.f5().ok, "O último save BOM.")
	var good_bytes: PackedByteArray = _game.main_file_bytes()
	var good_files: PackedStringArray = _game.saved_files()
	var adapter: SaleAppGame.FlakyAdapter = _game.flaky_adapter()
	adapter.fail_take = true
	var ledger: SaleRig.RefusingLedger = _game.arm_ledger()
	ledger.modes = {2: SaleRig.MODE_FAIL}
	var failed: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword)
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq([failed.result.code, failed.text_key, failed.paid], [EconomyCodes.INTEGRITY_FAULT, "sale.integrity", 0], "A retirada recusada E o estorno falhando: `ECON_INTEGRITY_FAULT`, com a chave PRÓPRIA da falha de integridade (C5-T5; antes caía na chave de reserva).")
	assert_eq(adapter.calls, PORT_CALLS_SALE, "A porta foi chamada na ordem do contrato: confere e tira (que falhou).")
	assert_eq(ledger.transfers.size(), 2, "O pagamento e o estorno (que falhou).")
	assert_eq([_game.funds() - int(good["funds"]), _game.item_ids().has(sword)], [SaleAppGame.PAID_COMMON, true], "É a própria falha: o dinheiro foi pago e a peça ficou com o jogador.")
	var blocked: BridgePlayerSalesReplies.SellItemReply = _game.sell(spare)
	assert_eq(blocked.result.code, EconomyCodes.INTEGRITY_FAULT, "A VENDA fica bloqueada: a seguinte também recusa.")
	assert_eq(adapter.calls, PORT_CALLS_SALE, "E a economia recusa na entrada: a porta nem foi chamada de novo.")
	for entry: BridgePlayerSalesReplies.SaleOfferEntry in _game.offers().offers:
		assert_eq([entry.sellable, entry.refusal_code], [false, EconomyCodes.INTEGRITY_FAULT], "A tela vê a trava em toda linha (linha %d)." % entry.item_id)
	assert_true(_game.go_workshop().ok)
	var craft: BridgePlayerCraftingReplies.StartCraftReply = _game.bridge().request_start_craft(_game.player, SaleAppGame.RECIPE)
	assert_eq(craft.result.code, EconomyCodes.INTEGRITY_FAULT, "A FABRICAÇÃO também fica bloqueada (a falha de integridade é uma só).")
	assert_false(_game.bridge().peek_craft(_game.player).active, "E nenhuma sessão abre.")
	var accused: Array[String] = _game.broken()
	assert_false(accused.is_empty(), "O `world.validate()` ACUSA a falha.")
	assert_true(" ".join(accused).contains("integrity"), "E diz que é a de integridade: %s" % [accused])
	for _attempt: int in REFUSALS_BEYOND_BACKUPS:
		assert_true(_game.press(InputActions.QUICK_SAVE), "A tecla é consumida mesmo recusada.")
		assert_push_error("falha de integridade")
		assert_eq(_game.notice(), {"key": DevQuickSave.KEY_BLOCKED_INTEGRITY, "values": {}}, "O aviso é a FRASE FIXA (`ui.save.blocked_integrity`), sem detalhe técnico.")
	var direct: Result = _game.f5()
	assert_push_error("falha de integridade")
	assert_eq(direct.code, DevQuickSave.CODE_BLOCKED_INTEGRITY, "Pelo serviço direto o F5 também é recusado, com o código da trava.")
	assert_eq(_game.saved_files(), good_files, "NENHUM arquivo novo foi escrito: nem .tmp, nem backup girado.")
	assert_eq(_game.main_file_bytes(), good_bytes, "O último save bom continua o principal, byte a byte.")
	assert_false(FileAccess.file_exists(_game.store().backup_path(DevQuickSave.DEV_SLOT, 1)), "O save bom NÃO virou .bak1.")
	assert_true(_game.press(InputActions.QUICK_LOAD), "O F9 é aceito.")
	assert_eq(_game.notice(), {"key": DevQuickSave.KEY_LOADED, "values": {}}, "O último save bom carregou.")
	assert_eq(_game.broken(), [] as Array[String], "A falha SUMIU: o mundo carregado é íntegro.")
	assert_eq(_game.snapshot(), good, "O jogador é o mesmo e tem o que tinha antes: as duas peças, o dinheiro de antes.")
	var back: BridgePlayerSalesReplies.SellItemReply = _game.sell(sword)
	assert_true(back.result.ok, "A VENDA volta (pela porta que o `register` ligou de novo): %s" % back.result.message)
	assert_eq([back.item_value, back.paid, _game.funds() - int(good["funds"])], [SaleAppGame.VALUE_COMMON, SaleAppGame.PAID_COMMON, SaleAppGame.PAID_COMMON], "Pagou UMA vez.")
	assert_true(_game.give_metal().ok)
	assert_true(_game.go_workshop().ok)
	var crafting: BridgePlayerCraftingReplies.StartCraftReply = _game.bridge().request_start_craft(_game.player, SaleAppGame.RECIPE)
	assert_true(crafting.result.ok, "E a FABRICAÇÃO volta: %s" % crafting.result.message)
	assert_eq(_game.broken(), [] as Array[String])


func test_a_craft_integrity_failure_also_blocks_the_sale_and_the_f9_of_the_good_save_brings_it_back() -> void:
	assert_true(_game.give_metal().ok)
	assert_true(_game.go_workshop().ok)
	var started: BridgePlayerCraftingReplies.StartCraftReply = _game.craft_until_the_end()
	assert_true(started.result.ok, started.result.message)
	_game.settle()
	var good: Dictionary = _game.snapshot()
	assert_true(_game.f5().ok, "O último save BOM: a sessão no minuto do fim, antes de concluir.")
	var good_bytes: PackedByteArray = _game.main_file_bytes()
	var good_files: PackedStringArray = _game.saved_files()
	var port: CraftGame.FlakyPort = _game.flaky_port()
	port.fail_undo = true
	var store: CraftRig.RefusingStore = _game.arm_store()
	store.refuse = true
	var finished: BridgePlayerCraftingReplies.FinishCraftReply = _game.bridge().request_finish_craft(_game.player)
	assert_push_error("FALHA DE INTEGRIDADE")
	assert_eq(finished.result.code, EconomyCodes.INTEGRITY_FAULT, "A dupla falha da CONCLUSÃO da fabricação.")
	var piece: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	assert_true(_game.go_market().ok)
	var adapter: SaleAppGame.FlakyAdapter = _game.flaky_adapter()
	var funds_before: int = _game.funds()
	var blocked: BridgePlayerSalesReplies.SellItemReply = _game.sell(piece)
	assert_eq([blocked.result.code, blocked.paid], [EconomyCodes.INTEGRITY_FAULT, 0], "A falha da FABRICAÇÃO também bloqueia a VENDA.")
	assert_eq([adapter.calls, _game.funds()], [[] as Array[String], funds_before], "A porta nem foi chamada e o dinheiro não mexeu.")
	assert_false(_game.broken().is_empty(), "O `validate()` acusa.")
	assert_true(_game.press(InputActions.QUICK_SAVE))
	assert_push_error("falha de integridade")
	assert_eq(_game.notice(), {"key": DevQuickSave.KEY_BLOCKED_INTEGRITY, "values": {}}, "O F5 é recusado com a frase fixa.")
	assert_eq([_game.saved_files(), _game.main_file_bytes()], [good_files, good_bytes], "Sem arquivo novo e o principal intacto.")
	assert_true(_game.press(InputActions.QUICK_LOAD))
	assert_eq(_game.broken(), [] as Array[String], "O F9 restaura um mundo íntegro.")
	assert_eq(_game.snapshot(), good)
	var spare: int = _game.add_piece(SaleAppGame.SWORD, SaleAppGame.QUALITY_COMMON)
	assert_true(_game.go_market().ok)
	var back: BridgePlayerSalesReplies.SellItemReply = _game.sell(spare)
	assert_true(back.result.ok, "A venda volta: %s" % back.result.message)
