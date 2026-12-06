class_name WeaponAttach
extends RefCounted
## O encaixe de UMA arma rígida (malha separada, sem esqueleto) num osso do personagem montado (ART-14a; só apresentação), lido do arquivo de dados que fica ao lado do ativo da arma (`<arma>.attach.json`) e VALIDADO ao carregar. Versão 1, FECHADA (chave desconhecida é erro; o encaixe por clipe, `per_clip`, fica para a versão 2): `version` (inteiro, 1), `bone` (nome do osso do esqueleto, texto não vazio) e `transform` (16 números finitos e dentro do float de 32 bits: 4 linhas de 4, em ordem de linha, a matriz 3x4 da malha da arma para o osso, rotação e origem, mais a última linha exata 0, 0, 0, 1; a base é uma rotação, ortonormal e de determinante +1, com tolerância [HIP] de 1e-3). Convenção, provada em tests/unit/test_character_pieces_guerreira.gd: as colunas da base são (m0, m4, m8), (m1, m5, m9) e (m2, m6, m10) e a origem é (m3, m7, m11). Falha tratada, nunca erro: todo problema vira UMA falha com arquivo, item e campo, o encaixe devolvido fica VAZIO (nunca pela metade), este código não escreve no log (só o próprio motor avisa dos literais `0e999` e `1e999` do JSON, ver os testes) e nada do arquivo é executado. Quem prende a arma é o `CharacterAssembler.attach_weapon`. Contrato: docs/arte/CONTRATO_ATTACH_WEAPON.md.

const DEFAULT_LABEL: String = "encaixe de arma"
const CODE_INVALID: String = "WEAPON_ATTACH_INVALID"
const SUPPORTED_VERSION: int = 1
const FIELD_VERSION: String = "version"
const FIELD_BONE: String = "bone"
const FIELD_TRANSFORM: String = "transform"
const FIELDS: PackedStringArray = [FIELD_VERSION, FIELD_BONE, FIELD_TRANSFORM]
## A matriz 3x4 (base | origem) mais a linha de baixo, que é sempre 0, 0, 0, 1.
const MATRIX_SIZE: int = 16
const LAST_ROW: PackedFloat64Array = [0.0, 0.0, 0.0, 1.0]
const AXES: int = 3
## [HIP] Os números do arquivo têm 6 casas (erro real da ordem de 1e-6): 1e-3 só recusa escala, cisalhamento e dado errado.
const BASIS_TOLERANCE: float = 0.001
## O maior módulo que cabe num float de 32 bits (o `Vector3` do motor): um número finito de 64 bits acima disso viraria infinito na origem.
const FLOAT_MAX: float = 3.4028234663852886e38

## O osso do esqueleto em que a arma é presa e a posição da malha dela nesse osso (vazios até o dado carregar; confira `LoadResult.result.ok`).
var bone: StringName = &""
var transform: Transform3D = Transform3D.IDENTITY


## Lê e valida o arquivo.
static func load_file(path: String) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(path)
	return _finish(reader, reader.parse_file())


## Igual a `load_file`, para um texto JSON já lido; `label` é o nome do arquivo nas falhas.
static func from_json(text: String, label: String = DEFAULT_LABEL) -> LoadResult:
	var reader: CharacterDataReader = CharacterDataReader.new(label)
	return _finish(reader, reader.parse_json(text))


static func _finish(reader: CharacterDataReader, root: Dictionary) -> LoadResult:
	var loaded: WeaponAttach = WeaponAttach.new()
	if reader.bundle.is_valid():
		loaded._read(reader, root)
	if reader.bundle.is_valid():
		return LoadResult.new(Result.success(), loaded)
	return LoadResult.new(Result.failure(CODE_INVALID, reader.bundle.describe_issues()), WeaponAttach.new())


func _read(reader: CharacterDataReader, root: Dictionary) -> void:
	for field: String in root:
		if not FIELDS.has(field):
			reader.fail("", field, "campo desconhecido")
	reader.whole(root, FIELD_VERSION, "", SUPPORTED_VERSION, SUPPORTED_VERSION)
	var bone_name: String = reader.text(root, FIELD_BONE, "")
	var placement: Transform3D = _read_transform(reader, root)
	if reader.bundle.is_valid():
		bone = StringName(bone_name)
		transform = placement


## IDENTITY, com o problema registrado, se o campo falta ou não presta.
static func _read_transform(reader: CharacterDataReader, root: Dictionary) -> Transform3D:
	var value: Variant = root.get(FIELD_TRANSFORM)  # Variant: fronteira com o JSON, conferido logo abaixo
	if typeof(value) != TYPE_ARRAY:
		reader.fail("", FIELD_TRANSFORM, "campo obrigatório ausente" if typeof(value) == TYPE_NIL else "tipo inválido: esperado uma lista de %d números" % MATRIX_SIZE)
		return Transform3D.IDENTITY
	var entries: Array = value
	var numbers: PackedFloat64Array = _numbers_of(reader, entries)
	if numbers.is_empty():
		return Transform3D.IDENTITY
	var placement: Transform3D = _from_rows(numbers)
	var problem: String = _frame_problem(numbers, placement.basis)
	if not problem.is_empty():
		reader.fail("", FIELD_TRANSFORM, problem)
		return Transform3D.IDENTITY
	return placement


## Os 16 itens como números; vazio, com o problema registrado, se a lista não tem 16 itens ou algum não é um número finito que caiba num float de 32 bits (o JSON de `0e999` dá NaN e o de `1e999` dá infinito; o Godot entrega todo número como float).
static func _numbers_of(reader: CharacterDataReader, entries: Array) -> PackedFloat64Array:
	var numbers: PackedFloat64Array = PackedFloat64Array()
	if entries.size() != MATRIX_SIZE:
		reader.fail("", FIELD_TRANSFORM, "esperados %d números (4 linhas de 4), mas a lista tem %d" % [MATRIX_SIZE, entries.size()])
		return numbers
	for index: int in entries.size():
		var entry: Variant = entries[index]  # Variant: fronteira com o JSON, conferido logo abaixo
		if typeof(entry) != TYPE_FLOAT or not is_finite(float(entry)) or absf(float(entry)) > FLOAT_MAX:
			reader.fail("", FIELD_TRANSFORM, "o item %d não é um número finito dentro do float de 32 bits" % index)
			return PackedFloat64Array()
		numbers.append(float(entry))
	return numbers


## A convenção do contrato: colunas da base = (m0, m4, m8), (m1, m5, m9), (m2, m6, m10); origem = (m3, m7, m11).
static func _from_rows(m: PackedFloat64Array) -> Transform3D:
	return Transform3D(Basis(Vector3(m[0], m[4], m[8]), Vector3(m[1], m[5], m[9]), Vector3(m[2], m[6], m[10])), Vector3(m[3], m[7], m[11]))


## O primeiro defeito da armação ("" se não há nenhum): última linha exata, base ortonormal e sem espelhar a malha.
static func _frame_problem(numbers: PackedFloat64Array, basis: Basis) -> String:
	if numbers.slice(MATRIX_SIZE - LAST_ROW.size()) != LAST_ROW:
		return "a última linha deve ser exatamente 0, 0, 0, 1"
	var gram: Basis = basis.transposed() * basis
	for axis: int in AXES:
		for other: int in AXES:
			if absf(gram[axis][other] - (1.0 if axis == other else 0.0)) > BASIS_TOLERANCE:
				return "a base não é ortonormal: as três colunas devem ter comprimento 1 e ser perpendiculares entre si (tolerância %s)" % BASIS_TOLERANCE
	var determinant: float = basis.determinant()
	if absf(determinant - 1.0) > BASIS_TOLERANCE:
		return "a base espelha a malha (determinante %s): esperada uma rotação, de determinante +1 (tolerância %s)" % [determinant, BASIS_TOLERANCE]
	return ""


## Resultado da leitura: `attach` só vale se `result.ok` (mesmo padrão dos outros carregadores).
class LoadResult:
	extends RefCounted

	var result: Result
	var attach: WeaponAttach

	func _init(load_result: Result, loaded: WeaponAttach) -> void:
		result = load_result
		attach = loaded
