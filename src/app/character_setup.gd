class_name CharacterSetup
extends RefCounted
## LW-147 e LW-148 (ligação, 29/11/2026): lê os arquivos de `data/character/` (as habilidades e os itens) e guarda os dois resultados de carga, que o `CharacterModule` recebe pelo construtor (`GameModules.register`), no mesmo padrão do `EconomySetup`: sem global e sem autoload, e qualquer arquivo ausente
## ou inválido vira UMA falha tratada (`result`, `CHARACTER_SETUP_INVALID`) com o assunto e a mensagem do carregador (arquivo, item e campo). Nunca lança erro nem escreve no log.

const CODE_INVALID: String = "CHARACTER_SETUP_INVALID"
const DEFAULT_DIR: String = "res://data/character"

## Só valem se `result.ok`.
var result: Result = Result.success()
var skills: SkillDefsLoader.LoadResult
var items: ItemDefsLoader.LoadResult


static func from_dir(data_dir: String = DEFAULT_DIR) -> CharacterSetup:
	var setup: CharacterSetup = CharacterSetup.new()
	var loaded_skills: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir(data_dir)
	if not loaded_skills.result.ok:
		return setup._fail("habilidades", loaded_skills.result)
	var loaded_items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(data_dir)
	if not loaded_items.result.ok:
		return setup._fail("itens", loaded_items.result)
	setup.skills = loaded_skills
	setup.items = loaded_items
	return setup


func _fail(subject: String, loaded: Result) -> CharacterSetup:
	result = Result.failure(CODE_INVALID, "CharacterSetup.from_dir: %s inválidos: %s" % [subject, loaded.message])
	return self
