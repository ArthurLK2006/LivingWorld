# Entrega ART-14c-2b: a máquina de estados do personagem (frente artística → Maestro)

07/12/2026. PR em rascunho (base `art-14c-2a-receita`), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só uma classe pura (sem Node) e o teste dela; nada aqui liga animação armada ao jogo.

## 1. PR e commit
Ramo `art-14c-2b-maquina` (base `0c8f7a3b`, a ponta do `art-14c-2a-receita` quando ele foi aberto) · máquina e testes `d41190c4` · correções da revisão independente e os documentos `158920c1` · este arquivo no commit seguinte.

## 2. Arquivos alterados
- `src/presentation/world_view/characters/character_state_machine.gd` (+ `.uid`), novo: `CharacterStateMachine` (`step(intent, delta) -> Choice`, `reset()`, as classes `Intent` e `Choice`).
- `tests/unit/test_character_state_machine.gd` (+ `.uid`), novo: 10 testes, 635 asserts.
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` (status, assinatura e histerese) e o parágrafo único de `docs/modules/presentation.md`.
- Nada em `data/`, `assets/`, simulação, ponte, saves, `project.godot`, `tools/check_*` nem em teste existente.
- Tamanho (AGENTS 5.2, sem comentário, linha em branco nem `.uid`): 81 linhas em `src` + 193 em testes = 274.

## 3. Contratos afetados
Nenhum contrato existente muda. A entrada da máquina é a combinada com o Maestro (06/12): arma na mão, velocidade do corpo, fase do golpe (`IDLE`, `PREPARING`, `RECOVERING`), decorrido e duração; quem mapeia os valores da ponte é quem ligar o driver ao jogo (Maestro). O `peek_combat_hud` não é chamado nem tocado.

## 4. Asset e licença
Nenhum asset novo e nenhuma licença muda.

## 5. Testes
- `test_character_state_machine.gd`: a tabela de entradas e saídas (parado, andar, correr, armado e desarmado), o contato do golpe nos 4 tempos de habilidade (200 a 1.100 ms) com PREPARING e RECOVERING contínuos, a histerese walk <-> jog e as trocas imediatas, a mistura de cada tipo de troca, determinismo, `reset()`, fase desconhecida e postura com um só andar.
- `tools/check_all`: VERDE em `158920c1`: 441 scripts, 3.482 testes, 3.474 aprovados, 8 pendentes (o modelo Ice Warrior, fora do Git), 393.901 asserções, 984 s; GDScript sem avisos (905 scripts). PR empilhado: sem CI do GitHub (o workflow só roda com base no `main`).
- Mutantes (um ponto por vez): 26, 25 mortos. Sobreviveu o M20 (o `reset()` zerar a espera), equivalente: depois do `reset()` o clipe é vazio e a primeira chamada não espera.
- Revisão independente (revisor de contexto novo, só leitura): sem bloqueio nem importante; cinco menores, todos aplicados (sacar no mesmo clipe-base reinicia a espera; sem espera depois do `reset()` com o mesmo `drawn`; fase desconhecida não é golpe; postura de um só andar nunca troca; o comentário e os documentos dizem quem liga o quê).
- Sem janela do Godot (tudo `--headless`).

## 6. Desempenho disponível
Não medido. `step` é O(1) e aloca só objetos pequenos por chamada (a escolha, a do `CharacterLocomotion.pick` e a chave).

## 7. Pendências técnicas
- `MIN_DWELL_S` 0,25 s é [HIP]: só o jogo mostra se o andar treme ou fica preso perto da troca (~2,85 m/s na guerreira).
- A máquina não conhece a fase SPECIAL do combate (decisão do Maestro: ignorada).
- A escala muda a cada chamada com a velocidade do corpo; o driver (14c-2c) só a aplica depois que a mistura da troca acaba (ver o contrato).

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Merge. Sem aceite visual neste PR (nada visível muda) e sem arquivo protegido.

## 9. Possíveis conflitos
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` e o parágrafo de `docs/modules/presentation.md`: atualizados pelos PRs da pilha.
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
