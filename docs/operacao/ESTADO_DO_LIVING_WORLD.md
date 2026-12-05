# ESTADO DO LIVING WORLD — 05/12/2026

Relatório único e contínuo (pedido de Arthur): atualizado a cada marco, neste arquivo. Esta atualização incorpora a sua segunda mensagem de 05/12 ([decisões](DECISOES_ARTHUR_05-12.md)).
**Nada aqui registra aceite, e o `ROADMAP_STATUS.md` não foi alterado.**

## Em poucas linhas
- **Contrato 2 (combate) corrigido e revisado** ([#207](https://github.com/ArthurLK2006/LivingWorld/pull/207), rascunho). A revisão final aprovou o texto. Falta a **sua aprovação do pacote (P36)** para começar o combate.
- **Inventário 2.0 V1** pronto como protótipo isolado ([#280](https://github.com/ArthurLK2006/LivingWorld/pull/280), rascunho): falta o seu aceite visual.
- **Economia:** medição do circuito do dinheiro (comida grátis só para quem não pode pagar) em andamento.
- **Progressão:** medida do tempo ativo mostra que **hoje nenhuma profissão chega a Profissional** (anexo B).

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
`main` em `9e149c4` (#278, linha da LW-153b), com `check_all` em execução na hora da escrita; último verde confirmado: `cc92fab` (#258). Em fila após o CI: #281 (proposta EP14) e #282 (pacote de validação). Rascunhos que **não** se integram sem você: #207, #257, #272, #280.

## 6. Efetivamente jogável hoje (janela)
Andar e correr pelos 3 povoados, câmera; NPCs com rotinas (cápsulas); mercado (comprar e vender bens); coletar madeira e minério; fabricar na oficina (**só a espada**: as armaduras estão travadas pelo instrutor); mochila e equipamento (I); vender peça; limite de peso; F5 e F9 (de desenvolvimento); painel econômico (Shift+Tab). O quadro de encomendas fica **vazio** no jogo real (postador desligado; a cópia de validação liga só localmente).

**Critérios do protótipo v0.1** (roadmap 5.F): mundo funciona sem o jogador: **não** (os caixas dos mercados secam em cerca de 10 dias); sistemas em cascata: **não** (sem política e militar); três trajetórias: **não**; câmera contínua: **não medida**.

## 7. Mudanças desde o relatório anterior
- Suas decisões registradas ([#277](https://github.com/ArthurLK2006/LivingWorld/pull/277)); regra de custo zero no `main` ([#258](https://github.com/ArthurLK2006/LivingWorld/pull/258)).
- Linha da LW-153b corrigida para a DEC-247 (EP6, [#278](https://github.com/ArthurLK2006/LivingWorld/pull/278)).
- Emendas protegidas revisadas e propostas, **não aplicadas** ([#279](https://github.com/ArthurLK2006/LivingWorld/pull/279) e [#281](https://github.com/ArthurLK2006/LivingWorld/pull/281)): EP7 a EP14.
- Contrato 2 reescrito com as suas decisões, duas rodadas de correção após revisão independente.
- Inventário V1: protótipo, uma execução com janela (a sua autorização, já usada), dois defeitos visuais corrigidos depois dela.
- Pacote único de validação dos 10 aceites.

## 8. Sistemas relevantes que faltam (v0.1)
Combate, ferimento e derrota; criaturas; instrutor; crime; 8 eventos; casa do jogador; facções, política e militar (Fase 4); mapa e câmera contínua; menus; salvamento completo; otimização; executável. **Fora do v0.1** (depois): magia, chefe, comando de tropas, bloqueio avançado, clima, outras propriedades.

## 9. Bloqueios reais
1. **Combate:** só falta a sua decisão P36 (contrato, emendas protegidas e números de trabalho).
2. **Economia:** o dinheiro vai para os NPCs e não volta; a fundição do povoado C só produz no primeiro dia; os mercados secam.
3. **Progressão:** metal e dinheiro não permitem chegar a Profissional (anexo B).
4. **Instrutor:** a aula exige nível que ninguém alcança hoje; segue bloqueado, como você mandou.
5. **Visual:** o jogador é uma cápsula; as artes aprovadas estão fora do jogo.
6. **Placar:** só anda com aceites seus (não trava o trabalho).

## 10. Próximo marco jogável: Prova 1 do combate
Você seleciona um alvo de treino, liga o ataque automático, usa habilidades 1 a 4 e a especial no toque do botão direito, vê vida, estamina e alvo (com a DEC-247), e salva e carrega no meio da luta. Figura provisória.

| PR | Conteúdo | Tarefa |
|---|---|---|
| C-1 | dados de combate e validação | LW-150 |
| C-2 | regras sem tela, estamina, especial, save (com a EP14) | LW-150 |
| C-3 | intenções pela ponte, alvo de treino no mundo, pausa e save no meio do golpe | LW-151 |
| C-4 | controles (EP11), clique, habilidades, especial, figura provisória | LW-153 |
| C-5 | vida, estamina e alvo na tela | LW-153b |
| C-6 | roteiro para você jogar | — |

Cada PR: até 300 linhas mais teste, revisão independente e CI. Prova 2 (criatura que reage, derrota) e Prova 3 (esquiva) ganham plano depois do aceite da anterior.

## 11. Decisões pendentes (suas)
| # | Decisão | Recomendação | Se não decidir |
|---|---|---|---|
| **P36** | Contrato 2 final e emendas EP7 a EP14, com os números de trabalho da Prova 1 | aprovar o pacote | combate parado |
| P37 | Números da derrota e da esquiva (`combat.md` 16.10) | aprovar como hipótese e ajustar jogando | só trava as Provas 2 e 3 |
| P38 | Comportamento das criaturas | confirmar antes da LW-155 | só trava a Prova 2 |
| V1 | Aceite visual do inventário novo | ver o protótipo (abaixo) | o painel atual segue no jogo |
| P5 e outras | Aceites das 10 tarefas | roteiro único | placar em 98 |

Para ver o inventário novo (as capturas que enviei são de antes das duas correções):

```bash
LW_INVENTORY_V2=1 "/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/inventario-2-v1
```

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
| Combate | contrato em decisão | **não** | — | não |
| Instrutor, crime, eventos, casa | não iniciado | **não** | — | — |
| Facções, política, militar | contratos | **não** | — | — |
| Personagens e arte | fora do roadmap formal | fora do jogo | aprovados fora do repositório | parcial |

## Anexo A. Economia: para onde vai o dinheiro
Sem jogador, hoje (semente 1): os caixas dos mercados vão de 8.145 (dia 1) a **3** (dia 60); no dia 60, **99,7%** do dinheiro está com os NPCs, que param de comprar e comem a comida provisória gratuita. As quatro regras propostas estabilizam o caixa, mas não a produção nem as compras; **não** estão integradas.
**Em andamento:** comida gratuita só para quem não pode pagar, comparada com hoje, com as quatro regras e com ambas; com e sem jogador, 3 sementes, com e sem choque; medidas de produção, consumo, circulação, solvência, materiais, sobrevivência, recuperação, conservação e determinismo. Experimento descartável, fora do `main`.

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
