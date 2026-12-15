class_name ForgeRecipeDef
extends RefCounted
## Definição de uma receita de fabricação do jogador (LW-148 T1, contrato 4; docs/fase-5/dados.md, `forge_recipes.json`; docs/modules/economy.md, 18.11 e 18.14): conteúdo de `data/character/forge_recipes.json`, SÓ LEITURA depois de montado (o `ForgeRecipeLoader` valida e cria).
## A receita tem UMA saída, de uma de duas formas. Receita de ITEM: `item_def_id` é o item que nasce (ref `items`) e `quality`, a qualidade BASE da instância (o bônus do patamar de `forging`, em `forge_tiers.json`, soma-se a ela). Receita de BEM (18.14, R15): `output_good_id` é o bem que nasce (ref `goods`) e `output_quantity`, quantas unidades (1 ou mais); sem item e sem qualidade (`item_def_id` vazio e `quality` 0).
## `good_id` e `quantity` são o bem da economia que a ponte destrói (a UMA entrada) e quanto dele; `station_kind`, o `kind` do ponto de interesse onde se fabrica; `duration_minutes`, o tempo da sessão;
## `difficulty`, a dificuldade do uso da habilidade `forging`. A receita é aprendida por marco (`milestone_tier`, o patamar de `forging` que a libera, ou vazio) e/ou por instrutor (`instructor_occupation_id`, o ofício que ensina, e `instructor_price`, o que cobra; vazio e 0 quando não há). Valores [HIP], só em dados.

var id: String
var item_def_id: String
var good_id: String
var quantity: int
var quality: int
## A saída em bem (só na receita de bem): vazio e 0 na receita de item.
var output_good_id: String = ""
var output_quantity: int = 0
var station_kind: String
var duration_minutes: int
var difficulty: int
var milestone_tier: String
var instructor_occupation_id: String
var instructor_price: int


## Monta a partir de um registro JÁ validado pelo esquema e pelas regras de linha do `ForgeRecipeLoader`: toda coluna comum presente e do tipo certo, e a saída de UMA só forma (as colunas da outra forma ficam de fora).
func _init(record: Dictionary) -> void:
	id = str(record["id"])
	item_def_id = str(record.get("item_def_id", ""))
	good_id = str(record["good_id"])
	quantity = int(record["quantity"])
	quality = int(record.get("quality", 0))
	output_good_id = str(record.get("output_good_id", ""))
	output_quantity = int(record.get("output_quantity", 0))
	station_kind = str(record["station_kind"])
	duration_minutes = int(record["duration_minutes"])
	difficulty = int(record["difficulty"])
	milestone_tier = str(record["milestone_tier"])
	instructor_occupation_id = str(record["instructor_occupation_id"])
	instructor_price = int(record["instructor_price"])


## A receita é de BEM (a saída é `output_good_id`), e não de item.
func produces_good() -> bool:
	return not output_good_id.is_empty()


## O registro de volta, com as mesmas colunas do arquivo: prova que cada coluna foi para o seu campo. A receita de item devolve as 11 colunas de sempre; a de bem devolve as suas (sem `item_def_id` nem `quality`, com `output_good_id` e `output_quantity`).
func to_record() -> Dictionary:
	if produces_good():
		return {
			"id": id,
			"good_id": good_id,
			"quantity": quantity,
			"output_good_id": output_good_id,
			"output_quantity": output_quantity,
			"station_kind": station_kind,
			"duration_minutes": duration_minutes,
			"difficulty": difficulty,
			"milestone_tier": milestone_tier,
			"instructor_occupation_id": instructor_occupation_id,
			"instructor_price": instructor_price,
		}
	return {
		"id": id,
		"item_def_id": item_def_id,
		"good_id": good_id,
		"quantity": quantity,
		"quality": quality,
		"station_kind": station_kind,
		"duration_minutes": duration_minutes,
		"difficulty": difficulty,
		"milestone_tier": milestone_tier,
		"instructor_occupation_id": instructor_occupation_id,
		"instructor_price": instructor_price,
	}
