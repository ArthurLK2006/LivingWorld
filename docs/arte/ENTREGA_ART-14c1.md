# Entrega ART-14c-1: clipes no montador e composição de pose (frente artística → Maestro)

06/12/2026. PR em rascunho (base `art-14a-attach-weapon`, #306), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só API aditiva do montador e uma função pura; nada aqui liga animação armada ao jogo nem muda o que os personagens fazem hoje.

## 1. PR e commit
PR em rascunho (o número está no próprio PR) · ramo `art-14c-estados` (base `686dac1b`, a ponta do `art-14a-attach-weapon`) · contrato `a3a42f0e` · código `dab5a1be` · contrato com o status e o parágrafo de `presentation.md` `43e12875` · correções da revisão independente `4a1d7d70` · este arquivo no commit seguinte (só documento).

## 2. Arquivos alterados
- `src/presentation/world_view/characters/character_assembler.gd` (só aditivo): `add_clips`, `add_clip`, `has_clip`, `clip_of`, `pose` e dois parâmetros opcionais em `play(clip, blend = -1.0, speed = 1.0)` (com os padrões o comportamento é o de antes); privados `_blend_for`, `_is_free_key`, `_is_clip_spec`.
- `src/presentation/world_view/characters/clip_compose.gd` (+ `.uid`): `ClipCompose.hold_bones`, estática, sem Node.
- Testes novos (com `.uid`): `tests/unit/test_character_assembler_clips.gd` (11 testes, 167 asserts) e `tests/unit/test_clip_compose.gd` (4 testes, 63 asserts).
- Docs: `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` (a ART-14c inteira: 14c-1, 14c-2, limites e as decisões do Maestro), UM parágrafo aditivo em `docs/modules/presentation.md` (o mesmo parágrafo se atualiza nos PRs seguintes) e este arquivo.
- Nada em `data/`, `assets/`, `project.godot`, `src/sim`, `src/bridge`, `src/app`, `main_world_view.gd`, `tools/check_*`, simulação, economia, saves nem `peek_combat_hud`.
- Tamanho (AGENTS 5.2, sem comentário, linha em branco, `.uid` nem documento): 372 linhas = 66 em `src` + 306 em testes. Passa das ~300 e fica dentro da tolerância de 450; 6 arquivos de código e teste. Os testes têm controles positivos e negativos, por isso pesam mais que o código.

## 3. Contratos afetados
- `CharacterAssembler` ganha API pública (aditiva) e `play` ganha dois parâmetros opcionais; `play(clip)` chamado como antes dá o mesmo resultado (coberto pelos testes do montador e do encaixe, que seguem sem edição). Contrato: `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`, aprovado pelo Maestro em 06/12 (métodos novos e `play` com parâmetro opcional: sim; um parágrafo aditivo em `presentation.md`: sim).
- Nenhuma mudança em dados, ponte, saves, `project.godot` nem arquivo protegido (AGENTS 12.5).

## 4. Asset e licença
Nenhum asset novo e nenhuma licença muda. O manifesto não é tocado.

## 5. Testes
- `test_character_assembler_clips.gd`: `add_clips` (retarget idêntico ao do `build`, tudo ou nada, chave repetida ou proibida, caminho fora de `res://`), `add_clip`, `has_clip`/`clip_of`, `play` (clipe repetido sem reiniciar, mistura sem empilhar cópia, velocidade) e `pose` (instante limitado, velocidade 0, mistura que termina mesmo com velocidade 0, o instante final de um clipe sem laço), com recusas sem exceção e sem log.
- `test_clip_compose.gd`: os 4 ossos do braço direito ficam constantes e iguais à pose em `at_time`, as demais trilhas ficam intactas, o `base` não é alterado, `at_time` limitado, todas as recusas devolvem nulo (inclusive pose sem chaves).
- `tools/check_all` no commit `4a1d7d70` (o último com código): **VERDE** (439 scripts, 3.463 testes, 3.455 passando e 8 pendentes por falta do ativo do Ice Warrior, que fica fora do Git; 392.552 asserts; 1.011 s). O commit seguinte é só este documento. Atenção: o CI do repositório só roda em PR com base no `main` (`.github/workflows/check_all.yml`), então este PR empilhado NÃO tem CI: a prova é este `check_all` local, e o CI roda quando a base virar `main`.
- Mutantes (um ponto por vez, teste isolado, arquivo restaurado e conferido com `cmp`): 29 (17 no montador e 9 na composição na primeira rodada, mais 3 depois da revisão). 28 mortos. Sobreviveu 1, o A11 (tirar a conferência do tamanho da biblioteca depois do `library_for`): equivalente, porque o `library_for` já devolve nulo diante de qualquer falha e nunca uma biblioteca parcial; a conferência fica como defesa.
- Revisão independente (revisor de contexto novo, só leitura): sem bloqueante e sem importante; cinco menores e uma sonda, todos aplicados em `4a1d7d70`: (1) comparação de chaves float x int agora pela trilha achada por caminho; (2) pose sem chaves na trilha de rotação é recusada com nulo (antes passava sem erro e travava os ossos num valor que não vem de nenhuma pose); (3) controle positivo do guarda `res://` (a cópia em memória instancia, então só o guarda a barra); (4) controle da fonte em laço (`talk_src`) e o nome de clipe que nenhum teste usava saiu do cabeçalho; (5) `Variant` justificado nas bordas (AGENTS 4.2); (c) o `pose` no instante final de um clipe sem laço foi medido numa sonda e virou teste e linha do contrato: o animador PARA (`is_playing()` fica falso), a pose segue aplicada e o `play` seguinte mistura a partir dela.
- Sem janela do Godot (tudo `--headless`).

## 6. Desempenho disponível
Não medido no jogo. `add_clips` repete o retarget que o `build` já faz para os clipes do catálogo, uma vez por personagem montado e por clipe; `play`, `pose`, `has_clip` e `clip_of` são O(1); `hold_bones` copia uma animação uma vez, na ligação. Para um único personagem (o jogador) não pesa; se algum dia o driver for usado em muitos, vale guardar a biblioteca retargetada por esqueleto (o retarget não depende da instância).

## 7. Pendências técnicas
- A pose-fonte da composição na 14c-1 é o `idle` do catálogo; o `Sword_Idle` real e o caso medido (espada fora do corpo no walk e no jog compostos, com controle negativo nos crus) entram na 14c-2c, que precisa do GLB armado da ART-14b (#308).
- `hold_bones` usa `Animation.duplicate()`: o tempo das chaves da cópia fica em float32 (erro de cerca de 1e-7 s); os valores saem exatos.
- A trava de chão (sola afunda 2,0 cm no idle e 3,4 cm no walk, medido) continua PR à parte e não é mudada aqui; `add_clips` já aceita `Options` para os clipes que ele junta.
- Se o `bind` do driver (14c-2c) falhar depois do `add_clips`, os clipes juntados ficam na biblioteca (a chave repetida impede juntar de novo): documentado para a 14c-2c tratar.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Merge. Sem aceite visual neste PR (API e função pura: nada visível muda) e sem arquivo protegido. O aceite visual de Arthur é da empunhadura (#306) e dos estados armados (14c-2c, com demonstração em imagens).

## 9. Possíveis conflitos
- `src/presentation/world_view/characters/character_assembler.gd`: a trava de chão (passar `Options` ao `build`) mexe no mesmo arquivo, em outras linhas; a ART-14a já é a base.
- `docs/modules/presentation.md`: o parágrafo novo fica logo depois do da ART-14a; outro PR que acrescente item ali pode dar conflito de texto.
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`: atualizado também pelos PRs seguintes da pilha (14c-2a, 2b, 2c).
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
