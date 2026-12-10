# Entrega ART-14e: salto animado do personagem (frente artística → Maestro)

08/12/2026. PR em rascunho (base `art-14d-trava-de-chao`), sem auto-merge. Pedido de Arthur (07/12): ele aprovou visualmente a guerreira na demonstração e o pulo era a única coisa ruim.

## 1. PR e commit
Ramo `art-14e-pulo`, empilhado na ART-14d (#329). Traz junto o merge do P44 (#322): sem ele não havia onde pôr o clipe (71.536 bytes livres no teto de 20 MiB). Código e testes: `9e6d8b2b` e `97d37c51` (achados da revisão).

## 2. Arquivos
- `character_state_machine.gd` (estados `jump_start`, `jump_air`, `jump_land`), `character_state_driver.gd` (salto opcional no `bind`) e `armed_stance.gd` (bloco `jump` da receita).
- `animations/UAL1_Jump_Subset.glb` (+ `.import`; 230.784 bytes; mesma UAL CC0 já registrada), `armed_states.json`, README e manifesto.
- `tools/assets/process_quaternius.gd` (`--jump`).
- Testes: casos novos em 5 arquivos existentes; nenhuma asserção removida ou afrouxada.
- `CONTRATO_ESTADOS_ANIMACAO.md`, `ESTADOS_DE_ANIMACAO.md` e este arquivo.
- Nada em `sim`, `data/`, catálogo, montador, física do jogador ou hashes. Tamanho sem comentário e linha em branco: 408 linhas (src 141, testes 245, ferramenta 12, receita 10).

## 3. O defeito e a correção
A máquina não tinha estado de salto: escolhia parada, andar ou correr só pela velocidade horizontal, e a figura fazia isso no ar. Agora, com `stance.jump` entregue ao `bind`:
- saltou: a saída acompanha o tempo no ar (impulso, encolhimento no topo, pernas estendidas na descida);
- tocou o chão parada: aterrissagem inteira com agachamento (0,8 s); andando ou correndo: 0,06 s, para o pé não escorregar;
- queda sem salto: laço de voo depois de 0,12 s (um degrau não dispara nada);
- armada: o mesmo braço travado do andar; o golpe passa à frente do salto.
Sem o parâmetro, chaves e comportamento são os de antes. Física, altura, velocidade e regras do pulo não mudaram.

## 4. Medido na guerreira (ponto mais baixo das botas, cm; 60 amostras por segundo)
| Clipe | Cru, sem trava | Com contatos (jogo) | Sem contatos |
|---|---|---|---|
| saída (a partir de 0,07 s) | -19,8 a +33,3 | -0,1 a +33,3 | mínimo -3,7 |
| ar | -18,2 a -12,3 | 0,0 | mínimo -3,3 |
| aterrissagem | -2,3 a +1,8 | 0,0 a +1,8 | mínimo -2,1 |

Lâmina: não atravessa o corpo em nenhuma amostra dos três clipes armados; na saída e no ar fica a mais de 80 cm do chão.

## 5. Verificações
- `tools/check_gdscript_warnings`: sem avisos (915 scripts).
- `tools/check_all`: VERDE em `97d37c51`: 447 scripts, 3.536 testes (3.528 passando, 8 pendentes do Ice Warrior), 395.703 verificações (os 2 avisos do resumo do GUT são de testes que esta entrega não toca).
- Revisão independente: nenhum bloqueante. Corrigidos: personagem sem contatos recebia o salto sem trava; o `_jumped = false` do toque no chão e a trava só de piso estavam sem proteção de teste. Os três mutantes correspondentes agora são reprovados.
- Demonstração (`28_demo_consolidada`, fora do repositório) sem janela: 10 pulos (parada, andando, correndo, armada parada e correndo), cada um com decolagem e aterrissagem, mais o espaço no controle livre.
- Visual: quadros do driver real somados à altura física, renderizados no Blender sem janela. Sem janela do Godot.

## 6. Limites (sem maquiagem)
- Aterrissagem PARADA com a espada: a ponta passa até 4,9 cm do chão por cerca de 0,15 s no fundo do agachamento. Andando não chega lá.
- No pulo normal (~1,02 s no ar) o laço de voo não aparece: a saída cobre o voo inteiro. Ele serve às quedas longas.
- Não há agachamento antes de decolar: a física lança no mesmo quadro do botão.
- Um personagem montado aceita uma postura com salto por `build` (as chaves `jump_*` sem prefixo já existem depois da primeira).
- No jogo o salto ainda não se vê: nada em `src` usa o driver.

## 7. Para ligar ao jogo (Maestro)
`driver.bind(montador, postura, arma, encaixe, postura.jump)`; no `Intent`, `airborne = not corpo.is_on_floor()` e `vertical_mps = corpo.velocity.y`; com o jogo pausado, `delta` 0.

## 8. Autorizações necessárias
Aceite visual do pulo por Arthur e merge.
