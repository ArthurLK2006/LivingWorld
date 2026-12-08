# Entrega ART-14d: trava de chão nos personagens em peças (frente artística → Maestro)

07/12/2026. PR em rascunho (base `art-14c-2d-geometria`), sem auto-merge. Pela sua condição, integra só depois do aceite visual de Arthur.

## 1. PR e commit
Ramo `art-14d-trava-de-chao`, empilhado na 14c-2d. Código e testes: `d37bc898`, `e93c8eb2` e `86aa5680` (os achados da revisão).

## 2. Arquivos
- `src/presentation/world_view/characters/ground_contacts.gd` (+ `.uid`), novo: leitura fechada do `<bota>.ground.json`.
- `character_assembler.gd`: `set_ground_contacts`, `ground_options` e a trava no `build` e no `add_clips`. `character_state_driver.gd`: idle e golpe armados com a mesma trava.
- `tools/assets/measure_ground_contacts.gd` (+ `.uid`), novo: gera o JSON a partir do `boots.glb`.
- `assets/characters/lwae/guerreira/boots.ground.json` (527 bytes), com linha no manifesto.
- `tests/unit/test_character_ground_contacts.gd` (+ `.uid`), novo: 8 testes (746 verificações).
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`, `ESTADOS_DE_ANIMACAO.md`, `MANIFESTO_LICENCAS.md`, uma frase em `docs/modules/presentation.md` e este arquivo.
- Nada em `sim`, `data/`, catálogo ou hashes. Tamanho (sem comentário, linha em branco, `.uid` nem docs): 406 linhas.

## 3. Suas 5 condições
1. Só apresentação; sem a chamada, os clipes são os de antes (testado).
2. JSON versionado, fechado e validado; ausente, inválido ou chamada depois do `build`: falso, aviso com o motivo, nada muda (testado).
3. A chamada vale só para o próximo `build` (testado).
4. O gerador está no repositório e o teste confere que o JSON versionado é a saída dele; sola medida com controle negativo.
5. O contrato diz o limite (plano do próprio personagem; terreno inclinado ou degrau fica fora).

Clipes: trava completa em `idle`, `walk`, `talk`, `interact` e `pick_up` (os dois pés ficam no chão no clipe inteiro); só de piso no `jog`.

## 4. Medido na guerreira (ponto mais baixo das botas, em cm; 60 amostras por segundo)
| Clipe | Sem a trava (mín.) | Com a trava |
|---|---|---|
| idle | -2,04 | -0,40 a -0,33 |
| walk | -3,56 | -0,30 a +0,60 |
| talk | -2,05 | -0,39 a -0,31 |
| interact | -2,01 | -0,40 a -0,33 |
| pick_up | -1,97 | -0,57 a -0,27 |
| idle armado | -2,06 | -0,25 a -0,04 |
| golpe armado | -2,45 | -0,41 a +0,88 (a 480 amostras: -0,55 a +0,88) |
| jog (só piso) | -0,65 | +0,77 a +20,94 (fase aérea mantida) |

## 5. Verificações
- Teste novo: 8 de 8 (746 verificações). Os dois mutantes do revisor (jog sem a trava de piso; jog a 30 amostras por segundo) são reprovados.
- `tools/check_gdscript_warnings`: sem avisos (912 scripts).
- `tools/check_all`: VERDE em `86aa5680`: 445 scripts, 3.512 testes (3.504 passando, 8 pendentes do Ice Warrior), 395.166 verificações, sem avisos (912 scripts).
- Revisão independente: nenhum bloqueante; 1 importante (o teste do jog não percebia a falta da trava de piso) e 2 menores (a taxa de 60 amostras do jog e o idle armado sem proteção), os três corrigidos no teste. O revisor confirmou o gerador byte a byte e rodou os outros 39 arquivos de teste de personagem, composição e arma.
- Montagem com a trava: de 16 para 28 ms (uma única medida do revisor); só para quem chama `set_ground_contacts`.
- Com a trava ligada, a prova da lâmina da 14c-2d, repetida à mão, segue com 0 travessias nos quatro clipes armados.
- Sem janela do Godot.

## 6. Limites
- O pé é firmado no plano do próprio personagem, não no terreno.
- No `jog`, o apoio mais baixo fica a 0,77 cm do chão (sem a trava, -0,65): o pé quase não toca; olhar no aceite visual.
- Com a trava, os clipes armados do driver são retargetados a 60 chaves por segundo (a 30, o golpe passava 0,07 cm do critério).
- Trocar a bota em tempo de execução não refaz os clipes: `clear()`, `set_ground_contacts` e `build`.
- O jogo ainda não chama a trava (ligar é seu, depois da Prova 1 e da avaliação de Arthur).

## 7. Autorizações necessárias
Aceite visual de Arthur e merge.
