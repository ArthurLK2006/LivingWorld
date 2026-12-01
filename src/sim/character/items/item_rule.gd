class_name ItemRule
extends RefCounted
## A regra PURA dos itens (LW-148, parte 1; docs/modules/character.md, E1 e E2; docs/fase-5/dados.md, `items.json` e `quality_tiers.json`): o nível de qualidade de um número, a carga (limite duro) e o desgaste. Funções estáticas em INTEIROS (AGENTS 4.11), sem estado, E/S, sorteio nem relógio: só CALCULA. Quem guarda a instância, recusa o pedido e publica `ItemBroken` é o estado do `character` (parte 2); aqui NÃO há evento. As faixas e os números vêm de dados [HIP]; a FORMA das contas segue o contrato (limite exato passa, um a mais é recusado; zero é inoperante).

## A faixa da qualidade da instância (decisão 13): de 1 a 100, inclusive.
const QUALITY_MIN: int = 1
const QUALITY_MAX: int = 100


## O que um desgaste fez: a durabilidade DEPOIS dele (nunca abaixo de 0) e se o item ACABOU de chegar a zero agora (só nesse desgaste: depois, já quebrado, é falso; a base do "`ItemBroken` uma só vez").
class WearOutcome:
	extends RefCounted

	var durability: int = 0
	var just_broke: bool = false


## O id da faixa da qualidade (a de `tier_row_of_quality`); vazio se a qualidade não tem faixa.
static func tier_of_quality(tiers: Array[ItemDef.QualityTier], quality: int) -> String:
	var chosen: ItemDef.QualityTier = tier_row_of_quality(tiers, quality)
	return "" if chosen == null else chosen.id


## A faixa de MAIOR `min_quality` que não passa de `quality` (decisão 13: Comum, Bem-feito e Excelente, nas faixas de `quality_tiers.json`); a ordem do vetor não importa. É a MESMA busca do nível e do `value_bp` (E11). Nula para qualidade fora de 1 a 100 (inválida) e se nenhuma faixa chega à qualidade (o carregador impede: a primeira começa em 1).
static func tier_row_of_quality(tiers: Array[ItemDef.QualityTier], quality: int) -> ItemDef.QualityTier:
	if quality < QUALITY_MIN or quality > QUALITY_MAX:
		return null
	var chosen: ItemDef.QualityTier = null
	for tier: ItemDef.QualityTier in tiers:
		if tier.min_quality <= quality and (chosen == null or tier.min_quality > chosen.min_quality):
			chosen = tier
	return chosen


## O LIMITE DURO da carga (decisão 23): `carried_weight` mais `extra_weight` até `capacity` passa, inclusive o limite exato; UM a mais é recusado (sem lentidão gradual nem penalidade por sobrecarga). Serve igual a instâncias e a bens: quem chama soma o que já carrega (a ponte soma as duas consultas). Peso já carregado ou a acrescentar negativo é inválido e é recusado; capacidade negativa nunca comporta nada (a soma começa em zero).
static func fits_capacity(carried_weight: int, extra_weight: int, capacity: int) -> bool:
	if carried_weight < 0 or extra_weight < 0:
		return false
	return carried_weight + extra_weight <= capacity


## Durabilidade zero = INOPERANTE (decisão 22): o item não equipa nem usa, mas não é destruído e mantém o peso. Negativa não existe e conta como zero.
static func is_operational(durability: int) -> bool:
	return durability > 0


## Gasta `amount` da durabilidade: a nova nunca fica abaixo de 0 (o que passa do zero se perde). `just_broke` só é verdadeiro no desgaste que leva de MAIS que zero a zero; um item já em zero não "quebra" de novo. Desgaste negativo é inválido e não faz nada (reparar é da Expansão D, não do v0.1); `amount` 0 também não muda nada.
static func wear(durability: int, amount: int) -> WearOutcome:
	var outcome: WearOutcome = WearOutcome.new()
	outcome.durability = maxi(durability - maxi(amount, 0), 0)
	outcome.just_broke = durability > 0 and outcome.durability == 0
	return outcome
