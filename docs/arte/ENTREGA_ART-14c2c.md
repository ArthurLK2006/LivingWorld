# Entrega ART-14c-2c: o driver dos estados do personagem (frente artística → Maestro)

07/12/2026. PR em rascunho (base `art-14c-2b-maquina`), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Liga a máquina ao montador; **nada liga o driver ao jogo**.

## 1. PR e commit
Ramo `art-14c-2c-driver` · base `158920c1` (14c-2b) mais a junção de `art-14b-armed-clips` (#308) em `48a9f18a`, que traz o `UAL1_Armed_Subset.glb` · código e testes `8efe3f9f` · este arquivo no commit seguinte. Como o ramo junta o #308, o diff contra a base mostra também o #308: o que é desta entrega é o `8efe3f9f`.

## 2. Arquivos alterados
- `src/presentation/world_view/characters/character_state_driver.gd` (+ `.uid`), novo: `CharacterStateDriver` (`bind`, `update`, `reset`).
- `tests/unit/test_character_state_driver.gd` (+ `.uid`), novo: 10 testes (335 verificações).
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` (status e "como ficou"), o parágrafo único de `docs/modules/presentation.md`, `docs/arte/ESTADOS_DE_ANIMACAO.md` (guia de uso, novo) e duas frases do manifesto (a receita e o total do diretório com a 14b e a 14c-2a).
- Nada em `data/`, simulação, ponte, saves, `project.godot`, `tools/check_*` nem em teste existente.
- Tamanho (AGENTS 5.2, sem comentário, linha em branco nem `.uid`): 399 linhas (driver 101, teste 298): acima do alvo de ~300, dentro da tolerância de 450.

## 3. Contratos afetados
Nenhum contrato existente muda. A assinatura do driver é a do contrato; três decisões desta frente, registradas nele: um `bind` recusado não muda nada; um aceito deixa o personagem sem arma (a arma passa a ser do driver); depois de um `build` novo, `update` dá falso até um `bind` novo.

## 4. Asset e licença
Nenhum asset novo desta entrega. Usa o `UAL1_Armed_Subset.glb` (Quaternius, CC0 1.0, da ART-14b) e as peças e a espada da guerreira (ART-13b).

## 5. Testes
- `test_character_state_driver.gd`: 10 de 10 sobre a guerreira e a espada reais (composição do andar e do correr; recusas sem mudar nada; sequência andar, sacar, golpear e guardar com delta inválido; misturas simples e sobrepostas não cortadas; reset; personagem liberado; build novo).
- `tools/check_all`: VERDE em `8efe3f9f`: 443 scripts, 3.502 testes (3.494 passando, 8 pendentes do Ice Warrior), 394.399 verificações, sem avisos (908 scripts).
- Mutantes (um por vez, arquivo restaurado e conferido): 8 de 8 reprovados pelo teste (mistura mais longa esquecida; delta sem filtro; bind deixando arma alheia; arma conferida sem ser cena; reset sem zerar a mistura; reset sem zerar a máquina; sem conferir a instância liberada; sacar sem cancelar a guarda).
- Revisão independente: duas, independentes. A 1ª achou 3 importantes (mistura empilhada cortada; o teste não provava o filtro do delta; a prova geométrica tinha saído do escopo, movida para a 14c-2d com o seu OK) e 4 menores, corrigidos ou registrados. A 2ª, sobre as correções: sem bloqueante nem importante, 12 mutantes reprovados e 1 menor de comentário, corrigido.
- Sem janela do Godot (tudo `--headless`).

## 6. Desempenho disponível
Não medido. `update` é O(1) por quadro; o retarget e a composição acontecem uma vez, no `bind`.

## 7. Pendências técnicas
- Prova geométrica (lâmina fora do corpo, com controle negativo) e velocidade do pé de apoio: PR seguinte (14c-2d), empilhado neste. Pela sua condição, este só se integra com aquele verde.
- Ligar o driver ao jogo (ler combate e velocidade do corpo) é do Maestro, depois da Prova 1.
- Trava de chão do pé: PR próprio (14d), com o contrato que você aprovou, empilhado depois da 14c-2d.
- Trocar só a arma, ou voltar a um personagem já ligado, exige montar o personagem de novo antes do `bind` (as chaves da postura já existem nele).
- O `CharacterSceneLoader.instantiate` escreve erro no log do motor para um recurso `res://` que existe e não é cena, apesar do comentário dele; o driver confere antes. Corrigir no carregador fica para outro PR, se desejado.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Aceite visual da guerreira (demonstração já preparada) antes de integrar.
2. Merge.

## 9. Possíveis conflitos
- `docs/arte/MANIFESTO_LICENCAS.md`: a P44 (texturas menores) muda o item 1 e o "Tamanho final", os mesmos parágrafos que o #308 e este ramo mudam.
- `docs/modules/presentation.md` e o contrato: atualizados pelos PRs da pilha.
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
