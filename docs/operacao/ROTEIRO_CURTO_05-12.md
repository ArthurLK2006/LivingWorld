# Roteiro de teste (o que abrir, testar e avaliar)

Jogar não é aceitar: os aceites são frases suas, depois. São três coisas, em qualquer ordem. Feche uma janela antes de abrir a outra.

## A. O jogo atual (cerca de 20 minutos)

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/jogar-validacao
```

**Teclas:** W A S D andam, Shift corre, **E** usa, **I** mochila, Esc fecha, **P** pausa, **1** e **2** velocidade, **F5** salva e **F9** carrega (no Mac pode ser com **fn**), **Shift+Tab** painel econômico.

| Bloco | O que fazer | O que olhar |
|---|---|---|
| 1. Começo | Aperte **F9** sem ter salvo; depois **I**. | Mensagem clara, nada muda; na mochila, a espada e a armadura leve. (Se carregar um jogo salvo antes, tudo bem: pule.) |
| 2. Mercado | Vá à praça do povoado A (leste, depois dos dois marcos azul-claros, um pouco ao sul). **E**. Com o jogo pausado, compare com **Shift+Tab**. | Preços e estoque iguais nas duas telas. |
| 3. Encomendas | Aba **Contratos**: aceite as 3 (aparecem até as 08:00 do jogo), entregue uma (compre 5 pães) e abandone outra. | "Abandonar" pede confirmação; o dinheiro bate com o prometido. |
| 4. Coleta | No bosque (a oeste da praça), **E** e espere. Afaste-se no meio de uma coleta. | Madeira entra, o peso sobe; afastar-se cancela. |
| 5. Fabricação | Compre 3 metais, vá à oficina (perto do mercado), fabrique a espada. No meio: **F5**, espere, **F9**. | A barra volta de onde estava; a espada nova aparece na mochila. |
| 6. Mochila e venda | Equipe, guarde, equipe de novo; venda a espada solta (aba **Vender equipamento**). | Nada some nem duplica; a peça equipada não pode ser vendida. |
| 7. Salvar | **F5**, venda ou compre algo, **F9** três vezes. | Sempre volta ao ponto salvo. |
| 8. Prazo | Perto das 22:00 do jogo (use **2**), aba **Contratos**. | A encomenda que sobrou aparece como "Vencido". |

**Me diga:** o número do bloco que falhou e o que viu; o que pareceu estranho na regra, no preço, no tempo ou na tela; e se o visual está aceitável (sim ou não). Textos exatos e números: [VALIDACAO_UNICA_05-12](VALIDACAO_UNICA_05-12.md), seção 3.

## B. Inventário novo (protótipo, 3 minutos)

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/inventario-2-v1 -s res://demo_local/demo_inventario.gd
```

Aperte **I** (a mochila vem cheia de exemplo). Não use F5. A figura no meio é uma prévia parada, não o personagem 3D. **Responda:** a disposição e a leitura estão aceitas (sim ou não)? O que mudaria?

## C. O ferreiro (3 minutos)

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/validar-ferreiro -s res://demo_local/demo_ferreiro.gd
```

Três ferreiros animando sem sair do lugar e, atrás, um andando como um morador. **1** e **2** velocidade, **P** pausa, setas e mouse giram. Não use F5. **Responda:** o visual agrada? O pé escorregando incomoda? (A integração e em qual morador ligar são decisões separadas, depois.)

## Depois: combate

Quando o combate estiver na janela, entram aqui: o teste do save antigo (salvar no jogo atual e carregar no jogo com combate) e o roteiro da primeira prova de combate.
