# ESTADO DO LIVING WORLD — 14/12/2026

Relatório central e único, atualizado a cada marco ([MAESTRO.md](MAESTRO.md) §9; fila em [FILA.md](FILA.md); sua orientação de 10/12 em [DECISOES_ARTHUR_08-12.md](DECISOES_ARTHUR_08-12.md)). **Nenhum aceite é registrado em seu nome; o placar segue 98 de 192 e o `ROADMAP_STATUS.md` não foi alterado.**

## Atualização simples (14/12): vale sobre tudo o que está abaixo

**O que você já pode jogar**
- **Jogo oficial** (`.worktrees/jogar-oficial`): explorar, inventário novo, equipar, coletar (agora aos poucos e mais rápido), fabricar a espada, vender e salvar (F5/F9).
- **Versão única de teste** (`.worktrees/jogar-experiencia`, local): tudo isso, mais o combate da Prova 1 contra o boneco de treino e a guerreira com espada no lugar da cápsula. Passou na bateria completa de testes (3.882); o último ajuste, a pasta de save, foi testado à parte.

**O que falta para a primeira experiência completa**
1. O seu aceite do combate; depois, corrigir e integrar.
2. A sua avaliação da guerreira; depois, a espada só aparecer quando equipada.
3. As telas novas (coleta, oficina, visual R3) nesta mesma versão.
4. Fabricar e vender deixar de dar prejuízo.

**O que cada frente entrega**
- **Maestro:** as correções do seu teste, a integração do combate e a versão única.
- **UX:** coleta e oficina prontas, com o visual R3 e a verificação verde na oficina.
- **Economia:** o resultado da prova (coletar, fabricar e vender viável e divertido).
- **Arte:** corrigir o que você apontar na guerreira.

**O único teste que depende de você** (cerca de 15 minutos)
`"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/jogar-experiencia -- --guerreira`
1. **I**: equipe a espada.
2. Vá até a praça do povoado A (a leste), clique no boneco, clique de novo (ataque automático) e use **1 a 4**.
3. No mercado de A (**E**), compre uma ferramenta; colete madeira perto da oficina; venda.
4. Compre 3 metais, fabrique a espada na oficina e venda.
5. **F5**, feche, abra de novo e **F9**.

Diga só: combate **aprovado**, **com correções** ou **reprovado**, e o que incomodou no resto. O F5 desta cópia grava numa pasta própria e não mexe no seu save do jogo oficial. Limites já conhecidos: a espada aparece na mão mesmo sem equipar; no ataque automático o dano sai um pouco antes do golpe; as telas de coleta e oficina ainda são as antigas.

**O que falta para a v0.1 oficial:** criaturas, ferimento e derrota, instrutor, crime, 8 eventos, casa do jogador, facções, política e militar, mapa, menus, salvamento completo, otimização e executável. Progresso oficial: **98 de 192 (51%)**, sem aceite novo desde 14/11; há 10 tarefas prontas esperando o seu aceite.

## Detalhes (histórico de 05 a 07/12; vale o relatório acima)
As suas mensagens de 05/12 estão em [DECISOES_ARTHUR_05-12.md](DECISOES_ARTHUR_05-12.md).
**Único aceite registrado aqui: o visual do ferreiro (06/12), que não é tarefa do roadmap; o placar segue 98 de 192 e o `ROADMAP_STATUS.md` não foi alterado.** O ferreiro ([#287](https://github.com/ArthurLK2006/LivingWorld/pull/287)) foi juntado ao `main` pela frente de arte às 10:14 de 06/12 (`7a9e504`), com a ordem que, segundo ela, você deu no chat dela; o Maestro registra só o fato, sem aceite novo em seu nome.

### Resumo anterior (05 a 06/12)
- **Combate:** o módulo real já existe, em rascunho: dados ([#285](https://github.com/ArthurLK2006/LivingWorld/pull/285)), regras ([#288](https://github.com/ArthurLK2006/LivingWorld/pull/288), [#289](https://github.com/ArthurLK2006/LivingWorld/pull/289), [#291](https://github.com/ArthurLK2006/LivingWorld/pull/291)) e o módulo registrado no jogo com save ([#293](https://github.com/ArthurLK2006/LivingWorld/pull/293) a [#295](https://github.com/ArthurLK2006/LivingWorld/pull/295)). Revisão independente: **aprovado com ressalvas, sem defeito de save**; as regras sem teste que ela apontou ganharam teste. **Ainda não aparece na janela** (faltam a ponte, os controles ligados e a tela).
- **Saves antigos (P39, aprovada):** provados com o módulo real: o seu save de 01/12 carrega com o combate vazio e o mesmo estado; arquivo corrompido é recusado.
- **Controles (P40, aprovada com mudança):** botão direito **só** gira a câmera; a especial fica sem tecla por enquanto. No ramo experimental [#292](https://github.com/ArthurLK2006/LivingWorld/pull/292).
- **Inventário 2.0 V1** ([#280](https://github.com/ArthurLK2006/LivingWorld/pull/280), rascunho): demonstração pronta para o seu aceite visual (anexo C).
- **Economia:** achada a causa dos locais parados (anexo A).
- **Arte:** ferreiro ([#287](https://github.com/ArthurLK2006/LivingWorld/pull/287)): **visual aceito por você em 06/12 e integrado ao `main` pela frente de arte (`7a9e504`), desligado**; segue fora do jogo no `main` (o contrato `bind_pose` opcional você confirmou em 06/12; o NPC proposto é o 24, só na cópia jogável); guerreira modular e espada separada em preparação pela frente de arte.

## 1. Fase atual
**Fase 3, Economia, em andamento.** Fases 0, 1 e 2 fechadas. O jogo é um **protótipo inicial**: há um mundo simulado e um ciclo de coleta, fabricação e venda; não há combate; os personagens na tela são cápsulas.

## 2. Formalmente concluído (com o seu aceite)
**98 de 192 tarefas (51,0%)**. Último aceite registrado em 14/11/2026.

| Fase | Total | Concluídas com aceite | No `main`, sem aceite | Parciais | Pendentes ou bloqueadas |
|---|---|---|---|---|---|
| 0 Fundação | 31 | 31 | 0 | 0 | 0 |
| 1 Primeiro mundo | 23 | 23 | 0 | 0 | 0 |
| 2 Sociedade | 32 | 32 | 0 | 0 | 0 |
| 3 Economia | 30 | 11 | 6 | 2 | 11 |
| 4 Facções e conflitos | 29 | 0 | 2 | 0 | 27 |
| 5 Integração e protótipo | 47 | 1 | 2 | 4 | 40 |
| **Total** | **192** | **98** | **10** | **6** | **78** |

## 3. Implementado sem aceite (10)
LW-095, 098, 100, 101, 107, 108, 117, 118, 147, 149. Pacote único com recomendação por tarefa e um roteiro de cerca de 20 minutos: [VALIDACAO_UNICA_05-12](VALIDACAO_UNICA_05-12.md). A cópia local para o roteiro está pronta:

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/jogar-validacao
```

## 4. Parcial (6)
LW-094 (sustentabilidade), 099 (caravana visível), 146 (falta o Contrato 2), 148 (falta o instrutor), 160 (coleta: partes feitas), 176 (mochila e venda: partes feitas). Fora da conta das 192, no `main` e sem aceite: LW-148b, 148c, 160b a 160e.

## 5. `main` e CI
`main` em `c687e6d` (até [#311](https://github.com/ArthurLK2006/LivingWorld/pull/311), os documentos de coordenação de 06/12; antes dele, [#304](https://github.com/ArthurLK2006/LivingWorld/pull/304) e [#312](https://github.com/ArthurLK2006/LivingWorld/pull/312), da economia, só documentos). **`check_all` verde** na execução do #304 no `main` (`174a147`); as dos dois últimos merges ainda rodavam quando este texto foi escrito, e os três passaram verdes nos PRs. **Nada do combate nem do inventário novo entrou no `main`; da arte entrou só o ferreiro, desligado (`character_area.json` segue vazio, nenhum NPC muda).** Rascunhos que **não** se integram sem você: [#207](https://github.com/ArthurLK2006/LivingWorld/pull/207) (contrato), #284, #285, #288, #289, #291 a #295, #298, #299, #302, #303, [#309](https://github.com/ArthurLK2006/LivingWorld/pull/309) e [#310](https://github.com/ArthurLK2006/LivingWorld/pull/310) (combate), #280 (inventário), #300 (arte), #257 e #272.

## 6. Efetivamente jogável hoje (janela)
Andar e correr pelos 3 povoados, câmera; NPCs com rotinas (cápsulas); mercado (comprar e vender bens); coletar madeira e minério; fabricar na oficina (**só a espada**: as armaduras estão travadas pelo instrutor); mochila e equipamento (I); vender peça; limite de peso; F5 e F9 (de desenvolvimento); painel econômico (Shift+Tab). O quadro de encomendas fica **vazio** no jogo real (postador desligado; a cópia de validação liga só localmente).

**Critérios do protótipo v0.1** (roadmap 5.F): mundo funciona sem o jogador: **não** (os caixas dos mercados secam em cerca de 10 dias); sistemas em cascata: **não** (sem política e militar); três trajetórias: **não**; câmera contínua: **não medida**.

## 7. Mudanças desde o relatório anterior
- Módulo de combate com save (C-2b) em três rascunhos (#293 a #295) e prova com o seu save real.
- Controles ajustados no contrato (#207) e no ramo experimental (#292), com um teste que trava o botão direito na câmera.
- Diagnóstico dos locais parados da economia (anexo A).
- Combate: C-3a e C-3b revisadas; C-4 revisada e dividida em #302 (regras e boneco) e #303 (controlador e fiação, com os testes da revisão); C-5 revisada e corrigida ([#309](https://github.com/ArthurLK2006/LivingWorld/pull/309)); C-6a ([#310](https://github.com/ArthurLK2006/LivingWorld/pull/310)): o clique de verdade, pela interface e pela câmera real, seleciona o boneco, e a recusa chega ao HUD (provado sem janela).

## 8. Sistemas relevantes que faltam (v0.1)
Combate, ferimento e derrota; criaturas; instrutor; crime; 8 eventos; casa do jogador; facções, política e militar (Fase 4); mapa e câmera contínua; menus; salvamento completo; otimização; executável. **Fora do v0.1** (depois): magia, chefe, comando de tropas, bloqueio avançado, clima, outras propriedades.

## 9. Bloqueios reais
1. **Combate:** a ponte, os controles e a tela estão em rascunho e provados sem janela; falta o seu teste jogando (a janela é sua); a integração no `main` espera esse teste e os portões.
2. **Economia:** o dinheiro sai dos mercados e não volta. Na regra atual ele acaba com os NPCs; com as regras testadas, parte se acumula nos locais de produção. Hoje a fundição do povoado C só produz no primeiro dia.
3. **Progressão:** metal e dinheiro não permitem chegar a Profissional (anexo B).
4. **Instrutor:** a aula exige nível que ninguém alcança hoje; segue bloqueado, como você mandou.
5. **Visual:** o jogador é uma cápsula; as artes aprovadas estão fora do jogo. As casas não têm colisão: só o terreno tem (achado da frente de arte, conferido no código), então moradores e você atravessam paredes.
6. **Placar:** só anda com aceites seus (não trava o trabalho).

## 10. Próximo marco jogável: Prova 1 do combate
Você seleciona um alvo de treino, liga o ataque automático, usa as habilidades de 1 a 4, vê vida, estamina e alvo (com a DEC-247), e salva e carrega no meio da luta. A especial existe na regra, mas sem tecla. Figura provisória.

| PR | Conteúdo | Tarefa | Situação |
|---|---|---|---|
| C-1 | dados de combate e validação | LW-150 | rascunho #285 (achado da revisão corrigido) |
| C-2 | regras sem tela, estamina, especial (C-2a); módulo, save e registro (C-2b) | LW-150 | rascunhos #288, #289, #291 e #293 a #295 |
| C-3 | intenções pela ponte e host (C-3a); leitura para a tela (C-3b) | LW-151 | rascunhos #298 e #299, **revisados** (59 de 60 mutantes mortos na C-3b) |
| C-4a | regras de entrada e boneco de treino visível | LW-153 | rascunho #302, **revisado** |
| C-4b | controlador (clique, 1 a 4, Esc) e fiação com os painéis | LW-153 | rascunho #303, **revisado** (7 mutantes do controlador e 6 da fiação mortos) |
| C-5 | vida, estamina, habilidades e alvo na tela; textos | LW-153b | rascunho [#309](https://github.com/ArthurLK2006/LivingWorld/pull/309), **revisado e corrigido** (aviso x barra, bloqueio sob painéis, textos de armadura, prova na cena real) |
| C-6a | cópia jogável (`.worktrees/jogar-combate`), fiação da recusa no HUD e prova na cena real | — | rascunho [#310](https://github.com/ArthurLK2006/LivingWorld/pull/310); **pronta para você jogar** (o ferreiro vai no NPC 24, só nesta cópia) |

Cada PR: até 300 linhas mais teste, revisão independente e CI. Prova 2 (criatura que reage, derrota) e Prova 3 (esquiva) ganham plano depois do aceite da anterior.

## 11. Decisões pendentes (suas)
| # | Decisão | Recomendação | Se não decidir |
|---|---|---|---|
| V1 | Aceite visual do inventário novo (a `lw-uxui` entrega o V1 sobre o estudo B, a janela centralizada) | ver a demonstração (abaixo) quando ela avisar | o painel atual segue no jogo |
| **P41** | Ferreiro como NPC (#287): **visual aceito (06/12) e integrado ao `main` (`7a9e504`), desligado**; **o contrato (`bind_pose` opcional) você confirmou em 06/12**; falta a ativação definitiva (proponho o NPC 24, só na cópia jogável; mexer no arquivo protegido pede a sua autorização) | manter desligado no `main`; ver o ferreiro no NPC 24 na cópia jogável e então decidir | o ferreiro segue fora do jogo; reverter é um PR sem efeito no jogo |
| P42 | Trocar de arma no meio do golpe e estamina entre lutas | decidir antes da Prova 2 | não trava a Prova 1 |
| P43 | Escala das telas em janela grande (`stretch` no `project.godot`, arquivo protegido) | **menos urgente** com o estudo B (janela do inventário centralizada); decidir depois do aceite do V1, em um PR | sem isso o HUD e as telas ficam pequenos em janela grande; nada muda em 1152x648 |
| P37, P38 | Números da derrota e da esquiva; comportamento das criaturas | decidir antes das Provas 2 e 3 | não trava a Prova 1 |
| P5 e outras | Aceites das 10 tarefas | roteiro curto | placar em 98 |

Para ver o inventário novo, já com a mochila cheia (aperte **I**; não use F5 na demonstração):

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/inventario-2-v1 -s res://demo_local/demo_inventario.gd
```

Para ver o ferreiro (três parados no lugar, um andando como NPC; **1** e **2** mudam a velocidade, **P** pausa, setas e mouse giram; não use F5):

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/validar-ferreiro -s res://demo_local/demo_ferreiro.gd
```

Olhe: tamanho perto do jogador e das portas; frente ao andar; pés (deslize); passagem de andar para parado; martelo e mão; tons escuros e sombra.

## Planejamento integrado: Asset Engine e jogo [PROPOSTA]

**Papéis.** A frente de arte produz os assets. O Maestro coordena a entrada deles no jogo: compatibilidade, contratos, revisão independente, CI e ordem. **Merge e arquivos protegidos só com a sua autorização.** O aceite visual é separado do técnico. Custo zero.

**Fluxo de cada entrega:**
1. Ficha curta do jogo: o que o sistema precisa (figura, peça, arma, animação), os ids do jogo e o orçamento.
2. A arte produz e testa no ramo dela, **desligado por padrão**; referências artísticas ficam fora do repositório público.
3. PR em rascunho, com a conferência abaixo respondida.
4. Maestro: compatibilidade, revisor de contexto novo e CI.
5. Você: aceite visual (uma demonstração que você mesmo abre).
6. Merge com a sua autorização.

**Conferência de cada PR de arte:**
- Só apresentação: nada em `src/sim`, `src/core` e `src/bridge`; save e `state_hash` iguais.
- Personagens e roupas no esqueleto de 65 ossos com os nomes da UAL; arma é malha separada, com a origem na empunhadura.
- **Jogador e equipamento em peças por espaço** (`torso_arms`, `legs`, `boots`, `head`, `hair`: o montador do jogo já troca peças). Malha única com a ferramenta fundida serve só a NPC de aparência fixa, como o ferreiro.
- Ligação por id do jogo: cada item de `items.json` aponta para uma peça visual (ou "nenhuma"), num dado de apresentação com teste.
- Licença no manifesto com SHA-256, conferida pacote a pacote; tamanho, triângulos e superfícies medidos no teste (os limites saem da medida do ferreiro).
- Testes sem janela (carrega, esqueleto, peças, pés no chão).

**Sequência (a arte não trava o gameplay):**

| Marco | O jogo faz | A arte entrega | Antes precisa |
|---|---|---|---|
| ART-13a (no `main`, desligada) | compatibilidade conferida | ferreiro como NPC (#287) | P41 (contrato e NPC) |
| Prova 1 do combate | figura provisória basta | nada obrigatório | C-2 a C-6, P39 e P40 |
| Inventário V2: prévia 3D (local) | prévia com o mesmo montador do mundo, sem estado próprio | guerreira aprovada em peças | aceite do V1 |
| Jogador visível (sai a cápsula) | liga o montador ao corpo do jogador, só apresentação | guerreira e depois mago em peças | V2 e aceite visual |
| V3: o equipamento aparece | troca de peças pelo item equipado; arma presa à mão | espada, armadura leve e pesada | jogador visível. Não precisa de save novo: a aparência vem do que está equipado |
| Combate com visual | animações seguem os tempos da simulação | golpes (automático, três habilidades, especial), dano recebido, queda, boneco de treino | Prova 1 aceita; licença das animações conferida |
| Prova 2 | criatura e derrota | uma criatura animada | LW-155 a LW-157 |
| V4 e V5 | novos espaços e cosméticos | peças novas | contrato aprovado por você |

**ART-13a, análise (PR [#287](https://github.com/ArthurLK2006/LivingWorld/pull/287), integrado em 06/12 (`7a9e504`), CI verde na ponta `c5b266f`):**
- **Revisão arquitetural (05/12): aprovada com condições, sem bloqueio.** A falha apontada (sem `bind_pose`, uma figura em pose torta entraria deformada) foi **corrigida pela arte e conferida** (`b9d8540`). O visual foi aceito por você em 06/12 e o merge foi feito pela frente de arte; o contrato entrou junto e espera a sua confirmação. Pontos menores no comentário do PR. A 4 m/s o pé desliza cerca de 10% na velocidade 1.
- **Compatível.** Só apresentação: uma figura, o catálogo, um pequeno ajuste no leitor de figuras e testes. Nenhum arquivo em comum com o combate, os saves ou o inventário; junta limpo com o `main` e com o contrato do combate (#207). Os três rascunhos antigos com que conflita (#152, #173 e #175) já conflitam com o `main`.
- **Desligado por padrão:** nenhum NPC muda sem um arquivo local em `art_samples/`.
- **Contrato:** `bind_pose` vira opcional (quem já o tem continua igual) e o catálogo público ganha a figura `ferreiro`. Entrou no `main` junto com o merge; falta você confirmar que a ordem de merge cobre o contrato (senão, um PR de reversão, sem efeito no jogo).
- **Medidas:** 8.354 triângulos, 65 ossos, 1,2 MB, sem texturas; preparo de cerca de 24 ms uma vez e 0,07 ms por NPC (sem janela). **Quadro e placa de vídeo no jogo: não medidos.**
- **Não serve de base para jogador ou equipamento** (martelo fundido ao corpo). A próxima fatia (guerreira em peças na prévia do inventário) pede arma presa à mão no montador, que ainda não existe: combinada com a arte para depois do aceite do V1. A arte pode preparar as peças desde já.
- O arquivo do modelo agora está público no `main`. A frente de arte informa que você aprovou em 05/12 publicar os modelos finais (engine, receitas e peças-mestras ficam fora).

**Ponto a alinhar com a arte:** para o jogador, o inventário e o combate, as próximas entregas precisam ser **modulares**. O ferreiro em malha única é bom para NPC, mas não serve de base para o equipamento aparecer.

## Quatro trilhas
"Jogável" = usável na janela. "Provisório" = funciona, mas com visual de protótipo.

| Sistema | Formal (aceite) | Funcional | Visual | Validado por você |
|---|---|---|---|---|
| Mundo, movimento, câmera | aceito (Fase 1) | jogável | provisório | sim |
| NPCs e rotinas | aceito (Fase 2) | jogável | cápsulas | sim |
| Mercado de bens | aceito (LW-106) | jogável | provisório | sim |
| Salários, comerciantes, carreto | sem aceite | funciona sem tela | — | não |
| Encomendas | sem aceite | só na cópia de validação | provisório | não |
| Coleta | parcial | jogável | provisório | não |
| Fabricação e proficiência | sem aceite (LW-147) | jogável (só espada) | provisório | não |
| Mochila e equipamento | parcial | jogável | atual: provisório; V1 novo em rascunho | não |
| Salvar e carregar | parcial | F5/F9 de desenvolvimento | sem menu | não |
| Economia que se sustenta | parcial | **não** | — | não |
| Combate | contrato aprovado na direção | **não** (dados, estado e regras em rascunhos) | — | não |
| Instrutor, crime, eventos, casa | não iniciado | **não** | — | — |
| Facções, política, militar | contratos | **não** | — | — |
| Personagens e arte | fora do roadmap formal | 1ª integração (ferreiro NPC) no `main`, desligada | aprovados fora do jogo | parcial |

## Anexo A. Economia: para onde vai o dinheiro
Sem jogador, hoje (semente 1): os caixas dos mercados vão de 8.145 (dia 1) a **3** (dia 60); no dia 60, **99,7%** do dinheiro está com os NPCs, que param de comprar e comem a comida provisória gratuita. As quatro regras propostas estabilizam o caixa, mas não a produção nem as compras; **não** estão integradas.
**Concluído** ([EXPERIMENTO_COMIDA_05-12](../economia/EXPERIMENTO_COMIDA_05-12.md), 49 execuções, fora do `main`): comida grátis só para quem não pode pagar, **sozinha**, mantém dinheiro nos mercados mas a produção continua parada e a comida à venda acaba. **Com as quatro regras**, é a única variante que ainda produz no dia 60 (18 lotes por dia, contra 0 hoje), mas 10 dos 14 locais ficam parados, metade das refeições segue de graça, 55% do dinheiro se acumula nos locais de produção e o caixa dos mercados continua caindo. A causa medida: os locais recebem 24,4 mil moedas do mercado pela produção e devolvem 15,5 mil (salários e insumos); ficam com 9 mil sem caminho de volta. Não recomendo integrar.

**Por que 10 de 14 locais param** ([diagnóstico](../economia/DIAGNOSTICO_LOCAIS_PARADOS_05-12.md)): só a comida tem consumidor de verdade; nos locais parados, o que se faz em uma hora vale menos que o salário da hora. Próximo experimento: dar um comprador (os moradores, com o dinheiro que já têm) aos bens que não são comida.

## Anexo B. Progressão: tempo ativo até Profissional (nível 25)
Cálculo com a regra real de habilidade e os dados do jogo ([TEMPO_ATIVO_05-12](../economia/TEMPO_ATIVO_05-12.md)); não é um jogador-robô caminhando; o tempo de negociar é hipótese.

| Até Profissional, a 1x | Forja (só a espada) | Coleta (madeira e minério) |
|---|---|---|
| Usos | 228 espadas | cerca de 650 coletas |
| Tempo ativo (barra, andar, negociar) | cerca de 2,5 h | cerca de 7 h |
| Espera | sem fim: os mercados têm cerca de 60 de metal (20 espadas, **nível 13**) | no mínimo 12 a 13 h reais (os nós renovam devagar) |
| Dinheiro | cada espada perde cerca de 26 moedas | quando os mercados secam, a venda é recusada e a coleta trava |

**Hoje nenhuma das duas profissões chega a Profissional.** Recomendo não mudar limiares nem custos antes de resolver a oferta de metal e a solvência dos mercados.

## Anexo C. Inventário 2.0
V1 (visual): grade, categorias, filtros, busca, ordenação, detalhe, Equipar e Guardar, peso e moedas, prévia estática da guerreira aprovada (local) e os espaços futuros indisponíveis. Próximas: V2 prévia 3D; V3 troca visual no mundo; V4 novos espaços (exige contrato); V5 cosméticos. Nada substitui o painel atual sem o seu aceite.

## Anexo D. Instrutor
Escopo aprovado (artesãos existentes, receitas básicas, horário de trabalho, pagamento na economia, painel simples). **Bloqueado**: a aula exige o aluno perto do nível 17 ou 22 e o metal do mundo só leva a cerca do nível 13. O preço de 400 não está aprovado.
