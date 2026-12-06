class_name BridgePlayerCombat
extends RefCounted
## O repasse das INTENÇÕES de combate do JOGADOR na ponte (LW-151, tarefa C-3a; contrato do `combat`, seções 3 e 4). O `SimBridge` só delega para cá, com o host: cada intenção confere antes que há jogo e módulo `combat` (`gap`) e repassa ao módulo. Sem estado e sem regra de jogo: quem decide é o `CombatModule` (distância, ângulo, zona, estamina, equipamento e a ordem das recusas), que lê a posição GUARDADA no `character`;
## a ponte nunca recebe nem repassa dano, distância ou zona, e nunca fala com a apresentação. Cada intenção devolve só o `Result` do módulo, SEM tradução (o código da recusa é o do `combat`, `COMBAT_*`, ou o do `character`, para ator desconhecido); a recusa não gasta nada (nem estamina, nem golpe).
## O `AttackResult` do golpe (dano, vida do alvo) não passa por aqui: a leitura do combate para a tela é a C-3b.


## O que FALTA para qualquer intenção: sem jogo (`BRIDGE_NO_GAME`) ou sem o módulo `combat` (`BRIDGE_NO_COMBAT`: jogo sem terreno ou sem os catálogos do personagem); sucesso se está tudo. `caller` é o nome da chamada da ponte, para a mensagem. O host é conferido a cada chamada (um `load_game` troca os módulos).
static func gap(host: SimulationHostNode, caller: String) -> Result:
	if host == null or host.runner == null:
		return Result.failure(SimBridge.CODE_NO_GAME, SimBridge.MSG_NO_GAME % caller)
	if host.combat == null:
		return Result.failure(SimBridge.CODE_NO_COMBAT, "SimBridge.%s: o jogo atual não tem o módulo do combate; esperado um jogo iniciado com terreno e com os catálogos do personagem (SimulationHost.start_new_game(seed, terreno, ..., character_setup))." % caller)
	return Result.success()


## Seleciona o alvo de treino `target_def_id` (R1: selecionar não ataca; trocar de alvo desliga o ataque automático).
static func select_target(host: SimulationHostNode, actor_id: int, target_def_id: String) -> Result:
	var missing: Result = gap(host, "request_select_target")
	return host.combat.request_select_target(actor_id, target_def_id) if missing.ok else missing


## Solta o alvo (clique no vazio ou Esc, R3): o golpe já iniciado segue.
static func clear_target(host: SimulationHostNode, actor_id: int) -> Result:
	var missing: Result = gap(host, "request_clear_target")
	return host.combat.request_clear_target(actor_id) if missing.ok else missing


## Liga ou desliga o ataque automático (ligar exige o alvo selecionado e de pé).
static func set_auto_attack(host: SimulationHostNode, actor_id: int, is_on: bool) -> Result:
	var missing: Result = gap(host, "request_set_auto_attack")
	return host.combat.request_set_auto_attack(actor_id, is_on) if missing.ok else missing


## Pede a habilidade `skill_id` no alvo selecionado; o golpe cai quando o encontro anda (o anfitrião). Devolve só o `Result` do pedido.
static func use_skill(host: SimulationHostNode, actor_id: int, skill_id: String) -> Result:
	var missing: Result = gap(host, "request_use_skill_in_combat")
	return host.combat.request_use_skill_in_combat(actor_id, skill_id).result if missing.ok else missing


## Pede a ação especial da arma equipada (a simulação escolhe o golpe); arma sem especial recusa sem gastar.
static func use_special(host: SimulationHostNode, actor_id: int) -> Result:
	var missing: Result = gap(host, "request_use_special")
	return host.combat.request_use_special(actor_id).result if missing.ok else missing
