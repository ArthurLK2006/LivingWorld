# Proposta de alteração pontual do `ROADMAP_STATUS.md` (01/12/2026), para a aprovação de Arthur

> **PROPOSTA. Nada foi aplicado:** o `docs/ROADMAP_STATUS.md` só se atualiza "quando a tarefa mandar e após aprovação de Arthur" (AGENTS.md, seção 8, item 7, linha 231) e continua exatamente como está. Para aplicar, Arthur autoriza por escrito (é a P5 de [PENDENCIAS.md](PENDENCIAS.md)); o Maestro aplica num PR próprio. **Regra de ouro desta proposta: nenhuma tarefa passa a "concluída".** O avanço continua em **98 de 192 (51,0%)**; a proposta só acrescenta o estado real e corrige datas, contagens e referências de PR. A única linha com "concluída" é a da LW-106, que já estava contada nas 11 da Fase 3 e só ganha a linha que faltava na tabela.

Foto: `main` 3587661, CI verde. **Depois de 3587661 entraram:** #235 (contrato 5, só documento), #241 (LW-148 T5b2, a ponte da fabricação) e #242 (LW-148 T5b1, o adaptador do app); o `main` agora está em 482eeff. **As categorias não mudam** (com o #242 a LW-148 ganhou teste para o 6º critério, mas continua parcial: é uma das dúvidas para você). O detalhe tarefa por tarefa, com evidência, está em [RECONCILIACAO_DO_ROADMAP_01-12.md](RECONCILIACAO_DO_ROADMAP_01-12.md).

## 1. Em uma frase

O arquivo diz 98 de 192 (51,0%) e isso está certo; o que ele não mostra é que 10 tarefas já estão prontas no `main` esperando o seu aceite, 6 estão pela metade e 78 não saíram do papel. A proposta mostra isso **sem contar nenhuma delas como concluída**.

## 2. Placar proposto (antes e depois)

| Item | Hoje no arquivo | Proposto |
|---|---|---|
| Concluídas (aceite formal) | 98 de 192 (51,0%) | 98 de 192 (51,0%), **igual** |
| Fase 3 concluídas | 11 de 30 (36,7%) | 11 de 30 (36,7%), **igual** |
| Em auditoria (integradas, sem aceite) | não aparece | 10 |
| Parciais | não aparece | 6 |
| Em andamento (nada no main, trabalho ativo) | não aparece | 0 |
| Pendentes ou bloqueadas | implícito | 78 |
| Total | 192 | 192 |

### Cenários (aritmética, não previsão; só o aceite de Arthur muda o placar)

| Cenário | Placar | Fase 3 | Fase 5 |
|---|---|---|---|
| Hoje (sem aceite novo) | 98 de 192 (51,0%) | 11 de 30 (36,7%) | 1 de 47 (2,1%) |
| Se Arthur aceitar LW-100 e LW-147 (propostas do pacote de aceite 3) | 100 de 192 (52,1%) | 12 de 30 (40,0%) | 2 de 47 (4,3%) |
| ... e LW-098, LW-107 e LW-108 (pacote 2, depois das conferências e decisões dele) | 103 de 192 (53,6%) | 15 de 30 (50,0%) | 2 de 47 (4,3%) |
| ... e LW-095 e LW-101 (esta depende da sua decisão P9) | 105 de 192 (54,7%) | 17 de 30 (56,7%) | 2 de 47 (4,3%) |
| ... e LW-117, LW-118 e LW-149 (cenário hipotético: o teto se as 10 em auditoria fossem aceitas; a LW-149 não está em nenhum pacote de aceite) | 108 de 192 (56,3%) | 17 de 30 (56,7%) | 3 de 47 (6,4%) |

## 3. Formato novo (o menor acréscimo)

Hoje o arquivo tem uma palavra para cada estado (pendente, em andamento, em auditoria, concluída, dispensada e bloqueada, na linha 11) e uma tabela por fase. **Não proponho coluna nova.** Proponho só isto:

- **"Em auditoria"** passa a valer para o que já está pronto no `main` e espera o seu aceite. A palavra já está no vocabulário, mas hoje nenhuma tarefa a usa.
- **"Parcial"** é a **única palavra nova**: serve para a tarefa que está pela metade (algumas subtarefas no `main`, outras faltando). Assim, "em andamento" fica reservado para o que ainda não tem nada no `main`, mas tem alguém trabalhando agora (hoje: nenhuma tarefa). Antes, uma só palavra misturava os dois casos.
- A linha 11 ganha o que cada palavra significa (alteração A2).
- Uma seção curta com as contagens por fase (A3) e linhas novas nas tabelas das Fases 3, 4 e 5, só para as tarefas que não estão pendentes (A4 e A5). As tarefas pendentes não ganham linha: a seção A3 e o documento de reconciliação as cobrem.

## 4. As alterações, uma a uma

### A1. Data do arquivo (linha 3)

- **Texto atual:** `Atualizado em: 14/11/2026 (horário de Brasília)`
- **Texto proposto:** `Atualizado em: 01/12/2026 (horário de Brasília; reconciliação das 192 tarefas, sem nenhum aceite novo desde 14/11/2026: o avanço segue em 98 de 192)`
- **Evidência:** o último aceite registrado no arquivo é o de 14/11/2026 (PR #40, commit 1292793); desde então o arquivo só recebeu a emenda de 28/11/2026 (PR #200, commit 71a8b51, que registra as DEC-240 a DEC-246) e nenhum aceite.

### A2. Definições dos estados (seção "Critérios de cálculo", linha 11)

- **Texto atual:** `- Estados: pendente, em andamento, em auditoria, concluída, dispensada e bloqueada.`
- **Texto proposto:** `- Estados: pendente, em andamento, em auditoria, concluída, dispensada e bloqueada, mais **parcial**. Só **concluída** e **dispensada** entram na conta do avanço. **Em auditoria** = o código, os dados e os testes já estão no `main` com CI verde, mas falta o aceite formal, a validação manual ou a decisão de Arthur. **Parcial** = só algumas subtarefas estão no `main` (a linha diz quais faltam). **Em andamento** = ainda não há nada no `main`, mas há PR aberto, ramo ou worktree ativo. **Pendente** = nada no `main` e ninguém trabalhando. **Bloqueada** = parada por dependência ou decisão (a linha diz qual). Subtarefa com letra ou parte (098h, 148 T2b, 176a) e PR não contam como tarefa.`
- **Evidência:** o pedido de Arthur de 01/12/2026 (cinco categorias) e a regra dele de nunca marcar concluída só por PR mesclado; "em auditoria" é um dos seis estados que o arquivo já cita no vocabulário (linha 11), embora hoje nenhuma tarefa o use; "parcial" é a única palavra nova.

### A3. Seção nova "Reconciliação das 192 tarefas" (inserir antes de `## Tarefas da Fase 0`)

- **Texto atual:** (não existe)
- **Texto proposto:**

  > ## Reconciliação das 192 tarefas (01/12/2026)
  >
  > **Não altera o avanço:** nenhum aceite novo de Arthur desde 14/11/2026; o avanço continua **98 de 192 (51,0%)**. A tabela mostra o estado real de cada tarefa numerada; o detalhe, uma linha por tarefa e com evidência, está em [operacao/RECONCILIACAO_DO_ROADMAP_01-12.md](operacao/RECONCILIACAO_DO_ROADMAP_01-12.md).
  >
  > | Fase | Tarefas | Concluídas (contam) | Em auditoria | Parciais | Em andamento | Pendentes ou bloqueadas |
  > |---|---|---|---|---|---|---|
  > | Fase 0 — Fundação técnica | 31 | 31 | 0 | 0 | 0 | 0 |
  > | Fase 1 — Primeiro mundo jogável | 23 | 23 | 0 | 0 | 0 | 0 |
  > | Fase 2 — Primeira sociedade | 32 | 32 | 0 | 0 | 0 | 0 |
  > | Fase 3 — Economia | 30 | 11 | 6 | 2 | 0 | 11 |
  > | Fase 4 — Facções e conflitos | 29 | 0 | 2 | 0 | 0 | 27 |
  > | Fase 5 — Integração e protótipo | 47 | 1 | 2 | 4 | 0 | 40 |
  > | **Total** | **192** | **98 (51,0%)** | **10** | **6** | **0** | **78** |
  >
  > Em auditoria (integradas, aguardando o aceite, a validação ou a decisão de Arthur): LW-095, LW-098, LW-100, LW-101, LW-107, LW-108, LW-117, LW-118, LW-147, LW-149. Parciais: LW-094, LW-099, LW-146, LW-148, LW-160, LW-176.
  >

- **Evidência:** contagens do documento de reconciliação (soma 192; por fase: 31, 23, 32, 30, 29 e 47 tarefas).

### A4. Tabela da Fase 3: a linha que falta da LW-106 e as linhas dos estados reais

- **Texto atual:** a tabela só tem as 10 concluídas (087 a 093, 096, 097 e 105); **a LW-106 está contada nas 11 concluídas do cabeçalho, mas não tem linha** (correção de referência, não é aceite novo). Não há linha para LW-094, 095, 098, 099, 100, 101, 107 e 108.
- **Texto proposto** (inserir cada bloco na ordem numérica da tabela: o primeiro depois da linha da LW-093, o segundo depois da LW-097 e o terceiro depois da LW-105):

Bloco 1 (depois da LW-093):

```
| LW-094 | IMPL | Remover o FoodStub, comida pelo mercado | parcial | Parcial. No `main`: a regra da refeição (fome 40; PRs #146 e #149) e as três regras de oferta da 094b (#153), ambas aprovadas por Arthur em 23/11/2026, e o estudo 094a (#147). **Falta:** remover o `FoodStub` (TEMP-LW-065 ainda existe em `data/` e `src/`; sem ele a economia ainda colapsa no dia 30). Bloqueada por decisão de Arthur (mexe em hash e balanceamento; ver `FILA.md`) |
| LW-095 | IMPL | Remover o IncomeStub e introduzir salários | em auditoria | No `main`: a folha dos locais e postos (095a a 095d, 11/11/2026) e, no PR #149 (23/11/2026), os 6 postos de serviço e o fim do `IncomeStub` (5 referências do oráculo regravadas uma vez; `TEMP-LW-066` não existe mais em `src/`, `data/`, `tests/`, `tools/` e `scenes/`). **Falta:** o aceite formal de Arthur; a sustentabilidade dos postos depende da LW-094 e não é critério desta tarefa |
```

Bloco 2 (depois da LW-097):

```
| LW-098 | IMPL | Comerciante e caravana, lucro pela diferença de preço | em auditoria | No `main`, da 098a à 098h5 (6 comerciantes reais; PRs #35, #45, #46, #49, #51 a #53, #58, #66, #72, #74, #111, #117 a #120, #122 a #125, #134, #135, #138, #139 e #141): 111 testes de comerciante e caravana (pacote de aceite 2). **Falta:** o aceite formal de Arthur; o pacote 2 propõe aceitar 098b a 098g e 098h0 a 098h4 e não a 098h5 por ora, e ele escolhe fechar a LW-098 depois da LW-094 e da 098h6 ou já com ressalva, como a LW-097 |
| LW-099 | IMPL | Viagem visível do comerciante (S0) | parcial | No `main`: o contrato (#158) e as partes 099a, 099b1, 099b2a, 099b2b, 099c (parte 1) e 099e (#161, #166, #168, #169, #172 e #176); a vista nasce desligada (`caravans_visible = false`). **Falta:** as melhorias experimentais (docas e pontos de passagem, dissolução na partida, curvas naturais, chegada suave) estão em PRs-rascunho abertos (#173, #175, #178, #180 e #182 a #188) esperando a decisão visual de Arthur, e o critério pede ver a viagem na janela |
| LW-100 | IMPL | economy/trade: fluxo agregado (TradeFlow) | em auditoria | A tarefa inteira (100a a 100e) está no `main`: PRs #190 a #196, #202 e #203, 75 testes (pacote de aceite 3) e nenhuma referência de hash regravada; a chave do fluxo está desligada no jogo real. **Falta:** o aceite formal de Arthur (P5; o pacote 3 propõe aceitar) |
| LW-101 | SPIKE | Spike SP7: equivalência comerciantes x fluxo | em auditoria | No `main`: a ferramenta de medição, 17 testes e o relatório `docs/economia/sp7_equivalencia_fluxo.md` (PR #213). A medição de 1 ano reprovou o fluxo nos 4 critérios do limite proposto, mas o cenário dos comerciantes ficou sem dinheiro (inferência registrada). **Falta:** a decisão de Arthur (P9: limite aceitável e desenho do cenário); o pacote 3 propõe não aceitar agora |
```

Bloco 3 (depois da LW-105; a linha da LW-106 é a linha que faltava, com o aceite que o arquivo já registra; o resto é estado real, sem aceite):

```
| LW-106 | IMPL | Interface de mercado: tela com preços, estoque, compra e venda, dinheiro e peso do jogador (partes 106a a 106e) | concluída | **Linha que faltava; não é aceite novo.** O aceite de Arthur de 13/11/2026 já está registrado neste arquivo (cabeçalho, linha 3, e o parágrafo "Aceite de Arthur (13/11/2026), LW-106", linha 269: "consegui utilizar o sistema de comércio; podemos continuar evoluindo a jogabilidade a partir dessa base") e a LW-106 já está contada nas 11 concluídas da Fase 3; só faltava a linha na tabela. PRs #9, #10, #11, #13, #14 e #15 (106a a 106e) e #22 (registro do aceite). O visual segue provisório (DEC-280) |
| LW-107 | IMPL | Quadro de contratos do jogador | em auditoria | No `main`: 28 PRs com a tarefa no título (#33 a #162; 109 testes sem tela e 60 com tela, pacote de aceite 2), com abandono confirmado (107f) e custo estimado (107h); o postador de contratos de entrega está desligado (`contract_templates.json` vazio). **Falta:** a validação manual de Arthur (roteiro de 14 itens), a decisão da LW-107c3 (rascunho #152) e o aceite |
| LW-108 | IMPL | Painel de depuração econômico | em auditoria | No `main` desde 12/11/2026 (108a a 108e): painel só de leitura, só em build de desenvolvimento (Shift+Tab), 35 testes (pacote de aceite 2). **Falta:** a validação de Arthur na janela (os números batem com as consultas) e o aceite |
```

- **Evidência:** pacotes de aceite 2 e 3, `FILA.md` (30/11/2026), `PENDENCIAS.md`, PRs citados nas linhas e a conferência do código em 01/12/2026 (FoodStub ainda existe; TEMP-LW-066 não existe mais). A LW-106: o aceite de 13/11/2026 está no próprio arquivo (linhas 3 e 269) e o PR #22.

### A5. Tabelas novas das Fases 4 e 5 (inserir antes de `## Tarefas antecipadas (Fase 5, DEC-080)`)

- **Texto atual:** (não existem; só a LW-152 aparece, na tabela das antecipadas)
- **Texto proposto:**

```
## Tarefas da Fase 4

| ID | Tipo | Tarefa | Estado | Observações |
|---|---|---|---|---|
| LW-117 | DOC | Pré-voo da Fase 4 e contratos (117a a 117i) | em auditoria | As partes 117a a 117i (só documentos: DEC-202 a DEC-236, contratos de `factions`, `politics`, `military` e `chronicle`, eventos e modelos de dados da Fase 4) estão no `main` desde 11/11/2026; a 117h (modelos de dados e desvios técnicos) foi aprovada por Arthur em 11/11/2026 (`docs/fase-4/dados.md` e `docs/decisions/0016-desvios-tecnicos-da-fase-4.md`). **Falta:** o aceite formal da tarefa numerada (ver a dúvida da seção 6 desta proposta) |
| LW-118 | IMPL | world: províncias e culturas | em auditoria | As partes 118a a 118d (2 culturas, 4 províncias, adjacência e as consultas `peek_province*` e `peek_culture*` no módulo `world`) estão no `main` desde 11 e 12/11/2026; a junção foi aprovada e autorizada por escrito por Arthur; só conteúdo, sem mudar save nem hash. **Falta:** o aceite formal da tarefa numerada (ver a dúvida da seção 6 desta proposta) |

As demais tarefas da Fase 4 (LW-119 a LW-145) estão **pendentes**: nenhuma foi iniciada e as pastas `src/sim/factions`, `politics` e `military` só têm `README.md`. A LW-116 (validação da Fase 3) segue aberta.

## Tarefas da Fase 5 (além da antecipada)

| ID | Tipo | Tarefa | Estado | Observações |
|---|---|---|---|---|
| LW-146 | DOC | Contratos e corte de escopo da Fase 5 | parcial | As partes 146a a 146h (decisões DEC-179 a DEC-201, lista dentro e fora do protótipo, fichas e modelos de dados) estão no `main` desde 11/11/2026, e os contratos 1 (#198), 3 (#199), 4 (#208 e #232) e, depois de 3587661, o 5 (#235) foram integrados. **Falta:** o contrato 2 (combate; #207, rascunho esperando a P1); o aceite formal é de Arthur (ver a dúvida da seção 6 desta proposta) |
| LW-147 | IMPL | character/skills: habilidades por uso | em auditoria | No `main`: as 4 habilidades em dados, a regra de ganho e patamar, `request_use_skill`, o save e a ligação ao jogo (PRs #204, #206 e #211; 39 testes mais 9 da ligação, pacote de aceite 3). **Falta:** o aceite formal de Arthur (P5; o pacote 3 propõe aceitar) |
| LW-148 | IMPL | character/inventory: itens, equipamento e fabricação | parcial | No `main`: itens, instâncias, inventário com carga, equipar e desgaste (PRs #205, #209, #210 e #211) e a fabricação do contrato 4 até o jogo real (T1, T2a, T2b, T3, T5a, T5b2 e T5b1: PRs #231, #237, #239, #234, #240, #241 e #242), com teste para os 6 critérios do roadmap (o CI do `main` 482eeff ainda rodava na conferência). **Falta:** as regras de arquitetura (T5c, PR #243 aberto), a interface da oficina (T6) e a guarda dos valores de referência (T7, cujo teste de interrupção já veio em parte no #242), em ramos locais; a recompra (contrato 5, sem código); e o aceite de Arthur (ver a dúvida da seção 6 desta proposta) |
| LW-149 | IMPL | character/origin: origens e kit inicial | em auditoria | No `main`: dados e carregadores das origens e do kit inicial (#218) e o nascimento com origem e kit (#219); uma única regravação de hash autorizada por Arthur em 30/11/2026 (P2). **Falta:** o aceite formal de Arthur (a LW-149 ainda não está em nenhum pacote de aceite) |
| LW-160 | IMPL | Pontos de interesse e coleta do jogador | parcial | No `main`, só a coleta (nós de recurso, atividade, comandos, ponte, interface e acabamento: PRs #221 e #223 a #229), antecipada por exceção autorizada por Arthur em 30/11/2026 (P3); a própria linha da LW-160 no roadmap já lista os nós de recurso do jogador. **Falta:** ruína, covil, acampamento de bandidos e posto ou forte (e as dependências LW-157, LW-159 e LW-121); o teste jogável da coleta por Arthur está pendente |
| LW-176 | IMPL | Interface de salvar e carregar | parcial | No `main`, só o salvar e carregar rápidos de desenvolvimento: F5 e F9 num slot de teste (176a, #236) e o F9 devolvendo o jogador (176b, #238), autorizados por Arthur (P11) "até a interface definitiva". **Falta:** vários slots, autosave com rotação, backup e a tela (dependem das LW-174 e LW-175); a prova do F5 e do F9 na tela por Arthur está pendente; se esses atalhos contam como parte da tarefa é dúvida (seção 6 desta proposta) |

As demais tarefas da Fase 5 (a LW-152, antecipada, está na tabela abaixo) estão **pendentes ou bloqueadas** (o combate espera a P1); nenhuma foi iniciada.

```

- **Evidência:** documento de reconciliação (linhas LW-117, 118, 146 a 149, 160 e 176) e os pacotes de aceite 2 e 3.

### A6. Número de tarefas propostas (seção "Itens dentro e fora do protótipo")

- **Texto atual:** `as tarefas novas propostas (13, depois da emenda de 28/11/2026)`
- **Texto proposto:** `as tarefas novas propostas (14: 13 depois da emenda de 28/11/2026, mais a LW-148c, a recompra, registrada em 01/12/2026 por autorização de Arthur, P12)`
- **Evidência:** `DEVELOPMENT_ROADMAP.md`, "Tarefas novas propostas da Fase 5": são 14 (eram 14 em 11/11; 5 saíram em 28/11, 4 entraram pelo contrato 3 e 1 entrou em 01/12, a recompra, P12, PR #230).

### A7. Registro de 28/11/2026, frase sobre a LW-100 (desatualizada)

- **Texto atual:** `LW-100 (`TradeFlow`): o contrato e as tarefas 100b a 100d1b estão integrados; a 100d2 e a 100e aguardam o aval de Arthur.`
- **Texto proposto:** `LW-100 (`TradeFlow`): a tarefa inteira (100a a 100e) está integrada no `main` (PRs #190 a #196, #202 e #203; a chave do fluxo está DESLIGADA no jogo real) e aguarda o aceite formal de Arthur (pacote de aceite 3).`
- **Evidência:** PRs #202 (100d2) e #203 (100e), de 29/11/2026; pacote de aceite 3, seção A1.

## 5. O que NÃO muda

Nada além dos itens A1 a A7. Ficam como estão: o avanço (98 de 192, 51,0%), as contagens da Fase 3 (11 de 30), as tabelas das Fases 0 a 2, as tarefas extras, os portões, a lista "dentro e fora do protótipo" e todas as notas históricas de "Entrada no `main`". Nenhum outro arquivo protegido é tocado (`DEVELOPMENT_ROADMAP.md`, `DECISIONS.md`, `AGENTS.md`).

## 6. Dúvidas que dependem de você

**Tarefas AMBÍGUAS (a categoria pode mudar, o placar de concluídas não):**

- **LW-099** (hoje: categoria 3, parcial): As melhorias experimentais da viagem (rascunhos #173, #175, #178, #180 e #182 a #188) fazem parte da LW-099? Se não, e a versão do `main` bastar para o seu aceite visual, ela vira "integrada, sem aceite". *Efeito:* se não fizerem parte, vai para a categoria 2 (parciais de 6 para 5; em auditoria de 10 para 11).
- **LW-117 e LW-118** (hoje: categoria 2, integrada sem aceite): A sua aprovação de 11/11/2026 (modelos de dados e desvios técnicos da 117h) e a junção de 12/11 valem como o aceite formal das LW-117 e LW-118, como foi o "APROVADO LW-087"? *Efeito:* se valerem, vão para a categoria 1 (concluídas de 98 para 100), mas só com o registro da frase dele; esta proposta não faz isso.
- **LW-146** (hoje: categoria 3, parcial): O aceite da LW-146 vale só as fichas e decisões de 11/11 (o critério escrito) ou inclui os contratos novos? O contrato 5 já foi mesclado (#235, depois de 3587661); falta o contrato 2 (#207, rascunho). *Efeito:* se valer só o critério escrito, vai para a categoria 2 (parciais de 6 para 5; em auditoria de 10 para 11).
- **LW-148** (hoje: categoria 3, parcial): Com o #242, a receita do ferreiro já produz a espada com qualidade num teste do `main` (o 6º critério que faltava no pacote de aceite 3). A LW-148 pode ser aceita sem a interface da oficina (T6) e o resto do contrato 4 (T5c e T7)? *Efeito:* se puder (e o CI do `main` fechar verde), vai para a categoria 2 (parciais de 6 para 5; em auditoria de 10 para 11).
- **LW-176** (hoje: categoria 3, parcial): Os atalhos F5 e F9 de desenvolvimento (176a e 176b), que você autorizou "até a interface definitiva da LW-176", contam como parte da LW-176? Mantive em 3 porque, pela definição da categoria 3, subtarefas com letra no `main` bastam; a leitura menos avançada seria a 5. *Efeito:* se não contarem, vai para a categoria 5 (parciais de 6 para 5; pendentes de 78 para 79).

**Pergunta de aceite (não é ambiguidade de classificação):** **LW-095:** Você aceita a LW-095 pelo critério escrito do roadmap (IncomeStub removido, postos de serviço pagam, valores de hash aprovados) e deixa a sustentabilidade da economia para a LW-094? O pacote de aceite 3 a coloca entre as tarefas da "economia que se sustenta sozinha", que diz não estarem concluídas. Em qualquer resposta ela continua na categoria 2.

A resposta pode mudar a categoria das tarefas ambíguas, mas **só o seu aceite formal muda o placar de concluídas**.

## 7. Como aplicar

1. Arthur diz "autorizo aplicar a proposta de 01/12/2026" (ou aponta os itens A1 a A7 que quer, ou os que não quer).
2. O Maestro aplica as alterações aprovadas num PR próprio, com a autorização dele, conferindo que o texto atual de cada item ainda existe uma única vez, e roda a verificação normal do CI.
3. Se ele aceitar tarefas (por exemplo LW-100 e LW-147, pacote de aceite 3), isso é um registro **à parte e posterior**, com a frase dele; só então o placar muda.
