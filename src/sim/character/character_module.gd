class_name CharacterModule
extends SimModule
## Estado lógico mínimo do jogador (LW-035; contrato em docs/modules/character.md): identidade,
## posição e orientação de cada personagem, num Dictionary indexado por actor_id (o módulo não
## supõe um jogador só). O corpo físico é da apresentação; aqui fica só a posição lógica.
## O terreno entra pelo construtor e só é consultado: a regra de "dentro do mapa" é do world.
## LW-147b: aqui também mora o progresso das habilidades por uso (nível e pontos por ator). O catálogo
## delas (LW-147a) entra pelo construtor, opcional; quem chama `request_use_skill` são os adaptadores
## do `app` e o `combat` (DEC-246): o módulo não ouve eventos de outros módulos.

const CODE_NOT_READY: String = "CHARACTER_NOT_READY"
const CODE_UNKNOWN_ACTOR: String = "CHARACTER_UNKNOWN_ACTOR"
const CODE_OUT_OF_BOUNDS: String = "CHARACTER_OUT_OF_BOUNDS"
const CODE_INVALID_VALUE: String = "CHARACTER_INVALID_VALUE"
const CODE_INVALID_SAVE: String = "CHARACTER_INVALID_SAVE"
const CODE_NO_ID: String = "CHARACTER_NO_ID"
const CODE_DUPLICATE_ID: String = "CHARACTER_DUPLICATE_ID"
## Orientação de quem acaba de nascer, em radianos. [HIP]
const SPAWN_YAW: float = 0.0
const KEY_CHARACTERS: String = "characters"
const KEY_POSITION: String = "position"
const KEY_YAW: String = "yaw"
## A chave OPCIONAL do save de cada ator (só existe se ele já usou alguma habilidade) e os dois campos de cada habilidade.
const KEY_SKILLS: String = "skills"
const KEY_LEVEL: String = "level"
const KEY_POINTS: String = "points"
## Números da posição salva: um por eixo (x, y, z).
const POSITION_AXES: int = 3
## O maior inteiro que o decimal do JSON guarda sem perda (2^53 - 1).
const MAX_SAFE_INTEGER: int = 9007199254740991

var _terrain: TerrainData
var _ctx: SimContext
## Motivo de o terreno não servir (vazio = serve). Calculado uma vez em setup(), porque
## TerrainData.validate() varre a grade inteira e não pode rodar a cada comando.
var _terrain_problem: String = "setup() ainda não foi chamado"
## O catálogo das habilidades (por id) e o nível inicial dos dados. Sem catálogo, ou com carga inválida, os dois comandos de habilidade recusam com o motivo em `_skills_problem` (vazio = há catálogo).
var _skill_defs: Dictionary[String, SkillDef] = {}
var _starting_skill_level: int = 0
var _skills_problem: String = "o módulo não recebeu o catálogo de habilidades"
var _characters: Dictionary[int, CharacterState] = {}


## `skill_catalog` é opcional: sem ele o módulo é o de antes, sem habilidades (só o jogo montado pelo `app` com os dados o recebe).
func _init(terrain: TerrainData, skill_catalog: SkillDefsLoader.LoadResult = null) -> void:
	_terrain = terrain
	if skill_catalog == null:
		return
	if not skill_catalog.result.ok:
		_skills_problem = "catálogo de habilidades inválido (%s: %s)" % [skill_catalog.result.code, skill_catalog.result.message]
		return
	for def: SkillDef in skill_catalog.skills:
		_skill_defs[def.id] = def
	_starting_skill_level = skill_catalog.starting_level
	_skills_problem = ""


func setup(ctx: SimContext) -> void:
	_ctx = ctx
	if _terrain == null:
		_terrain_problem = "terreno ausente (nulo)"
		return
	var problems: Array[String] = _terrain.validate()
	_terrain_problem = "" if problems.is_empty() else "terreno inválido: %s" % problems[0]


## Cria um personagem novo (ID novo de ctx.ids) no ponto de nascimento do terreno.
func request_spawn() -> SpawnResult:
	var status: Result = _ready_status("request_spawn")
	if not status.ok:
		return SpawnResult.new(status, IdGenerator.NO_ID)
	var actor_id: int = _ctx.ids.next_id()
	if actor_id == IdGenerator.NO_ID:
		return SpawnResult.new(Result.failure(CODE_NO_ID, "CharacterModule.request_spawn: o contador de IDs esgotou; não há ID novo."), IdGenerator.NO_ID)
	if _characters.has(actor_id):
		return SpawnResult.new(Result.failure(CODE_DUPLICATE_ID, "CharacterModule.request_spawn: o ID novo %d já pertence a um personagem (save inconsistente); nada foi sobrescrito." % actor_id), IdGenerator.NO_ID)
	_characters[actor_id] = CharacterState.new(_terrain.peek_spawn_point(), SPAWN_YAW)
	return SpawnResult.new(Result.success(), actor_id)


## Informa a posição e a orientação atuais. Recusa valor não finito e posição fora do mapa; uma
## recusa não altera o estado. A altura Y só precisa ser finita (o personagem pode estar no ar).
func report_position(actor_id: int, pos: Vector3, yaw: float) -> Result:
	var status: Result = _ready_status("report_position")
	if not status.ok:
		return status
	if not _characters.has(actor_id):
		return _unknown_actor("report_position", actor_id)
	if not pos.is_finite() or not is_finite(yaw):
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.report_position: ator %d, valor não finito (posição %s, yaw %s); esperado números finitos." % [actor_id, str(pos), str(yaw)])
	var ground: TerrainData.HeightQuery = _terrain.peek_height(pos.x, pos.z)
	if not ground.result.ok:
		return Result.failure(CODE_OUT_OF_BOUNDS, "CharacterModule.report_position: ator %d, posição %s recusada pelo terreno (%s: %s)" % [actor_id, str(pos), ground.result.code, ground.result.message])
	var state: CharacterState = _characters[actor_id]
	state.position = pos
	state.yaw = yaw
	return Result.success()


## Registra UM uso da habilidade (LW-147b): soma o ganho (a `SkillRule`, números em dados) aos pontos do ator e sobe os níveis que eles pagarem. `difficulty` usa a escala do nível (0 ou mais; acima do `max_level` vale o `max_level`). Publica `SkillImproved` UMA vez se o uso subiu o nível (mesmo que tenha subido vários); só ganhar pontos não publica. Recusa módulo sem `setup`, ator inexistente, módulo sem catálogo, habilidade desconhecida e dificuldade negativa; uma recusa não altera o estado.
func request_use_skill(actor_id: int, skill_id: String, difficulty: int) -> SkillUseResult:
	var status: Result = _ready_status("request_use_skill")
	if not status.ok:
		return SkillUseResult.new(status, 0, 0, false)
	var access: Result = _skill_access("request_use_skill", actor_id, skill_id)
	if not access.ok:
		return SkillUseResult.new(access, 0, 0, false)
	if difficulty < 0:
		return SkillUseResult.new(Result.failure(CODE_INVALID_VALUE, "CharacterModule.request_use_skill: ator %d, habilidade '%s', dificuldade %d negativa; esperado 0 ou mais (a escala do nível)." % [actor_id, skill_id, difficulty]), 0, 0, false)
	var state: CharacterState = _characters[actor_id]
	var before: SkillProgress = _progress_of(state, skill_id)
	var outcome: SkillRule.Outcome = SkillRule.apply_use(_skill_defs[skill_id], before.level, before.points, difficulty)
	state.skills[skill_id] = SkillProgress.new(outcome.level, outcome.points)
	var leveled_up: bool = outcome.levels_gained > 0
	if leveled_up:
		_ctx.events.publish(SkillImproved.new(actor_id, skill_id, before.level, outcome.level))
	return SkillUseResult.new(Result.success(), outcome.level, outcome.points, leveled_up)


## Posição e orientação atuais, em cópia. ID inexistente devolve falha tratada.
func peek_character(actor_id: int) -> CharacterQuery:
	if not _characters.has(actor_id):
		return CharacterQuery.new(_unknown_actor("peek_character", actor_id), Vector3.ZERO, 0.0)
	var state: CharacterState = _characters[actor_id]
	return CharacterQuery.new(Result.success(), state.position, state.yaw)


## Nível, pontos e patamar da habilidade, em cópia (LW-147b). Habilidade nunca usada: o nível inicial dos dados e 0 pontos. Ator inexistente, módulo sem catálogo e habilidade desconhecida devolvem falha tratada. Só consulta: nunca cria linha no estado.
func peek_skill(actor_id: int, skill_id: String) -> SkillQuery:
	var access: Result = _skill_access("peek_skill", actor_id, skill_id)
	if not access.ok:
		return SkillQuery.new(access, 0, 0, "")
	var progress: SkillProgress = _progress_of(_characters[actor_id], skill_id)
	return SkillQuery.new(Result.success(), progress.level, progress.points, SkillRule.tier_of(_skill_defs[skill_id], progress.level))


## IDs viram texto (assim o JSON guarda chaves) e entram em ordem crescente do número. A chave "skills" só entra para quem já usou alguma habilidade: um jogo novo serializa (e entra no hash) como antes da LW-147b.
func serialize() -> Dictionary:
	var saved: Dictionary = {}
	for actor_id: int in _sorted_ids():
		var state: CharacterState = _characters[actor_id]
		var entry: Dictionary = {KEY_POSITION: [state.position.x, state.position.y, state.position.z], KEY_YAW: state.yaw}
		if not state.skills.is_empty():
			entry[KEY_SKILLS] = _serialize_skills(state)
		saved[str(actor_id)] = entry
	return {KEY_CHARACTERS: saved}


## Confere tudo antes de alterar o estado: se algo for inválido, o estado fica como estava.
func on_load(data: Dictionary) -> Result:
	# Variant: valor cru do save (JSON); o tipo é conferido na linha seguinte.
	var raw_characters: Variant = data.get(KEY_CHARACTERS)
	if typeof(raw_characters) != TYPE_DICTIONARY:
		return _invalid_save("campo '%s' ausente ou não é um objeto (veio %s)" % [KEY_CHARACTERS, type_string(typeof(raw_characters))])
	var entries: Dictionary = raw_characters
	var keys: Array = entries.keys()
	keys.sort()
	var loaded: Dictionary[int, CharacterState] = {}
	for key: Variant in keys:
		var actor_id: int = _read_actor_id(str(key))
		if actor_id == IdGenerator.NO_ID:
			return _invalid_save("chave de ator '%s' inválida; esperado um inteiro de %d a %d" % [str(key), IdGenerator.FIRST_ID, IdGenerator.MAX_ID])
		if loaded.has(actor_id):
			return _invalid_save("o ator %d aparece duas vezes (chave '%s')" % [actor_id, str(key)])
		var state: CharacterState = _read_state(entries[key])
		if state == null:
			return _invalid_save("ator %d: esperado {%s: [x, y, z], %s} com números finitos" % [actor_id, KEY_POSITION, KEY_YAW])
		var skills_problem: String = _read_skills(entries[key], state)
		if not skills_problem.is_empty():
			return _invalid_save("ator %d: %s" % [actor_id, skills_problem])
		loaded[actor_id] = state
	_characters = loaded
	return Result.success()


## Problemas do estado (lista vazia se estiver tudo certo). Posição fora do mapa é apontada aqui,
## não recusada em on_load. As habilidades passam pela mesma régua do on_load (`_skill_problem`).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not _terrain_problem.is_empty():
		problems.append("terreno indisponível: %s" % _terrain_problem)
	for actor_id: int in _sorted_ids():
		var state: CharacterState = _characters[actor_id]
		if actor_id < IdGenerator.FIRST_ID or actor_id > IdGenerator.MAX_ID:
			problems.append("personagem %d: ID fora da faixa [%d, %d]." % [actor_id, IdGenerator.FIRST_ID, IdGenerator.MAX_ID])
		if not state.position.is_finite() or not is_finite(state.yaw):
			problems.append("personagem %d: valor não finito (posição %s, yaw %s)." % [actor_id, str(state.position), str(state.yaw)])
		elif _terrain_problem.is_empty() and not _terrain.peek_height(state.position.x, state.position.z).result.ok:
			problems.append("personagem %d: posição %s fora do mapa." % [actor_id, str(state.position)])
		for skill_id: String in _sorted_text_keys(state.skills):
			var skill_problem: String = _skill_problem(skill_id, state.skills[skill_id])
			if not skill_problem.is_empty():
				problems.append("personagem %d: %s." % [actor_id, skill_problem])
	return problems


func debug_summary() -> Dictionary:
	return {"count": _characters.size(), "actor_ids": _sorted_ids(), "terrain_ready": _terrain_problem.is_empty()}


## Nunca visitar o Dictionary pela ordem natural (muda depois de carregar um save).
func _sorted_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_characters.keys())
	ids.sort()
	return ids


## As chaves de texto (ids de habilidade) em ordem crescente, pelo mesmo motivo.
static func _sorted_text_keys(source: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	ids.assign(source.keys())
	ids.sort()
	return ids


func _ready_status(caller: String) -> Result:
	if _terrain_problem.is_empty():
		return Result.success()
	return Result.failure(CODE_NOT_READY, "CharacterModule.%s: módulo não está pronto (%s)." % [caller, _terrain_problem])


func _unknown_actor(caller: String, actor_id: int) -> Result:
	return Result.failure(CODE_UNKNOWN_ACTOR, "CharacterModule.%s: o ator %d não existe; esperado um ID devolvido por request_spawn (há %d personagem(ns))." % [caller, actor_id, _characters.size()])


func _invalid_save(detail: String) -> Result:
	return Result.failure(CODE_INVALID_SAVE, "CharacterModule.on_load: %s." % detail)


## O que os dois comandos de habilidade pedem antes de tudo: o ator existe, há catálogo e a habilidade consta nele. Sucesso ou a falha tratada.
func _skill_access(caller: String, actor_id: int, skill_id: String) -> Result:
	if not _characters.has(actor_id):
		return _unknown_actor(caller, actor_id)
	if not _skills_problem.is_empty():
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: habilidades indisponíveis (%s)." % [caller, _skills_problem])
	if not _skill_defs.has(skill_id):
		return Result.failure(CODE_INVALID_VALUE, "CharacterModule.%s: ator %d, habilidade '%s' desconhecida; esperada uma de %s." % [caller, actor_id, skill_id, str(_sorted_text_keys(_skill_defs))])
	return Result.success()


## O progresso do ator na habilidade: a linha do estado, ou (nunca usada) o nível inicial dos dados com 0 pontos. Quem chama só LÊ o resultado; só o `request_use_skill` grava.
func _progress_of(state: CharacterState, skill_id: String) -> SkillProgress:
	if state.skills.has(skill_id):
		return state.skills[skill_id]
	return SkillProgress.new(_starting_skill_level, 0)


## Por que o progresso de `skill_id` não serve (vazio = serve): habilidade fora do catálogo, nível fora de 0 a `max_level` ou pontos fora de 0 a menos que o custo do nível. O `on_load` e o `validate()` usam esta mesma conferência.
func _skill_problem(skill_id: String, progress: SkillProgress) -> String:
	var def: SkillDef = _skill_defs.get(skill_id)
	if def == null:
		return "habilidade '%s' desconhecida (conhecidas: %s)" % [skill_id, str(_sorted_text_keys(_skill_defs))]
	var problem: String = SkillProgress.problem_of(def, progress.level, progress.points)
	return "" if problem.is_empty() else "habilidade '%s': %s" % [skill_id, problem]


## As habilidades usadas do ator no formato do save, em ordem crescente de id.
func _serialize_skills(state: CharacterState) -> Dictionary:
	var saved: Dictionary = {}
	for skill_id: String in _sorted_text_keys(state.skills):
		var progress: SkillProgress = state.skills[skill_id]
		saved[skill_id] = {KEY_LEVEL: progress.level, KEY_POINTS: progress.points}
	return saved


## ID de ator a partir do texto da chave; NO_ID se não for um inteiro na faixa válida.
func _read_actor_id(key_text: String) -> int:
	if not key_text.is_valid_int():
		return IdGenerator.NO_ID
	var value: int = key_text.to_int()
	return value if value >= IdGenerator.FIRST_ID and value <= IdGenerator.MAX_ID else IdGenerator.NO_ID


## Estado a partir de um registro salvo; null se faltar campo, houver tipo errado ou valor não finito.
## `raw_entry` é Variant porque vem cru do JSON; o tipo é conferido logo abaixo.
func _read_state(raw_entry: Variant) -> CharacterState:
	if typeof(raw_entry) != TYPE_DICTIONARY:
		return null
	var entry: Dictionary = raw_entry
	# Variant: lista crua do JSON; o tipo e o tamanho são conferidos na linha seguinte.
	var raw_position: Variant = entry.get(KEY_POSITION)
	if typeof(raw_position) != TYPE_ARRAY or raw_position.size() != POSITION_AXES:
		return null
	var axes: Array = raw_position
	var position: Vector3 = Vector3(_to_number(axes[0]), _to_number(axes[1]), _to_number(axes[2]))
	var yaw: float = _to_number(entry.get(KEY_YAW))
	# Vector3 tem 32 bits: um decimal enorme, finito em 64 bits, vira infinito aqui e é recusado.
	if not position.is_finite() or not is_finite(yaw):
		return null
	return CharacterState.new(position, yaw)


## Lê a chave opcional "skills" do registro de um ator para dentro de `state` (que `_read_state` acabou de montar). Devolve o motivo da recusa, ou vazio se está tudo certo; a chave ausente também é certa (save de antes da LW-147b). `raw_entry` já é um objeto (conferido por `_read_state`); o resto é Variant porque vem cru do JSON.
func _read_skills(raw_entry: Variant, state: CharacterState) -> String:
	var entry: Dictionary = raw_entry
	if not entry.has(KEY_SKILLS):
		return ""
	var raw_skills: Variant = entry[KEY_SKILLS]
	if typeof(raw_skills) != TYPE_DICTIONARY:
		return "'%s' deve ser um objeto {habilidade: {%s, %s}} (veio %s)" % [KEY_SKILLS, KEY_LEVEL, KEY_POINTS, type_string(typeof(raw_skills))]
	var saved: Dictionary = raw_skills
	var skill_ids: Array[String] = []
	for key: Variant in saved.keys():
		skill_ids.append(str(key))
	skill_ids.sort()
	for skill_id: String in skill_ids:
		var raw_progress: Variant = saved.get(skill_id)
		var fields: Dictionary = raw_progress if typeof(raw_progress) == TYPE_DICTIONARY else {}
		if not _is_int_like(fields.get(KEY_LEVEL)) or not _is_int_like(fields.get(KEY_POINTS)):
			return "habilidade '%s': esperado {%s, %s} com números inteiros" % [skill_id, KEY_LEVEL, KEY_POINTS]
		var progress: SkillProgress = SkillProgress.new(int(fields[KEY_LEVEL]), int(fields[KEY_POINTS]))
		var problem: String = _skill_problem(skill_id, progress)
		if not problem.is_empty():
			return problem
		state.skills[skill_id] = progress
	return ""


## O JSON devolve todo número como decimal: vale inteiro, ou decimal sem fração dentro da faixa exata. `raw_value` é Variant porque vem cru do JSON.
static func _is_int_like(raw_value: Variant) -> bool:
	if typeof(raw_value) == TYPE_INT:
		return true
	if typeof(raw_value) != TYPE_FLOAT:
		return false
	var number: float = raw_value
	return is_finite(number) and number == floorf(number) and absf(number) <= float(MAX_SAFE_INTEGER)


## Número vindo do save (JSON dá decimal; teste pode dar inteiro); qualquer outra coisa vira NaN.
## `raw_value` é Variant porque vem cru do JSON.
func _to_number(raw_value: Variant) -> float:
	if typeof(raw_value) != TYPE_FLOAT and typeof(raw_value) != TYPE_INT:
		return NAN
	var number: float = raw_value
	return number
