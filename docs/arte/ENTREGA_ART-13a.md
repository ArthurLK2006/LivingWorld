# Entrega ART-13a: ferreiro como figura de NPC (frente artística → Maestro)

05/12/2026. **Integrado no `main` em 06/12/2026** (PR #287, `7a9e504`), com a aprovação de Arthur. O Maestro é o coordenador central da integração.

## 1. PR e commit
PR em rascunho, sem auto-merge · ramo `art-13a-ferreiro-npc` · código `6da708f` · testes `9f4f0c6` · correção da revisão do Maestro `8469f6d`.

## 2. Arquivos alterados
- Ativo: `assets/characters/lwae/ferreiro/personagem_ferreiro.glb` e `.import`.
- Código: `src/presentation/world_view/characters/character_figure.gd`; novo `tools/visual/lwae/lw_post_import.gd` (só editor).
- Dados de apresentação: `data/presentation/character_catalog.json` (tabela `figures`), novo `data/presentation/figures/ferreiro.json`.
- Testes: `test_character_figure_ferreiro.gd` (novo), `test_character_figure.gd`, `test_character_assets.gd`, `test_character_catalog_figures.gd`.
- Docs: `docs/modules/presentation.md`, `docs/arte/MANIFESTO_LICENCAS.md` (seção 8) e este arquivo.

## 3. Contratos afetados (precisam de aprovação)
- Meta da figura inteira: `bind_pose` passa a ser OPCIONAL (ausente = retarget normal, e o `build` exige a malha ligada na pose de repouso); `symmetric_reference` sem `bind_pose` é recusada.
- Catálogo público: passa a ter a figura `ferreiro` (um teste exige exatamente ela; o Ice Warrior continua fora).
- `character_area.json` segue vazio (nenhum NPC muda). Nada em simulação, economia, ponte, saves, profissões ou rotinas.

## 4. Asset e licença
Ferreiro aprovado por Arthur em 05/12/2026. No mesmo dia ele aceitou o visual no jogo e aprovou a correção da empunhadura do martelo: o encaixe antigo deixava o cabo a 71 graus do punho fechado e 2 cm por fora; agora atravessa o punho e o martelo aponta para a frente. Só o martelo mudou (SHA-256 `084dc1c4…`, antes `66e7a1e2…`). Obra própria gerada por script do projeto sobre o corpo CC0 1.0 da Quaternius Universal Base Characters. Engine, receitas e peças-mestras ficam fora do repositório. Custo zero.

## 5. Testes
- `tools/check_all` no commit de código `6da708f`: VERDE (435 scripts, 3.421 testes, 3.413 passando, 8 pendentes por falta do ativo do Ice Warrior, que fica fora do Git; 391.785 asserts).
- Depois, um commit só de testes (`9f4f0c6`): os 7 testes do ferreiro passam, e o da sola reprova com os dados antigos (afundava 0,81 cm). O CI roda a verificação completa na ponta do PR.
- Revisão independente em duas rodadas, sem bloqueante. Achados corrigidos; um menor da 2ª rodada não pediu ação (sem efeito na cobertura).
- Revisão arquitetural do Maestro (em `da52b40`): aprova com condições, sem bloqueante. I1 (sem `bind_pose`, uma malha posada montava deformada) corrigido em `8469f6d`: o teste novo reprova sem a correção; os 22 arquivos de teste de figura passam (153 de 153, com o ativo do Ice Warrior presente). O Maestro conferiu a correção e fechou a condição.
- Martelo (conferido com o Maestro): no GLB, 1.118 vértices do martelo se movem de forma rígida; o ponto `socket_weapon_r` acompanha o punho e anda cerca de 2,4 cm (nenhum código do jogo o usa hoje). A numeração dos vértices do martelo muda no arquivo (reordem do exportador), mas cores e triangulação não: 8.352 de 8.354 triângulos têm a mesma área e as mesmas cores nos 3 cantos, e os 2 restantes diferem em 2e-9 m². Depois da importação do jogo, índices e cores são idênticos aos de antes, vértice a vértice.
- Com o martelo corrigido: os 31 arquivos de teste de figura passam (261 de 261, com o ativo do Ice Warrior presente) e o martelo não cruza o corpo em 24 quadros de idle, walk e jog. Esta troca não passou por revisor independente.
- Figura já existente com `bind_pose` (Ice Warrior): montada com o código do `main` e com o do ramo, saída idêntica (3 clipes, 198 trilhas, 11.484 chaves).

## 6. Desempenho disponível
- 8.354 triângulos, 1 superfície, 65 ossos, 1,2 MB, sem texturas, com nível de detalhe.
- Montagem (CPU, sem janela, Apple M3 na bateria, 3 execuções): preparo único de cerca de 24 ms antes do laço do jogo; cópia por NPC de cerca de 0,07 ms.
- **No jogo, com janela** (05/12, autorizada por Arthur; Apple M3 na bateria, renderizador Mobile, janela 1152×648, sem vsync, simulação parada, ordem sem/com/com/sem, 6 s por fase), mediana do quadro: sem o ferreiro 2,13 e 2,15 ms; com ele num NPC 2,13 e 2,12 ms; com 4 em cena 2,14 ms. A diferença fica dentro do ruído; p95 de cerca de 16,6 ms em todas as fases.
- Por ferreiro em cena: +16.396 triângulos desenhados (com a sombra). Chamadas de desenho: 498 sem; 496 com ele no NPC (a cápsula são 2 malhas); 505 com 4.
- Uma execução anterior (06:18, janela grande) não vale como medida: travou em 60 quadros por segundo também sem o ferreiro.
- GPU não medida (o renderizador não entrega o tempo). Sem limite definido de quantos NPCs podem usar figura completa.

## 7. Pendências técnicas
- Aceite visual: DADO por Arthur em 05/12 (no jogo). A correção do martelo foi aprovada depois por renderizações com as poses do jogo, não vista na janela. Ele não pediu mudança no avental rígido ao correr nem no escurecimento na sombra.
- Do jogo, fora deste PR: as casas não têm colisão e os NPCs as atravessam (anotado pelo Maestro).
- Cor: o importador guarda a cor em 8 bits ainda linear antes do sRGB (mesma ordem da demonstração aprovada); tons escuros diferem até 11/255 da conversão direta.
- A 4 m/s do jogo o `jog` toca a 0,70x em 1x (deslize calculado de cerca de 10%) e a 1,27x em 2x: Arthur decide ao ver (I2 da revisão).
- Menores da revisão: o portão de SHA só cobre `assets/characters/lwae`. (Tratados na ART-13b: o pós-importador passou a manter a malha de sombra e a compressão quando o importador as gera, e mudar só o pós-importador NÃO reimporta o GLB num `.godot` existente, o que foi verificado; um clone limpo importa do zero.)
- Sem clipe de martelar: o ferreiro só fica parado, anda e corre.
- Muitos NPCs: níveis de detalhe, faixas de visibilidade e custo de animação a investigar e medir no jogo (a simulação continua independente do desenho).
- **Para o jogador e o equipamento esta figura não serve** (martelo fundido). As próximas fatias precisam de peças por espaço e arma separada, como pede a sua conferência de arte. Do lado do jogo, o `CharacterAssembler` ainda não prende arma à mão (só a figura inteira aceita `BoneAttachment3D`); na prova da engine faltaram ainda trava de sola nas peças, trilhas da capa, corpo por regiões e soquete por estado.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Aceite visual: dado (05/12).
2. Aprovar as mudanças de contrato da seção 3.
3. Ligar ou não o ferreiro por padrão, e em qual NPC (não existe profissão de ferreiro nos dados).
4. Merge.

## 9. Possíveis conflitos
- `docs/modules/presentation.md` também muda nos rascunhos #207, #152 e na pilha LW-099 (#173 a #188); a combinação com o #207 foi conferida sem conflito.
- `character_figure.gd` também muda no ramo local antigo `art-6d-espada-casaco` (15/11, não publicado).
- Nenhum arquivo em comum com o combate (#285), os saves (#284) nem o Inventário 2.0 (#280).

## Ordem das próximas entregas (preferência de Arthur, 05/12; a conciliar com a sua tabela; não antecipa funcionalidade)
1. Ferreiro como primeiro NPC artístico experimental (esta entrega).
2. Guerreira aprovada na prévia 3D do Inventário 2.0.
3. Jogador representado por um personagem real, em caráter experimental.
4. Armas e equipamentos visíveis, ligados ao inventário existente.
5. Integração visual com o primeiro sistema de combate.
6. Mais variedade de NPCs nos povoados.
7. Criaturas, ferramentas, profissões e demais assets conforme o roadmap.
8. Magias e efeitos avançados, quando as funcionalidades forem autorizadas.

## Divisão de responsabilidades (Arthur, 05/12)
Arte: modelos, Asset Engine, aparência, geometria, rig e materiais. Maestro: que assets o jogo precisa, sistemas e contratos, integração ao inventário e ao combate. Arthur: aparência, arquivos protegidos e merges. Sem arquiteturas concorrentes: reutilizar montador, animação, inventário e equipamentos existentes.
