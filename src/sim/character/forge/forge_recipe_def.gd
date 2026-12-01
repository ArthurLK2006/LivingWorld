class_name ForgeRecipeDef
extends RefCounted
## Definição de uma receita de fabricação do jogador (LW-148 T1, contrato 4; docs/fase-5/dados.md, `forge_recipes.json`; docs/modules/economy.md, 18.11): conteúdo de `data/character/forge_recipes.json`, SÓ LEITURA depois de montado (o `ForgeRecipeLoader` valida e cria).
## `item_def_id` é o item que nasce (ref `items`); `good_id` e `quantity`, o bem da economia que a ponte destrói e quanto dele; `quality`, a qualidade BASE da instância (o bônus do patamar de `forging`, em `forge_tiers.json`, soma-se a ela); `station_kind`, o `kind` do ponto de interesse onde se fabrica; `duration_minutes`, o tempo da sessão;
## `difficulty`, a dificuldade do uso da habilidade `forging`. A receita é aprendida por marco (`milestone_tier`, o patamar de `forging` que a libera, ou vazio) e/ou por instrutor (`instructor_occupation_id`, o ofício que ensina, e `instructor_price`, o que cobra; vazio e 0 quando não há). Valores [HIP], só em dados. Nada usa a definição ainda (a T3 liga ao `CharacterModule`).

var id: String
var item_def_id: String
var good_id: String
var quantity: int
var quality: int
var station_kind: String
var duration_minutes: int
var difficulty: int
var milestone_tier: String
var instructor_occupation_id: String
var instructor_price: int


## Monta a partir de um registro JÁ validado pelo esquema (toda coluna presente e do tipo certo).
func _init(record: Dictionary) -> void:
	id = str(record["id"])
	item_def_id = str(record["item_def_id"])
	good_id = str(record["good_id"])
	quantity = int(record["quantity"])
	quality = int(record["quality"])
	station_kind = str(record["station_kind"])
	duration_minutes = int(record["duration_minutes"])
	difficulty = int(record["difficulty"])
	milestone_tier = str(record["milestone_tier"])
	instructor_occupation_id = str(record["instructor_occupation_id"])
	instructor_price = int(record["instructor_price"])


## O registro de volta, com as mesmas colunas do arquivo: prova que cada coluna foi para o seu campo.
func to_record() -> Dictionary:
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
