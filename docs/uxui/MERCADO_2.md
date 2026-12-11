# Mercado 2.0: especificação da proposta A, "balcão de duas páginas"

Arthur escolheu a A em 08/12/2026 e, no mesmo dia, aprovou as telas desenhadas dela ("Telas aprovadas"): mercado, venda, contratos e estados, no Canvas privado entregue a ele (versão `1796742169-73cb`). A aprovação é do **desenho**. **Nada está implementado:** o código só começa depois de o Inventário 2.0 estar integrado (ordem do Maestro), o aceite visual da tela pronta continua sendo de Arthur e o registro oficial é do Maestro.

## 1. Escopo
- Nova apresentação das três abas que já existem, com as mesmas regras, ações e teclas (Esc ou E fecham; setas escolhem; Tab muda de campo; Enter confirma).
- Fica fora: comerciante com nome, pechincha, compra de equipamento, preços de outros povoados, histórico, carrinho, descartar e qualquer mudança de regra.
- Preços de outros povoados: **por enquanto não** (Arthur, 08/12: a descoberta pela exploração tem valor). Se um dia entrar, é decisão de jogo, tratada com a Economia e o Maestro.
- Tamanho de referência: 1152×648 (janela padrão do jogo).

## 2. Estrutura
- **Cabeçalho:** nome do povoado; abas Mercado, Contratos e Vender equipamento (ordem de hoje); dinheiro do mercado; fechar.
- **Mercado:** página "o mercado vende" (10 bens, linhas de 36 px) e página "você leva" (bens carregados, dinheiro e peso no pé); barra de pedido (imagem, nome, média, quantidade com "Máx.", total, antes e depois, aviso, botão); linha de teclas. A lista rola se houver mais bens.
- **Vender equipamento:** lista à esquerda, ficha da peça à direita, confirmação por cima.
- **Contratos:** "Disponíveis neste mercado" à esquerda, "Meus contratos" à direita, barra com a estimativa e o botão da ação.

## 3. Dados de cada elemento (só leitura; nada calculado por regra própria)

| Elemento | Leitura |
|---|---|
| povoado | `peek_market_in_reach` (`settlement_id` → `settlement.<id>.name`) |
| dinheiro do mercado, estoque, "em falta" | `peek_economy_markets` (`cash`; `stock`, `is_in_shortage`) |
| "você paga" (uma unidade) | `ask` da linha (igual à cotação) |
| "você recebe" (uma unidade) | `peek_trade_quote(..., 1, "sell")`, **não** o `bid` da linha |
| quantidade que você tem, dinheiro, peso, capacidade | `peek_player_economy` (`goods`, `funds`, `carried_weight`, `capacity`) |
| total e média do pedido | `peek_trade_quote(..., quantidade, lado)` |
| negociar | `request_trade` (a decisão final é sempre da simulação) |
| venda de peça | `peek_sale_offers`, `request_sell_item` |
| contratos | `peek_contract_board`, `request_contract_accept`, `request_contract_deliver`, `request_contract_abandon` |
| imagens | `assets/ui/itens/<id>_provisorio.png` até as miniaturas oficiais |

**Dado que falta (pedido ao Maestro):** o peso unitário de cada bem negociado. Hoje só se deduz o dos bens que o jogador já tem (`peek_inventory_view`). Sem ele a barra não mostra o "peso depois" nem avisa "peso demais" antes de apertar; o resto funciona.

## 4. Avisos antes de apertar (a mesma ordem das verificações do motor)

| Situação | Como a tela sabe | Texto (chave existente) |
|---|---|---|
| proibido | a cotação recusa (hoje nunca acontece) | `economy.trade.banned` |
| comprar além do estoque | a cotação recusa | `economy.trade.no_stock` |
| mercado cheio do bem | a cotação de venda recusa | `economy.trade.market_full` |
| sem dinheiro | total maior que o dinheiro do jogador | `economy.trade.no_funds` |
| mercado sem caixa | total maior que o caixa do mercado | `economy.trade.market_no_funds` |
| vender o que não tem | quantidade maior que a carregada | `economy.trade.no_goods` |
| peso demais | só com o dado novo da seção 3 | `economy.trade.too_heavy` |
| longe, pausado, falha | resposta do pedido, pausa, leitura inválida | `economy.trade.too_far`, botões desligados, `ui.market.unavailable` |

- Com aviso, o botão fica apagado **e** a frase aparece (nunca só a cor).
- Na página "você leva", quando nem uma unidade se vende, o lugar do preço diz "não compra" (mercado cheio) ou "sem caixa". É a resposta, para o mercado aberto, ao pedido da Economia no #336.
- **Máx.:** a maior quantidade de 1 a 50 sem nenhum aviso acima, usando só cotações.

## 5. Venda de equipamento e contratos
- **Venda:** colunas Peça, Nível, Valor, O mercado paga; peça que não pode ser vendida aparece apagada **com a palavra** do motivo e a frase da recusa (`sale.in_use`, `sale.market_no_funds`); confirmação de hoje (`ui.sale.confirm_text`), com "Voltar" em foco.
- **Contratos:** mesmos estados, ações, estimativas, avisos de margem ou prejuízo e a confirmação de abandono de hoje.
- **Lista vazia:** hoje o gerador de encomendas está desligado (LW-107c3) e a aba diz que "os mercados estão abastecidos". A tela só enxerga uma lista vazia, então o texto deve valer nos dois casos: "Nenhuma encomenda neste mercado agora."

## 6. Teclado e leitura
- Tab percorre: abas → página da esquerda → página da direita → quantidade → botão → fechar. Corrige o defeito de hoje (o Tab não chega às abas).
- Foco sempre visível; setas dentro da lista em foco; Enter no botão confirma.
- Estado sempre em palavra, além da cor.

## 7. Peças

**Reaproveitadas do inventário:** tema (cores, letras, couro, pergaminho), janela, imagem do item, linhas, abas, dicas de tecla e a forma de esconder o texto do jogo atrás do livro. Passam para `ui/common/` quando o mercado as usar.

**Novas:** seletor de quantidade; linha de preço; barra de pedido; cartão de encomenda; caixa de confirmação comum (hoje há duas iguais).

## 8. Textos novos (chaves propostas)

| Chave | Texto |
|---|---|
| `ui.market.page_sells` | O mercado vende |
| `ui.market.page_carry` | Você leva |
| `ui.market.column_pay` | você paga |
| `ui.market.column_receive` | você recebe |
| `ui.market.average` | média {average} por unidade |
| `ui.market.max` | Máx. |
| `ui.market.nothing_to_sell` | Você não leva nada para vender. |
| `ui.market.not_buying` | não compra |
| `ui.market.no_cash` | sem caixa |
| `ui.sale.mine` | Suas peças |
| `ui.contracts.empty_now` | Nenhuma encomenda neste mercado agora. |

## 9. Como implementar, quando liberado
- Pasta nova (`ui/market2/`), atrás de uma chave, como o Inventário 2.0: a tela de hoje e os testes dela ficam intactos até o aceite.
- Reaproveitar as leituras já separadas (`market_view_model`, `sale_view_model`, `contracts_view_model`) sem alterá-las; o que faltar vai num modelo novo.
- Fatias, cada uma dentro do teto do AGENTS 5.2.2: (0) peso unitário na ponte (Maestro); (1) peças comuns; (2) aba Mercado; (3) venda; (4) contratos; (5) ligação na cena e textos. Estimativa: 8 a 12 PRs, a confirmar.
- Provar na cena real: comprar e vender, cada aviso da seção 4, a venda com confirmação, aceitar, entregar e abandonar, teclado completo, tudo cabendo em 1152×648 e a tela de hoje sem mudança.
- Arquivos em disputa: `data/text/pt_br.json` e a ligação na cena (combinar com o Maestro).
