# Validação única: as 10 tarefas prontas e sem aceite (05/12/2026)

> **Nada aqui é aceite.** O placar continua **98 de 192 (51,0%)** até você escrever os aceites. O `ROADMAP_STATUS.md` não foi alterado. Teste funcional ("funcionou") e aceite visual ("está claro e bonito o bastante") são coisas separadas.

Base: `main` cc92fab. Fontes (nesta pasta): `PACOTE_ACEITE_1/2/3.md`, `EVIDENCIAS_SEM_ACEITE_02-12.md`, `TESTES_MANUAIS.md`, `PROPOSTA_ROADMAP_STATUS_01-12.md`; e [roteiro da LW-107](../economia/LW-107-roteiro-para-arthur.md). Para escrever este documento nenhum teste ou jogo foi executado e o CI não foi reconferido.

## 1. Resumo

| Recomendação | Tarefas |
|---|---|
| **Aceitar** (nada para ver na janela) | LW-100, LW-147 |
| **Depois da conferência** (roteiro da seção 3) | LW-108, LW-149 |
| **Decisão sua antes** | LW-095, LW-098, LW-101, LW-107, LW-117 (a LW-118, que depende dela, vai junto) |

## 2. Quadro por funcionalidade

### A. Economia viva
**LW-095: salário no lugar da renda de faz de conta.** Recomendação: **decisão antes**.
- Evidência: a renda provisória (`TEMP-LW-066`) não aparece mais em código, dados, testes e ferramentas (conferido hoje); 6 postos pagos em `data/economy/service_posts.json`; 39 testes de folha e postos em 9 arquivos; PR #149.
- Só você: nada na janela.
- Decisão: aceitar pelo critério escrito, mesmo sabendo que a folha dos 6 postos esvazia o caixa dos mercados (o de A chega a 1 moeda no dia 10; P16 aberta) e que a sustentabilidade fica para a LW-094? Recomendo sim, com a ressalva.
- Frase: "Aceito a LW-095 pelo critério escrito, com a ressalva da P16, validando os valores de referência regravados no PR #149."

**LW-098: comerciante que compra, viaja e vende com lucro.** Recomendação: **decisão antes**.
- Evidência: 111 testes de comerciante e caravana (pacote 2, grupo A), mais os do preparo e da ativação (B e C); 6 comerciantes no jogo; o teste de 30 dias passa desde 23/11 (138 vivos).
- Só você: decidir. Ver a viagem na estrada é a LW-099, fora deste pacote.
- Decisão: fecha **agora** com ressalvas (desempenho em aberto; medição 098h6 não feita; os 2 comerciantes de A quase não viajam) ou **depois** da LW-094 e da 098h6? Recomendo depois (como o pacote 2).
- Frase: "A LW-098 fecha depois da LW-094 e da 098h6." (ou "Aceito a LW-098 agora, com a ressalva da 098h.")

**LW-100: carreto automático de mercadoria entre mercados.** Recomendação: **aceitar**.
- Evidência: 75 testes; PRs #190 a #196, #202 e #203 (pacote 3, A1).
- Só você: nada (a chave está desligada no jogo real; ligar é outra decisão, a P7).
- Frase: "Aceito a LW-100."

**LW-101: comparação do carreto com os comerciantes.** Recomendação: **decisão antes (P9)**.
- Evidência: ferramenta de medição, 17 testes e `docs/economia/sp7_equivalencia_fluxo.md`. O carreto **reprovou** nos 4 limites propostos; o cenário dos comerciantes ficou sem dinheiro (inferência).
- Decisão (P9): medir de novo (a) com o dinheiro voltando aos mercados, (b) no jogo com NPCs ou (c) numa janela curta após aquecimento? Recomendo (a) ou (c), e o limite só depois.
- Frase: "P9: medir pela opção (a); o limite eu decido depois." (não muda o placar)

### B. Comércio e encomendas
**LW-107: quadro de encomendas do jogador.** Recomendação: **depois da conferência e de uma decisão**.
- Evidência: 109 testes sem tela e 60 de tela, sem janela (pacote 2, grupos D e E).
- Só você: aceitar, entregar, abandonar, vencer e a aparência (passos 7 a 15 e 31).
- Decisão (107c3): no jogo real **não há encomendas**. Ativar a opção B que você escolheu (rascunho #152, parado) ou encerrar sem ativar? O backlog só fecha a LW-107 com essa resposta; ativar ainda pede medição (DEC-175).
- Frase: "LW-107, interface das encomendas validada na janela." Para fechar: "Aceito a LW-107; sobre a 107c3, decido: ..."

### C. Painel econômico
**LW-108: painel que só lê preços, estoques e conservação do dinheiro.** Recomendação: **depois da conferência**.
- Evidência: 35 testes em 5 arquivos; mexer no painel não muda o jogo (pacote 2, F).
- Só você: os números do painel batem com a tela do mercado (passos 5 e 6). Ressalva: ainda não explica a causa da falta (depende da LW-104).
- Frase: "Aceito a LW-108."

### D. Mundo e preparação da Fase 4
**LW-117: documentos de preparação de facções, política e guerra.** Recomendação: **decisão antes**.
- Evidência: só documentos (decisões, contratos, modelos de dados); você aprovou parte deles em 11/11. Não há teste.
- Decisão: aceitar a entrega dos documentos **sem** aprovar as DEC-213 a DEC-223, que seguem PROPOSTA? Recomendo sim.
- Frase: "Aceito a LW-117; as DEC-213 a DEC-223 continuam como proposta."

**LW-118: 4 províncias e 2 culturas.** Recomendação: **aceitar junto da LW-117**, de que depende.
- Evidência: 46 testes em 5 arquivos (`test_province*`, `test_world_province_queries`, `test_cultures`). É conteúdo fixo: não entra no salvamento.
- Só você: nada (não achei tela que mostre províncias ou culturas).
- Frase: "Aceito a LW-118."

### E. Progressão do personagem
**LW-147: habilidade que melhora com o uso.** Recomendação: **aceitar** (depende da LW-146, ainda parcial: aceitar antes dela é escolha sua).
- Evidência: 39 testes mais 9 de ligação; PRs #204, #206 e #211 (pacote 3, A2).
- Só você: nada obrigatório. Os pontos de Coleta do passo 18 usam este mecanismo; combate, arco, furtividade e comércio ainda não têm ação no jogo.
- Frase: "Aceito a LW-147."

**LW-149: origens e kit inicial.** Recomendação: **depois da conferência** (primeira vez num pacote; depende da LW-147 e da LW-148, esta ainda parcial).
- Evidência: 38 testes em 5 arquivos (3 origens dão o mesmo estado, fora origem e local; origem inexistente é recusada); PRs #218 e #219.
- Só você: o kit na tecla I (passo 3). **Limite (li no código, não vi):** não há tela para escolher a origem; vale a primeira, e você continua nascendo no ponto de sempre.
- Frase: "Aceito a LW-149, sabendo que ainda não há tela para escolher a origem."

## 3. Roteiro único (cerca de 20 minutos; estimativa, ninguém cronometrou)

**Preparação, feita pelo Maestro (você não faz nada):** cria a cópia local `.worktrees/jogar-validacao` a partir do `main` e importa no Godot. **Só nessa cópia**, copia `data/economy/contract_templates.initial.json` por cima de `data/economy/contract_templates.json` e aplica o ajuste do roteiro da LW-107, seção 2 (até 3 encomendas de pão, prazo de 16 h; sem ele não se vê "3 de 3" nem "Vencido"). Nada disso vai para o repositório. Depois ele informa o comando para abrir.

Este roteiro junta os roteiros 1 a 6 de `TESTES_MANUAIS.md` e o da LW-107, sem repetir passos. Os valores em dinheiro diferem dos do roteiro 6 por causa da encomenda: o que importa é nada aparecer ou sumir sem explicação.

**Teclas:** W A S D andam, Shift corre, **E** interage, **I** mochila, Esc fecha, **P** pausa, **1** e **2** velocidade, **F5** salva, **F9** carrega (no Mac, talvez segurando **fn**), **Shift+Tab** painel econômico. Se um passo falhar, anote o número e siga.

| Nº | O que fazer | O que deve acontecer |
|---|---|---|
| 1 | Abra o jogo e aperte **F9** (sem nunca ter usado F5). | HUD em 05:45, 1x. "Não foi possível carregar o slot de teste: ..." e nada muda. Se carregar um jogo antigo, feche e abra. |
| 2 | Aperte **I**. | "Mochila e equipamento"; Arma e Armadura "vazio". |
| 3 | Leia a mochila (kit inicial) e feche com **I**. | Espada (peso 4) e Armadura leve (peso 6), ambas Comum (30); "Peso: 10 / 60"; "Nenhum bem." |
| 4 | Aperte **2**. Corra para leste, passe os dois marcos ciano, ande uns 100 m e vire ao sul uns 40 m. | Na praça do povoado A: "[E] Abrir o mercado". |
| 5 | **P**, depois **Shift+Tab**. No povoado A, anote a linha do Pão. Feche com **Shift+Tab**. | "CONSERVAÇÃO: OK. ..." e "Pão: estoque N ... (comprar X, vender Y)". |
| 6 | **E**, aba Mercado; compare. Tire a pausa. (Se E não abrir pausado, despause e compare logo.) | Pão: "Compra" X, "Venda" Y, "Estoque" N. "Dinheiro: 100". |
| 7 | Aba **Contratos**. | "Encomendas aceitas: 0 de 3"; "Entregar 5 x Pão", "Recompensa: 53" e prazo. |
| 8 | Aceite a primeira. **Não a entregue** (vai vencer). | "Contrato aceito. Recompensa na entrega: 53."; vai para "Meus contratos"; 1 de 3. |
| 9 | Aceite as outras duas quando surgirem (07:00 e 08:00 do jogo). | 3 de 3; "Aceitar" fica cinza. |
| 10 | Escolha a segunda e tente **Entregar** sem pão. | Botão desativado, ou "Você não tem os bens deste contrato." |
| 11 | Compre 5 Pão (aba Mercado), volte e entregue a segunda. | "Entrega feita. Você recebeu 53."; "Concluído"; 2 de 3. No total perde um pouco de dinheiro: é de propósito. |
| 12 | Escolha a terceira e clique **Abandonar**. | Botão avermelhado e afastado; painel central de confirmação, com foco em "Voltar". |
| 13 | Teste "Voltar"; reabra e aperte Esc; reabra e aperte E; reabra e use Tab (sem Enter em "Abandonar"). | Só o painel fecha, nada muda; o foco fica nos dois botões do painel. |
| 14 | Com o painel aberto, aperte **P**; depois **P** de novo. | O painel fecha sozinho; nada é abandonado; pausado, os botões ficam desativados. |
| 15 | Reabra, confirme **Abandonar** e feche a tela (Esc). | "Encomenda abandonada. Não há multa..."; "Abandonado"; 1 de 3; dinheiro igual. |
| 16 | Abra o mercado, compre 1 Ferramenta (cerca de 28); aperte **I** com o mercado aberto; feche. | A mochila **não** abre por cima. Peso passa a 12. |
| 17 | Vá ao bosque (88 m a oeste e 19 m ao sul da praça, marcador verde-musgo). **E** e, no meio da barra, afaste-se (S). | "[E] Coletar"; "Você se afastou: a coleta foi cancelada."; nada entra. |
| 18 | Volte, aperte **E** e espere. | 3 madeiras; peso 27; os pontos de "Coleta" sobem. |
| 19 | No mercado, compre 3 Metal (cerca de 56). Se faltar dinheiro, feche, abra de novo, vá à praça e retome do 16. | Dinheiro cai; peso 42. |
| 20 | Vá à oficina (marcador violeta, a uns 11 m do mercado) e aperte **E**. | "Forja: Aprendiz, nível 0"; Espada liberada (Metal 3); armaduras "Travada: ...". |
| 21 | **Fabricar** a Espada e afaste-se. | Barra "Fabricando Espada…"; "Você se afastou: a fabricação foi cancelada."; o metal continua 3. |
| 22 | Volte, aperte **1**, **E** e **Fabricar**; no meio: **F5**, espere um pouco, **F9**. | A tela pisca e a barra volta como estava no F5. |
| 23 | Com a barra andando, **I**, equipe a Espada, feche. | "Você equipou Espada."; a fabricação continua. |
| 24 | Em "[E] Concluir", aperte **E**; aperte **2**; reabra a oficina e tente fabricar de novo; feche. | "Você fabricou: Espada (Comum)."; duas Espadas (uma "equipada"), metal 0, pontos de Forja acima de 0; "Você não tem material suficiente." |
| 25 | **I**: equipe a Espada nova e a Armadura leve; **Guardar** a Espada e equipe de novo; **P** e **P**; aperte E; feche. | Troca sem sumir nem duplicar; pausado, botões apagados com aviso; E não abre nada por cima; peso sempre 31. |
| 26 | No mercado, aba **Vender equipamento**. | A peça equipada diz "só dá para vender o que não está em uso" (Vender apagado); a Espada solta paga 30. |
| 27 | Espada solta: **Vender**, depois **Voltar**. Aperte **P** e **P**. | Pergunta "...por 30 moedas? A venda não se desfaz."; nada muda; pausado, "Vender" apaga. |
| 28 | **F5**, anote seu dinheiro. Espada solta: **Vender** e, no painel, **dois cliques rápidos** em "Vender". | Uma venda só: +30 (nunca 60). A Espada some e não há como recomprar. |
| 29 | **F9** e reabra a aba. | A Espada e o seu dinheiro do F5 voltam (ignore o "Dinheiro do mercado"). |
| 30 | Venda de novo; espere um instante; **F5** duas vezes; guarde a Espada, compre 1 Pão; **F9** três vezes. | Sempre volta ao F5: equipados, dinheiro, peso 27, madeira 3; um só personagem; nada duplica. |
| 31 | Vencido o prazo da encomenda do passo 8 (por volta das 22:00 do jogo; **2** acelera): mercado, aba **Contratos**. | Ela aparece como "Vencido"; 0 de 3. |

**Opcional, se sobrar tempo:** encher a mochila coletando ("Você não consegue carregar mais nada."); a jazida de minério, bem a leste; E perto de um NPC conversa em vez de coletar.

**O que me dizer:** passos que falharam (número e o que viu); algo estranho no jogo (regra, preço, tempo) ou na tela (texto cortado, painel fora do lugar; nas encomendas, a cor e o espaço do "Abandonar", o painel de confirmação e o botão desativado); e se dá o aceite visual (sim ou não). Capturas, se houver, ficam só no seu computador.

## 4. O que não está pronto para aceite, e por quê

- **LW-101:** o resultado reprovou o limite proposto; falta a P9.
- **LW-098:** desempenho e medição final (098h6) em aberto.
- **LW-107:** nunca foi vista na janela e as encomendas estão desligadas no jogo real (107c3).
- **LW-117:** parte do desenho segue como proposta.
- **Fora das 10 (parciais):** LW-094, 099, 146, 148, 160 e 176. O roteiro testa pedaços da 148, 160 e 176 (oficina, venda, mochila, coleta, F5/F9): o resultado é registrado, mas **não fecha** nenhuma delas.

## 5. Proposta de efeito no `ROADMAP_STATUS.md` (não aplicada)

| Se você aceitar | Total | Fase 3 | Fase 4 | Fase 5 |
|---|---|---|---|---|
| Nada (hoje) | 98/192 (51,0%) | 11/30 (36,7%) | 0/29 | 1/47 (2,1%) |
| Só o grupo A (095, 098, 100, 101) | 102 (53,1%) | 15 (50,0%) | 0 | 1 |
| Só o grupo B (107) ou só o C (108) | 99 (51,6%) | 12 (40,0%) | 0 | 1 |
| Só o grupo D (117, 118) | 100 (52,1%) | 11 | 2 (6,9%) | 1 |
| Só o grupo E (147, 149) | 100 (52,1%) | 11 | 0 | 3 (6,4%) |
| Na ordem sugerida: já (100, 147) | 100 (52,1%) | 12 (40,0%) | 0 | 2 (4,3%) |
| ... mais 108 e 149, após o roteiro | 102 (53,1%) | 13 (43,3%) | 0 | 3 (6,4%) |
| ... mais 095, 107, 117 e 118, após as decisões | 106 (55,2%) | 15 (50,0%) | 2 (6,9%) | 3 |
| Todas as 10 (depois também de 098 e 101) | 108 (56,3%) | 17 (56,7%) | 2 | 3 |

- Base: a proposta de 01/12 (não aplicada). Para cada aceite, a tarefa passaria de "em auditoria" a "concluída", com a sua frase e a data. As linhas das parciais precisam de revisão antes, pois mudaram desde 01/12.
- **Aceitar não autoriza editar o arquivo.** Ele é protegido: diga também "autorizo atualizar o ROADMAP_STATUS".
