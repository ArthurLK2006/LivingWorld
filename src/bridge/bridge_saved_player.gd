class_name BridgeSavedPlayer
extends RefCounted
## A leitura do JOGADOR QUE O SAVE TROUXE (LW-176b; contrato em docs/modules/bridge.md). O `SimBridge` só delega para cá, porque ele já passa de 300 linhas. Sem estado, sem regra de jogo e SÓ LEITURA: nada é escrito
## e o formato do save não ganha campo nenhum. O jogador é o ÚNICO personagem guardado no `character` (os NPCs vivem no `npc`, não são personagens dele, e hoje só o corpo do jogador pede nascimento). Assim o F9
## (LW-176a) devolve o MESMO ator, com a posição, a mochila, a proficiência, a conta e a coleta que o save guardou, em vez de a apresentação criar um ator novo e deixar o salvo órfão.
## Mais de um candidato (save antigo, de antes da correção, com atores órfãos) NÃO é adivinhado: a falha diz que é ambíguo e quem pergunta decide (o corpo avisa e nasce como num jogo novo).

## Nenhum personagem guardado: é um jogo novo (o caso normal; não é um erro do jogo).
const CODE_NO_SAVED_PLAYER: String = "BRIDGE_NO_SAVED_PLAYER"
## Mais de um personagem guardado: não há como saber qual deles é o jogador sem inventar um campo no save.
const CODE_AMBIGUOUS_SAVED_PLAYER: String = "BRIDGE_AMBIGUOUS_SAVED_PLAYER"


## O jogador salvo (ID e posição X e Z, em metros) ou a falha que diz por que não há. Quem confere a ponte sem jogo ou sem `character` é o `SimBridge`, antes de chamar.
static func peek(character: CharacterModule) -> BridgeReplies.SavedPlayerReply:
	var ids: Array[int] = character.peek_actor_ids()
	if ids.is_empty():
		return BridgeReplies.SavedPlayerReply.new(Result.failure(CODE_NO_SAVED_PLAYER, "BridgeSavedPlayer.peek: nenhum personagem guardado; é um jogo novo, sem jogador salvo."), IdGenerator.NO_ID, 0.0, 0.0)
	if ids.size() > 1:
		return BridgeReplies.SavedPlayerReply.new(Result.failure(CODE_AMBIGUOUS_SAVED_PLAYER, "BridgeSavedPlayer.peek: %d personagens guardados (%s); esperado um só, o jogador. Não há como escolher sem um campo novo no save." % [ids.size(), str(ids)]), IdGenerator.NO_ID, 0.0, 0.0)
	var stored: CharacterQuery = character.peek_character(ids[0])
	if not stored.result.ok:
		return BridgeReplies.SavedPlayerReply.new(stored.result, IdGenerator.NO_ID, 0.0, 0.0)
	return BridgeReplies.SavedPlayerReply.new(Result.success(), ids[0], stored.position.x, stored.position.z)
