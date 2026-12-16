# Oficina no visual B (UI-B3)

Estado: PR em rascunho, ramo `ux-oficina-b`. Empilhado sobre o visual B do inventário (#393), a moldura comum (#415) e a oficina da Clareira (#372, que este desenho substitui). Nada vai ao `main` sem o aceite de Arthur; o painel anterior volta com `LW_WORKSHOP_CLASSIC=1`.

## O desenho (1152 x 648; cabe também a 900 x 570)
Mesma moldura do inventário: barra de cima (marca, cápsula com a habilidade da forja, ✕), placa "Oficina" e o livro de duas páginas.
- Página da esquerda, faixa "Receitas": uma casa por receita, com a IMAGEM OFICIAL do que é feito e o nome. Escolhida = casa apertada (dourada). Falta material = esmaecida; travada = mais esmaecida, com cadeado; pronta para concluir = marca verde no canto. As casas quebram a linha pela largura da página e a lista ROLA na vertical por dentro dela.
- Página da direita, faixa com o nome da receita: retrato, "Produz: N × Bem", o material (figura, "Metal 3", "você tem N", em vermelho quando falta), qualidade e tempo, o motivo (falta, travada, forja ocupada, pronta) e o botão Fabricar FIXO no pé (o texto rola; o botão não).
- Faixa do andamento sob as páginas, só com fabricação em curso: barra, "Faltam N min", Cancelar e, pronta, Concluir. O quadro segue aberto enquanto fabrica (como no #372); fechado, fica só a barra sobre a forja.
- Teclado: ao abrir, o foco está no Fabricar (Enter fabrica a receita escolhida); as setas e o Tab passam pelas casas (focar uma casa a escolhe); Enter ou clique numa casa a escolhe e leva o foco ao Fabricar; E conclui a pronta (senão fecha); Esc fecha.

## Escolhas (para o REGISTRO_DE_ESCOLHAS)
| Escolha | Por quê |
|---|---|
| Duas páginas (lista à esquerda, detalhe à direita) em vez dos três cartões do #372 | 12 receitas (21 com o piloto) não cabem em cartões lado a lado; a grade rola e o botão não sai da tela |
| Botão Fabricar único, fixo, com o nome `WorkshopMake_<receita escolhida>` | o teste da jornada (do `main`) clica por esse nome; não é alterado |
| Habilidade da forja na cápsula, sem abas nem bolsa de moedas | a oficina não tem abas nem moeda; nada inventado para preencher a barra |
| Sem barra de dicas de teclas (o texto existe, escondido) | a barra de dicas não é a linguagem do visual B |
| Figura sempre a oficial do bem ou da peça, nunca símbolo | regra de Arthur; o cadeado e a marca de pronta são sinais, não figuras |
| Motivo da forja pronta = "Espada: pronta", não "100%" | a forja tem uma peça esperando |

## Textos (por chave, em `data/text/pt_br.json`)
Novos: `ui.craft.recipes` ("Receitas") e `ui.craft.produces` ("Produz: {quantity} × {name}"). Alterado: `ui.craft.card_hints` (rótulo escondido; a frase não aparece na tela).

## Dados
Só o que a ponte já devolve. A saída em BEM ("Produz: 2 × Metal") acende quando a leitura da Economia trouxer `output_good_id` e `output_quantity` (lidos por nome, num só lugar: `Workshop2Presenter._output_of`); sem eles mostra a peça, como hoje. Nenhuma API nova.

## Prova
`tests/unit/test_workshop2_*.gd` e `tests/integration/test_workshop2_view.gd` (reescritos: os do #372 só existiam em rascunho). Cabem 3, 12 e 30 receitas a 1152 x 648 e a 900 x 570, com o botão Fabricar à vista e nada cortado, fora da tela ou sobreposto (`UiProbe`). A jornada do jogador (`test_player_journey`) passa sem alteração. LIMITE: sem janela não há pixel; a prévia foi conferida pela árvore de controles desenhada em HTML, não no jogo.
