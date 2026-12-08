# Biblioteca visual da interface (levantamento, atualizado em 08/12/2026)

Pedido de Arthur: base visual comum, prática e reutilizável, sem motor de interface paralelo. Identidade: **"Livro do mercador"**, aprovada por Arthur em 08/12/2026 (variantes B1 grade e B2 livro-razão). Nem toda tela precisa ser um livro: o que se compartilha são letras, cores, materiais e peças.

**Isto é levantamento, não implementação.** O código está no PR #331 (rascunho, ramo `ux-inv2-livro`); as letras e imagens, nos PRs #333 a #335. Regra do Maestro: componente comum **nasce com o primeiro uso** (o mercado será o primeiro).

## 1. Fundamentos

| Item | Valor aprovado | Onde está |
|---|---|---|
| Letra de título | IM Fell English SC (OFL) | `assets/ui/fontes/IMFeENsc28P.ttf` |
| Letra de texto | EB Garamond, peso 500 e 700, e itálico (OFL) | `assets/ui/fontes/EBGaramond*.ttf` |
| Tamanhos | título 25, nome 19, corpo 15, pequeno 13, carimbo 21 | `Inventory2Theme` |
| Superfícies | pergaminho (`e9dab4`, fundo `d9c696`) e couro (`3a2314`, borda `8d6c34`) | `assets/ui/texturas/` |
| Texto | `2b2116`; título `3a2415`; apagado `5a4630` | idem |
| Destaque e avisos | vinho `7a2a1a`; aviso `8e2416`; âmbar `a8620f`; ouro `80520a` | idem |
| Qualidade e raridade | comum `5a4630`, bem-feito `2f5e2a`, excelente `80520a`; raro `2d5a8e` | idem |
| Cantos | chanfrados: botão 4, painel 5, janela 12 (px) | idem |
| Espaços | margem 8, separação 6, justo 4; página 16 x 10 (px) | idem |
| Véu | `Color(0.09, 0.055, 0.03, 0.55)`: o mundo continua visível | idem |

## 2. Estados de interação

| Estado | Como aparece | Não depende só de cor? |
|---|---|---|
| Repouso / apontado / apertado | fundo do botão (`d9c596`, `e6d6ae`, `8e3320`) | n/a |
| Selecionado | fundo vinho ou claro e borda de 2 px | sim (borda) |
| Foco do teclado | película clara e borda | sim |
| Equipada | selo redondo com marca | sim (forma) |
| Quebrada | palavra **quebrada** e imagem apagada (grade, lista, boneco, "Vestindo agora"; cartão com a frase "Quebrada") | sim (palavra) |
| Indisponível | apagado, com "em breve" ou dica | sim (texto) |
| Pausado | ações desligadas | parcial |
| Aviso (peso acima do limite) | texto em vermelho com frase; barra com excesso depois da marca | sim (frase e marca) |

## 3. Peças reutilizáveis

"Pronta" = pode servir a outra tela como está ou com troca pequena de parâmetros.

| Peça | O que faz | Para o mercado |
|---|---|---|
| `Inventory2Theme` | papéis de letra, botão e painel | pronta; renomear só ao mover para pasta comum |
| `Inventory2Window` | janela centralizada entre 900x570 e 1400x820 | pronta |
| `Inventory2Icon` | imagem do item por id (`assets/ui/itens/`), com forma de reserva; moeda, cadeado, selo | pronta (bens e moeda já têm imagem) |
| `Inventory2Tiles` | quadro de grade: imagem, nome, quantidade, selo, quebrada | adaptar: precisa de preço no quadro |
| `Inventory2Ledger` | linha de livro-razão com cabeçalho de colunas | adaptar: colunas de preço e estoque |
| `Inventory2Card` | ficha: imagem, nome, estado, linhas chave/valor, comparação, botão (compacta e grande) | pronta para bem e peça; falta o campo de quantidade da ordem |
| `Inventory2Bar` | barra com marca de limite e excesso | pronta (carga depois da compra) |
| `Inventory2Hints` | teclas desenhadas como tecla | pronta |
| Abas e filtros | marcadores de categoria e pílulas (`Inventory2Layout`) | extrair: hoje estão dentro do layout |
| `Inventory2Preview` / `Inventory2Stage` | imagem do personagem; placa grande com carimbo | só a placa serve ao mercado |
| `Inventory2HiddenLayers` | esconde os textos da tela atrás de uma janela | pronta para qualquer tela cheia |
| Confirmação | `SaleConfirm` e `AbandonConfirm` (mercado atual): mesmo molde duplicado | candidata a uma peça só, no mercado novo |

Ainda **não existe**: controle de quantidade no estilo do livro (o mercado atual usa o `SpinBox` padrão), selo de preço, tabela com várias colunas ordenáveis, balança de comparação.

## 4. Como compartilhar (sem motor)

1. Pasta `src/presentation/ui/common/` só com o que **duas telas** já usem. Sem classe-base de tela.
2. Mover cada peça no PR que traz o segundo uso (Mercado 2.0), com os testes dela.
3. O `MarketTheme` (cinza-azulado) sai quando a última tela deixar de usá-lo.
4. Ordem sugerida: mercado, oficina e coleta, diálogos de confirmação; HUD e HUD de combate só em acordo com o Maestro.
