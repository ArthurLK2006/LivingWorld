# Oficina, fabricação e coleta: auditoria e propostas (08/12/2026)

Pedido de Arthur (08/12). **Nada está implementado:** o código só começa com a escolha dele e a liberação do Maestro. Não cria regra, atributo, receita nem profissão. Fontes: código do `main` em `52b90f59` (leitura; sem janela).

Maquetes: Canvas privado https://claude.ai/artifact/BNpikemTxLfofDtU6Ji8Ye (versão `1796743550-fefe`). O fundo é ilustrativo e as imagens são provisórias.

## 1. Como funciona hoje

### Oficina (tecla de interação junto à forja)
- Painel central de 640 px em texto, sem imagens. Congela o personagem e a câmera. Fecha com Esc, E ou "Fechar".
- Três receitas, um só material (metal):

| Receita | Metal | Tempo de jogo (tempo real em 1x) | Qualidade da receita | Como se conhece |
|---|---|---|---|---|
| Espada | 3 | 20 min (25 s) | Comum (30) | desde o início |
| Armadura leve | 4 | 30 min (38 s) | Comum (30) | patamar Profissional (nível 25), ou instrutor por 400 |
| Armadura pesada | 8 | 45 min (56 s) | Comum (30) | patamar Mestre (nível 60), ou instrutor por 1200 |

- A qualidade mostrada soma o bônus do patamar (0, 25 ou 55).
- "Fabricar" inicia e fecha o painel; fica uma caixa no alto com barra e tempo restante. Pronta, o E conclui.
- O material só sai da mochila **na conclusão**. Afastar-se cancela.
- Uma atividade por vez (coleta ou fabricação).

### Coleta e mineração (tecla de interação junto ao ponto)
- Painel de 380 px no alto à direita, **sempre visível**: bens, peso e a perícia de coleta, mesmo sem coletar.
- Durante a coleta: barra e porcentagem. Ao terminar, entrega sozinho.

| Ponto | Tempo (real em 1x) | Rende (aprendiz, profissional, mestre) | Estoque e reposição | Ferramenta |
|---|---|---|---|---|
| Bosque (madeira) | 10 min (13 s) | 3, 4, 6 | 40; +2 por hora | obrigatória, não se gasta |
| Jazida (minério) | 15 min (19 s) | 2, 3, 4 | 30; +1 por hora | obrigatória, não se gasta |

- O jogador começa sem ferramenta.

## 2. Achados
1. "Fabricar" fica ligado mesmo sem material; a recusa só aparece depois do clique.
2. Não há botão de cancelar, embora a ponte tenha `request_cancel_craft` e `request_cancel_gather`. Hoje só se afastando. Cancelar não gasta nada.
3. O texto promete "ou instrutor por 400 moedas", mas **o jogo não tem como aprender com instrutor**: `request_learn_recipe` existe na simulação, sem método na ponte nem tela.
4. O painel de coleta fica na tela o tempo todo; o resultado ("Coleta concluída.") não diz quanto veio, embora a resposta informe; o estoque do ponto é lido e não é mostrado; a ferramenta exigida não é avisada antes.
5. `request_cancel_gather` não confere o tipo da atividade: se chamado durante uma fabricação, cancela a fabricação (o cancelar da fabricação confere). Confirmado pelo Maestro (08/12), na fila dele; a tela nova só oferece cada botão na própria atividade.
6. Não chegam à tela: atributos do produto, pontos para o próximo nível e, antes de começar a coletar, tempo, rendimento e ferramenta.

## 3. Propostas para a oficina

| Proposta | Ideia | Forte em | Custa mais |
|---|---|---|---|
| **A. Bancada do ferreiro** | tela cheia: receitas pregadas à esquerda, a peça sobre a bigorna, o metal contado na bancada | identidade própria e clareza do material | mais arte (bancada e bigorna) |
| **B. Quadro de receitas** | três cartões grandes, um por receita, com tudo visível | rapidez e comparação; mais barata | menos clima de oficina; com muitas receitas precisa de rolagem |
| **C. Gaveta ao lado** | painel estreito à direita, mundo à vista | discreta; cresce bem em lista | menos imponente |

**Recomendação da UX: A** (é a que mais responde ao pedido de identidade própria, sem repetir o livro). Se a prioridade for custo e prazo, B.

Nas três: imagem da peça, "você tem" ao lado do necessário, motivo escrito antes de apertar, botão Cancelar no acompanhamento, teclado (setas, Enter, Esc ou E).

## 4. Alternativas para coleta e mineração

| Alternativa | Ideia | Forte em | Custa mais |
|---|---|---|---|
| 1. No próprio ponto | anel de progresso sobre a árvore ou a rocha | o olho fica no mundo | acompanhar a câmera; pode sumir atrás de algo |
| **2. Cartão no canto** | cartão pequeno embaixo à esquerda, só enquanto coleta | claro, com imagem e estoque, sem cobrir o centro | uma peça nova |
| 3. Painel de hoje, enxuto | o painel atual, só enquanto coleta | menor custo | continua com cara de protótipo |

**Recomendação da UX: 2.** Nas três: nada na tela sem coleta, "+3 Madeira" no fim e botão de parar.

## 5. Textos novos (chaves propostas)

| Chave | Texto |
|---|---|
| `ui.workshop.locked_tier` | Precisa do patamar {tier} em Forja |
| `ui.workshop.missing` | Faltam {amount} de {good} |
| `ui.workshop.state_ready` | dá para fabricar |
| `ui.workshop.state_missing` | falta {good} |
| `ui.workshop.state_locked` | travada |
| `ui.workshop.spend_note` | O material só é gasto quando a peça fica pronta. |
| `ui.workshop.cancel` | Cancelar |
| `ui.workshop.cancelled` | Fabricação cancelada. O material continua com você. |
| `ui.gather.prompt_stock` | [{key}] Coletar {good} · restam {stock} |
| `ui.gather.stop` | Parar |
| `ui.gather.stopped` | Coleta cancelada. |
| `ui.gather.result` | +{quantity} {good} |

## 6. Depende de quem

| # | Pedido | De quem | Sem isso |
|---|---|---|---|
| O1 | decidir o destino do texto do instrutor (ligar o aprendizado ou tirar a promessa) | Arthur e Maestro | a tela nova mostra só o patamar |
| O2 | leitura de tempo, rendimento e ferramenta do ponto antes de coletar | Maestro (opcional) | o aviso mostra só o bem e o estoque |
| O3 | conferir o tipo no cancelar da coleta | Maestro: confirmado, na fila dele (ponte e teste) | a tela se protege sozinha |
| O4 | botão clicável na tela do mundo junto do combate | respondido pelo Maestro: não conflita, com as exigências abaixo | |
| O5 | miniaturas oficiais e, na A, arte da bancada | Arte (depois da escolha) | seguem as provisórias |

**Botões na tela do mundo (Parar, Cancelar):** o clique do combate usa `_unhandled_input`, e um botão o consome antes. Exigências do Maestro: botão **sem foco de teclado** (`focus_mode = NONE`, porque o Espaço é o pulo e acionaria o botão focado), contêineres em volta com `mouse_filter = IGNORE` e o botão direito só da câmera. Por isso são botões de mouse; no teclado, afastar-se continua cancelando.

Usar o Esc para parar uma atividade no mundo seria mudar os controles aprovados: **não está em nenhuma proposta**.

## 7. Como implementar, quando liberado
- Pastas novas, atrás de uma chave, como o Inventário 2.0; as telas de hoje e os testes delas ficam como estão até o aceite (o de hoje exige o painel de coleta sempre visível).
- Reaproveitar as leituras e os modelos atuais; nada calculado por regra própria.
- Fatias dentro do teto do AGENTS 5.2.2: coleta (menor, 2 a 3 PRs) e oficina (4 a 6 PRs), a confirmar.
