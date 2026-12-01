class_name CharacterState
extends RefCounted
## Estado lógico mínimo de um personagem (LW-035): posição em metros e orientação em radianos.
## Só dados; quem guarda e valida é o CharacterModule. O corpo físico pertence à apresentação.

var position: Vector3
## Radianos, número finito, guardado como veio (sem normalizar).
var yaw: float
## O progresso das habilidades JÁ USADAS (id da habilidade -> nível e pontos; LW-147b). Uma habilidade nunca usada não tem linha aqui: vale o nível inicial dos dados com 0 pontos. Vazio num jogo novo: por isso o save e o hash não mudam enquanto ninguém usa nada.
var skills: Dictionary[String, SkillProgress] = {}
## As instâncias de item do personagem, por `item_id` (LW-148 parte 2a; o "inventário"). Vazio num jogo novo: por isso o save e o hash não mudam enquanto ninguém tem item.
var items: Dictionary[int, ItemInstance] = {}
## O que está EQUIPADO (LW-148 parte 2b): slot (`weapon` ou `armor`) -> `item_id` de uma instância que continua em `items` (equipar não a tira do inventário nem muda o peso). Vazio num jogo novo e enquanto ninguém equipa nada: por isso o save e o hash não mudam.
var equipped: Dictionary[String, int] = {}
## O id da origem com que nasceu (`origin_<nome>`; LW-149b; só narrativa: nada mais depende dela). Vazio = sem origem (o módulo sem catálogo de origens, ou um save de antes da LW-149b): por isso o save e o hash não mudam enquanto ninguém tem origem.
var origin_id: String = ""
## As receitas de fabricação que o ator aprendeu com um INSTRUTOR (LW-148 T3; `recipe_id` de `forge_recipes.json`). Vazio num jogo novo e enquanto ninguém ensina nada: por isso o save e o hash não mudam. O MARCO não entra aqui (é derivado do patamar de `forging` e nunca é salvo).
var learned_recipes: Array[String] = []


func _init(start_position: Vector3, start_yaw: float) -> void:
	position = start_position
	yaw = start_yaw
