class_name ItemDef
extends RefCounted
## Definição de um item de equipamento (LW-148, parte 1; docs/modules/character.md, E2; docs/fase-5/dados.md, `items.json`), SÓ LEITURA depois de montada: o `ItemDefsLoader` valida e cria. É a DEFINIÇÃO, não a instância (a instância, com qualidade e durabilidade próprias, é do estado do `character`, parte 2). Todo número vem de dados [HIP] e é inteiro (AGENTS 4.11); as contas que os usam são da `ItemRule`.

## Os dois slots do v0.1 e as duas raridades (decisão 13; o catálogo do v0.1 só tem `common`).
const SLOT_WEAPON: String = "weapon"
const SLOT_ARMOR: String = "armor"
const RARITY_COMMON: String = "common"
const RARITY_RARE: String = "rare"

## `item_<nome>`: é também o `def_id` da instância.
var id: String
var name_key: String
## `weapon` ou `armor`.
var slot: String
## O id da linha de `weapons.json` (se `weapon`) ou de `armors.json` (se `armor`), que nascem no contrato 2: aqui é só texto, a referência NÃO é conferida.
var combat_def_id: String
## O peso da instância, na mesma unidade dos bens (0 ou mais).
var weight: int
## O valor de partida da recompra (1 ou mais).
var base_value: int
## O teto da durabilidade, com o qual a instância nasce (1 ou mais).
var durability_max: int
## `common` ou `rare`: é da definição, não da instância.
var rarity: String


## `record`: a linha de `items.json` já validada (todas as colunas presentes e do tipo que o esquema manda).
func _init(record: Dictionary) -> void:
	id = str(record["id"])
	name_key = str(record["name_key"])
	slot = str(record["slot"])
	combat_def_id = str(record["combat_def_id"])
	weight = record["weight"]
	base_value = record["base_value"]
	durability_max = record["durability_max"]
	rarity = str(record["rarity"])


## A linha no formato do arquivo: reescrita e relida pelo carregador, dá o mesmo objeto (a inversa do construtor).
func to_record() -> Dictionary:
	return {"id": id, "name_key": name_key, "slot": slot, "combat_def_id": combat_def_id, "weight": weight, "base_value": base_value, "durability_max": durability_max, "rarity": rarity}


## Uma faixa do nível de qualidade (`quality_tiers.json`; decisão 13): vale da `min_quality` dela até a anterior à da faixa seguinte (a última, até 100). As faixas são [HIP] e só existem em dados.
class QualityTier:
	extends RefCounted

	var id: String
	var name_key: String
	## O menor `quality` (1 a 100) que já é desta faixa.
	var min_quality: int
	## O multiplicador do valor da peça nesta faixa, em pontos-base (contrato 5, C5-T1; docs/modules/economy.md, 18.12): 10000 = o `base_value` sem ajuste, de 1 a 100000 [HIP]. Só LEITURA: a conta do `item_value` (`max(1, floor(base_value × value_bp / 10000))`) é da C5-T2.
	var value_bp: int

	## `record`: a linha de `quality_tiers.json` já validada.
	func _init(record: Dictionary) -> void:
		id = str(record["id"])
		name_key = str(record["name_key"])
		min_quality = record["min_quality"]
		value_bp = record["value_bp"]

	func to_record() -> Dictionary:
		return {"id": id, "name_key": name_key, "min_quality": min_quality, "value_bp": value_bp}
