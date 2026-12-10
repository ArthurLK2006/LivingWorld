class_name GroundContacts
extends RefCounted
## Os contatos da trava de chão de uma bota (ART-14d; só apresentação), lidos do arquivo de dados ao lado do ativo (`<bota>.ground.json`, gerado por tools/assets/measure_ground_contacts.gd) e VALIDADOS ao carregar, no padrão do `WeaponAttach`. Versão 1, FECHADA (chave desconhecida é erro): `version` (inteiro, 1) e `ground_points` (objeto não vazio: osso de `CharacterRetarget.GROUND_BONES` -> lista de 1 ou mais pontos [x, y, z] finitos, dentro do float de 32 bits, no espaço LOCAL do osso; no máximo `MAX_POINTS` no total). Falha tratada, nunca erro: todo problema vira UMA falha com arquivo, item e campo, o objeto devolvido fica VAZIO (nunca pela metade) e este código não escreve no log. Quem os aplica é o `CharacterAssembler.set_ground_contacts`. Contrato: docs/arte/CONTRATO_ESTADOS_ANIMACAO.md (Trava de chão).

const DEFAULT_LABEL: String = "contatos de chão"
const CODE_INVALID: String = "GROUND_CONTACTS_INVALID"
const SUPPORTED_VERSION: int = 1
const FIELD_VERSION: String = "version"
const FIELD_POINTS: String = "ground_points"
## O mesmo teto da figura de malha inteira, no total (a trava percorre todos os pontos em cada quadro amostrado).
const MAX_POINTS: int = CharacterFigure.MAX_GROUND_POINTS
const COORDINATES: int = 3

## Osso -> pontos no espaço local dele (vazio até o dado carregar; confira `LoadResult.result.ok`).
var points: Dictionary[String, PackedVector3Array] = {}


## Lê e valida o arquivo.
static func load_file(path: String) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(path)
	return _finish(reader, reader.parse_file())


## Igual a `load_file`, para um texto JSON já lido; `label` é o nome do arquivo nas falhas.
static func from_json(text: String, label: String = DEFAULT_LABEL) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(label)
	return _finish(reader, reader.parse_json(text))


## Uma `Options` NOVA com a trava de chão ligada e uma cópia destes contatos.
func options() -> CharacterRetarget.Options:
	var made: CharacterRetarget.Options = CharacterRetarget.Options.new()
	made.ground_lock = true
	for bone: String in points:
		made.ground_points[bone] = points[bone].duplicate()
	return made


static func _finish(reader: CharacterDataReader, root: Dictionary) -> LoadResult:
	var loaded: GroundContacts = GroundContacts.new()
	if reader.bundle.is_valid():
		loaded._read(reader, root)
	if reader.bundle.is_valid():
		return LoadResult.new(Result.success(), loaded)
	return LoadResult.new(Result.failure(CODE_INVALID, reader.bundle.describe_issues()), GroundContacts.new())


func _read(reader: CharacterDataReader, root: Dictionary) -> void:
	for field: String in root:
		if field != FIELD_VERSION and field != FIELD_POINTS:
			reader.fail("", field, "campo desconhecido")
	reader.whole(root, FIELD_VERSION, "", SUPPORTED_VERSION, SUPPORTED_VERSION)
	var table: Dictionary = reader.object(root, FIELD_POINTS, "")
	if table.is_empty() and root.has(FIELD_POINTS):
		reader.fail("", FIELD_POINTS, "esperado ao menos um osso com pontos")
	var total: int = 0
	for bone: String in table:
		var found: PackedVector3Array = _points_of(table[bone])
		if not CharacterRetarget.GROUND_BONES.has(bone):
			reader.fail(bone, FIELD_POINTS, "osso fora dos de chão: %s" % ", ".join(CharacterRetarget.GROUND_BONES))
		elif found.is_empty():
			reader.fail(bone, FIELD_POINTS, "esperada uma lista de 1 ou mais pontos [x, y, z] finitos")
		points[bone] = found
		total += found.size()
	if total > MAX_POINTS:
		reader.fail("", FIELD_POINTS, "pontos demais: %d (no máximo %d no total)" % [total, MAX_POINTS])


## Os pontos de uma lista do JSON; vazio se ela não é uma lista ou se algum item não é um ponto.
static func _points_of(value: Variant) -> PackedVector3Array:  # Variant: fronteira com o JSON, conferido aqui
	var found: PackedVector3Array = PackedVector3Array()
	if typeof(value) != TYPE_ARRAY:
		return found
	for point: Variant in value as Array:  # Variant: o item do JSON, conferido por _is_point
		if not _is_point(point):
			return PackedVector3Array()
		found.append(Vector3(point[0], point[1], point[2]))
	return found


## Três números finitos que cabem num float de 32 bits (o Godot entrega todo número do JSON como float).
static func _is_point(value: Variant) -> bool:  # Variant: fronteira com o JSON, conferido aqui
	if typeof(value) != TYPE_ARRAY or (value as Array).size() != COORDINATES:
		return false
	for number: Variant in value as Array:  # Variant: o item do JSON, conferido logo abaixo
		if typeof(number) != TYPE_FLOAT or not is_finite(float(number)) or absf(float(number)) > WeaponAttach.FLOAT_MAX:
			return false
	return true


## Resultado da leitura: `contacts` só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var contacts: GroundContacts

	func _init(load_result: Result, loaded: GroundContacts) -> void:
		result = load_result
		contacts = loaded if load_result.ok else GroundContacts.new()
