# Prévia 3D no inventário: encaminhamento técnico (08/12/2026)

Pedido de Arthur: dizer exatamente o que falta para usar o `CharacterAssembler` que já existe, sem criar um sistema concorrente. Fontes: `main` em `52b90f59`, por leitura (nada foi executado; **a montagem dentro de um quadro 3D de interface nunca foi rodada**).

## 1. O que já existe
- Montador: `src/presentation/world_view/characters/character_assembler.gd`. Usar: `build(appearance, catalog)`, `swap_part(slot, scene_path)`, `play("idle")`, `attach_weapon(scene_path, attach)`, `detach_weapon()`, `clear()`.
- Encaixe da arma: `WeaponAttach.load_file("<arma>.attach.json")`.
- Peças da guerreira aprovada em `assets/characters/lwae/guerreira/`: `head`, `hair`, `eyebrow`, `torso_arms`, `legs`, `boots` (`.glb`), `espada_larga.glb` e `.attach.json`.
- Prova de que monta: `tests/unit/test_character_pieces_guerreira.gd` (junta o catálogo real e as linhas da guerreira **só na memória**).
- Inventário real: `peek_inventory_view` (peças, lugar equipado, quebrada).

## 2. O que falta

| # | Falta | Detalhe | De quem |
|---|---|---|---|
| P1 | a guerreira num catálogo que o jogo carregue | 4 linhas, como no teste: corpo (`head_scene`), roupa (`torso_arms`, `legs`, `boots`, `extras`), cabelo e sobrancelhas. **Não basta acrescentar ao catálogo público:** o teste registra que acrescentar linhas à tabela de roupas mudaria a roupa sorteada para as NPCs mulheres. Precisa de um jeito de registrar sem entrar no sorteio | Maestro (anotado em 08/12; entra com a prévia) |
| P2 | ligação id do item → arquivos | `item_sword` → `espada_larga`; `item_armor_light` → o conjunto aprovado. Não existe nos dados | Arte e Maestro (o dado fica em `data/`) |
| P3 | o que mostrar sem armadura equipada | não há peça sem armadura da guerreira | Arte e Arthur |
| P4 | armadura pesada | `item_armor_heavy` não tem peça aprovada | Arte (em produção) |
| P5 | o quadro 3D no Inventário 2.0 | `SubViewport` + montador + câmera + luz; gira com o mouse; segue o inventário real; sem estado próprio; parado quando o painel fecha | UX, depois de P1 e P2 e do inventário integrado |

A aparência do jogador não existe na simulação; para esta etapa vale a guerreira aprovada, fixa (decisão de 05/12). Jogador visível no mundo é outra etapa.

## 3. Como provar
- Sem janela: monta a guerreira; equipar e desequipar a espada prende e solta a arma; trocar de armadura troca as peças; usa o mesmo montador do mundo.
- O desenho na tela (luz, enquadramento, tamanho) só se confere numa janela, com autorização de Arthur para aquela execução.

## 4. Não fazer
Segundo montador, segundo catálogo de peças, segundo estado de equipamento ou imagem desenhada à parte fingindo ser a prévia.

## 5. Pedidos antigos
O `PEDIDO_ARTE_PREVIA_3D.md` (05/12) divide em V2a (ligação item → peça), V2b (arma na mão, posição em dado) e V2c (prévia no painel). P2 é o V2a; P5 é o V2c; o V2b já está no `main` (`attach_weapon` e `.attach.json`). Quem faz cada um segue a delegação de 06/12 (V2a e V2b: Arte; V2c: UX), com os dados em `data/` liberados pelo Maestro.
