# Oficina no visual B (UI-B3)

Estado: PR em rascunho, ramo `ux-oficina-b`. Empilhado sobre o visual B do inventário (#393), a moldura comum (#415) e a oficina da Clareira (#372, que este desenho substitui). Nada vai ao `main` sem o aceite de Arthur; o painel anterior volta com `LW_WORKSHOP_CLASSIC=1`.

## O desenho (1152 x 648; cabe também a 900 x 570)
Mesma moldura do inventário: barra de cima (marca, cápsula com a habilidade da forja, ✕), placa "Oficina" e o livro de duas páginas.
- Página da esquerda, faixa "Receitas": uma casa por receita, com a IMAGEM OFICIAL do que é feito e o nome. Escolhida = casa apertada (dourada). Falta material = esmaecida; travada = mais esmaecida, com cadeado; pronta para concluir = marca verde no canto. As casas quebram a linha pela largura da página e a lista ROLA na vertical por dentro dela.
- Página da direita, faixa com o nome da receita: retrato, "Produz: N × Bem", o material (figura, "Metal 3", "você tem N", em vermelho quando falta), qualidade e tempo, o motivo (falta, travada, forja ocupada, pronta) e o botão Fabricar FIXO no pé (o texto rola; o botão não).
- Faixa do andamento sob as páginas, só com fabricação em curso: barra, "Faltam N min", Cancelar e, pronta, Concluir. O quadro segue aberto enquanto fabrica (como no #372); fechado, fica só a barra sobre a forja.
- Ao abrir o quadro, a receita escolhida é: a que está sendo feita, senão a primeira que dá para fazer, senão a primeira (de novo a cada abertura: o que o jogador escolheu numa visita não vale na seguinte, quando o material já é outro).
- Teclado: ao abrir, o foco está no Fabricar (Enter fabrica a receita escolhida); as setas e o Tab passam pelas casas (focar uma casa a escolhe); Enter ou clique numa casa a escolhe e leva o foco ao Fabricar; E conclui a pronta (senão fecha); Esc fecha.

## Escolhas (para o REGISTRO_DE_ESCOLHAS)
| Escolha | Por quê |
|---|---|
| Duas páginas (lista à esquerda, detalhe à direita) em vez dos três cartões do #372 | 12 receitas (21 com o piloto) não cabem em cartões lado a lado; a grade rola e o botão não sai da tela |
| Botão Fabricar único, fixo, com o nome `WorkshopMake_<receita escolhida>` | o teste da jornada (do `main`) clica por esse nome; este PR não o altera (as mudanças dele vêm da pilha, no #372, e estão descritas lá) |
| Habilidade da forja na cápsula, sem abas nem bolsa de moedas | a oficina não tem abas nem moeda; nada inventado para preencher a barra |
| Sem barra de dicas de teclas; os dois textos de dicas do #372 saem do arquivo de textos | a barra de dicas não é a linguagem do visual B |
| Figura sempre a oficial do bem ou da peça, nunca símbolo | regra de Arthur; o cadeado e a marca de pronta são sinais, não figuras |
| Motivo da forja pronta = "Espada: pronta", não "100%" | a forja tem uma peça esperando |
| Sem material (ou receita travada, forja ocupada, relógio parado), o Fabricar fica APAGADO e a página diz o motivo | o painel de hoje deixa o botão ligado e a ponte recusa; aqui o motivo já está na tela, então o botão não promete o que não vai acontecer. Nada muda na regra: quem decide continua sendo a ponte |
| Abrir o quadro escolhe de novo a receita (a em andamento, senão a primeira que dá para fazer) | com o piloto da Economia a espada deixa de ser a única/primeira receita; o quadro não pode abrir numa que o jogador não consegue fazer só porque a visita anterior terminou nela |

## Textos (por chave, em `data/text/pt_br.json`)
Novos: `ui.craft.recipes` ("Receitas") e `ui.craft.produces` ("Produz: {quantity} × {name}"). Retirados: `ui.craft.card_hints` e `ui.craft.ready_hints` (eram só do #372, o `main` não os tem; a barra de dicas não existe mais).

## Dados
Só o que a ponte já devolve. A saída em BEM ("Produz: 2 × Metal") acende quando a leitura da Economia trouxer `output_good_id` e `output_quantity` (lidos por nome, num só lugar: `Workshop2Presenter._output_of`); sem eles mostra a peça, como hoje. Nenhuma API nova.

## Prova
`tests/unit/test_workshop2_*.gd` e `tests/integration/test_workshop2_view.gd` (reescritos: os do #372 só existiam em rascunho). Cabem 3, 12 e 30 receitas a 1152 x 648 e a 900 x 570, com o botão Fabricar à vista e nada cortado, fora da tela ou sobreposto (`UiProbe`). Também estão provados: o foco (do Fabricar ao clicar numa casa, e do ✕ depois de fabricar), a escolha que sobrevive à atualização da leitura, a reabertura, o relógio parado (Fabricar, Cancelar e Concluir apagados e nada enviado), a faixa do andamento no pior caso a 1152 x 648 e a 900 x 570 (frases de verdade, "Armadura pesada") e o Fabricar apagado enquanto não há receita. A jornada do jogador (`test_player_journey`) passa; este PR não a altera. LIMITE: sem janela não há pixel; a prévia foi conferida pela árvore de controles desenhada em HTML, não no jogo.

## Tamanho do PR (AGENTS 5.2)
Passa do teto de ~300 linhas e ~8 arquivos (×1,5): 16 arquivos de código e teste e cerca de 1.400 linhas contadas (código +469/−278; teste +458/−197), com o cartão do #372 saindo inteiro. Não dá para dividir sem deixar a tela quebrada no meio: a casa, o detalhe, a faixa, o apresentador, o layout e a tela dividem um só contrato de dados (`Workshop2RecipeData`) e substituem o cartão (`Workshop2Card`), que a tela e os testes do #372 ainda usam; qualquer pedaço sozinho deixa classes sem uso ou a tela apontando para o que foi apagado. Se o Maestro preferir dividir, o corte possível é: (1) dados e apresentador; (2) casa, detalhe e faixa; (3) layout, tela e documento, cada um em rascunho sobre o anterior.
