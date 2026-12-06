class_name BridgePlayerCombatReplies
extends RefCounted
## Tipos de resposta do COMBATE do JOGADOR na ponte (LW-151, tarefa C-3b, para o HUD da LW-153b; consultas em cópia do contrato do `combat`, seção 12). Como em `BridgePlayerGatheringReplies`, cada resposta traz um `Result` e CÓPIAS dos valores, só com campos simples, para a apresentação nunca citar tipo de `sim/`.
## Sem estado, sem regra de jogo e sem texto de interface: só chaves (`name_key`); dano, distância e zona nunca aparecem aqui.

## Os valores de `phase` (`CombatantState.Phase`), com nome para a apresentação não citar o tipo do `sim`.
const PHASE_IDLE: int = CombatantState.Phase.IDLE
const PHASE_PREPARING: int = CombatantState.Phase.PREPARING
const PHASE_RECOVERING: int = CombatantState.Phase.RECOVERING


## Uma habilidade regular da barra (`skills` de `CombatHudReply`): o custo e os tempos, nunca o dano.
class HudSkill:
	extends RefCounted

	var skill_id: String
	var name_key: String
	var stamina_cost: int
	var prepare_ms: int
	var recover_ms: int

	func _init(id_of_skill: String, key_of_name: String, cost: int, ms_to_prepare: int, ms_to_recover: int) -> void:
		skill_id = id_of_skill
		name_key = key_of_name
		stamina_cost = cost
		prepare_ms = ms_to_prepare
		recover_ms = ms_to_recover


## Um alvo de treino (`targets` de `CombatHudReply`): onde fica (metros), para onde olha (graus do yaw do Godot) e a vida de agora; `alive` falso = caído, e `respawn_at_ms` é o instante do relógio do encontro em que ele volta.
class HudTarget:
	extends RefCounted

	var def_id: String
	var x_m: float
	var z_m: float
	var facing_deg: int
	var hp: int
	var hp_max: int
	var alive: bool
	var respawn_at_ms: int

	func _init(id_of_def: String, east_m: float, south_m: float, facing: int, life: int, life_max: int, is_alive: bool, back_at_ms: int) -> void:
		def_id = id_of_def
		x_m = east_m
		z_m = south_m
		facing_deg = facing
		hp = life
		hp_max = life_max
		alive = is_alive
		respawn_at_ms = back_at_ms


## `peek_combat_hud`: o combate do ator para a tela, SÓ LEITURA e em cópia (sem `text_key`: é consulta, não comando). Só vale se `result.ok` (ator desconhecido: o código do `character`; os outros campos ficam nos valores iniciais e as listas vazias). `now_ms` e os `*_ms` são do relógio do encontro e só valem nesta resposta (o relógio volta a 0 quando o bloco do combate esvazia: a tela não guarda um `*_ms` entre leituras);
## `stamina` e `stamina_max` em pontos inteiros; `phase` é um dos `PHASE_*` e `strike_skill_id` o golpe em curso (vazio = livre); `special_skill_id` vazio = a arma não tem especial; os `target_*` valem com `has_target`; `disengage_distance_m` é a distância (metros) além da qual o encontro acaba, e a tela não oferece selecionar um alvo mais longe; `skills` são as habilidades regulares na ordem dos dados e `targets` todos os alvos de treino, por `def_id`.
class CombatHudReply:
	extends RefCounted

	var result: Result
	var now_ms: int = 0
	var weapon_id: String = ""
	var weapon_name_key: String = ""
	var special_skill_id: String = ""
	var stamina: int = 0
	var stamina_max: int = 0
	var phase: int = BridgePlayerCombatReplies.PHASE_IDLE
	var phase_ends_ms: int = 0
	var strike_skill_id: String = ""
	var auto_attack_on: bool = false
	var auto_next_ms: int = 0
	var has_target: bool = false
	var target_def_id: String = ""
	var target_hp: int = 0
	var target_hp_max: int = 0
	var target_alive: bool = false
	var target_respawn_at_ms: int = 0
	var disengage_distance_m: float = 0.0
	var skills: Array[HudSkill] = []
	var targets: Array[HudTarget] = []

	func _init(reply_result: Result) -> void:
		result = reply_result
