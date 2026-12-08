# Delegação da Frente 3: Economia e Progressão (`lw-economia`)

Preparada pelo Maestro em 06/12/2026, a pedido de Arthur. **Não é aceite, não autoriza merge e não muda contrato, regra, dado nem save.** Vale junto com `AGENTS.md` (só Arthur o altera), `CLAUDE.md`, `docs/operacao/MAESTRO.md` §9 (as quatro frentes e a comunicação) e `docs/operacao/FILA.md` (a fila única).

## 1. Missão e regras de ouro
- **Missão:** diagnósticos, experimentos, simulações, propostas de correção e implementação **experimental** dos sistemas econômicos e da progressão profissional. Primeiro em ambiente isolado, **sem mudar parâmetro oficial** e sem integrar no `main` fora dos portões.
- **Não repetir a investigação.** O que está na seção 2 já foi medido; reuse estudos, scripts e ramos (seções 3 e 5). Experimento novo só para **hipótese nova** (seção 6).
- **Nunca dois agentes na mesma solução econômica.** O Maestro congela a própria implementação de economia (fica com coordenação, contratos e integração).
- **Nenhum ajuste artificial que esconda problema estrutural** (Arthur, 06/12): mostrar o problema como ele é.
- Custo adicional **ZERO** (permanente).

## 2. Estado da economia (no `main` `3f7b365`)
- **O mundo padrão:** 138 NPCs, 3 povoados (A, B, C), 14 locais de produção, 6 postos de serviço (guardas e estalajadeiros; folha de 720 moedas/dia), 6 comerciantes (098h5, opção A, integrada), `FoodStub` provisório, caravanas, encomendas, venda de itens ao mercado (recompra 50%, `buyback_bp` 5000). A chave do fluxo agregado (LW-100) está **desligada** no jogo real.
- **Sintoma:** o caixa dos mercados some em cerca de 10 dias (o de A vai de 3.000 a 1; P15). No dia 60, no cenário de hoje, **nenhum dos 14 locais produz** e os moradores guardam 19.355 moedas (`DIAGNOSTICO_LOCAIS_PARADOS_05-12.md`).
- **Causa provada:** **só a comida tem consumidor de verdade.** Madeira, lã, minério e processados só servem de insumo e manutenção das próprias produções. A folha dos postos sai do caixa dos mercados e quase nada volta (P15 e P16).
- **Melhor cenário testado** (V3 = regras A, B, F, G e H, **não aprovadas**): produzem só as 4 fazendas de grão; caixa dos mercados no dia 60 sobe de 4 para 4.352; nos outros 10 locais uma hora de trabalho vale menos que o salário da hora.
- **Consumo de bens que não são comida** (J1 a J4, 06/12): nenhuma intensidade reativa os locais parados; a renda média (3,9 moedas/dia) já vai toda para a comida; o dinheiro parado está nos locais (11,9 mil), não nos moradores (5,0 mil). Conservação de moeda confere (21.520) em todas as rodadas.
- **Progressão:** o metal que existe leva a forja a cerca do nível 13 (Profissional = 25); a coleta pede ~7 h ativas mas espera de 23 a 26 dias (`TEMPO_ATIVO_05-12.md`). O **instrutor está bloqueado** (a aula exige aluno perto do nível 17 ou 22). Não há ofício de ferreiro em `data/occupations.json`.

## 3. Documentos e contratos (índice; não reler tudo)
| Tema | Onde |
|---|---|
| Contrato da economia | `docs/modules/economy.md` (aprovado em 10 a 11/11; DEC-046, 047, 049, 054, 171, 172); fabricação e habilidades: `docs/modules/character.md` |
| Locais parados e comida | `docs/economia/DIAGNOSTICO_LOCAIS_PARADOS_05-12.md`, `EXPERIMENTO_COMIDA_05-12.md` |
| Dinheiro e liquidez | `liquidez-dos-mercados-01-12.md`, `estudo-retorno-do-dinheiro-23-11.md`, `diagnostico-economico-12-11.md`, `analise-demanda-final-lw103-x-sexta-necessidade.md`, `experimento-c3`, `-d1`, `-hk` (descartado por Arthur) e `-p1` (23/11: todos adiam o colapso, nenhum cria demanda estável) |
| Cadeias e metal | `proposta-cadeias-sustentaveis-02-12.md`, `escopo-implementacao-economia-04-12.md` (regras A+B+F+G) |
| Progressão e venda | `proposta-progressao-hibrida-02-12.md`, `balanceamento-venda-02-12.md`, `TEMPO_ATIVO_05-12.md` |
| Fluxo e comerciantes | `sp7_equivalencia_fluxo.md` (reprovou 4 critérios), `pacote-098h5-opcao-a-17-11.md`, `referencias-098h5-18-11.md` (hashes, DEC-175), `medicao-098h*` |
| Sem o `FoodStub` | `lw-094-diagnostico-18-11.md`, `lw-094a-estudo-21-11.md`, `bloqueadores-lw-094-095.md`, `pacote-lw095-18-11.md` |
| Resultados consolidados | `docs/economia/experimentos/resultados-30-dias.md` (+ `rodar_tudo.sh`, `resumir.py`) |
| Decisões de Arthur | `DECISOES_ARTHUR_05-12.md` ("Economia", "Instrutores"), `ORIENTACAO_ARTHUR_05-12.md` itens 4 a 6, `PENDENCIAS.md` |
| Código | `src/sim/economy/**` (fachada `api/economy_module.gd`; `markets`, `ledger`, `goods`, `trade` (fluxo), `caravans`, `production`, `posts`, `contracts`, `resource` (coleta), `sale`, `forge`), `src/sim/npc/{trade,employment,food}/**`, `src/sim/character/{skills,forge,items}/**`; painel de leitura: `src/tools/economy_inspector/` |
| Dados (**protegidos**) | `data/economy/*.json`, `data/character/*.json`, `data/{occupations,population,needs,food_stub,npc_params}.json` |
| Ferramentas | `tools/measure_economy --days N [--seed S] [--markets]` (CSV: dinheiro por motivo, locais, comida, preços, conservação, comerciantes); `tools/measure_flow_equivalence`; `tools/run_sim --days 30 --seed 1` |

## 4. Tarefas oficiais (estado completo: `ROADMAP_STATUS.md` e `FILA.md`; esta frente não altera nenhuma linha dele)
LW-087 a 092 (economia base), 093, 096, 097, 105 (**aceitas** em 14/11) · 095 (postos e fim do `IncomeStub`, no `main` pelo #149, sem aceite) · 098h (comerciantes reais, #139) e 100 (fluxo, chave desligada) integradas · **101 e 102** (ligar o fluxo) bloqueadas pelo P9 · **094** (fim do `FoodStub`) bloqueada · 148 (fabricação e inventário) parcial, aceite pendente · coleta antecipada (160b a 160e, autorizada em 30/11).

## 5. Experimentos já feitos (não repetir)
Os arquivos soltos foram **preservados em 06/12** em ramos remotos (só evidência; **nunca integrar**; estão 46 a 111 commits atrás do `main`):
| Experimento | Ramo | Resultado | Reprodução |
|---|---|---|---|
| Comida grátis só para quem não pode pagar (H) + regras A, B, F, G | `exp-comida-nao-integrar` | V0→V3: caixa dos mercados no dia 60 de 4 para 4.352; 4 de 14 locais; recomendação do estudo: não integrar | `docs/economia/experimentos/comida-05-12/rodar_matriz.sh` |
| Consumo de bens que não são comida (J1 a J4) | idem | não reativa os locais; ver `consumo-06-12/RESULTADO.md` | `consumo-06-12/rodar_tudo.sh` |
| Cadeias, metal e alternativas E4b | `exp-e4b-alternativas` | fundição de C insolvente; metal para no nível 13 | `venda-balanceamento-02-12/rodar_tudo.sh`, `analise_metal.py` |
| Renda e oportunidades; balanceamento da venda (E1, E2) | `exp-renda-oportunidades`, `exp-venda-balanceamento` | recompra 5.000: Aprendiz perde 13 por espada; a 6.000 (conta à mão, não medido) perde menos | `tests/integration/exp_sist.gd`, `exp_renda.gd`, `exp_metal.gd` |
| Progressão híbrida | `exp-progressao` | modelo analítico; falta medir no jogo real | `progressao-02-12/modelo_progressao.py` |
| Liquidez dos mercados (01/12) | no `main` (`liquidez-01-12/`) | causa: folha dos postos | `liquidez-01-12/run_all.sh` |
Os mecanismos de flag de experimento (`ExpFlags`, `LW_FLAGS`) **só existem nesses ramos**, não no `main`.

## 6. Hipóteses ainda não testadas (candidatas; a frente decide a ordem, recomendação do Maestro: 1, 2, 4)
1. **Onde o dinheiro fica preso** (11,9 mil nos locais no V3): fluxo por motivo e por dono, dia a dia (0 a 90), 3 sementes. Só medição, nenhuma regra muda (`measure_economy`).
2. **Folha dos postos contra o caixa dos mercados** (P16): pagar a folha com o que sobra do lote ou de outra fonte; falta medir antes e depois.
3. **Fonte de procura** (P29): contratos básicos opcionais, manutenção de equipamento (D1 já testou: sem demanda estável), fim do `FoodStub`; um de cada vez.
4. **Metal** (E3): origem, parada e fundição de C; sem metal a forja não passa do nível 13.
5. **Fluxo agregado** (P7 e P9): por que reprovou 4 critérios; causa provável **não testada**: falta de dinheiro nos mercados.
6. **Progressão** (P22): limiares 20 e 45, metal 2/2/4 e tolerância de 3 níveis do instrutor; falta medir no jogo real.
7. Menor: a demanda realizada foi cerca de 80% da nominal em J1; causa não investigada.

## 7. Decisões
**Aprovadas** (direção, não contrato): experimentos isolados; **não integrar A+B+F+G**; recompra 50% mantida (Arthur, 02/12: não subir para 70% agora); escopo básico do instrutor (artesãos existentes, em horário de trabalho; implementação depende de medição); ritmo de 6 a 10 h até Profissional e 15 a 25 h até Mestre como **dedicação ativa**; o `FoodStub` e a economia seguem **só experimentais**.
**Pendentes** (Arthur; o Maestro apresenta; texto em `PENDENCIAS.md`): P7 e P9 (fluxo), P13b e P17 (recompra e Aprendiz), P14 (formalizar o contrato 5), P16 (caixas dos mercados), P18 e P26 (instrutor), P21, P22 (limiares), P23 (regras de oferta e `FoodStub`), **P29 (fonte de procura e o critério de "dinâmica e sustentável")**.
**Esta frente recomenda; não decide.** O Maestro leva a Arthur em linguagem simples (problema, opções, recomendação, impacto prático).

## 8. Posse de arquivos
| De quem | Arquivos |
|---|---|
| **Da frente** (livre, em `.worktrees/eco-<tema>` criado de `origin/main`) | `docs/economia/**`, `tools/measure_economy*`, `tools/measure/**`, `tests/manual/**`, scripts de rodada |
| **Experimental** (só em ramo `eco-*`; nunca merge sem os portões) | `src/sim/economy/**`, `src/sim/npc/{trade,employment,food}/**`, `src/sim/character/{skills,forge}/**` |
| **Do Maestro** (a frente pede) | `src/bridge/**`, `src/sim/core/**`, saves, `docs/modules/**`, `ESTADO`, `FILA`, `PENDENCIAS` |
| **Protegidos** (nunca) | `data/**` oficial (os experimentos usam cópias ou flags locais), `tests/fixtures/**` e referências de hash (DEC-175: só com autorização específica de Arthur), `project.godot`, `AGENTS.md`, `GDD`, `DECISIONS`, `ROADMAP`, `ROADMAP_STATUS` |
| **Não toca** | `src/presentation/**` (`lw-uxui`), `assets/**` (`lw-arte`), o combate |

## 9. Dependências e limites
- Começa **sem** depender de arte ou UX/UI. Depende do Maestro para contratos, ponte (`peek_*` novos), integração (classe 3, com as 6 condições do AGENTS 14.2) e portões.
- Godot sempre `--headless`; nunca tocar saves; nunca alterar hash de referência; experimentos **reproduzíveis** (script, sementes 1 a 3, horizontes 30, 60 e 90 dias) e com a conservação de moeda conferida em toda rodada.
- Um implementador por solução econômica; subagentes: um por vez (teto global em `MAESTRO.md` §9). Limites do `CLAUDE.md` (exploração ~15 chamadas, implementação ~40, relatório ≤30 linhas).

## 10. Critérios de sucesso
- **Entrega 1, a régua:** definição **mensurável** de "economia dinâmica e sustentável" (P29), com métricas e limiares **propostos** (Arthur valida), mais a medição reproduzível que os calcula.
- **Cada experimento:** hipótese, script, sementes, horizontes, tabela de até 1 página e recomendação em linguagem simples, num `RESULTADO.md`.
- **Meta do marco:** com a régua aprovada, 90 dias e 3 sementes dentro dos limiares; Profissional alcançável em 6 a 10 h ativas, sem esperas de semanas.
- **Integração (só pelo Maestro):** escopo e contrato aprovados, revisão independente sem achado importante, testes e invariantes preservados, hashes preservados ou regravados com autorização, CI verde.

## 11. Comunicação e entrega
Mensagens diretas por acontecimento (`MAESTRO.md` §9). Entrega = ramo `eco-*` (ou PR rascunho) + `RESULTADO.md` + aviso de uma linha ao `lw-maestro` (título e caminho). Relatório de até 30 linhas só em marco; nenhum relatório a Arthur. Decisão que dependa dele: 4 linhas (problema, opções, recomendação, impacto) para o `lw-maestro` levar.

## 12. Primeiros passos
1. Responder ao Maestro com o resumo do que já fez (até 8 linhas), sem repetir esta investigação.
2. Num worktree `eco-base` (de `origin/main`; `--import` antes), rodar `tools/measure_economy --days 60 --seed 1` e conferir que reproduz os números da seção 2.
3. Propor ao Maestro, em até 15 linhas, a **régua** e a ordem dos 2 a 3 primeiros experimentos.
