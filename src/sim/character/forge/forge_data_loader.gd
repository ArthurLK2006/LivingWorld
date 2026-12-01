class_name ForgeDataLoader
extends RefCounted
## O PONTO DE CARGA da fabricação do `character` (LW-148 T3; docs/modules/character.md, E10): lê `forge_recipes.json` e `forge_tiers.json` com os leitores da T1 (que não mudam) e confere o PAR. As receitas e os patamares vêm JUNTOS: os dois arquivos, ou nenhum. Um sem o outro, ou receita sem os três patamares, é `CHARACTER_DATA_INVALID` com a mensagem de arquivo, item e campo (o jogo não sobe: quem carrega, o `CharacterSetup` do `app` na T5, devolve a falha). Nenhum dos dois na pasta: sucesso com listas vazias, e o `CharacterModule` segue sem fabricação, como antes. Com `result` falho, `recipes.result` e `tiers.result` carregam a MESMA falha: quem passar só essas cargas ao módulo o faz recusar a fabricação com o mesmo motivo.

const CODE_INVALID: String = ForgeRecipeLoader.CODE_INVALID


## A carga do par: `result` (ok, ou a falha) e as cargas da T1 que o `CharacterModule` recebe no construtor.
class LoadResult:
	extends RefCounted

	var result: Result
	var recipes: ForgeRecipeLoader.LoadResult
	var tiers: ForgeTierLoader.LoadResult

	func _init(load_result: Result, loaded_recipes: ForgeRecipeLoader.LoadResult, loaded_tiers: ForgeTierLoader.LoadResult) -> void:
		result = load_result
		recipes = loaded_recipes
		tiers = loaded_tiers


## Lê o par da pasta (`res://data/character` por padrão).
static func load_dir(base_dir: String = ForgeRecipeLoader.DEFAULT_DIR) -> LoadResult:
	var has_recipes: bool = FileAccess.file_exists(base_dir.path_join(ForgeRecipeLoader.RECIPES_FILE))
	var has_tiers: bool = FileAccess.file_exists(base_dir.path_join(ForgeTierLoader.TIERS_FILE))
	return _pair(ForgeRecipeLoader.load_dir(base_dir), ForgeTierLoader.load_dir(base_dir), has_recipes, has_tiers, base_dir)


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: tabela ausente = arquivo ausente. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	var has_recipes: bool = tables.has(ForgeRecipeLoader.RECIPES_TABLE)
	var has_tiers: bool = tables.has(ForgeTierLoader.TIERS_TABLE)
	return _pair(ForgeRecipeLoader.from_tables(tables, base_dir), ForgeTierLoader.from_tables(tables, base_dir), has_recipes, has_tiers, base_dir)


## A carga de cada arquivo (a falha de um leitor da T1 vale como veio) e o par: os dois existem ou nenhum.
static func _pair(recipes: ForgeRecipeLoader.LoadResult, tiers: ForgeTierLoader.LoadResult, has_recipes: bool, has_tiers: bool, base_dir: String) -> LoadResult:
	if not recipes.result.ok:
		return _failed(recipes.result)
	if not tiers.result.ok:
		return _failed(tiers.result)
	if has_recipes == has_tiers:
		return LoadResult.new(Result.success(), recipes, tiers)
	var missing_file: String = ForgeTierLoader.TIERS_FILE if has_recipes else ForgeRecipeLoader.RECIPES_FILE
	var present_file: String = ForgeRecipeLoader.RECIPES_FILE if has_recipes else ForgeTierLoader.TIERS_FILE
	var expected: String = "os três patamares (%s)" % ", ".join(ForgeTierLoader.TIER_ORDER) if has_recipes else "as receitas de fabricação"
	var bundle: DataBundle = DataBundle.new()
	bundle.add_issue(base_dir.path_join(missing_file), "(arquivo)", "arquivo", "arquivo ausente, mas %s existe: receitas e patamares de qualidade vêm juntos (os dois arquivos ou nenhum); esperado o arquivo com %s" % [present_file, expected])
	return _failed(Result.failure(CODE_INVALID, bundle.describe_issues()))


static func _failed(failure: Result) -> LoadResult:
	return LoadResult.new(failure, ForgeRecipeLoader.LoadResult.new(failure, [] as Array[ForgeRecipeDef]), ForgeTierLoader.LoadResult.new(failure, [] as Array[ForgeTierDef]))
