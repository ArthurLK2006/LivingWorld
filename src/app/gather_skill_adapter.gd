class_name GatherSkillAdapter
extends RefCounted
## Adaptador da coleta (LW-160d1; contrato docs/modules/economy.md, 18.10, item "Evento novo `GoodsGathered`"; docs/modules/app.md, A7; DEC-246): liga a economia ao `character` sem que um cite o outro (regra 4.17 do AGENTS). Assina o evento `GoodsGathered`, TIPADO (os campos vêm da classe: nada é lido por nome), e chama o comando PÚBLICO `CharacterModule.request_use_skill(owner_id, "gathering", difficulty)`: UM uso da habilidade por coleta entregue, com a dificuldade do nó. É a primeira classe desse tipo em `src/app/` (o contrato 4 usará o mesmo caminho para o `GoodsForged`).
## O jogador é um personagem do `character` com o MESMO ID de ator que o dono dele na economia (`BridgePlayerEconomy`), por isso o `actor_id` é o `owner_id` do evento. SEM regra de jogo: a conta do ganho (pontos, níveis e patamar) é da `SkillRule`, no `character`; aqui só se repassa o que o evento diz. SEM estado salvo: o adaptador guarda só o id da assinatura. O resultado do comando é IGNORADO de propósito: a coleta JÁ foi entregue pela economia, e sem catálogo de habilidades (ou com ator desconhecido) o `character` recusa sem alterar nada, então nada quebra.
## O `GameModules.register` cria o adaptador depois dos módulos `character` e `economy` e o guarda no campo `gather_skill_adapter`. A assinatura nasce no construtor e cai junto com o barramento no fim do mundo (`SimulationRunner.finish`); `release()` a cancela antes disso, se o dono do jogo quiser.

## O tipo do evento que o adaptador ouve (o `type` do `GoodsGathered`), assinado pelo NOME como a economia assina os eventos que ouve.
const GOODS_GATHERED: String = "GoodsGathered"
## O id da habilidade da coleta no catálogo do `character` (`data/character/skills.json`; docs/fase-5/dados.md).
const SKILL_ID: String = "gathering"

var _events: EventBus
var _character: CharacterModule
var _subscription: int = EventBus.NO_SUBSCRIPTION


func _init(events: EventBus, character: CharacterModule) -> void:
	_events = events
	_character = character
	# O ouvinte é uma lambda que cita `self`, e isso SEGURA o adaptador vivo (um `Callable` comum guarda só o id do objeto): sem isso o adaptador (RefCounted) seria liberado assim que o `GameModules` que o criou fosse descartado, e o barramento acusaria "ouvinte inválido" e deixaria de ligar a coleta à habilidade.
	_subscription = _events.subscribe(GOODS_GATHERED, func(event: SimEvent) -> void: _on_goods_gathered(event))


## Cancela a assinatura: depois disso o evento não chama mais o comando. Chamar de novo não faz nada.
func release() -> void:
	if _subscription != EventBus.NO_SUBSCRIPTION:
		_events.unsubscribe(_subscription)
		_subscription = EventBus.NO_SUBSCRIPTION


## Um evento que não é um `GoodsGathered` (outra classe com o mesmo nome de tipo) é ignorado: só a classe tipada vale.
func _on_goods_gathered(event: SimEvent) -> void:
	var gathered: GoodsGathered = event as GoodsGathered
	if gathered == null:
		return
	_character.request_use_skill(gathered.owner_id, SKILL_ID, gathered.difficulty)
