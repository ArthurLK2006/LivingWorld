# Entrega ART-14c-1: clipes no montador e composição de pose (frente artística → Maestro)

06/12/2026. PR em rascunho (base `art-14a-attach-weapon`, #306), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só API aditiva do montador e uma função pura; nada aqui liga animação armada ao jogo nem muda o que os personagens fazem hoje.

## 1. PR e commit
PR em rascunho (o número está no próprio PR) · ramo `art-14c-estados` (base `686dac1b`, a ponta do `art-14a-attach-weapon`) · contrato `a3a42f0e` · código `dab5a1be` · contrato com o status e o parágrafo de `presentation.md` `43e12875` · correções da revisão independente `4a1d7d70` · primeira correção do `play`/`pose` repetido, rejeitada pela segunda revisão (`6f35201f`) · o redesenho que a substitui `ceeb185d` (ver 5) · documentos nos commits seguintes.

## 2. Arquivos alterados
- `src/presentation/world_view/characters/character_assembler.gd` (só aditivo): `add_clips`, `add_clip`, `has_clip`, `clip_of`, `pose` e dois parâmetros opcionais em `play(clip, blend = -1.0, speed = 1.0)` (com os padrões o comportamento é o de antes); privados `_blend_for`, `_is_free_key`, `_is_clip_spec`.
- `src/presentation/world_view/characters/clip_compose.gd` (+ `.uid`): `ClipCompose.hold_bones`, estática, sem Node.
- Testes novos (com `.uid`): `tests/unit/test_character_assembler_clips.gd` (14 testes, 239 asserts) e `tests/unit/test_clip_compose.gd` (4 testes, 63 asserts).
- Docs: `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` (a ART-14c inteira: 14c-1, 14c-2, limites e as decisões do Maestro), UM parágrafo aditivo em `docs/modules/presentation.md` (o mesmo parágrafo se atualiza nos PRs seguintes) e este arquivo.
- Nada em `data/`, `assets/`, `project.godot`, `src/sim`, `src/bridge`, `src/app`, `main_world_view.gd`, `tools/check_*`, simulação, economia, saves nem `peek_combat_hud`.
- Tamanho (AGENTS 5.2, sem comentário, linha em branco, `.uid` nem documento): 434 linhas = 72 em `src` + 362 em testes, em 4 arquivos `.gd`. Passa das ~300 e fica dentro da tolerância de 450. Os testes têm controles positivos e negativos, por isso pesam mais que o código.

## 3. Contratos afetados
- `CharacterAssembler` ganha API pública (aditiva) e `play` ganha dois parâmetros opcionais; `play(clip)` chamado como antes dá o mesmo resultado (coberto pelos testes do montador e do encaixe, que seguem sem edição). Contrato: `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`, aprovado pelo Maestro em 06/12 (métodos novos e `play` com parâmetro opcional: sim; um parágrafo aditivo em `presentation.md`: sim).
- Nenhuma mudança em dados, ponte, saves, `project.godot` nem arquivo protegido (AGENTS 12.5).

## 4. Asset e licença
Nenhum asset novo e nenhuma licença muda. O manifesto não é tocado.

## 5. Testes
- **Defeito achado depois da revisão, ao desenhar o driver, e corrigido** (`ceeb185d`): cada `AnimationPlayer.play` com mistura 0 CORTA a mistura em andamento (medido numa sonda: a pose saltava para o clipe novo). Quem dirige o personagem chama `play` ou `pose` a cada quadro, então todas as misturas durariam um quadro. Agora pedir de novo o clipe que já toca na mesma velocidade não faz nada, e o `pose` do clipe já segurado só reposiciona. Limite aceito e documentado: com OUTRA velocidade o clipe segue de onde está, mas uma mistura em andamento é cortada; quem muda a velocidade espera a mistura acabar (o driver da 14c-2c). A primeira correção (`6f35201f`, velocidade pelo `speed_scale`) foi derrubada pela segunda revisão: o `speed_scale` escala também a duração da mistura (congela em 0), o clipe que saía mudava de velocidade e uma velocidade ínfima dava `inf`; o redesenho resolve os três. O quarto ponto, a mistura cortada ao passar o mesmo clipe de `play` para `pose` (ou o contrário), é do motor e ficou documentado, não corrigido.
- `test_character_assembler_clips.gd`: `add_clips` (retarget idêntico ao do `build`, tudo ou nada, chave repetida ou proibida, caminho fora de `res://`), `add_clip`, `has_clip`/`clip_of`, `play` (clipe repetido sem reiniciar, mistura sem empilhar cópia, velocidade) e `pose` (instante limitado, velocidade 0, mistura que termina mesmo com velocidade 0, o instante final de um clipe sem laço), com recusas sem exceção e sem log.
- `test_clip_compose.gd`: os 4 ossos do braço direito ficam constantes e iguais à pose em `at_time`, as demais trilhas ficam intactas, o `base` não é alterado, `at_time` limitado, todas as recusas devolvem nulo (inclusive pose sem chaves).
- `tools/check_all`: VERDE no topo da pilha (`158920c1`, que contém este ramo em `ceeb185d` mais a 14c-2a e a 14c-2b): 441 scripts, 3.482 testes, 3.474 aprovados, 8 pendentes (o modelo Ice Warrior, fora do Git), 393.901 asserções, 984 s; GDScript sem avisos (905 scripts). PR empilhado: sem CI do GitHub (o workflow só roda com base no `main`).
- Mutantes (um ponto por vez, teste isolado, arquivo restaurado e conferido com `cmp`): 29 na primeira entrega (17 no montador e 9 na composição, mais 3 depois da revisão), 28 mortos; sobreviveu o A11 (tirar a conferência do tamanho da biblioteca depois do `library_for`), equivalente porque o `library_for` já devolve nulo diante de qualquer falha, e a conferência fica como defesa. Sobre o `play`/`pose` redesenhado, mais 14, todos mortos, inclusive os que reintroduzem o corte da mistura.
- Revisão independente (revisor de contexto novo, só leitura): sem bloqueante e sem importante; cinco menores e uma sonda, todos aplicados em `4a1d7d70`: (1) comparação de chaves float x int agora pela trilha achada por caminho; (2) pose sem chaves na trilha de rotação é recusada com nulo (antes passava sem erro e travava os ossos num valor que não vem de nenhuma pose); (3) controle positivo do guarda `res://` (a cópia em memória instancia, então só o guarda a barra); (4) controle da fonte em laço (`talk_src`) e o nome de clipe que nenhum teste usava saiu do cabeçalho; (5) `Variant` justificado nas bordas (AGENTS 4.2); (c) o `pose` no instante final de um clipe sem laço foi medido numa sonda e virou teste e linha do contrato: o animador PARA (`is_playing()` fica falso), a pose segue aplicada e o `play` seguinte mistura a partir dela.
- Segunda revisão independente, só da correção do `play`/`pose`: a primeira versão (`6f35201f`) levou 1 bloqueio, 2 importantes e 1 menor; o redesenho foi relido pelo mesmo revisor, sem bloqueio nem importante e com 2 menores, aplicados (o teste repete também com a mistura da troca; o texto desta entrega). A sonda dele: mistura de 0,40 s dura 0,38 a 0,39 s com a chamada repetida a cada quadro, em várias velocidades, e velocidade ínfima não dá mais `inf`.
- Sem janela do Godot (tudo `--headless`).

## 6. Desempenho disponível
Não medido no jogo. `add_clips` repete o retarget que o `build` já faz para os clipes do catálogo, uma vez por personagem montado e por clipe; `play`, `pose`, `has_clip` e `clip_of` são O(1); `hold_bones` copia uma animação uma vez, na ligação. Para um único personagem (o jogador) não pesa; se algum dia o driver for usado em muitos, vale guardar a biblioteca retargetada por esqueleto (o retarget não depende da instância).

## 7. Pendências técnicas
- A pose-fonte da composição na 14c-1 é o `idle` do catálogo; o `Sword_Idle` real e o caso medido (espada fora do corpo no walk e no jog compostos, com controle negativo nos crus) entram na 14c-2c, que precisa do GLB armado da ART-14b (#308).
- `hold_bones` usa `Animation.duplicate()`: o tempo das chaves da cópia fica em float32 (erro de cerca de 1e-7 s); os valores saem exatos.
- A trava de chão (sola afunda 2,0 cm no idle e 3,4 cm no walk, medido) continua PR à parte e não é mudada aqui; `add_clips` já aceita `Options` para os clipes que ele junta.
- Se o `bind` do driver (14c-2c) falhar depois do `add_clips`, os clipes juntados ficam na biblioteca (a chave repetida impede juntar de novo): documentado para a 14c-2c tratar.
- A 14c-2c precisa esperar a mistura de uma troca acabar antes de mudar a velocidade do andar (senão ela é cortada); está no contrato.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Merge. Sem aceite visual neste PR (API e função pura: nada visível muda) e sem arquivo protegido. O aceite visual de Arthur é da empunhadura (#306) e dos estados armados (14c-2c, com demonstração em imagens).

## 9. Possíveis conflitos
- `src/presentation/world_view/characters/character_assembler.gd`: a trava de chão (passar `Options` ao `build`) mexe no mesmo arquivo, em outras linhas; a ART-14a já é a base.
- `docs/modules/presentation.md`: o parágrafo novo fica logo depois do da ART-14a; outro PR que acrescente item ali pode dar conflito de texto.
- `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`: atualizado também pelos PRs seguintes da pilha (14c-2a, 2b, 2c).
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
