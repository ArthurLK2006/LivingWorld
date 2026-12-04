class_name CharacterSetup
extends RefCounted
## LW-147 e LW-148 (ligação, 29/11/2026): lê os arquivos de `data/character/` (as habilidades e os itens) e guarda os resultados de carga, que o `CharacterModule` recebe pelo construtor (`GameModules.register`), no mesmo padrão do `EconomySetup`: sem global e sem autoload, e qualquer arquivo ausente
## ou inválido vira UMA falha tratada (`result`, `CHARACTER_SETUP_INVALID`) com o assunto e a mensagem do carregador (arquivo, item e campo). Nunca lança erro nem escreve no log.
## LW-148 T5b1: lê também o PAR da fabricação (assunto "fabricação") com o `ForgeDataLoader`: receitas e patamares vêm juntos (um arquivo só, ou receita sem os três patamares, é falha e o jogo não sobe); nenhum dos dois = o jogo continua sem fabricação.
## LW-149b: com os locais do `world` (`places`) lê também as origens e o kit inicial (assuntos "origens" e "kit"); o kit é conferido contra os ids do catálogo de itens JÁ lido. Sem `places` (vazio) não lê nenhum dos dois: `origins` e `kit` ficam nulos e o personagem é o de antes.

const CODE_INVALID: String = "CHARACTER_SETUP_INVALID"
const DEFAULT_DIR: String = "res://data/character"

## Só valem se `result.ok`.
var result: Result = Result.success()
var skills: SkillDefsLoader.LoadResult
var items: ItemDefsLoader.LoadResult
## Nulos sem `places` (o personagem de antes da LW-149b).
var origins: OriginDefsLoader.LoadResult
var kit: StartingKitLoader.LoadResult
## LW-148 T5b1: o PAR da fabricação (receitas e patamares de `forge_recipes.json` e `forge_tiers.json`), sempre lido; os dois arquivos ausentes = listas vazias (o jogo continua sem fabricação).
var forge: ForgeDataLoader.LoadResult


## `places`: os locais do `world` (os que o `GameApp` carrega); o `start_place_id` de cada origem tem de estar entre eles. Vazio = sem origens nem kit.
static func from_dir(data_dir: String = DEFAULT_DIR, places: Array[Place] = []) -> CharacterSetup:
	var setup: CharacterSetup = CharacterSetup.new()
	var loaded_skills: SkillDefsLoader.LoadResult = SkillDefsLoader.load_dir(data_dir)
	if not loaded_skills.result.ok:
		return setup._fail("habilidades", loaded_skills.result)
	var loaded_items: ItemDefsLoader.LoadResult = ItemDefsLoader.load_dir(data_dir)
	if not loaded_items.result.ok:
		return setup._fail("itens", loaded_items.result)
	var loaded_forge: ForgeDataLoader.LoadResult = ForgeDataLoader.load_dir(data_dir)
	if not loaded_forge.result.ok:
		return setup._fail("fabricação", loaded_forge.result)
	setup.skills = loaded_skills
	setup.items = loaded_items
	setup.forge = loaded_forge
	if places.is_empty():
		return setup
	var loaded_origins: OriginDefsLoader.LoadResult = OriginDefsLoader.load_dir(data_dir, places)
	if not loaded_origins.result.ok:
		return setup._fail("origens", loaded_origins.result)
	var item_ids: Array[String] = []
	for def: ItemDef in loaded_items.items:
		item_ids.append(def.id)
	var loaded_kit: StartingKitLoader.LoadResult = StartingKitLoader.load_dir(data_dir, item_ids)
	if not loaded_kit.result.ok:
		return setup._fail("kit", loaded_kit.result)
	setup.origins = loaded_origins
	setup.kit = loaded_kit
	return setup


func _fail(subject: String, loaded: Result) -> CharacterSetup:
	result = Result.failure(CODE_INVALID, "CharacterSetup.from_dir: %s inválidos: %s" % [subject, loaded.message])
	return self
