# Componentes de interface que podem ser compartilhados (levantamento, 07/12/2026)

Pedido de Arthur: base visual comum do Living World, sem arquitetura exagerada nem motor paralelo. **Isto é levantamento e proposta, não implementação.** O tema compartilhado só se aplica depois do aceite visual do Inventário 2.0, tela a tela (delegação da frente, seção 3). A identidade final segue o estudo B e o resultado da demonstração.

Referências: o `main` em `9e875b7`; o Inventário 2.0 nos ramos em rascunho (#280, #305, #307, #313, #314, #316 e a UX-3b); o HUD de combate no ramo do #309.

## 1. Como está hoje

| Estilo | Onde vale | Corpo, título, margem |
|---|---|---|
| `MarketTheme` (cinza-azulado escuro, destaque azul) | mercado (compra, venda, contratos), oficina, painel atual do inventário | 16, 24, 16 px |
| `Inventory2Theme` (estudo B: petróleo escuro, destaque ciano, âmbar e dourado) | só o Inventário 2.0 | 14, 22, 8 px |
| Padrão do Godot, sem tema | HUD base, avisos de interação, coleta, HUD de combate (#309) | do motor |

Não há `.tres`: tudo é montado em código. Texto sempre por chave (`UiText`). Teclas das dicas lidas do `InputMap`.

## 2. Inventário de componentes

"Pronto" = já funciona e pode ser levado a outra tela com pouca mudança.

| Área | O que existe | Pronto? | Observação |
|---|---|---|---|
| **Janelas e painéis** | `Inventory2Window.rect_for`: janela centralizada, fração da tela entre 900×570 e 1400×820, sempre dentro dela; painéis com variações de tema (janela, rebaixo) | sim | mercado, oficina e painel atual usam painel centralizado de tamanho mínimo, sem acompanhar a janela |
| **Botões e abas** | abas com ícone, pílulas de subfiltro e botão principal (`Inventory2Theme`); botões do `MarketTheme`; abas do mercado | sim | falta um só desenho de aba |
| **Tipografia** | título, seção, corpo, pequeno e apagado, por variação de tema | sim | duas escalas diferentes (tabela acima): escolher uma |
| **Cores e estados** | normal, foco, apontado, apertado, selecionado, indisponível, aviso | sim | as cores estão repetidas em dois temas |
| **Ícones** | `Inventory2Icon`: polígonos próprios em código para os 3 itens, os 10 bens, moeda, cadeado e espaços | provisório | nenhuma outra tela tem ícone; arte final, se vier, passa pelo Maestro |
| **Barras e indicadores** | `Inventory2Bar` (carga com marca de limite e excesso em outra cor; modo proporção) | sim | coleta, oficina e HUD de combate usam a `ProgressBar` padrão |
| **Cartões de informação** | `Inventory2Card` (ícone, nome, estado, raridade, linhas chave/valor, botão) | sim, com pouca adaptação | serve a oferta de mercado, peça à venda e receita |
| **Seleção e foco** | o foco sobrevive ao redesenho; a rolagem não salta ao escolher; foco inicial definido; selecionado, focado e equipado têm marcas diferentes | sim (como regra) | levar as regras junto com os testes, não só o desenho |
| **Atalhos** | `Inventory2Hints` (teclas desenhadas como tecla, quebram em linhas); mercado e oficina usam uma frase com as teclas | sim | regra provisória: Enter e duplo clique agem na entrada; Espaço só no botão focado |
| **Avisos e confirmações** | `AbandonConfirm` e `SaleConfirm` (mesmo molde: véu que bloqueia cliques, foco preso, Esc cancela); linha de resultado; recusa temporizada no HUD de combate | parcial | são duas cópias do mesmo molde: candidata clara a um componente só |
| **Indisponível e vazio** | espaço ou aba apagado com cadeado e dica; frase de lista vazia; frase de leitura indisponível; pausado desliga as ações e explica | sim (como padrão) | mercado e oficina têm frases próprias |
| **Espaçamento e resolução** | constantes de margem e separação em cada tema; layout do Inventário 2.0 testado em quatro tamanhos, de 920×590 a 1920×1080 | parcial | o projeto não tem `[display]`: em tela grande a interface fica pequena (pendência **P43**, sua) |

## 3. Proposta (para depois do aceite)

1. **Uma pasta `src/presentation/ui/common/`** só com o que tiver pelo menos duas telas usando: tema (cores, tamanhos e variações do estudo B), barra de dicas, retângulo de janela, barra, cartão e confirmação. Sem classe-base de tela e sem "framework".
2. **Uma tela por PR**, nesta ordem: mercado (maior uso e três abas), oficina e coleta, HUD de combate, HUD base. O painel atual do inventário sai quando o novo virar o padrão.
3. **Nada muda de comportamento** na troca de visual: cada PR leva os testes existentes sem alterá-los e acrescenta o do teclado e o das resoluções.
4. O `MarketTheme` só é apagado quando a última tela sair dele.

**Decisão sua (depois de ver a demonstração):** a identidade do estudo B (cores, cantos, densidade) vale para o jogo inteiro? Recomendo sim, com uma só escala de letras.
