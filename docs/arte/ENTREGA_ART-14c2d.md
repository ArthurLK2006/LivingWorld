# Entrega ART-14c-2d: a prova geométrica dos estados armados (frente artística → Maestro)

07/12/2026. PR em rascunho (base `art-14c-2c-driver`), sem auto-merge. Pela condição do Maestro, a 14c-2c só se integra com esta verde. Não integrar antes da revisão do Maestro e do aceite visual de Arthur.

## 1. PR e commit
Ramo `art-14c-2d-geometria`, empilhado na 14c-2c (`8efe3f9f`).

## 2. Arquivos
- `tests/unit/test_character_armed_states_geometry.gd` (+ `.uid`), novo: 2 testes (20 verificações, ~22 s).
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`, `docs/arte/ESTADOS_DE_ANIMACAO.md` e este arquivo.
- Nenhum código de jogo, dado ou asset muda. Tamanho (sem comentário, linha em branco nem `.uid`): 178 linhas.

## 3. O que a prova mostra (guerreira e espada reais; 60 amostras por segundo, 480 no ataque, do primeiro ao último instante; pele calculada na CPU)
| Clipe | Amostras em que guarda ou lâmina atravessam o corpo |
|---|---|
| `sword_idle`, `sword_walk`, `sword_jog`, `sword_attack` | 0 |
| `walk` cru, com a mesma espada (controle) | 31 de 82 |
| `jog` cru, com a mesma espada (controle) | 58 de 58 |

Pé de apoio: composto igual ao cru (walk 0,986 m/s; jog 5,872 m/s), a até 3% da receita (0,99 e 5,87).

## 4. Verificações
- Os 2 testes passam; mutante (driver compondo sem travar o braço) reprovado (31 e 58 amostras atravessando em `sword_walk` e `sword_jog`).
- `tools/check_all`: VERDE em `049b3112`: 444 scripts, 3.504 testes (3.496 passando, 8 pendentes do Ice Warrior), 394.419 verificações, sem avisos (909 scripts).
- Revisão independente: 1 revisão, com 2 achados importantes (a exclusão de 14 cm escondia travessia em coxa e pelve; 60 amostras por segundo é ralo no golpe) e 1 menor (faltava o último instante), corrigidos e confirmados pelo mesmo revisor; nenhum bloqueante.
- Sem janela do Godot.

## 5. Limites
- Fica fora só o que é inteiramente da mão da arma (mão e dedos), que envolve o cabo de propósito; o cabo abaixo da guarda não é conferido.
- Não confere a lâmina contra o chão: no fim do golpe ela entra no chão (até 13,9 cm na medição da demonstração), decisão pendente no aceite de Arthur.
- Vale para a guerreira, esta espada e este encaixe; outro corpo ou arma pede a prova de novo.
- A medida vai num sentido (arestas da arma contra faces do corpo); o inverso deu zero nos clipes armados numa sonda do revisor, mas não está no teste.
- Nas PASSAGENS entre desarmado e armado a lâmina toca o corpo por pouco tempo (medido em 8 fases do ciclo, a 60 quadros por segundo): correndo, até 4 quadros (67 ms) ao sacar e 4 ao guardar; andando, até 2 ao sacar; parado, até 1 ao sacar; ao guardar parado ou andando, nenhum. É o momento em que a arma aparece ou some enquanto o braço ainda mistura. Opção, se incomodar no aceite: prender um pouco depois e soltar um pouco antes (mudança no driver, não feita). O teste não cobre as passagens.

## 6. Autorizações necessárias
Aceite visual de Arthur e merge.
