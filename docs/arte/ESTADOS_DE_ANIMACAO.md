# Estados de animação do personagem: como usar

Guia curto do sistema da ART-14c. O contrato (o que cada peça garante) é `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`; aqui está o uso. Nada disto está ligado ao jogo ainda.

## Peças
| Peça | O que faz |
|---|---|
| `armed_states.json` (`ArmedStance`) | Dado de uma postura armada: arquivo e clipes armados, instante do contato, ossos travados no andar e no correr, velocidades e misturas. |
| `ClipCompose.hold_bones` | Gera o andar e o correr armados: o clipe de movimento com o braço da arma preso na pose de parado armado. |
| `CharacterStateMachine` | Pura. Recebe o que o corpo faz e devolve clipe, escala, mistura e instante. |
| `CharacterStateDriver` | Aplica a escolha num `CharacterAssembler` e prende ou solta a arma. |
| `.attach.json` (`WeaponAttach`) | Onde a arma fica no osso (um por arma). |

## Usar num personagem
1. Monte o personagem (`CharacterAssembler.build`). Para a trava de chão, chame antes `montador.set_ground_contacts("res://assets/characters/lwae/guerreira/boots.ground.json")`; ela vale para esse `build` e para o `bind` seguinte.
2. Carregue a postura (`ArmedStance.load_file(caminho, "sword").stance`) e o encaixe (`WeaponAttach.load_file(caminho).attach`).
3. `driver.bind(montador, postura, cena_da_arma, encaixe)`, ou com `postura.jump` no fim para o salto (ART-14e): falso se algo faltar, sem mudar nada. Um `bind` aceito deixa o personagem sem arma: a arma passa a ser do driver.
4. A cada quadro, `driver.update(intent, delta)`, com `intent` = arma na mão, velocidade do corpo (m/s), fase do golpe, decorrido e duração da fase (s) e, para o salto, se está fora do chão (`not corpo.is_on_floor()`) e a velocidade vertical (`corpo.velocity.y`); com o jogo pausado, `delta` 0.
5. Depois de montar o personagem de novo, chame `bind` outra vez (até lá, `update` dá falso). Para trocar a arma ou voltar a um personagem já ligado, também: monte-o de novo antes do `bind` (as chaves da postura já existem nele).

A partir do combate (mapa combinado com o Maestro; quem liga ao jogo é ele; os nomes são os da integração de combate, ainda fora do `main`): arma na mão = `weapon_id != "weapon_fists"`; fase = `BridgePlayerCombatReplies.PHASE_*`; duração = `prepare_ms` ou `recover_ms` da habilidade do golpe; decorrido = duração - (`phase_ends_ms` - `now_ms`); a fase especial é ignorada.

## O que se vê
- Sem arma: parado, andar e correr dos clipes do catálogo.
- Armado: parado com a espada em guarda; andar e correr com o braço da arma firme na pose de guarda e as pernas iguais às do andar sem arma.
- Golpe: o contato cai no fim da preparação, qualquer que seja a duração da habilidade; a recuperação leva o resto do movimento.
- Não há clipe de sacar nem de guardar: a arma aparece e some.
- Salto (com `jump` no `bind`): impulso e encolhimento no ar, aterrissagem com agachamento quando parado e curtíssima quando andando; um degrau não dispara nada.

## Outra arma ou outra postura
- Mesma postura, outra espada: um `.attach.json` novo ao lado do GLB dela.
- Outra postura (arco, cajado, escudo): nova entrada em `armed_states.json` com os clipes dela e as velocidades medidas no corpo que a usa; o código não muda.
- Outro corpo: meça de novo as velocidades do pé de apoio e ponha numa receita própria.

## Limites
- Uma postura (espada de uma mão) e o corpo da guerreira; as velocidades e o instante do contato são [HIP].
- A lâmina fica fora do corpo nos quatro clipes armados (prova em `tests/unit/test_character_armed_states_geometry.gd`, na guerreira; outro corpo ou arma pede a prova de novo). Nas PASSAGENS entre desarmado e armado a lâmina toca o corpo por pouco tempo (medido em 8 fases do ciclo, a 60 quadros por segundo): correndo, até 4 quadros (67 ms) ao sacar e 4 ao guardar; andando, até 2 ao sacar; parado, até 1 ao sacar; ao guardar parado ou andando, nenhum.
- No fim do golpe a lâmina entra no chão (até 13,9 cm na medição da demonstração).
- Na aterrissagem parada com a espada, a ponta passa até 4,9 cm do chão por cerca de 0,15 s.
- Sem golpe recebido, morte, rolamento, agachar nem magia.
- A trava de chão é opcional (só com `set_ground_contacts`; sem ela a sola afunda 2,0 cm parado e 3,6 cm andando; os clipes do salto têm sempre a trava de piso) e firma o pé no plano do próprio personagem, não no terreno inclinado. No golpe a sola fica entre -0,6 e +0,9 cm.
