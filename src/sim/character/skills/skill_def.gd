class_name SkillDef
extends RefCounted
## Definição de uma habilidade que progride por uso (LW-147a; docs/modules/character.md, E6; docs/fase-5/dados.md, `skills.json`), SÓ LEITURA depois de montada: o `SkillDefsLoader` valida e cria. Todo número vem de dados [HIP] e é inteiro (AGENTS 4.11); a conta que os usa é a `SkillRule`.

var id: String
var name_key: String
## O nível máximo (o teto): 1 ou mais.
var max_level: int
## Pontos para passar do nível `n` ao seguinte: `cost_base + cost_step × n`.
var cost_base: int
var cost_step: int
## Pontos ganhos por uso quando a dificuldade é IGUAL ao nível; o ganho nunca cai abaixo de `min_gain`.
var gain_base: int
var min_gain: int
## Por ponto de dificuldade ACIMA do nível o ganho sobe `harder_bonus_pct` por cento; por ponto ABAIXO cai `easier_penalty_pct` por cento (0 a 100).
var harder_bonus_pct: int
var easier_penalty_pct: int
## O nível a partir do qual a habilidade é Profissional e Mestre; abaixo do primeiro, Aprendiz.
var professional_level: int
var master_level: int


## `record`: a linha de `skills.json` já validada (todas as colunas presentes e inteiras onde o esquema manda).
func _init(record: Dictionary) -> void:
	id = str(record["id"])
	name_key = str(record["name_key"])
	max_level = record["max_level"]
	cost_base = record["cost_base"]
	cost_step = record["cost_step"]
	gain_base = record["gain_base"]
	min_gain = record["min_gain"]
	harder_bonus_pct = record["harder_bonus_pct"]
	easier_penalty_pct = record["easier_penalty_pct"]
	professional_level = record["professional_level"]
	master_level = record["master_level"]


## A linha no formato do arquivo: reescrita e relida pelo carregador, dá o mesmo objeto (a inversa do construtor).
func to_record() -> Dictionary:
	return {"id": id, "name_key": name_key, "max_level": max_level, "cost_base": cost_base, "cost_step": cost_step, "gain_base": gain_base, "harder_bonus_pct": harder_bonus_pct, "easier_penalty_pct": easier_penalty_pct, "min_gain": min_gain, "professional_level": professional_level, "master_level": master_level}
