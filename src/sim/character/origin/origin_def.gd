class_name OriginDef
extends RefCounted
## Definição de uma origem do personagem (LW-149a; docs/modules/character.md, E6; docs/fase-5/dados.md, `origins.json`), SÓ LEITURA depois de montada: o `OriginDefsLoader` valida e cria. A origem é EXCLUSIVAMENTE narrativa (3 por lugar de nascimento, DEC-180): define só o local de partida, o nome e o texto de história. Nenhum atributo, bônus, restrição, nível de habilidade, item ou relação inicial vem dela; o kit inicial (`StartingKitLoader`) é um só e não conhece a origem. INERTE até a LW-149b, que aplica a origem no jogo novo.

## Os três lugares de nascimento (vocabulário fechado; cada origem usa um e nenhum se repete).
const KIND_FIELD: String = "field"
const KIND_CITY: String = "city"
const KIND_ROAD: String = "road"

## `origin_<nome>`.
var id: String
## Chave do nome da origem em `data/text/pt_br.json`.
var name_key: String
## `field`, `city` ou `road`.
var birthplace_kind: String
## O id do local (`Place` do `world`) onde o personagem nasce.
var start_place_id: String
## Chave do texto de história (só narrativa) em `data/text/pt_br.json`.
var story_key: String
## Metros: a `position` do `Place` de `start_place_id` (y = a altura do terreno ali). NÃO vem do arquivo: o carregador a copia do local.
var start_position: Vector3


## `record`: a linha de `origins.json` já validada (todas as colunas presentes e do tipo que o esquema manda); `place_position`: a `position` do `Place` de `start_place_id`.
func _init(record: Dictionary, place_position: Vector3) -> void:
	id = str(record["id"])
	name_key = str(record["name_key"])
	birthplace_kind = str(record["birthplace_kind"])
	start_place_id = str(record["start_place_id"])
	story_key = str(record["story_key"])
	start_position = place_position


## A linha no formato do arquivo (sem a posição, que é do local): reescrita e relida pelo carregador, dá o mesmo objeto (a inversa do construtor).
func to_record() -> Dictionary:
	return {"id": id, "name_key": name_key, "birthplace_kind": birthplace_kind, "start_place_id": start_place_id, "story_key": story_key}
