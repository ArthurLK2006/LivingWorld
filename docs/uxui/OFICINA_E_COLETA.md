# Oficina, fabricação e coleta: auditoria e propostas (08/12/2026)

> **Superado em parte (11/12):** a coleta passou à **barra curta sobre o recurso** (I1, sem cartão fixo) e a oficina **fica aberta** enquanto fabrica, na identidade Clareira (R3). Vale o `KIT_DE_INTERFACE.md` e o `PLANO_DA_FRENTE.md`; o texto abaixo registra a auditoria e as propostas de 08/12.

Pedido de Arthur (08/12). **Arthur escolheu, em 08/12, a B (quadro de receitas) para a oficina e a 2 (cartão no canto) para a coleta.** A escolha é do formato: o aceite do desenho e da tela pronta continua sendo dele. **Em 09/12 há peças em rascunho, sem ligação com o jogo: na oficina, o cartão de receita (#345) e os textos e estados (#349); na coleta, o cartão (#351) e as frases dele (#353).** Em 08/12 o Maestro informou a direção de Arthur e liberou preparar a **oficina B em rascunho depois que o #340 (escala de tela) entrasse no `main`** (entrou em 09/12): sem tocar combate nem cena, avisando antes de mexer em `pt_br.json`, e com integração só com o aceite de Arthur. A coleta continua sem liberação de código. Não cria regra, atributo, receita nem profissão. Fontes: código do `main` em `52b90f59` (leitura; sem janela).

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
- **O que muda o tempo:** só o material. O patamar de coleta muda só o rendimento. A ferramenta é exigida, mas não muda o tempo nem o rendimento. Nenhum outro equipamento ou habilidade entra na conta.
- A visão aprovada (decisão 09 das 38) é que a coleta use ferramentas e proficiência; **ferramentas melhores** foram adiadas por Arthur para depois do primeiro ciclo jogável do v0.1 (07/12, P45).
- **Decisão de Arthur (08/12):** o tempo da coleta passa a variar com a ferramenta e a perícia **depois, junto das ferramentas melhores** (P45). Fórmula e valores não estão definidos; nada muda agora.

## 2. Achados
1. "Fabricar" fica ligado mesmo sem material; a recusa só aparece depois do clique.
2. Não há botão de cancelar, embora a ponte tenha `request_cancel_craft` e `request_cancel_gather`. Hoje só se afastando. Cancelar não gasta nada.
3. O texto promete "ou instrutor por 400 moedas", mas **o jogo não tem como aprender com instrutor**: `request_learn_recipe` existe na simulação, sem método na ponte nem tela. O instrutor está no escopo do v0.1 (DEC-243), com o escopo básico aprovado em 05/12 e a implementação pendente (P26); **o preço de 400 moedas não está aprovado**.
4. O painel de coleta fica na tela o tempo todo; o resultado ("Coleta concluída.") não diz quanto veio, embora a resposta informe; o estoque do ponto é lido e não é mostrado; a ferramenta exigida não é avisada antes.
5. `request_cancel_gather` não confere o tipo da atividade: se chamado durante uma fabricação, cancela a fabricação (o cancelar da fabricação confere). Confirmado e já corrigido pelo Maestro num ramo dele (08/12), ainda fora do `main`; a tela nova só oferece cada botão na própria atividade.
6. Não chegam à tela: atributos do produto, pontos para o próximo nível e, antes de começar a coletar, tempo, rendimento e ferramenta.

## 3. Propostas para a oficina

| Proposta | Ideia | Forte em | Custa mais |
|---|---|---|---|
| A. Bancada do ferreiro | tela cheia: receitas pregadas à esquerda, a peça sobre a bigorna, o metal contado na bancada | identidade própria e clareza do material | mais arte (bancada e bigorna) |
| **B. Quadro de receitas (escolhida)** | três cartões grandes, um por receita, com tudo visível | rapidez e comparação; mais barata | menos clima de oficina; com muitas receitas precisa de rolagem |
| C. Gaveta ao lado | painel estreito à direita, mundo à vista | discreta; cresce bem em lista | menos imponente |

A UX tinha recomendado a A pela identidade própria; **Arthur escolheu a B (08/12)**, a mais barata e a de comparação mais rápida.

Nas três: imagem da peça, "você tem" ao lado do necessário, motivo escrito antes de apertar, botão Cancelar no acompanhamento, teclado (setas, Enter, Esc ou E).

### 3.1 O quadro de receitas, em detalhe

**Estrutura** (janela de 1040×568 no meio de 1152×648):
- Cabeçalho: "Oficina", a perícia de forja e fechar.
- Três cartões lado a lado, um por receita: imagem da peça, nome, qualidade, material (necessário e "você tem"), tempo, o motivo quando não dá e o botão "Fabricar".
- Rodapé: "Na mochila: …" e as teclas. Se um dia houver mais de três receitas, a fileira rola para o lado.

**Estados do cartão**

| Estado | Como a tela sabe | O que mostra |
|---|---|---|
| dá para fabricar | receita conhecida, material bastante | botão ligado |
| falta material | "você tem" menor que o necessário | botão apagado e "Faltam N de metal" |
| travada | receita não conhecida | imagem apagada, botão apagado e o patamar |
| ocupado, pausado ou indisponível | como hoje | botões apagados e a frase de hoje |

**Depois de "Fabricar"**, como hoje, o quadro fecha. No alto fica o acompanhamento: peça, barra, tempo restante e "Cancelar". Pronta, ele diz que está pronta, com "Concluir" (o E também conclui). Afastar-se cancela. Os botões do acompanhamento seguem as exigências da seção 6.

**Teclado:** o foco começa no primeiro "Fabricar" ligado; setas ou Tab mudam de cartão; Enter fabrica; Esc ou E fecham.

**Dados:** todos já chegam à tela de hoje (receitas, quantidade em mãos, patamar, qualidade, perícia, progresso e peças da mochila). **O quadro não pede leitura nova.**

**Peças:** reaproveita o tema e a imagem de item do inventário; novas, o cartão de receita e o acompanhamento de atividade.

## 4. Alternativas para coleta e mineração

| Alternativa | Ideia | Forte em | Custa mais |
|---|---|---|---|
| 1. No próprio ponto | anel de progresso sobre a árvore ou a rocha | o olho fica no mundo | acompanhar a câmera; pode sumir atrás de algo |
| **2. Cartão no canto (escolhida)** | cartão pequeno embaixo à esquerda, só enquanto coleta | claro, com imagem e estoque, sem cobrir o centro | uma peça nova |
| 3. Painel de hoje, enxuto | o painel atual, só enquanto coleta | menor custo | continua com cara de protótipo |

**Arthur escolheu a 2 (08/12)**, a mesma que a UX recomendava. Nas três: nada na tela sem coleta, "+3 Madeira" no fim e botão de parar.

### 4.1 O cartão de coleta, em detalhe

**Posição:** embaixo à esquerda, a 16 px das bordas, com 236 px de largura, para não cobrir o aviso de interação nem o texto do centro. Sem coleta, nada na tela.

| Momento | O que mostra |
|---|---|
| coletando | imagem e nome do material, "faltam N min · rende N", barra, "No bosque: N de M" (ou "Na jazida") e "Parar" |
| terminou | "+N Madeira", "Você leva N · Peso: x de y" e a linha da perícia; some depois de alguns segundos |
| parou ou se afastou | a frase de cancelamento |
| não dá para começar | as recusas de hoje, sem mudança |

**Dados:** tudo já chega pela ponte (`peek_gather`: tempo restante e quantidade travada no início; `peek_gather_nodes`: estoque do ponto; resposta da conclusão: quanto veio; `peek_gather_skill`; `peek_player_economy`: mochila e peso). **O cartão não pede leitura nova** e mostra o tempo que o jogo informar: se uma regra futura mudar o tempo, ele acompanha sem mudar a tela.

**"Parar":** botão de mouse, com as exigências da seção 6. Nenhuma tecla nova.

## 5. Textos novos (chaves propostas, no padrão das de hoje)

| Chave | Texto |
|---|---|
| `ui.craft.card_quality` | Qualidade |
| `ui.craft.card_time` | Tempo |
| `ui.craft.card_held` | você tem {held} |
| `ui.craft.needs_tier` | Precisa do patamar {tier} em Forja |
| `ui.craft.missing` | Faltam {amount} de {good} |
| `ui.craft.missing_one` | Falta {amount} de {good} |
| `ui.craft.cancel` | Cancelar |
| `ui.craft.cancel_note` | Cancelar ou se afastar não gasta o material. |
| `ui.craft.cancelled_by_player` | Fabricação cancelada. O material continua com você. |
| `ui.craft.ready` | {item}: pronta |
| `ui.craft.ready_note` | Conclua na oficina. |
| `ui.craft.finish` | Concluir |
| `ui.craft.card_hints` | [←][→] mudam de quadro · [Enter] fabrica · [{cancel_key}] ou [{interact_key}] fecha |

"{item}: pronta" vale para as três peças de hoje (todas femininas); peça de nome masculino pede outra frase.

Coleta (cartão): `ui.gather.prompt_stock` "[{key}] Coletar {good} · restam {stock}", `ui.gather.progress` "faltam {minutes} min · rende {quantity}", `ui.gather.stock_wood` "No bosque: {stock} de {max}", `ui.gather.stock_ore` "Na jazida: {stock} de {max}", `ui.gather.stop` "Parar", `ui.gather.stopped` "Coleta cancelada.", `ui.gather.result` "+{quantity} {good}", `ui.gather.carrying` "Você leva {held} · Peso: {weight} de {capacity}". Já existem e são reaproveitadas: `ui.gather.skill`, `ui.gather.tier.*` e `ui.gather.cancelled` (afastar-se).

## 6. Depende de quem

| # | Pedido | De quem | Sem isso |
|---|---|---|---|
| O1 | ensino por instrutor: escopo básico já aprovado por Arthur (05/12), implementação depois de medir acesso, preço e materiais (P26) | Maestro | a tela nova mostra só o patamar, sem preço nem promessa |
| O2 | leitura de tempo, rendimento e ferramenta do ponto antes de coletar | Maestro (opcional) | o aviso mostra só o bem e o estoque |
| O3 | conferir o tipo no cancelar da coleta | Maestro: corrigido num ramo dele, falta entrar no `main` | a tela se protege sozinha |
| O4 | botão clicável na tela do mundo junto do combate | respondido pelo Maestro: não conflita, com as exigências abaixo | |
| O5 | miniaturas oficiais das peças | Arte | seguem as provisórias |

**Botões na tela do mundo (Parar, Cancelar, Concluir):** o clique do combate usa `_unhandled_input`, e um botão o consome antes. Exigências do Maestro: botão **sem foco de teclado** (`focus_mode = NONE`, porque o Espaço é o pulo e acionaria o botão focado), contêineres em volta com `mouse_filter = IGNORE` e o botão direito só da câmera. Por isso são botões de mouse; no teclado, afastar-se continua cancelando.

Usar o Esc para parar uma atividade no mundo seria mudar os controles aprovados: **não está em nenhuma proposta**.

## 7. Como implementar, quando liberado
- Pastas novas, atrás de uma chave, como o Inventário 2.0; as telas de hoje e os testes delas ficam como estão até o aceite (o de hoje exige o painel de coleta sempre visível).
- Reaproveitar as leituras e os modelos atuais; nada calculado por regra própria.
- Fatias da oficina, dentro do teto do AGENTS 5.2.2: (1) cartão de receita (**feito, em rascunho: #345**, com as frases chegando prontas); (2) textos e estados (**feito, em rascunho: #349**; traduz as chaves em frases e decide o estado a partir da ponte; 8 chaves novas em `pt_br.json`, avisadas ao Maestro); (3) quadro e teclado; (4) acompanhamento; (5) ligação atrás da chave e prova na cena real. Coleta: (1) cartão (**feito, em rascunho: #351**); (2) frases e momentos (**feito, em rascunho: #353**; 9 chaves novas em `pt_br.json`, avisadas ao Maestro); (3) controlador (relê a coleta, entrega uma vez, avisa a coleta cancelada, Parar) e ligação atrás da chave, depois do aceite visual de Arthur.
