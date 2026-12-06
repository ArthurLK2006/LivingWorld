class_name BridgePlayerCombat
extends RefCounted
## O repasse das INTENÇÕES de combate do JOGADOR na ponte (LW-151, tarefa C-3a; contrato do `combat`, seções 3 e 4). O `SimBridge` só delega para cá, depois de conferir que há jogo e módulo `combat`. Sem estado e sem regra de jogo: quem decide é o `CombatModule` (distância, ângulo, zona, estamina, equipamento e a ordem das recusas), que lê a posição GUARDADA no `character`;
## a ponte nunca recebe nem repassa dano, distância ou zona, e nunca fala com a apresentação. Cada intenção devolve só o `Result` do módulo, SEM tradução (o código da recusa é o do `combat`, `COMBAT_*`, ou o do `character`, para ator desconhecido); recusa não muda nada.
## O `AttackResult` do golpe (dano, vida do alvo) não passa por aqui: a leitura do combate para a tela é a C-3b.


## Seleciona o alvo de treino `target_def_id` (R1: selecionar não ataca; trocar de alvo desliga o ataque automático).
static func select_target(combat: CombatModule, actor_id: int, target_def_id: String) -> Result:
	return combat.request_select_target(actor_id, target_def_id)


## Solta o alvo (clique no vazio ou Esc, R3): o golpe já iniciado segue.
static func clear_target(combat: CombatModule, actor_id: int) -> Result:
	return combat.request_clear_target(actor_id)


## Liga ou desliga o ataque automático (ligar exige o alvo selecionado e de pé).
static func set_auto_attack(combat: CombatModule, actor_id: int, is_on: bool) -> Result:
	return combat.request_set_auto_attack(actor_id, is_on)


## Pede a habilidade `skill_id` no alvo selecionado; o golpe cai quando o encontro anda (o anfitrião).
static func use_skill(combat: CombatModule, actor_id: int, skill_id: String) -> Result:
	return combat.request_use_skill_in_combat(actor_id, skill_id).result


## Pede a ação especial da arma equipada (a simulação escolhe o golpe); arma sem especial recusa sem gastar.
static func use_special(combat: CombatModule, actor_id: int) -> Result:
	return combat.request_use_special(actor_id).result
