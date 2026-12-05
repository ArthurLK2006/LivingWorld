# Pacote técnico final (02/12/2026): índice, escopos mínimos e sequência recomendada

**Estado: para a aprovação de Arthur.** Nada foi implementado nem alterado em arquivo protegido, dado oficial, teste ou controle; nenhum aceite visual ou manual foi registrado. Este arquivo é o índice dos sete itens do relatório que ele pediu na orientação consolidada de 02/12/2026 e traz os escopos mínimos do inventário e do instrutor e a sequência recomendada. As perguntas dele ficam em `docs/operacao/PENDENCIAS.md` (P20 a P27).

## 1. Onde está cada um dos sete itens

| # | Item que Arthur pediu | Onde | Estado |
|---|---|---|---|
| 1 | As 15 decisões registradas e os conflitos | `docs/operacao/ORIENTACAO_ARTHUR_02-12.md` (15 decisões, 7 conflitos dele, 11 divergências do Maestro) | registrado |
| 2 | Balanceamento da progressão híbrida, com rotas diferentes | `docs/economia/proposta-progressao-hibrida-02-12.md` e o modelo em `docs/economia/experimentos/progressao-02-12/` | proposta (P21, P22) |
| 3 | Economia: fundição, mercados e renda inicial | `docs/economia/proposta-cadeias-sustentaveis-02-12.md` (diagnóstico E4a, alternativas E4b) | proposta (P23) |
| 4 | Escopo mínimo do inventário | seção 2 abaixo e `docs/operacao/ADITIVOS_RASCUNHO_02-12.md` (aditivo B, PR #257 em rascunho) | proposta (P25) |
| 5 | Escopo inicial do instrutor | seção 3 abaixo e o aditivo A | proposta (P26) |
| 6 | Mapa de controles e pendências do Contrato 2 | `docs/operacao/CONTROLES_E_CONTRATO2_02-12.md` | proposta (P20, P24, P27) |
| 7 | Sequência de implementação | seção 4 abaixo | proposta |

As emendas exatas aos arquivos protegidos (tecla I, LW-148b, DEC-240, DEC-242, DEC-200) estão em `docs/operacao/EMENDAS_PROTEGIDAS_PROPOSTAS_02-12.md`. **Arthur autorizou a EP1, a EP2, a EP3 e a EP5 em 02/12/2026 ("Autorizo EP1, 2, 3 e 5") e elas foram aplicadas no PR #264; a EP4 (DEC-242) espera a P20.**

## 2. Inventário: o escopo mínimo jogável (LW-148b)

- **O que o jogador faz:** abre e fecha com a tecla **I** (Esc também fecha); vê **dois cartões** (Arma e Armadura) com a peça equipada ou "vazio"; abaixo, a **lista das peças** da mochila (nome, nível de qualidade, durabilidade, peso, atributos quando houver), **peso e capacidade** e os **bens** por quantidade (só leitura); **equipa e desequipa**; trocar sobre um slot ocupado devolve a peça de antes à mochila e o texto avisa.
- **O que entra (3 PRs):** (1) a **ponte**: `request_equip`, `request_unequip` e `peek_inventory_view` (repasses finos sem regra de jogo; a resposta ganha peso e atributos de combate, que hoje faltam); (2) o **`ViewModel` e o painel** no padrão da oficina, a ação `INVENTORY_TOGGLE`, os textos em pt-BR e os testes; (3) o **roteiro manual 5** (equipar e tentar vender a peça equipada) e a ligação com a aba de venda.
- **Fica de fora:** soltar no chão, arrastar e soltar, baú e casa, combate, o HUD de combate (DEC-247), novas categorias de equipamento (a estrutura fica pronta: a tela lê a lista de slots de um dado).
- **Garantias que ele pediu:** a troca é **atômica por construção** (equipar só grava a referência do slot; a peça antiga continua na lista de itens, então não duplica nem perde); a mochila cheia não importa (a carga é por peso e equipar não muda o peso); `equipped` é salvo e validado ao carregar. **Testes:** slot ocupado, peça quebrada recusada, salvar e carregar (F5 e F9), `validate()` e "jogo novo não muda" (DEC-175).
- **Dependências:** **nenhuma técnica** da LW-171 e da LW-172 (conferido). **Precisa** das autorizações EP1 (tecla I), EP2 (roadmap) e EP5 (DEC-200 dividida).

## 3. Instrutor: o escopo inicial (T4, aditivo A)

- **1ª etapa:** os **32 artesãos que já existem** ensinam **receitas básicas** (campo `teach_tier` em dado), **em horário de trabalho**, ao jogador que estiver **dentro da competência** (3 níveis do nível em que a receita abre); o preço sai do dado; o pagamento usa a **porta síncrona** (DEC-246) com motivo novo `instruction` no `Ledger`; painel mínimo ao apertar E no artesão, sem diálogo nem reputação.
- **Segurança que ele pediu:** o dinheiro nunca some nem se duplica (verifica, paga, ensina por último, estorna uma vez; dupla falha é falha de integridade que bloqueia salvar).
- **Etapas futuras (só dados):** especialistas ensinam o intermediário e mestres o avançado (`teach_tier`), com disponibilidade por povoado, região e profissão; a reputação é do contrato 7.
- **Tamanho:** cerca de 4 PRs (economia e motivo; adaptador e ligação; ponte; painel), cada um com revisão independente. **Antes de tudo:** a **revisão final dele** do aditivo (P26).

## 4. Sequência recomendada (dependências, provas e autorizações)

| Etapa | O que | Depende de | Provas | Autorização necessária |
|---|---|---|---|---|
| 0, agora | PR #262 (documentos, integrado), PR das cadeias (E4a e E4b medidos), aditivos em rascunho (#257); manter o CI e a cópia jogável | nada | CI verde | nenhuma (Regime 14.2) |
| 1 | **Respostas e emendas** | as respostas P20 a P27 | diffs já conferidos com `git apply --check` | **P25** (EP1, EP2, EP3, EP5; EP4 depois da P20) |
| 2 | **Inventário jogável** (3 PRs) | EP1, EP2, EP5 | testes de equipar, troca, salvar e carregar, `validate()`; roteiro manual 5 | as emendas |
| 3 | **Cadeias produtivas**: as regras de oferta que ele aprovar, em PRs pequenos, cada uma com simulação comparável antes e depois | P23 | simulações em 3 sementes e choques, conservação, determinismo, rito da DEC-175 para os hashes | P23 |
| 4 | **Progressão**: dados (limiares 20 e 45, metal 2/2/4) e o suprimento de metal da etapa 3; depois o instrutor (4 PRs); depois os contratos de encomenda básicos; depois as alavancas (mentoria, descobertas, novidade, marco de título, um contrato técnico cada) | P22, P26, P21, etapa 3 | medir de novo no jogo as horas por fase; testes que fixam 25 e 60 mudam de forma declarada | P22 e P26; a LW-107c3 só com **ordem expressa** |
| 5 | **Combate**: Contrato 2 revisto, emenda EP4, controles no `project.godot` (etapa 2), depois LW-150 a 157 | inventário (arma equipada), P20, P24, P27 | testes de comando e de intenção; roteiro manual | P20, P24, P27 e a aprovação do contrato |
| 6 | **Aceites** | os roteiros manuais 1 a 5 dele | - | **só ele** |

Regras que valem em todas as etapas: revisão independente e CI verde no commit final antes de integrar; nenhum teste enfraquecido; nenhuma emenda aplicada sem a autorização específica dele; nenhum aceite registrado sem a validação dele; nenhum dinheiro nem recurso artificial.
