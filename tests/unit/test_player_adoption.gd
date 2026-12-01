extends GutTest
## LW-176b: a decisão do corpo do jogador ao nascer, `PlayerAdoption.decide`, função PURA (sem cena, sem ponte): adotar o ator que o save trouxe ou criar um novo. Cobre o save com jogador (adota, no X e Z guardados e na altura do
## terreno), o jogo novo e a ponte sem o módulo do personagem (criam, sem aviso), o save ambíguo (nunca adivinha: cria e avisa), a posição que o terreno recusa ou não finita, o jogador sem ID e a altura não consultada (criam e avisam).
## A leitura `peek_saved_player` da ponte sem jogo também falha com código, sem derrubar. O jogo real (F5, F9 e o corpo de verdade) fica em `tests/integration/test_player_f9_restore.gd`.

const SAVED_ID: int = 1042
const X_M: float = 120.5
const Z_M: float = 87.25
const HEIGHT_M: float = 3.5
const OUTSIDE_M: float = -50.0


func _saved() -> BridgeReplies.SavedPlayerReply:
	return BridgeReplies.SavedPlayerReply.new(Result.success(), SAVED_ID, X_M, Z_M)


func _saved_failure(code: String) -> BridgeReplies.SavedPlayerReply:
	return BridgeReplies.SavedPlayerReply.new(Result.failure(code, "motivo da falha"), IdGenerator.NO_ID, 0.0, 0.0)


func _ground() -> BridgeReplies.HeightReply:
	return BridgeReplies.HeightReply.new(Result.success(), HEIGHT_M)


func _assert_creates(decision: PlayerAdoption.Decision, has_problem: bool, message: String) -> void:
	assert_false(decision.adopt, message)
	assert_eq(decision.actor_id, IdGenerator.NO_ID, "Quem cria não leva o ID de ninguém: %s" % message)
	assert_eq(not decision.problem.is_empty(), has_problem, "%s (aviso: '%s')" % [message, decision.problem])


func test_a_saved_player_on_the_terrain_is_adopted_at_x_z_and_ground_height() -> void:
	var decision: PlayerAdoption.Decision = PlayerAdoption.decide(_saved(), _ground())
	assert_true(decision.adopt)
	assert_eq(decision.actor_id, SAVED_ID, "Adota o ator do save, não outro.")
	assert_eq(decision.ground_point, Vector3(X_M, HEIGHT_M, Z_M), "X e Z guardados, na altura do terreno.")
	assert_eq(decision.problem, "")


func test_a_new_game_creates_a_new_player_and_says_nothing() -> void:
	_assert_creates(PlayerAdoption.decide(_saved_failure(BridgeSavedPlayer.CODE_NO_SAVED_PLAYER), null), false, "Jogo novo: nascimento de sempre, sem aviso (a altura nem é consultada).")


func test_a_bridge_without_the_character_module_creates_and_says_nothing() -> void:
	_assert_creates(PlayerAdoption.decide(_saved_failure(SimBridge.CODE_NO_CHARACTER), null), false, "Sem o módulo do personagem o nascimento normal já avisa por conta própria.")
	_assert_creates(PlayerAdoption.decide(_saved_failure(SimBridge.CODE_NO_GAME), null), false, "Ponte sem jogo: o mesmo.")


func test_more_than_one_candidate_is_never_guessed_and_is_reported() -> void:
	var decision: PlayerAdoption.Decision = PlayerAdoption.decide(_saved_failure(BridgeSavedPlayer.CODE_AMBIGUOUS_SAVED_PLAYER), null)
	_assert_creates(decision, true, "Ambíguo: cria e avisa, não escolhe um.")
	assert_true(decision.problem.contains(BridgeSavedPlayer.CODE_AMBIGUOUS_SAVED_PLAYER), "O aviso traz o código.")


func test_a_saved_position_the_terrain_refuses_creates_and_reports_the_problem() -> void:
	var outside: BridgeReplies.HeightReply = BridgeReplies.HeightReply.new(Result.failure(CharacterModule.CODE_OUT_OF_BOUNDS, "fora do mapa"), 0.0)
	var decision: PlayerAdoption.Decision = PlayerAdoption.decide(BridgeReplies.SavedPlayerReply.new(Result.success(), SAVED_ID, OUTSIDE_M, OUTSIDE_M), outside)
	_assert_creates(decision, true, "Posição fora do mapa: nascimento normal e aviso.")
	assert_true(decision.problem.contains("fora do terreno"), "O aviso diz o que houve.")
	assert_true(decision.problem.contains(str(SAVED_ID)), "O aviso diz de quem é a posição.")


func test_an_unasked_or_non_finite_ground_creates_and_reports_the_problem() -> void:
	_assert_creates(PlayerAdoption.decide(_saved(), null), true, "Sem a resposta do terreno não dá para pôr o corpo no chão.")
	_assert_creates(PlayerAdoption.decide(_saved(), BridgeReplies.HeightReply.new(Result.success(), NAN)), true, "Altura não finita.")


func test_a_non_finite_saved_position_creates_and_reports_the_problem() -> void:
	for bad_value: float in [NAN, INF, -INF]:
		_assert_creates(PlayerAdoption.decide(BridgeReplies.SavedPlayerReply.new(Result.success(), SAVED_ID, bad_value, Z_M), _ground()), true, "X %s não é finito." % str(bad_value))
		_assert_creates(PlayerAdoption.decide(BridgeReplies.SavedPlayerReply.new(Result.success(), SAVED_ID, X_M, bad_value), _ground()), true, "Z %s não é finito." % str(bad_value))


func test_a_saved_player_without_an_id_creates_and_reports_the_problem() -> void:
	var nameless: BridgeReplies.SavedPlayerReply = BridgeReplies.SavedPlayerReply.new(Result.success(), IdGenerator.NO_ID, X_M, Z_M)
	_assert_creates(PlayerAdoption.decide(nameless, _ground()), true, "Resposta incoerente: jogador sem ID.")


func test_deciding_changes_nothing_in_its_inputs() -> void:
	var saved: BridgeReplies.SavedPlayerReply = _saved()
	var ground: BridgeReplies.HeightReply = _ground()
	PlayerAdoption.decide(saved, ground)
	assert_eq([saved.actor_id, saved.x_m, saved.z_m, ground.height_m], [SAVED_ID, X_M, Z_M, HEIGHT_M])


func test_a_bridge_without_a_game_has_no_saved_player_and_does_not_crash() -> void:
	var bare: SimBridge = SimBridge.new(null, null)
	var saved: BridgeReplies.SavedPlayerReply = bare.peek_saved_player()
	assert_false(saved.result.ok)
	assert_eq(saved.result.code, SimBridge.CODE_NO_GAME, "Sem host: falha de jogo ausente, com código.")
	assert_eq(saved.actor_id, IdGenerator.NO_ID)
