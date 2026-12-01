class_name ForgeRecipeLoader
extends RefCounted
## Lê e valida data/character/forge_recipes.json pelo módulo `data` (LW-148 T1, contrato 4; docs/fase-5/dados.md; docs/modules/economy.md, 18.11): as receitas de fabricação do jogador (`ForgeRecipeDef`). O arquivo é OPCIONAL, como `gather_tiers.json`: sem ele a lista é vazia (sucesso); presente e inválido é falha com `CHARACTER_DATA_INVALID`, arquivo, item e campo.
## O esquema do módulo `data` já recusa `id` repetido ou fora de snake_case, campo ausente ou desconhecido, tipo errado e valor fora da faixa. Aqui entram só as regras de UMA linha: o prefixo `forge_` do id, texto não vazio nas três referências, `milestone_tier` vazio ou um dos três patamares, a receita ter marco OU instrutor (senão nunca seria aprendida) e
## o preço do instrutor existir só com instrutor (e ser maior que 0 quando há). As regras que cruzam arquivos (item, bem, estação, instrutor) e as do conjunto (um item por receita, um único marco do Aprendiz, a qualidade por patamar, o peso e o preço contra o saldo do jogador) ficam no teste de dados e no `check_content_ids`: o `character` não importa a
## economia, o `npc` nem o `world`. Nunca carrega recurso, executa nada do arquivo, lança erro nem escreve no log. INERTE até a T3 (a ligação ao `CharacterModule`): hoje só os testes o usam.

const RECIPES_TABLE: String = "forge_recipes"
const DEFAULT_DIR: String = "res://data/character"
const RECIPES_FILE: String = "forge_recipes.json"
const CODE_INVALID: String = "CHARACTER_DATA_INVALID"
## O id da receita é `forge_<item>` (dados.md).
const ID_PREFIX: String = "forge_"
## Os patamares da habilidade em que a receita pode passar a ser conhecida (a coluna também pode ficar vazia).
const MILESTONE_TIERS: Array[String] = [SkillRule.TIER_APPRENTICE, SkillRule.TIER_PROFESSIONAL, SkillRule.TIER_MASTER]
## Faixa de segurança [HIP] (não é limite de design): longe do teto exato do save.
const MAX_NUMBER: int = 1000000
## A dificuldade vai de 0 ao nível máximo da habilidade (100); acima disso a `SkillRule` a cortaria.
const MAX_DIFFICULTY: int = 100


static func build_schemas() -> Array[DataSchema]:
	var recipes: DataSchema = DataSchema.new(RECIPES_TABLE, RECIPES_FILE)
	recipes.add_field("item_def_id", DataSchema.FieldType.STRING)
	recipes.add_field("good_id", DataSchema.FieldType.STRING)
	recipes.add_field("quantity", DataSchema.FieldType.INT).set_range(1, MAX_NUMBER)
	recipes.add_field("quality", DataSchema.FieldType.INT).set_range(ItemRule.QUALITY_MIN, ItemRule.QUALITY_MAX)
	recipes.add_field("station_kind", DataSchema.FieldType.STRING)
	recipes.add_field("duration_minutes", DataSchema.FieldType.INT).set_range(1, MAX_NUMBER)
	recipes.add_field("difficulty", DataSchema.FieldType.INT).set_range(0, MAX_DIFFICULTY)
	recipes.add_field("milestone_tier", DataSchema.FieldType.STRING)
	recipes.add_field("instructor_occupation_id", DataSchema.FieldType.STRING)
	recipes.add_field("instructor_price", DataSchema.FieldType.INT).set_range(0, MAX_NUMBER)
	var schemas: Array[DataSchema] = [recipes]
	return schemas


## Lê o arquivo de `base_dir`, valida e monta as receitas, na ordem do arquivo. Sem o arquivo na pasta a lista é vazia (sucesso): o arquivo é opcional.
static func load_dir(base_dir: String = DEFAULT_DIR) -> LoadResult:
	if not FileAccess.file_exists(base_dir.path_join(RECIPES_FILE)):
		return LoadResult.new(Result.success(), [] as Array[ForgeRecipeDef])
	return _finish(DataLoader.load_all(base_dir, build_schemas()))


## Mesmo caminho a partir de tabelas já em memória (id da tabela -> registros), sem tocar em disco: para testar dado inválido. Sem a tabela a lista é vazia, como sem o arquivo. `base_dir` só rotula o arquivo nas mensagens.
static func from_tables(tables: Dictionary[String, Array], base_dir: String) -> LoadResult:
	if not tables.has(RECIPES_TABLE):
		return LoadResult.new(Result.success(), [] as Array[ForgeRecipeDef])
	var schemas: Array[DataSchema] = build_schemas()
	var bundle: DataBundle = DataBundle.new()
	bundle.tables[RECIPES_TABLE] = tables[RECIPES_TABLE]
	bundle.file_paths[RECIPES_TABLE] = base_dir.path_join(RECIPES_FILE)
	DataValidator.new().validate(bundle, schemas)
	return _finish(bundle)


static func _finish(bundle: DataBundle) -> LoadResult:
	_check_rows(bundle)
	if not bundle.is_valid():
		return LoadResult.new(Result.failure(CODE_INVALID, bundle.describe_issues()), [] as Array[ForgeRecipeDef])
	var recipes: Array[ForgeRecipeDef] = []
	for record: Dictionary in bundle.tables.get(RECIPES_TABLE, []):
		recipes.append(ForgeRecipeDef.new(record))
	return LoadResult.new(Result.success(), recipes)


## O que o esquema não vê, linha por linha: prefixo do id, referências não vazias e como a receita é aprendida. Só confere o campo que o esquema já aceitou com o tipo certo.
static func _check_rows(bundle: DataBundle) -> void:
	if not bundle.tables.has(RECIPES_TABLE):
		return
	var file_path: String = bundle.file_paths[RECIPES_TABLE]
	for record: Dictionary in bundle.tables[RECIPES_TABLE]:
		var item: String = str(record.get("id", ""))
		if typeof(record.get("id")) == TYPE_STRING and (not item.begins_with(ID_PREFIX) or item.length() == ID_PREFIX.length()):
			bundle.add_issue(file_path, item, "id", "id de receita deve ser '%s<item>'" % ID_PREFIX)
		_check_filled(bundle, file_path, item, record, "item_def_id", "id de item vazio; esperado o id de uma linha de items.json")
		_check_filled(bundle, file_path, item, record, "good_id", "id de bem vazio; esperado o id de uma linha de goods.json")
		_check_filled(bundle, file_path, item, record, "station_kind", "tipo de estação vazio; esperado um `kind` de pois.json")
		_check_learning(bundle, file_path, item, record)


## Como a receita é aprendida: o patamar (ou vazio) dentro do conjunto, ao menos um dos dois caminhos (marco ou instrutor) e o preço só com instrutor (maior que 0 quando há).
static func _check_learning(bundle: DataBundle, file_path: String, item: String, record: Dictionary) -> void:
	if typeof(record.get("milestone_tier")) != TYPE_STRING or typeof(record.get("instructor_occupation_id")) != TYPE_STRING or typeof(record.get("instructor_price")) != TYPE_INT:
		return  # tipo errado: o esquema já apontou
	var tier: String = record["milestone_tier"]
	var instructor: String = record["instructor_occupation_id"]
	var price: int = record["instructor_price"]
	if not tier.is_empty() and not MILESTONE_TIERS.has(tier):
		bundle.add_issue(file_path, item, "milestone_tier", "valor '%s' inválido; esperado vazio ou um destes: %s" % [tier, ", ".join(MILESTONE_TIERS)])
	elif tier.is_empty() and instructor.is_empty():
		bundle.add_issue(file_path, item, "milestone_tier", "a receita não tem marco nem instrutor: nunca seria aprendida; esperado um patamar ou um instrutor")
	if instructor.is_empty() and price != 0:
		bundle.add_issue(file_path, item, "instructor_price", "preço sem instrutor; esperado 0 quando `instructor_occupation_id` é vazio, encontrado %d" % price)
	elif not instructor.is_empty() and price < 1:
		bundle.add_issue(file_path, item, "instructor_price", "receita com instrutor '%s' precisa de preço maior que 0, encontrado %d" % [instructor, price])


## Texto não vazio: só confere se o esquema já aceitou o campo como texto.
static func _check_filled(bundle: DataBundle, file_path: String, item: String, record: Dictionary, field: String, message: String) -> void:
	if typeof(record.get(field)) == TYPE_STRING and str(record[field]).strip_edges().is_empty():
		bundle.add_issue(file_path, item, field, message)


## Resultado do carregamento: `recipes` (na ordem do arquivo) só vale se `result.ok`.
class LoadResult:
	extends RefCounted

	var result: Result
	var recipes: Array[ForgeRecipeDef]

	func _init(load_result: Result, loaded_recipes: Array[ForgeRecipeDef]) -> void:
		result = load_result
		recipes = loaded_recipes
