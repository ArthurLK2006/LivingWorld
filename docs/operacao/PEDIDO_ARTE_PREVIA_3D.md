# Pedido do jogo à frente de arte: prévia 3D da guerreira (Inventário 2.0, V2)

Coordenado pelo Maestro (pedido de Arthur, 05/12/2026). Depois da V2 vêm, nesta ordem, o jogador visível e os equipamentos no mundo. Nada aqui antecipa funcionalidade nem autoriza merge.

## O que o jogo já tem (usar, não criar outro caminho)
- `CharacterAssembler` (`src/presentation/world_view/characters/character_assembler.gd`): um esqueleto de 65 ossos (nomes da UAL), uma malha por peça, ligada por nome de osso; peças `torso_arms`, `legs`, `boots`, `head`, `hair`, `beard`, `eyebrow` e `extra_*`; troca de peça em tempo real (`swap_part`) sem recriar o esqueleto.
- Catálogo `data/presentation/character_catalog.json`: roupas (`outfits`), cabelo, barba, sobrancelha, corpos.

**Dois caminhos, cada um com o seu papel** (para não nascer um terceiro): figura inteira (`CharacterFigure`) só para NPC fixo; jogador e inventário no `CharacterAssembler`. O montador ainda não tem consumidor no jogo nem prende arma à mão.

## O que a arte entrega para a V2
1. **Guerreira aprovada em peças**, no formato do montador: `torso_arms`, `legs`, `boots`, `head`, `hair` (e `eyebrow`/`extra_*` se houver), cada uma um GLB com o esqueleto de 65 ossos na **pose de repouso** dele.
2. **Espada como malha separada**, sem pele, com a origem no meio da empunhadura e +Y apontando para a ponta.
3. Cor por vértice com o mesmo pós-importador do ferreiro; uma superfície por peça; sem texturas.
4. Orçamento: o personagem inteiro até cerca de 10 mil triângulos (o ferreiro tem 8.354).
5. Licença e SHA-256 no manifesto, pacote a pacote; só os modelos finais no repositório.
6. Testes sem janela: carrega, 65 ossos, cada peça no seu espaço, pés no chão parado, **escala e altura conferidas** (uma figura no dobro do tamanho precisa falhar).

Achados da revisão do ART-13a que valem para esta entrega:
- o pós-importador precisa preservar o `shadow_mesh` e a compressão pedidos no `.import` (hoje se perdem);
- o portão de SHA-256 no manifesto precisa cobrir a pasta onde as peças ficarem;
- mudar só o pós-importador talvez não reimporte o GLB num `.godot` já existente (não verificado: conferir com importação limpa);
- os clipes são fixos (parado, andar, correr); combate vai pedir mais, mas não nesta entrega.

## O que o jogo faz (Maestro)
| Passo | O quê | Antes precisa |
|---|---|---|
| V2a | dado de apresentação que liga o id do item (`items.json`) à peça visual | peças da guerreira |
| V2b | arma presa à mão no montador (`hand_r`, deslocamento por arma no dado) | a espada separada |
| V2c | prévia 3D no painel (gira com o mouse, **sem estado próprio**, usa o mesmo montador do mundo) | **aceite visual do V1** (#280) |
| depois | jogador visível no mundo; troca das peças pelo equipamento | aceite da V2 |

Armaduras leve e pesada como peças trocáveis entram com o jogador visível; podem ser preparadas desde já, sem tocar no jogo.
