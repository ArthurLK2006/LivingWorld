# E1-0: emendas e contrato da economia simplificada (PROPOSTA de 14/12)

**Nada aqui está gravado.** Arthur aprovou em 14/12 a direção do #375; este é o texto exato que passaria a valer. `docs/DECISIONS.md` só muda depois do "sim" escrito dele, gravado pelo Maestro.

**Escopo (14/12, confirmado por Arthur ao Maestro):** só o mercado novo. Materiais (cobre, ferro, aço) e picareta por nível ficam para depois da primeira experiência jogável aceita.

**O #365 entra como E1-4:** a espada passa a 2 de metal e valor 100 antes de os mercados serem ativados (E1-5).

## 1. Emenda à DEC-149 (conta do mercado)

Texto de hoje, na linha **Decisão**: "Conta de mercado com `mint` inicial e receita das vendas (o spread deixa margem); sem fundos, o erro é `ECON_MARKET_NO_FUNDS`; **sem sumidouro** na Fase 3."

Acrescentar ao fim:

> **Emenda (Arthur, 14/12/2026):** o mercado com regra em `data/economy/market_renewal.json` tem duas fontes declaradas, que representam o comércio com o mundo de fora: a cada `period_days` o caixa volta ao teto (`mint`, motivo `external_trade`, nunca acima do teto) e os bens de `market_restock.json` voltam ao piso (motivo `external_supply`). O que o mercado paga por uma peça cai a cada compra recente do mesmo tipo, até um piso, e se recupera por dia. Mercado sem regra segue o texto anterior. Sem fundos, o erro continua o mesmo; continua sem sumidouro.

## 2. Nota à DEC-046 (economia conectada)

Acrescentar em **Consequências**:

> O comércio com fora do mundo simulado (DEC-149, emenda de 14/12/2026) é uma fonte declarada e registrada com motivo próprio; preços, estoques, escassez e rotas continuam conectados dentro do mundo.

## 3. DEC-175 (sem mudar o texto)

A ativação (E1-5) muda valores de referência de propósito: o PR para e mostra valor antigo, novo e causa antes de regravar.

## 4. P29 (segue só como diagnóstico)

O que a adoção precisa mostrar: toda moeda e todo bem com origem e destino; determinismo; save e carregamento; nenhum dinheiro sem fim trivial; e o ciclo do jogador (seção 4 do plano) sem travar. "Quantidade fixa de dinheiro" deixa de ser critério.

## 5. Contrato da economia (rascunho para `docs/modules/economy.md`, subseção 18.13)

**Renovação dos mercados.**

- **Dados, opcionais.** `market_renewal.json`: `id`, `settlement_id`, `cash_cap` (0 a 1.000.000.000), `period_days` (1 a 365) e, opcionais, `item_drop_bp` e `item_floor_bp` (0 a 10000) e `item_recovery_per_day` (0 ou mais). `market_restock.json`: `id`, `settlement_id`, `good_id`, `floor` (1 ou mais). Uma regra por povoado; piso só em povoado com regra; os nomes são conferidos contra os mercados. Sem o primeiro arquivo nada muda.
- **Fim do dia**, antes de os preços serem recalculados: (1) nos dias múltiplos do período, caixa ao teto e estoque ao piso, só o que falta, o estoque limitado à capacidade (o teto vale no momento da renovação: o estorno posterior de uma custódia de contrato, hoje sem modelos ligados, pode passar dele); (2) a memória de compras perde `item_recovery_per_day`.
- **Venda de peça (complementa a 18.12).** `paid = max(1, floor_div(preço da 18.12 × fator, 10000))`, com `fator = max(item_floor_bp, 10000 − item_drop_bp × compras recentes daquele tipo naquele mercado)`. A cotação mostra o mesmo que a venda paga; só a venda que dá certo conta.
- **Porta.** `ItemSalePort.CanTakeResult` ganha `item_def_id` (vazio = um tipo só) e a resposta `ItemValue` do `peek_item_value` (`character.md`, E11) ganha `def_id`.
- **Save.** Motivos novos no `Ledger` (`external_trade`) e nos bens (`external_supply`); chave opcional `recent_item_sales` (`market_id` → `item_def_id` → contagem). Save antigo carrega; save feito com a regra ligada não abre no código anterior.
- **Erros:** nenhum código novo; dado inválido é `ECON_DATA_INVALID` e save inválido, `ECON_INVALID_SAVE`.

## 6. Fatias

| Fatia | O quê | Muda o jogo? |
|---|---|---|
| E1-1 | renovação do caixa e reposição do estoque | não (sem tabelas) |
| E1-2 | memória de compras e preço que cai | não |
| E1-3 | o tipo da peça na cotação (personagem e `app`) | não |
| E1-4 | espada: 2 metais e valor 100 (#365) | sim |
| E1-5 | tabelas nos três mercados, teste do ciclo e valores de referência | sim |

E1-1 a E1-3 não mudam nada no jogo enquanto as tabelas não existirem. Nenhuma fatia é juntada sem o "sim".
