class_name KitEntry
extends RefCounted
## Uma linha do kit inicial do personagem (LW-149a; docs/modules/character.md, E6; docs/fase-5/dados.md, `starting_kit.json`), SÓ LEITURA depois de montada: o `StartingKitLoader` valida e cria. É a RECEITA ("`count` instâncias de `item_def_id`, cada uma com esta `quality`"), não a instância: criar as instâncias no jogo novo é da LW-149b (por `request_create_item`). O kit é UM SÓ, igual em toda origem: não há coluna de origem.

## `kit__<item>`: o prefixo mais o `item_def_id`.
var id: String
## O id de uma linha de `items.json` (`item_<nome>`).
var item_def_id: String
## Quantas instâncias nascem (1 a 1.000; a instância não empilha, então são `count` instâncias separadas).
var count: int
## A qualidade com que nascem (1 a 100; a faixa vem de `quality_tiers.json`) [HIP].
var quality: int


## `record`: a linha de `starting_kit.json` já validada (todas as colunas presentes e do tipo que o esquema manda).
func _init(record: Dictionary) -> void:
	id = str(record["id"])
	item_def_id = str(record["item_def_id"])
	count = record["count"]
	quality = record["quality"]


## A linha no formato do arquivo: reescrita e relida pelo carregador, dá o mesmo objeto (a inversa do construtor).
func to_record() -> Dictionary:
	return {"id": id, "item_def_id": item_def_id, "count": count, "quality": quality}
