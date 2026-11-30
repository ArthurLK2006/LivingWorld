# Lista de pendências: decisões que dependem de Arthur

> **GOVERNANÇA APROVADA por Arthur em 29/11/2026 ("Autorizo e aprovo").** Criada pelo PR de governança do Regime de Autonomia Ampliada ([AUTONOMIA.md](AUTONOMIA.md); `AGENTS.md` 14.2). É a lista das perguntas ao dono.

**Como usar.** Surgiu decisão que depende de Arthur (lista de consulta da 14.2, decisão PENDENTE ou item [C] da 16.2)? O Maestro: (1) confere se a resposta já não está nas decisões, nos contratos ou no histórico (não repete pergunta); (2) acrescenta uma linha em "Abertas"; (3) marca as tarefas bloqueadas; (4) segue nas tarefas independentes, sem esperar. Respondida: a linha passa para "Respondidas", com a data e o lugar onde a resposta ficou registrada. Escolha pequena **não** entra aqui: vai para [REGISTRO_DE_ESCOLHAS.md](REGISTRO_DE_ESCOLHAS.md).

## Abertas (semeadas em 29/11/2026)
| Id | Pergunta (uma frase) | Tarefas bloqueadas | Recomendação do Maestro | Estado |
|---|---|---|---|---|
| P1 | Arthur aprova os contratos 2 e 4 (PRs #207 e #208) e responde os pontos em aberto (contrato 2: C2-1 a C2-15, por exemplo a "fraqueza temporária" da derrota; contrato 4: 8 pontos, por exemplo de onde vem o metal do jogador)? | LW-150 a 157 e 153b (combate), a forja da LW-148 e a LW-161 | Aprovar as recomendações em bloco, com as exceções que ele quiser | ABERTA (29/11/2026) |
| P3 | Coleta (LW-160b a 160e): desacoplar a 160b da LW-160 (o roadmap, protegido, a faz depender da LW-160, que depende da LW-159 (portão A), LW-118, LW-121 e LW-157) ou concluir esses antes? | A coleta e o ciclo coletar-fabricar-vender | Sem recomendação registrada (o Maestro completa) | ABERTA (29/11/2026) |
| P4 | `flow_params.json` ausente: manter que isso derrube a montagem do jogo (como o da caravana) ou só desligar o fluxo? | Nada | Manter | ABERTA (29/11/2026) |
| P5 | Arthur dá o aceite formal das tarefas LW-100 e LW-147 (e das partes da LW-148, que só fecha com a forja do contrato 4), conforme o [pacote de aceite 3](PACOTE_ACEITE_3.md), e autoriza atualizar o `ROADMAP_STATUS.md` (protegido)? | O placar de progresso | Aceitar LW-100 e LW-147; não aceitar a LW-148 inteira nem a LW-101 agora (pacote de aceite 3) | ABERTA (29/11/2026) |
| P6 | Arthur autoriza a limpeza dos cerca de 20 worktrees `.worktrees/*` e dos branches criados (a remoção exige a autorização dele)? | Nada | Sem recomendação registrada (o Maestro completa) | ABERTA (29/11/2026) |
| P7 | Arthur autoriza ativar a chave do fluxo no jogo real, depois do SP7/LW-101 (classe 4; depende da P9)? | A economia viva entre mercados | Esperar a resposta da P9: a chave segue desligada no jogo real | ABERTA (29/11/2026) |
| P8 | LW-189: Arthur autoriza alterar o GDD e a linha 1276 do `TECHNICAL_ARCHITECTURE.md` (protegidos)? | A limpeza dos textos antigos | Sem recomendação registrada (o Maestro completa) | ABERTA (29/11/2026) |
| P9 | SP7 (LW-101, PR #213): Arthur define o limite aceitável da diferença entre o fluxo e os comerciantes (e qual métrica manda) e o desenho do cenário de medição? A medição de 1 ano reprovou o fluxo nos 4 critérios da PROPOSTA (preço 17,65% contra 5%; estoque 1.154% contra 10%; volume 7,25 contra 0,85 a 1,15; p95 do preço 56,66% contra 15%), mas o cenário dos comerciantes ficou sem dinheiro nos mercados (INFERÊNCIA: sem NPCs o lucro não volta; vale para estoque e volume, não para o preço). Opções: (a) repetir com o dinheiro dos comerciantes voltando aos mercados; (b) medir no jogo real com NPCs; (c) comparar só uma janela curta, depois de um período de aquecimento | A P7 (ativar a chave do fluxo no jogo real), a LW-102 (dispensar ou não) e o plano B (mais de um lote por dia seria contrato novo) | (a) ou (c) primeiro, e o limite só depois; não mudar contrato com os números de hoje (relatório `docs/economia/sp7_equivalencia_fluxo.md`) | ABERTA (30/11/2026) |

## Respondidas
| Id | Resposta de Arthur | Data | Onde ficou registrada |
|---|---|---|---|
| P2 | **Autorizada por Arthur: uma única regravação** dos valores de referência de hash que a LW-149 (origens e kit inicial) muda (DEC-175), com a justificativa no PR da LW-149b (valor antigo, valor novo e causa de cada um); a LW-149 está liberada | 30/11/2026 | Resposta "Autorizo, uma só vez" à pergunta do Maestro na caixa de próximo passo (sessão do Maestro); esta lista; o PR da LW-149b |
