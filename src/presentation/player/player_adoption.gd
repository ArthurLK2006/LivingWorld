class_name PlayerAdoption
extends RefCounted
## A decisão do corpo do jogador ao nascer (LW-176b): ADOTAR o ator que o save trouxe ou CRIAR um novo, como num jogo novo. É uma função PURA (sem cena, sem ponte, sem escrever nada): recebe as duas respostas já lidas da ponte
## (`peek_saved_player` e a altura do terreno na posição guardada) e devolve o que o corpo deve fazer. Jogo novo, ambiguidade ou ponte sem o módulo do personagem: criar (como hoje). Adotar: o ator salvo, no X e Z guardados e na altura do terreno
## (como o nascimento faz). Posição guardada que o terreno não aceita (fora do mapa, não finita) ou resposta incoerente: criar e deixar um `problem` para o corpo avisar com `push_error`; nunca derruba o jogo.

## Quem decide. `adopt` verdadeiro: usar `actor_id` e pôr o corpo em `ground_point` (pés sobre o terreno); falso: pedir um personagem novo. `problem` vazio = nada a avisar.
class Decision:
	extends RefCounted

	var adopt: bool = false
	var actor_id: int = IdGenerator.NO_ID
	var ground_point: Vector3 = Vector3.ZERO
	var problem: String = ""


## `saved`: a resposta de `SimBridge.peek_saved_player`. `ground`: a altura do terreno em (x, z) da posição guardada (`SimBridge.peek_height`); só é lida quando há jogador salvo (pode ser nula antes disso).
static func decide(saved: BridgeReplies.SavedPlayerReply, ground: BridgeReplies.HeightReply) -> Decision:
	var decision: Decision = Decision.new()
	if not saved.result.ok:
		if saved.result.code == BridgeSavedPlayer.CODE_AMBIGUOUS_SAVED_PLAYER:
			decision.problem = "o save tem mais de um personagem e não dá para saber qual é o jogador (%s): %s Pode ser um slot antigo do F5 (da LW-176a, em que cada F9 criava um ator): basta um novo F5 feito a partir de um jogo novo. O jogador nasce como num jogo novo." % [saved.result.code, saved.result.message]
		return decision
	if saved.actor_id == IdGenerator.NO_ID:
		decision.problem = "o jogador salvo veio sem ID de ator; ele nasce como num jogo novo."
		return decision
	if not is_finite(saved.x_m) or not is_finite(saved.z_m):
		decision.problem = "a posição guardada do jogador %d não é finita (x=%s, z=%s); ele nasce como num jogo novo." % [saved.actor_id, str(saved.x_m), str(saved.z_m)]
		return decision
	if ground == null or not ground.result.ok or not is_finite(ground.height_m):
		decision.problem = "a posição guardada do jogador %d (x=%s, z=%s) está fora do terreno (%s); ele nasce como num jogo novo." % [saved.actor_id, str(saved.x_m), str(saved.z_m), _ground_problem(ground)]
		return decision
	decision.adopt = true
	decision.actor_id = saved.actor_id
	decision.ground_point = Vector3(saved.x_m, ground.height_m, saved.z_m)
	return decision


static func _ground_problem(ground: BridgeReplies.HeightReply) -> String:
	if ground == null:
		return "a altura do terreno não foi consultada"
	if not ground.result.ok:
		return "%s: %s" % [ground.result.code, ground.result.message]
	return "altura %s não finita" % str(ground.height_m)
