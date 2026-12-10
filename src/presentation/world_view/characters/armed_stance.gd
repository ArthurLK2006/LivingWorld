class_name ArmedStance
extends RefCounted
## A receita de UMA postura armada (ART-14c-2a; só apresentação), lida de `armed_states.json` e VALIDADA ao carregar. Versão 1, FECHADA (chave desconhecida em qualquer nível é erro): `version` (inteiro, 1) e `stances` (objeto não vazio: id -> receita; o id tem minúsculas, dígitos e `_`, começa por letra e vira o prefixo das chaves do montador: `sword_idle`, `sword_walk`, `sword_jog`, `sword_attack`). Cada postura traz, todos obrigatórios: `file` (`res://...glb` com os clipes armados; o leitor NÃO confere se ele existe, quem cruza receita e ativo é o driver), `idle` e `attack` (os clipes, diferentes entre si), `contact_s` (o instante do ataque em que a ponta passa pelo alcance máximo), `hold_bones` e `hold_time_s` (os ossos a travar e o instante do `idle` em que ficam: `ClipCompose.hold_bones`), `compose` (os clipes de movimento a compor: só `walk` e `jog`), `speeds` (m/s do corpo com o pé de apoio colado, uma por item de `compose`) e `blends` (`move`, `draw` e `strike`, em segundos). Todas as posturas do arquivo são validadas: uma ruim falha o arquivo inteiro. O `jump` (ART-14e; opcional, na raiz, comum às posturas) é o salto: `file` (`res://...glb`), `start`, `air` e `land` (clipes diferentes), `start_s` (o instante do `start` em que o corpo já deixa o chão), `land_s` e `land_moving_s` (quanto dura a aterrissagem parado e andando) e `blend_s` (a mistura para entrar na saída e na aterrissagem). Falha tratada, nunca erro: todo problema vira UMA falha com arquivo, item e campo, a postura devolvida fica VAZIA (nunca pela metade), este código não escreve no log (o parser de JSON do motor, comum a todos os leitores, pode avisar por conta própria, por exemplo dos literais `0e999` e `1e999`) e nada do arquivo é executado. Contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md (14c-2).

const DEFAULT_LABEL: String = "receita de posturas armadas"
const CODE_INVALID: String = "ARMED_STANCE_INVALID"
const SUPPORTED_VERSION: int = 1
const FIELD_VERSION: String = "version"
const FIELD_STANCES: String = "stances"
const FIELD_JUMP: String = "jump"
const ROOT_FIELDS: PackedStringArray = [FIELD_VERSION, FIELD_STANCES, FIELD_JUMP]
const FIELD_START: String = "start"
const FIELD_AIR: String = "air"
const FIELD_LAND: String = "land"
const FIELD_START_AT: String = "start_s"
const FIELD_LAND_FOR: String = "land_s"
const FIELD_LAND_MOVING: String = "land_moving_s"
const FIELD_JUMP_BLEND: String = "blend_s"
const JUMP_FIELDS: PackedStringArray = [FIELD_FILE, FIELD_START, FIELD_AIR, FIELD_LAND, FIELD_START_AT, FIELD_LAND_FOR, FIELD_LAND_MOVING, FIELD_JUMP_BLEND]
const FIELD_FILE: String = "file"
const FIELD_IDLE: String = "idle"
const FIELD_ATTACK: String = "attack"
const FIELD_CONTACT: String = "contact_s"
const FIELD_HOLD_BONES: String = "hold_bones"
const FIELD_HOLD_TIME: String = "hold_time_s"
const FIELD_COMPOSE: String = "compose"
const FIELD_SPEEDS: String = "speeds"
const FIELD_BLENDS: String = "blends"
const STANCE_FIELDS: PackedStringArray = [FIELD_FILE, FIELD_IDLE, FIELD_ATTACK, FIELD_CONTACT, FIELD_HOLD_BONES, FIELD_HOLD_TIME, FIELD_COMPOSE, FIELD_SPEEDS, FIELD_BLENDS]
const BLEND_MOVE: String = "move"
const BLEND_DRAW: String = "draw"
const BLEND_STRIKE: String = "strike"
const BLEND_KEYS: PackedStringArray = [BLEND_MOVE, BLEND_DRAW, BLEND_STRIKE]
const MODEL_SUFFIX: String = ".glb"
## O id da postura; `\z` é o fim do texto (o caractere de cifrão é reservado pelo `check_architecture`, ver `DataValidator.ID_PATTERN`).
const ID_PATTERN: String = "^[a-z][a-z0-9_]*\\z"
## [HIP] Os tetos só recusam dado absurdo: segundos do ataque, da pose a travar e das misturas; metros por segundo do corpo.
const CONTACT_MAX_S: float = 10.0
const HOLD_TIME_MAX_S: float = 10.0
const SPEED_MAX_MPS: float = 100.0
const BLEND_MAX_S: float = 5.0

## A receita da postura (vazia até o dado carregar; confira `LoadResult.result.ok`); `speeds` é clipe -> m/s, na ordem de `compose`.
var id: String = ""
var file: String = ""
var idle_clip: String = ""
var attack_clip: String = ""
var contact_s: float = 0.0
var hold_bones: PackedStringArray = PackedStringArray()
var hold_time_s: float = 0.0
var compose: PackedStringArray = PackedStringArray()
var speeds: Dictionary[String, float] = {}
var blend_move_s: float = 0.0
var blend_draw_s: float = 0.0
var blend_strike_s: float = 0.0
## O salto; null se a receita não o traz.
var jump: Jump = null


## Lê e valida o arquivo e devolve a postura `stance_id`.
static func load_file(path: String, stance_id: String) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(path)
	return _finish(reader, reader.parse_file(), stance_id)


## Igual a `load_file`, para um texto JSON já lido; `label` é o nome do arquivo nas falhas.
static func from_json(text: String, stance_id: String, label: String = DEFAULT_LABEL) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(label)
	return _finish(reader, reader.parse_json(text), stance_id)


## A chave do clipe no montador: o id mais o sufixo (`sword` e `idle` dão `sword_idle`).
func key_of(suffix: String) -> String:
	return "%s_%s" % [id, suffix]


static func _finish(reader: CharacterDataReader, root: Dictionary, stance_id: String) -> LoadResult:
	var loaded: ArmedStance = ArmedStance.new()
	if reader.bundle.is_valid():
		loaded._read(reader, root, stance_id)
	if reader.bundle.is_valid():
		return LoadResult.new(Result.success(), loaded)
	return LoadResult.new(Result.failure(CODE_INVALID, reader.bundle.describe_issues()), ArmedStance.new())


func _read(reader: CharacterDataReader, root: Dictionary, wanted: String) -> void:
	for field: String in root:
		if not ROOT_FIELDS.has(field):
			reader.fail("", field, "campo desconhecido")
	reader.whole(root, FIELD_VERSION, "", SUPPORTED_VERSION, SUPPORTED_VERSION)
	var stances: Dictionary = reader.object(root, FIELD_STANCES, "")
	if typeof(root.get(FIELD_STANCES)) == TYPE_DICTIONARY and stances.is_empty():
		reader.fail("", FIELD_STANCES, "o objeto está vazio: é preciso ao menos uma postura")
	elif not stances.is_empty() and not stances.has(wanted):
		reader.fail(wanted, FIELD_STANCES, "postura não encontrada em 'stances'")
	for stance_id: String in stances:
		var target: ArmedStance = self if stance_id == wanted else ArmedStance.new()
		target._read_stance(reader, stance_id, stances[stance_id])
	if root.has(FIELD_JUMP):
		jump = _read_jump(reader, reader.object(root, FIELD_JUMP, ""))


## O salto da raiz; os problemas ficam no `reader` (quem chama descarta tudo).
static func _read_jump(reader: CharacterDataReader, entry: Dictionary) -> Jump:
	for field: String in entry:
		if not JUMP_FIELDS.has(field):
			reader.fail(FIELD_JUMP, field, "campo desconhecido")
	var found: Jump = Jump.new()
	found.file = _model(reader, entry, FIELD_JUMP)
	found.start_clip = reader.text(entry, FIELD_START, FIELD_JUMP)
	found.air_clip = reader.text(entry, FIELD_AIR, FIELD_JUMP)
	found.land_clip = reader.text(entry, FIELD_LAND, FIELD_JUMP)
	var clips: PackedStringArray = [found.start_clip, found.air_clip, found.land_clip]
	for index: int in range(1, clips.size()):
		if not clips[index].is_empty() and clips.slice(0, index).has(clips[index]):
			reader.fail(FIELD_JUMP, [FIELD_START, FIELD_AIR, FIELD_LAND][index], "o clipe '%s' se repete" % clips[index])
	found.start_s = _number(reader, entry, FIELD_START_AT, FIELD_JUMP, CONTACT_MAX_S, false)
	found.land_s = _number(reader, entry, FIELD_LAND_FOR, FIELD_JUMP, CONTACT_MAX_S, true)
	found.land_moving_s = _number(reader, entry, FIELD_LAND_MOVING, FIELD_JUMP, CONTACT_MAX_S, false)
	found.blend_s = _number(reader, entry, FIELD_JUMP_BLEND, FIELD_JUMP, BLEND_MAX_S, false)
	return found


## O caminho `res://...glb` de `file`.
static func _model(reader: CharacterDataReader, entry: Dictionary, item: String) -> String:
	var path: String = reader.text(entry, FIELD_FILE, item)
	if not path.is_empty() and not (path.begins_with(CharacterDataReader.RES_PREFIX) and path.ends_with(MODEL_SUFFIX)):
		reader.fail(item, FIELD_FILE, "esperado um caminho que comece com %s e termine em %s" % [CharacterDataReader.RES_PREFIX, MODEL_SUFFIX])
	return path


## Valida a postura `stance_id` e a guarda em si (se o arquivo tiver algum problema, quem chama descarta tudo).
func _read_stance(reader: CharacterDataReader, stance_id: String, value: Variant) -> void:  # Variant: fronteira com o JSON, conferido logo abaixo
	if typeof(value) != TYPE_DICTIONARY:
		reader.fail(stance_id, "", "a postura deve ser um objeto")
		return
	var entry: Dictionary = value
	if RegEx.create_from_string(ID_PATTERN).search(stance_id) == null:
		reader.fail(stance_id, "", "id da postura inválido: só minúsculas, dígitos e '_', começando por letra")
	for field: String in entry:
		if not STANCE_FIELDS.has(field):
			reader.fail(stance_id, field, "campo desconhecido")
	id = stance_id
	file = _model(reader, entry, stance_id)
	idle_clip = reader.text(entry, FIELD_IDLE, stance_id)
	attack_clip = reader.text(entry, FIELD_ATTACK, stance_id)
	if not idle_clip.is_empty() and idle_clip == attack_clip:
		reader.fail(stance_id, FIELD_ATTACK, "o clipe de ataque repete o do idle ('%s')" % idle_clip)
	contact_s = _number(reader, entry, FIELD_CONTACT, stance_id, CONTACT_MAX_S, true)
	hold_bones = _texts(reader, entry, FIELD_HOLD_BONES, stance_id)
	hold_time_s = _number(reader, entry, FIELD_HOLD_TIME, stance_id, HOLD_TIME_MAX_S, false)
	compose = _texts(reader, entry, FIELD_COMPOSE, stance_id)
	for clip: String in compose:
		if not CharacterLocomotion.CLIPS.has(clip):
			reader.fail(stance_id, FIELD_COMPOSE, "'%s' não é um clipe de movimento (%s)" % [clip, ", ".join(CharacterLocomotion.CLIPS)])
	speeds = _table(reader, entry, FIELD_SPEEDS, stance_id, compose, SPEED_MAX_MPS, true)
	var blends: Dictionary[String, float] = _table(reader, entry, FIELD_BLENDS, stance_id, BLEND_KEYS, BLEND_MAX_S, false)
	blend_move_s = blends.get(BLEND_MOVE, 0.0)
	blend_draw_s = blends.get(BLEND_DRAW, 0.0)
	blend_strike_s = blends.get(BLEND_STRIKE, 0.0)


## O número finito de `field`, em (0, high] se `open_low` e em [0, high] se não (o JSON de `0e999` dá NaN e o de `1e999` dá infinito; o Godot entrega todo número como float); 0.0, com o problema registrado, se falta, não é número ou não cabe.
static func _number(reader: CharacterDataReader, entry: Dictionary, field: String, item: String, high: float, open_low: bool) -> float:
	var value: Variant = entry.get(field)  # Variant: fronteira com o JSON, conferido logo abaixo
	if typeof(value) != TYPE_FLOAT:
		reader.fail(item, field, "campo obrigatório ausente" if typeof(value) == TYPE_NIL else "tipo inválido: esperado um número")
		return 0.0
	var number: float = value
	if not is_finite(number) or number < 0.0 or number > high or (open_low and number == 0.0):
		reader.fail(item, field, "esperado um número finito em %s0, %s]" % ["(" if open_low else "[", high])
		return 0.0
	return number


## A lista obrigatória de `field`: não vazia, de textos não vazios e sem repetição; vazia, com o problema registrado, se falta ou não presta.
static func _texts(reader: CharacterDataReader, entry: Dictionary, field: String, item: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var value: Variant = entry.get(field)  # Variant: fronteira com o JSON, conferido logo abaixo
	if typeof(value) != TYPE_ARRAY:
		reader.fail(item, field, "campo obrigatório ausente" if typeof(value) == TYPE_NIL else "tipo inválido: esperado uma lista de textos")
		return found
	var entries: Array = value
	if entries.is_empty():
		reader.fail(item, field, "a lista está vazia: é preciso ao menos um texto")
	for index: int in entries.size():
		var candidate: Variant = entries[index]  # Variant: fronteira com o JSON, conferido logo abaixo
		if typeof(candidate) != TYPE_STRING or str(candidate).strip_edges().is_empty():
			reader.fail(item, field, "o item %d não é um texto não vazio" % index)
		elif found.has(str(candidate)):
			reader.fail(item, field, "o item %d repete '%s'" % [index, candidate])
		else:
			found.append(str(candidate))
	return found


## O objeto de `field` com EXATAMENTE as chaves `keys`, cada valor lido por `_number`; vazio, com o problema registrado, se o objeto falta ou não presta (chave que sobra ou falta é um problema por chave).
static func _table(reader: CharacterDataReader, entry: Dictionary, field: String, item: String, keys: PackedStringArray, high: float, open_low: bool) -> Dictionary[String, float]:
	var found: Dictionary[String, float] = {}
	var table: Dictionary = reader.object(entry, field, item)
	if typeof(entry.get(field)) != TYPE_DICTIONARY:
		return found
	var scope: String = "%s.%s" % [item, field]
	for key: String in table:
		if not keys.has(key):
			reader.fail(scope, key, "chave desconhecida (as aceitas são: %s)" % ", ".join(keys))
	for key: String in keys:
		found[key] = _number(reader, table, key, scope, high, open_low)
	return found


## O salto (ART-14e): os três clipes, o instante da saída, as durações da aterrissagem e a mistura.
class Jump:
	extends RefCounted

	var file: String = ""
	var start_clip: String = ""
	var air_clip: String = ""
	var land_clip: String = ""
	var start_s: float = 0.0
	var land_s: float = 0.0
	var land_moving_s: float = 0.0
	var blend_s: float = 0.0


## Resultado da leitura: `stance` só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var stance: ArmedStance

	func _init(load_result: Result, loaded: ArmedStance) -> void:
		result = load_result
		stance = loaded
