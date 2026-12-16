# Mercado no visual B (UI-B4, aba Mercado)

Estado: PR em rascunho, ramo `ux-mercado-b`. Empilhado sobre o visual B do inventário (#393) e a moldura comum (#415); adapta `docs/uxui/MERCADO_2.md` ao visual B. Nada vai ao `main` sem o aceite de Arthur; a tela anterior volta com `LW_MARKET_CLASSIC=1`.

## O desenho (1152 x 648; cabe também a 900 x 570)
Mesma moldura do inventário: barra de cima (marca, cápsula de abas, bolsa de moedas com o dinheiro do jogador, ✕), placa "Mercado · <povoado>" e o livro de duas páginas.
- Página da esquerda, faixa "O mercado vende": uma linha por bem do mercado, com a IMAGEM OFICIAL, o nome, o preço da unidade ("Você paga") e o estoque (em falta, o estoque vem escrito em palavras e em tom de aviso). Pé da página: "Caixa do mercado: N".
- Página da direita, faixa "Você leva": só o que o jogador leva (figura, nome, quanto leva e o que o mercado paga por unidade, "Você recebe"; "não compra" e "sem caixa" quando não paga). Sem nada na mochila, a frase "Você não leva nada para vender." Pé da página: o peso.
- Barra de pedido sob as duas páginas, uma só para comprar e vender: figura e nome do bem escolhido, quantidade com "Máx.", Total, "Seu dinheiro: de X para Y", o aviso e o botão grande (Comprar ou Vender). A frase do resultado do último pedido fica logo abaixo.
- Uma só escolha para as duas listas: escolher uma linha da esquerda é comprar; da direita, vender. Focar uma linha a escolhe; Enter ou clique nela leva o foco à quantidade; Enter na quantidade leva ao botão. O Tab passa por UMA parada de cada lista (a linha escolhida, senão a primeira): abas, lista da esquerda, lista da direita, quantidade, Máx., botão, fechar. As setas andam pelas linhas. E ou Esc fecham.
- Abas Contratos e Vender equipamento: abrem as páginas de hoje, sem mudar, numa caixa própria dentro da moldura (o visual escuro antigo; passam ao B numa fatia seguinte).

## Escolhas (para o REGISTRO_DE_ESCOLHAS)
| Escolha | Por quê |
|---|---|
| Duas listas e UMA barra de pedido, em vez de tabela e dois botões | o botão, o total e o dinheiro ficam sempre juntos e à vista; as listas rolam sozinhas, então 21 bens do piloto (ou mais) não empurram o botão para fora |
| O lado do pedido vem da linha escolhida (esquerda compra, direita vende) | um só botão, sem o par Comprar/Vender que se aperta no bem errado |
| O aviso aparece ESCRITO antes de apertar (sem dinheiro, sem o bem, mercado sem caixa ou cheio, recusa da cotação) e o botão fica APAGADO; o relógio parado também apaga | o painel de hoje deixa o botão ligado e a ponte recusa; aqui o motivo já está na tela. Nada muda na regra: quem decide continua sendo a ponte, e se o pedido sair mesmo assim a resposta dela é o que aparece |
| "Seu dinheiro: de X para Y" só quando o pedido não tem aviso | não prometer um "depois" que não acontece |
| Nota de preço ("Comprar mais sobe o preço médio." / "Vender mais baixa o preço médio.") a partir de 2 unidades, quando a média da cotação passa do preço da primeira unidade | é o que a simulação já informa (a cotação é progressiva); texto novo, nenhuma regra nem leitura nova |
| "Máx." acha a maior quantidade SEM aviso (de 1 a 50, no mínimo 1) pedindo as cotações à ponte | é o que o MERCADO_2 (seção 4) pede: só cotações, sem leitura nova; o teto da busca é 50 |
| Cabeçalhos "Você paga" e "Você recebe" com maiúscula; "de 100 para 89" em palavras, sem seta | combinam com os outros cabeçalhos; a seta "→" não foi conferida nas duas fontes (Lora e Figtree) |
| Linha de 34 px: a 1152 x 648 aparecem 8 dos 10 bens de hoje, o resto por rolagem | a barra de pedido e os pés têm de ficar à vista; 34 px ainda dão figura de 32 px legível |
| Sem barra de dicas de teclas | não é a linguagem do visual B (as chaves `ui.market.hints` seguem no arquivo para a tela anterior) |
| Figura sempre a oficial do bem, nunca símbolo; a falta é escrita, não só colorida | regras de Arthur |
| A tela nova é a padrão e herda a `MarketView` (abertura, parada, pausa, sinal `closed`, contratos e venda de equipamento) | igual ao inventário e à oficina: nada do que já funciona é refeito |

## Textos (por chave, em `data/text/pt_br.json`)
Novos (16, trazer ao Maestro): `ui.market.title_of` ("Mercado · {settlement}"), `page_sells` ("O mercado vende"), `page_carry` ("Você leva"), `column_pay` ("Você paga"), `column_receive` ("Você recebe"), `merchant_cash` ("Caixa do mercado: {cash}"), `nothing_to_sell` ("Você não leva nada para vender."), `not_buying` ("não compra"), `no_cash` ("sem caixa"), `max` ("Máx."), `order_total` ("Total"), `order_funds` ("Seu dinheiro"), `funds_change` ("de {before} para {after}"), `average` ("média {average} por unidade"), `price_rises` e `price_drops` (as duas notas de preço). Nenhum retirado.

## Dados
Só o que a ponte já devolve: `peek_economy_markets` (preço, estoque, falta, caixa do mercado), `peek_player_economy` (dinheiro, peso, capacidade, o que leva) e `peek_trade_quote` (total e média da cotação); o pedido sai por `request_trade`, um por clique. Nenhuma API nova. Faltam, e por isso só aparecem na RESPOSTA depois de apertar (como no painel de hoje): o peso de cada bem (aviso "pesado demais" antes de apertar) e o alcance do mercado (ficar longe). O impacto no preço não é um campo: a nota sai da comparação da média com o preço da primeira unidade. Arte: nada faltou nesta fatia (moeda e figuras dos bens já existem); um retrato do mercador seria enfeite, não é pedido.

## Prova
`tests/unit/test_market2_{model,presenter,row,order,layout}.gd` (36 testes) e `tests/integration/test_market2_view.gd` (16), com o jogo real, a ponte real e os textos de verdade, sem janela. Cabem 10, 21 (P63) e 40 bens, e os números mais largos (999999), a 1152 x 648 e a 900 x 570, com a barra de pedido e os pés à vista e nada cortado, fora da tela ou sobreposto (`UiProbe`); as listas rolam por dentro da página e as colunas ficam sob os títulos com ou sem a barra de rolagem. A cena prova: as listas iguais à ponte e nenhum texto de chave que falta; escolher por foco, clique e Enter; comprar e vender enviam UM pedido com o bem, a quantidade e o lado certos e mostram a resposta; cada aviso antes de apertar; a recusa da resposta (longe) sem mudar nada; "Máx." sem aviso; relógio parado; Esc, E e ✕ (um `closed` cada); as abas; sem jogo ou sem conta ("indisponível"); abrir, ler e fechar sem mudar o `state_hash`; a atualização a cada segundo com a escolha e o foco mantidos; a falta em palavras. Também passam os 18 scripts existentes que usam a tela de mercado (156 testes) e a varredura de avisos do GDScript (zero).
[LIM] Sem janela não há pixel: cor, contraste e desenho só pela prévia desenhada; nada foi visto numa janela real.

## Teste existente alterado (AGENTS 9.5): aguarda aprovação de Arthur
`tests/integration/test_player_journey.gd` (+11 linhas): a jornada compra e vende pelos nós da tela de hoje (tabela, quantidade, Comprar), que a tela nova não tem. Ele passa a ligar `LW_MARKET_CLASSIC=1` no preparo e a devolver a variável no fim, como já faz com `LW_INVENTORY_CLASSIC`; a tela nova tem teste próprio. Alternativa, sem tocar no teste: o padrão do `main` continua a tela de hoje e a variável liga a nova.

## Tamanho do PR (AGENTS 5.2)
Passa do teto de ~300 linhas e ~8 arquivos: 6 arquivos de código (cerca de 1.100 linhas, o maior com 296) e 7 de teste (cerca de 1.100), mais as 16 chaves de texto e a ligação de 7 linhas no mundo. Não dá para dividir sem deixar a tela quebrada no meio: a tela, a linha, a barra de pedido, o modelo, o apresentador e o layout dividem um só contrato.
