class_name CombatInputRules
extends RefCounted
## LW-151 C-4: as REGRAS DE ENTRADA do combate do jogador (P39/P40), PURAS (sem nó e sem ponte): dada a leitura do HUD (`peek_combat_hud`), o que o clique esquerdo, o Esc e as teclas 1 a 4 pedem. O `CombatController` só traduz a decisão em chamada à ponte; alcance, estamina e queda do alvo são regras do módulo `combat`, nunca daqui.
## Clique: sem boneco de pé sob o cursor SOLTA o alvo (se há um); o boneco já selecionado liga/desliga o ataque automático; outro boneco de pé é SELECIONADO (selecionar não ataca), salvo mais longe que a distância de soltura do módulo (a tela nem chama a ponte).

enum Kind { NONE, SELECT, CLEAR, TOGGLE_AUTO, TOO_FAR }


## O que a entrada pede. `target_def_id`: o boneco da decisão (vazio em NONE e CLEAR); `auto_attack_on`: o NOVO valor do ataque automático (só vale em TOGGLE_AUTO).
class Decision:
	extends RefCounted

	var kind: Kind
	var target_def_id: String
	var auto_attack_on: bool

	func _init(decided: Kind, def_id: String = "", auto_on: bool = false) -> void:
		kind = decided
		target_def_id = def_id
		auto_attack_on = auto_on


## Clique esquerdo. `picked_def_id`: o boneco sob o cursor ("" = nenhum); `player_distance_m`: a distância HORIZONTAL do jogador a ele.
static func for_click(reply: BridgePlayerCombatReplies.CombatHudReply, picked_def_id: String, player_distance_m: float) -> Decision:
	if not _is_standing(reply, picked_def_id):
		return _clear_if_targeting(reply)
	if reply.has_target and reply.target_def_id == picked_def_id:
		return Decision.new(Kind.TOGGLE_AUTO, picked_def_id, not reply.auto_attack_on)
	if player_distance_m > reply.disengage_distance_m:
		return Decision.new(Kind.TOO_FAR, picked_def_id)
	return Decision.new(Kind.SELECT, picked_def_id)


## Esc: solta o alvo, se há um (o controlador CONSOME o evento só nesse caso); sem alvo, nada (o Esc segue para quem o usa).
static func for_escape(reply: BridgePlayerCombatReplies.CombatHudReply) -> Decision:
	return _clear_if_targeting(reply)


## A habilidade regular da tecla `slot` (1 a 4): o `skill_id`, ou "" se o espaço não tem habilidade (a tecla é ignorada). A especial não tem tecla.
static func skill_for_slot(reply: BridgePlayerCombatReplies.CombatHudReply, slot: int) -> String:
	if slot < 1 or slot > reply.skills.size():
		return ""
	return reply.skills[slot - 1].skill_id


static func _clear_if_targeting(reply: BridgePlayerCombatReplies.CombatHudReply) -> Decision:
	return Decision.new(Kind.CLEAR if reply.has_target else Kind.NONE)


## Boneco de treino listado na leitura e de pé; "" ou desconhecido não é boneco.
static func _is_standing(reply: BridgePlayerCombatReplies.CombatHudReply, def_id: String) -> bool:
	for target: BridgePlayerCombatReplies.HudTarget in reply.targets:
		if target.def_id == def_id:
			return target.alive
	return false
