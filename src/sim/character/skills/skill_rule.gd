class_name SkillRule
extends RefCounted
## A regra PURA das habilidades que progridem por uso (LW-147a; docs/modules/character.md, E6; docs/fase-5/dados.md, `skills.json`): o custo de cada nível, o ganho de um uso, o que acontece quando o uso enche um ou mais níveis e o patamar do nível. Funções estáticas em INTEIROS (AGENTS 4.11), sem estado, E/S, sorteio nem relógio: só CALCULA. Quem guarda nível e pontos é o estado do `character` (LW-147b), que chama a regra com o que leu. Todo número vem do `SkillDef` (dados); a FORMA da conta é [PROPOSTA]: o contrato só exige que o ganho diminua com o nível e que a dificuldade acima do nível renda mais.
## Convenções: `level` vai de 0 a `max_level`; `points` são os pontos JÁ acumulados rumo ao PRÓXIMO nível (menos que o custo dele); a dificuldade usa a escala do nível e é encostada em 0 e `max_level`. Divisão arredonda para BAIXO (`IntMath.floor_div`).

## Os ids dos patamares (os mesmos de `gather_tiers.json`, contrato 3).
const TIER_APPRENTICE: String = "apprentice"
const TIER_PROFESSIONAL: String = "professional"
const TIER_MASTER: String = "master"
## A base das porcentagens dos dados (100 = 100%).
const PERCENT_BASE: int = 100


## O que um uso fez: nível e pontos DEPOIS dele, o ganho do uso e quantos níveis subiram (0 = nenhum; um uso pode subir vários).
class Outcome:
	extends RefCounted

	var level: int = 0
	var points: int = 0
	var gain: int = 0
	var levels_gained: int = 0


## Pontos para passar do nível `level` ao seguinte: `cost_base + cost_step × level` (cada nível custa mais: retorno decrescente, GDD 6.4). No teto não há próximo nível: 0.
static func cost_to_next(def: SkillDef, level: int) -> int:
	if level >= def.max_level:
		return 0
	return def.cost_base + def.cost_step * level


## O ganho de UM uso: `gain_base` vezes o fator da dificuldade, nunca abaixo de `min_gain`. Dificuldade igual ao nível: fator de 100%. ACIMA: soma `harder_bonus_pct` por ponto de diferença. ABAIXO: tira `easier_penalty_pct` por ponto (o fator até fica negativo, mas o piso `min_gain` vale). Com a dificuldade fixa, subir de nível só aproxima e depois afasta o nível dela: o ganho nunca sobe com o nível.
static func gain_for_use(def: SkillDef, level: int, difficulty: int) -> int:
	var gap: int = clampi(difficulty, 0, def.max_level) - level
	var factor_pct: int = PERCENT_BASE
	if gap > 0:
		factor_pct += def.harder_bonus_pct * gap
	elif gap < 0:
		factor_pct += def.easier_penalty_pct * gap
	return maxi(def.min_gain, IntMath.floor_div(def.gain_base * factor_pct, PERCENT_BASE))


## Registra UM uso: soma o ganho aos pontos e sobe quantos níveis eles pagarem (vários, se for o caso), levando o resto para o nível novo. No teto não há mais o que ganhar: o uso não rende e os pontos zeram.
static func apply_use(def: SkillDef, level: int, points: int, difficulty: int) -> Outcome:
	var outcome: Outcome = Outcome.new()
	outcome.level = mini(level, def.max_level)
	if outcome.level >= def.max_level:
		return outcome
	outcome.gain = gain_for_use(def, outcome.level, difficulty)
	outcome.points = points + outcome.gain
	while outcome.level < def.max_level and outcome.points >= cost_to_next(def, outcome.level):
		outcome.points -= cost_to_next(def, outcome.level)
		outcome.level += 1
		outcome.levels_gained += 1
	if outcome.level >= def.max_level:
		outcome.points = 0
	return outcome


## O patamar do nível: Mestre a partir de `master_level`, Profissional a partir de `professional_level` e Aprendiz abaixo.
static func tier_of(def: SkillDef, level: int) -> String:
	if level >= def.master_level:
		return TIER_MASTER
	if level >= def.professional_level:
		return TIER_PROFESSIONAL
	return TIER_APPRENTICE
