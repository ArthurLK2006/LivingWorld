class_name CombatController
extends Node
## LW-151 C-4: o CONTROLADOR do combate do jogador (P39/P40). A cada quadro lê o combate UMA vez pela ponte (`peek_combat_hud`), guarda a leitura (`last_reply`) e a entrega ao boneco (`TrainingDummyView.apply`); a entrada vira chamada à ponte pelas `CombatInputRules`. Só apresentação: nenhuma regra de jogo (dano, alcance, estamina) mora aqui, a recusa do módulo só vira o sinal `refused` (a C-5 mostra o texto).
## Entrada em `_unhandled_input` (a interface consome primeiro): clique ESQUERDO (ação `combat_select`) no boneco; teclas 1 a 4 (`combat_skill_1..4`) = habilidades regulares; Esc (`ui_cancel`) solta o alvo, e só consome o Esc se havia alvo. O botão DIREITO é só da câmera: nunca é tratado aqui (e o clique esquerdo com a órbita apertada é ignorado). A especial não tem tecla (`use_special` fica pronto).

## O motivo da recusa que a própria tela dá (alvo mais longe que a distância de soltura): nem chega à ponte.
const CODE_TOO_FAR: String = "COMBAT_TOO_FAR"
## A ação padrão do Godot que cancela (Esc).
const ACTION_CANCEL: StringName = &"ui_cancel"
## As ações das habilidades regulares: a tecla i é o espaço i.
const SKILL_ACTIONS: Array[StringName] = [InputActions.COMBAT_SKILL_1, InputActions.COMBAT_SKILL_2, InputActions.COMBAT_SKILL_3, InputActions.COMBAT_SKILL_4]

## Sai quando uma intenção volta recusada (`code` do `Result` da ponte, ou `COMBAT_TOO_FAR`).
signal refused(code: String)

var _bridge: SimBridge
var _actor_id: int = IdGenerator.NO_ID
var _player: Node3D
var _dummies: TrainingDummyView
var _last: BridgePlayerCombatReplies.CombatHudReply
var _is_blocked: bool = false
var _has_warned: bool = false


## Só lê quando já foi ligado: um `setup` feito ANTES de entrar na árvore não é desligado aqui.
func _ready() -> void:
	set_process(_bridge != null)


## Liga o controlador à ponte, ao jogador (`actor_id` e `player`, de onde vem a distância) e aos bonecos; qualquer um nulo: push_error e false.
func setup(bridge: SimBridge, actor_id: int, player: Node3D, dummies: TrainingDummyView) -> bool:
	if bridge == null or player == null or dummies == null:
		push_error("CombatController.setup: ponte, jogador ou bonecos nulos; esperado os três.")
		return false
	_bridge = bridge
	_actor_id = actor_id
	_player = player
	_dummies = dummies
	set_process(true)
	return true


## Bloqueado (uma tela aberta), toda a ENTRADA é ignorada; a leitura e o boneco seguem o jogo.
func set_blocked(is_blocked: bool) -> void:
	_is_blocked = is_blocked


## A última leitura do combate (nula antes da primeira): a C-5 a usa para o HUD.
func last_reply() -> BridgePlayerCombatReplies.CombatHudReply:
	return _last


func _process(_delta: float) -> void:
	refresh()


## Lê o combate UMA vez e a entrega ao boneco; leitura que falha: nada é feito e avisa UMA vez.
func refresh() -> void:
	_last = _bridge.peek_combat_hud(_actor_id)
	if _last.result.ok:
		_dummies.apply(_last)
	elif not _has_warned:
		_has_warned = true
		push_warning("CombatController: leitura do combate indisponível (%s): %s" % [_last.result.code, _last.result.message])


func _unhandled_input(event: InputEvent) -> void:
	if handle_event(event):
		get_viewport().set_input_as_handled()


## Trata a entrada e diz se CONSUMIU o evento (só o Esc que soltou um alvo).
func handle_event(event: InputEvent) -> bool:
	if _is_blocked or _last == null or not _last.result.ok:
		return false
	if event.is_action_pressed(InputActions.COMBAT_SELECT):
		_click(event as InputEventMouseButton)
		return false
	for index: int in SKILL_ACTIONS.size():
		if event.is_action_pressed(SKILL_ACTIONS[index]):
			_use_skill(CombatInputRules.skill_for_slot(_last, index + 1))
			return false
	if event.is_action_pressed(ACTION_CANCEL):
		var decision: CombatInputRules.Decision = CombatInputRules.for_escape(_last)
		_run(decision)
		return decision.kind == CombatInputRules.Kind.CLEAR
	return false


## A ação especial da arma (a simulação escolhe o golpe). SEM tecla: fica pronta para a tela que a ligar.
func use_special() -> void:
	if not _is_blocked:
		_report(_bridge.request_use_special(_actor_id))


## Clique esquerdo: o raio da câmera ativa acha o boneco; sem a câmera, ou com a órbita (botão direito) apertada, nada.
func _click(click: InputEventMouseButton) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if click == null or camera == null or Input.is_action_pressed(InputActions.CAMERA_ORBIT):
		return
	var picked: String = _dummies.pick(camera.project_ray_origin(click.position), camera.project_ray_normal(click.position))
	_run(CombatInputRules.for_click(_last, picked, _distance_m(picked)))


## Distância HORIZONTAL do jogador ao boneco `def_id` (a posição dele vem da leitura); desconhecido: 0.
func _distance_m(def_id: String) -> float:
	for target: BridgePlayerCombatReplies.HudTarget in _last.targets:
		if target.def_id == def_id:
			return Vector2(_player.global_position.x - target.x_m, _player.global_position.z - target.z_m).length()
	return 0.0


func _use_skill(skill_id: String) -> void:
	if not skill_id.is_empty():
		_report(_bridge.request_use_skill_in_combat(_actor_id, skill_id))


func _run(decision: CombatInputRules.Decision) -> void:
	match decision.kind:
		CombatInputRules.Kind.SELECT:
			_report(_bridge.request_select_target(_actor_id, decision.target_def_id))
		CombatInputRules.Kind.CLEAR:
			_report(_bridge.request_clear_target(_actor_id))
		CombatInputRules.Kind.TOGGLE_AUTO:
			_report(_bridge.request_set_auto_attack(_actor_id, decision.auto_attack_on))
		CombatInputRules.Kind.TOO_FAR:
			refused.emit(CODE_TOO_FAR)


func _report(result: Result) -> void:
	if not result.ok:
		refused.emit(result.code)
