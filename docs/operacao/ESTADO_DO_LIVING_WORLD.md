# ESTADO DO LIVING WORLD — 05/12/2026

Relatório único e contínuo (pedido de Arthur em 05/12/2026): atualizado a cada marco significativo, no mesmo arquivo.
Base conferida: `main` 1b33f33 (PR #275), CI verde. **Nada aqui registra aceite, e o `ROADMAP_STATUS.md` não foi alterado.**
Índice: **A** onde estamos · **B** o que sigo fazendo sem pedir · **C** próximas entregas · **D** Inventário 2.0 · **E** suas decisões · **F** execução.

## A. Onde estamos

### A1. Fase oficial
**Fase 3, Economia, em andamento.** Fases 0, 1 e 2 fechadas. O jogo está num estágio de **protótipo inicial**: há um mundo simulado e um ciclo de ofício jogável, mas a economia não se sustenta, não há combate e os personagens na tela são cápsulas.

### A2. Progresso oficial (tarefas)
**98 de 192 concluídas (51,0%)**; Fase 3: 11 de 30 (36,7%). Último aceite registrado em 14/11/2026. Categorias reconferidas em 05/12 (base: [reconciliação de 01/12](RECONCILIACAO_DO_ROADMAP_01-12.md), mais os PRs #239 a #275):

| Fase | Total | Concluídas com aceite | No `main`, sem aceite | Parciais | Pendentes ou bloqueadas |
|---|---|---|---|---|---|
| 0 Fundação | 31 | 31 | 0 | 0 | 0 |
| 1 Primeiro mundo | 23 | 23 | 0 | 0 | 0 |
| 2 Sociedade | 32 | 32 | 0 | 0 | 0 |
| 3 Economia | 30 | 11 | 6 | 2 | 11 |
| 4 Facções e conflitos | 29 | 0 | 2 | 0 | 27 |
| 5 Integração e protótipo | 47 | 1 | 2 | 4 | 40 |
| **Total** | **192** | **98** | **10** | **6** | **78** |

- **Aguardando seu aceite (10):** LW-095, 098, 100, 101, 107, 108, 117, 118, 147, 149.
- **Parciais (6):** LW-094, 099, 146, 148, 160, 176.
- **Antecipadas das Fases 4 e 5 (9 das 192, com algo no `main`):** 1 concluída (LW-152), 4 sem aceite (117, 118, 147, 149), 4 parciais (146, 148, 160, 176).
- **Fora da conta das 192, no `main` e sem aceite:** LW-148b (mochila), 148c (venda), 160b a 160e (coleta).
- **Por que o número não andou:** não houve aceite novo, e boa parte do trabalho desde 01/12 foi em subtarefas fora da conta ou dentro da LW-148, que só fecha com o instrutor.
- A [proposta de 01/12 para o ROADMAP_STATUS](PROPOSTA_ROADMAP_STATUS_01-12.md) continua válida (as contagens não mudaram) e espera sua aprovação.

### A3. Progresso funcional (sem percentual: não há pesos definidos)
"Jogável" = dá para usar na janela. Nenhuma linha abaixo de "aceito por você" tem aceite registrado.

| Sistema | Estado | Jogável hoje | Aceito por você |
|---|---|---|---|
| Mundo, movimento, câmera, 3 povoados | implementado e testado | sim | sim (Fase 1) |
| NPCs com rotinas e necessidades | implementado e testado | sim (cápsulas) | sim (Fase 2) |
| Mercado: comprar e vender bens | implementado e testado | sim | sim (LW-106) |
| Salários, postos, comerciantes | implementado e testado | em parte | não |
| Quadro de contratos | pronto, mas o postador está **desligado** | quadro vazio | não |
| Coleta (madeira, minério) | implementado e testado | sim | não |
| Fabricação, qualidade, proficiência | implementado e testado | sim | não |
| Mochila, equipar, vender peça, limite de peso | implementado, testado, 1 captura conferida | sim | não |
| Salvar e carregar | só F5/F9 de desenvolvimento, sem menu | sim (dev) | não |
| Economia que se sustenta | **não alcançada** (anexo C4) | — | — |
| Combate, criaturas, ferimentos, derrota | só contrato (rascunho) e spike | não | — |
| Instrutor/mentor, crime, eventos, casa | não iniciado | não | — |
| Facções, política, militar (Fase 4) | contratos e províncias apenas | não | — |
| Câmera contínua, mapa estratégico, menus, executável | não iniciado | não | — |

**Critérios oficiais do protótipo v0.1** (roadmap 5.F): (1) o mundo funciona sem o jogador: **não** (a economia para em cerca de 10 dias); (2) os sistemas se comunicam em cascata: **não** (política e militar não existem); (3) três trajetórias com marcas persistentes: **não** (partes do mercador e do ofício); (4) câmera contínua viável: **não** medida. Nenhum dos quatro está comprovado.

### A4. `main` e CI
`1b33f33` (#275), `check_all` verde. A cópia jogável foi atualizada para esse commit (import sem erros e smoke aprovado):

```bash
"/Applications/Godot 2.app/Contents/MacOS/Godot" --path /Users/arthurlk/LivingWorld/.worktrees/jogar-coleta
```

### A5. Jogável desde a reconciliação de 01/12
Fabricar na oficina, vender a peça no mercado, mochila e equipamento (tecla I), limite de peso na compra e na coleta, oficina marcando peças equipadas. A jornada inteira (coletar, comprar, fabricar, equipar, vender, salvar e carregar) tem teste na cena real, e os dois defeitos vistos na captura foram corrigidos. A captura autorizada (P30) foi feita uma vez; as 4 imagens e a sua referência nova estão em `~/LivingWorld-ArtDirection/22_inventario_2/` (fora do repositório). Os roteiros manuais 1 a 6 ([TESTES_MANUAIS](TESTES_MANUAIS.md)) esperam você.

### A6. O que falta para a v0.1, e o que é expansão
**Dentro do protótipo e faltando:** fechar a economia (LW-094, 103, 104 e os testes da Fase 3), facções, política e militar (27 tarefas da Fase 4), combate do SP6 com inimigo que reage e ferimento simples, 3 criaturas, 3 trajetórias, 8 eventos, crime, casa do jogador, mapa e câmera contínua, menus, salvamento completo, otimização e o executável.
**Fora, "depois" (DEC-179, 182, 242, 245):** **magia**, chefe, comando de tropas, bloqueio e esquiva avançados (Expansão C), propriedades além da casa, clima, expansões A a D. **Atenção:** o mago e os efeitos de magia da frente de arte são material de **expansão**, não do v0.1.

### A7. Bloqueios reais
1. **Economia:** sem ela a Fase 3 não fecha, e pela regra de portão do roadmap nenhuma tarefa das fases seguintes começa sem exceção sua.
2. **Combate:** falta o Contrato 2 **e** uma exceção ao portão (como a que você deu para a coleta).
3. **Instrutor:** com a economia de hoje a primeira aula seria inalcançável (anexo C2).
4. **Visual do personagem:** o jogador é uma cápsula; as artes aprovadas estão fora do jogo.
5. **Placar:** só anda com aceites (não trava o trabalho: AGENTS 14.2).

## B. O que sigo fazendo sem nova autorização
- Protótipo **isolado** do inventário V1 (ramo próprio, sem substituir o atual), com testes sem janela.
- Experimentos descartáveis da economia (próximo: anexo C4) e a medição de tempo ativo da progressão (anexo C3).
- Correções de defeitos no que já está integrado; roteiros manuais; manter a cópia jogável.
- Documentos, pendências e este relatório.
**Não faço sem você:** mudar regras, dados oficiais, saves, controles, arquivos protegidos; integrar aditivo, combate, regras econômicas ou arte; abrir janela da Godot; apagar qualquer coisa.
**Cota:** 88% da semanal usada; zera em 06/12 às 00h (Brasília). Uso extra desligado. Não abro frente pesada antes disso.

## C. Próximas entregas jogáveis

### C1. Sequência recomendada
| # | Entrega | Depende de | Você verá |
|---|---|---|---|
| 1 | **Inventário 2.0 V1** (visual) | nada (a captura depende de E4) | grade, categorias, seleção e detalhes |
| 2 | **Combate, prova 1:** jogador contra um alvo de treino | E1 e E2 | selecionar, atacar, 1 a 4, estamina, HUD |
| 3 | **Combate, prova 2:** criatura que reage, ferimento e derrota | prova 1 | um primeiro confronto completo |
| 4 | **Instrutor** (1ª etapa) | E5; só é alcançável com metal | pagar a um artesão e aprender |
| em paralelo | **Economia:** circuito do dinheiro | nada para medir; E7 para integrar | relatório com e sem jogador |
| depois | Prévia 3D (V2) e troca visual (V3) | E3 | o personagem no painel |

Recomendo **não** pôr o instrutor na frente do combate: hoje ele não seria alcançável no jogo.

### C2. Instrutor: proposta final curta (aditivo A; nada integrado)
| Item | Valor proposto |
|---|---|
| Quem ensina | qualquer artesão vivo ao alcance, **em horário de trabalho (7h às 11h)**; há 32 no mundo |
| O que ensina | só receitas básicas (campo novo em dado). **Armadura leve = básica; pesada = avançada** (sem instrutor até haver mestres) |
| Competência | o aluno precisa estar a até **3 níveis** do nível em que a receita abre (22 hoje; 17 se os limiares 20/45 forem aprovados) |
| Preço | em dado; mantém **400** (o jogador começa com 100) |
| Pagamento | motivo novo `instruction` no Ledger, estorno único `instruction_undo`, mesma política de integridade da fabricação |
| Tela | painel mínimo "Aprender X por Y moedas?" com confirmação |
| Depois | especialistas e mestres, só como dados |
| Custo | cerca de 4 PRs, com revisão independente |

**Alerta:** na simulação real, na economia de hoje e já com os custos menores propostos (2 metais por peça), o jogador **para no nível 16** (o metal acaba no dia 11). A aula exige 17 ou 22, então ninguém a alcançaria antes de a economia melhorar. Alternativas: (a) construir agora e só ficar jogável depois; (b) esperar o metal; (c) tolerância maior (cerca de 10), **não medida** e que aproxima "pagar para pular a prática". Recomendo **(b)**.

### C3. Progressão: o que medir daqui em diante (sua orientação de 05/12)
Tempo = **dedicação ativa à profissão**; espera por estoque não conta.
- Medir separado: **ativo** (coletar, preparar, negociar, fabricar, encomendas, aprender), **deslocamento**, **espera** (sem nada útil a fazer) e **indisponibilidade** (sem metal ou mercado sem dinheiro).
- Alvo: ativo mais deslocamento relevante de 6 a 10 h até Profissional; espera medida e reportada à parte.
- **Achado:** as "10 h" da simulação eram 20 dias de jogo. Nelas, fabricar somou cerca de **0,7 h** (58 espadas: 24 min de fabricação mais 20 s de preparo por peça, hipótese). O resto não foi medido (coleta, deslocamento, venda) ou era espera.
- **Consequência:** com metal à vontade e os valores propostos (limiares 20/45, custos 2/2/4), o Profissional pode chegar **bem antes** de 6 h. Esses valores **não devem ser aprovados ainda**. Próximo passo: um jogador-robô que caminha de verdade entre bosque, mercado e oficina e mede as quatro parcelas.

### C4. Economia: para onde vai o dinheiro
Reanálise dos experimentos de 02/12 (semente 1; `venda-balanceamento-02-12/circulacao.py`). O dinheiro **se conserva** (21.520) e não some:

| Sem jogador | Hoje, dia 1 | Hoje, dia 60 | 4 regras, dia 1 | 4 regras, dia 60 |
|---|---|---|---|---|
| Caixa dos 3 mercados | 8.145 | **3** | 7.463 | 1.622 |
| Caixa dos locais de produção | 1.267 | 52 | 3.169 | 3.238 |
| Dinheiro nos NPCs | 12.108 | **21.465 (99,7%)** | 10.888 | 16.660 |
| Compras dos NPCs por dia | 496 (dias 1-10) | **0** (dias 31-60) | 16 | **0** |
| Horas de produção usadas | 8,4% (dias 1-10) | 0% | 2,7% | 0% |
| Mortes | 0 | 0 | 0 | 0 |

- **Causa:** os salários levam o dinheiro dos mercados aos NPCs, e ele **não volta**, porque os NPCs param de comprar e comem da comida provisória gratuita (o estoque do povoado C cai 60 por dia).
- **As 4 regras estabilizam o caixa, não a economia:** produção e compras vão a zero. Por isso **não** recomendo integrá-las sozinhas.
- **Com jogador** (30 dias): não muda o quadro. Hoje ele faz 20 espadas e para por falta de metal; com as 4 regras, 40 e para com a mochila cheia (o mercado não paga mais).
- **Próximo experimento** (sem criar dinheiro nem bem): **comida gratuita só para quem não pode pagar**, com e sem as 4 regras, com e sem jogador, 60 dias e 3 sementes. Medidas: produção, consumo, renda, bens disponíveis, recuperação depois de um choque, mortes e conservação. Risco conhecido: sem a comida gratuita pode haver mortes (LW-094a).
- **Não medido:** outras sementes, a regra nova, recuperação.

## D. Inventário 2.0 (sua referência de 05/12)

**Ponto de partida real:** dois espaços funcionais (Arma e Armadura); itens espada, armadura leve e pesada, com **peso, durabilidade, qualidade e valor**; 10 bens com quantidade; peso total e capacidade 60; moedas. **Não existem:** vida, mana, defesa, ataque, movimento, poções, itens de missão, descartar, mover, cosméticos e os outros espaços. **O jogador e os NPCs são cápsulas.** O 71/60 da sua referência parece vir da minha captura, em que forcei a mochila: no jogo o limite impede passar de 60.

| Etapa | Entrega | Como provo | Portão |
|---|---|---|---|
| **V1** visual | painel novo em ramo isolado: grade com ícones, abas **Equipamentos** e **Recursos**, filtros Armas/Armaduras, busca, ordenação, detalhe do item, Equipar/Guardar, peso e moedas | testes de tela (UiProbe: nada cortado, sobreposto ou fora de 1152×648; cliques de verdade) e uma captura | seu aceite visual; não substitui o atual sem ele |
| **V2** prévia 3D | `SubViewport` com mundo, câmera e luz próprias; mostra o equipamento do estado real, sem estado próprio; desligada com o painel fechado | teste de que as malhas visíveis batem com o equipado; tempo de quadro; captura | E3 (qual modelo) |
| **V3** troca visual | espada e armadura leve/pesada no painel **e** no mundo; sobrevive a F5/F9 | testes de equipar, guardar, quebrar e carregar | integração de arte aprovada por você |
| **V4** novos espaços | só depois de contrato: dados, regras, save, combate | — | contrato próprio |
| **V5** cosméticos | aparência separada do equipamento funcional | — | depois da V4 |

**Separação (V2 em diante):** estado do equipamento (`character`, já existe) → tabela em dado "item e qualidade → malha e ponto de encaixe" → montador visual (já há `CharacterAssembler` no repositório) → prévia e mundo usam o mesmo montador.

**Arte:** a engine (fora do repositório) já exporta guerreira e mago **no formato do montador** e provou equipar e desequipar numa Godot de teste. Faltam, para o jogo: cor, trava da sola, trilhas da capa, anexos de arma e soquetes. A v0.2 (guerreiro de fogo, maga da natureza, geradores) está em andamento em outra sessão. O PR #272 é **só documentação** (CLAUDE.md); nenhum personagem aprovado está no jogo, e você mandou não integrar esse PR. Cenários A2 seguem aprovados como direção.

## E. Suas decisões (um pacote só)
Responda como quiser, por exemplo: "aprovo E1 a E9 nas recomendações, menos E3".

| # | Decisão | Opções | Recomendação | Se não decidir |
|---|---|---|---|---|
| **E1** | **Contrato 2 (combate)** | ver E1a a E1d | aprovar | combate parado |
| E1a | Esquiva na v0.1 (P20) | v0.1 (Espaço esquiva em combate, pulo fora; emenda EP4) · Expansão C | **Expansão C**: primeiro o combate básico | segue pulo |
| E1b | Fraqueza ao reaparecer (P27) | "ferido", sem estado novo · estado novo de fraqueza | **ferido**; número depois do playtest | trava a derrota |
| E1c | Botão direito, ação especial | uma por arma · uma geral · sem ação na v0.1. Gesto: toque = especial, arrastar = câmera | **uma por arma**, sem número ainda; **toque/arrasto** | trava controles |
| E1d | Teclas da velocidade (hoje 1 e 2) | `-` e `=` · outras | **`-` e `=`** (depois mostro o diff do `project.godot`) | 1 a 4 não entram |
| E1e | Bloco técnico do rascunho (C2-1, 4, 6, 7, 9, 10, 11, 12, 13, 14, 15) | aprovar em bloco · com exceções | **aprovar**; números (armas, munição) vêm por PR de dados para você | combate parado |
| **E2** | **Exceção ao portão** para LW-150, 151, 153, 153b e depois 155 a 157, antes de fechar a Fase 3 | dar · não dar | **dar**, como na coleta | combate só depois das Fases 3 e 4 |
| **E3** | Modelo da prévia 3D | guerreira aprovada, **local e fora do repositório**, só no protótipo · bonecos CC0 que já estão no repositório · esperar a engine v1.0 | **guerreira, local** | V2 espera |
| **E4** | Capturas do V1 | autorizar **uma** execução com janela quando eu avisar · sem captura | **autorizar uma** | só testes sem pixel |
| **E5** | **Instrutor (P26, P18)** | tabela C2 e quando construir | aprovar os valores e **construir depois do metal** | instrutor parado |
| **E6** | Espaços que não existem no V1 | mostrar só Arma e Armadura · mostrar os outros trancados | **só os dois** | sigo com os dois |
| **E7** | Economia (P29, P23, P16) | medir primeiro (C4) · integrar as 4 regras já | **medir**; decidir com os números | regras ficam fora |
| **E8** | **Aceites** (P5), só seus | LW-100 e 147 (por testes; levam a 100 de 192) · 148b, 148c e coleta 160b a 160e (pelos roteiros; não mudam o número) · 108 (conferir o painel) | rodar os roteiros 1 a 6 e aceitar o que passar | placar parado em 98 |
| **E9** | Documentos: emenda EP6 (P28), `ROADMAP_STATUS` conforme a proposta de 01/12, PR #258 (P31) | aprovar · não | **aprovar os três** | só consistência |

Ficam para depois, sem travar nada agora: P4, P6 (limpeza dos worktrees), P7 e P9 (fluxo), P8, P14, P17, P19 (aceite da seção P8), P21, P22 (aguarda a medição C3), a LW-107c3 (trava o aceite da LW-107) e as ambiguidades de LW-099, 117, 118, 146, 148 e 176. A P24 está coberta por E1c e E1d.

## F. Plano de execução
| PR | Conteúdo | Depende | Classe e revisão | Aceite |
|---|---|---|---|---|
| inv-v1-1 | ViewModel com categorias, ordenação e busca (sem tela) | — | 2, revisor | testes verdes |
| inv-v1-2 | painel novo atrás de uma chave desligada, ícones próprios | v1-1 | 2, revisor | UiProbe verde; captura (E4); **seu** aceite |
| econ-exp | experimento do circuito (ramo descartável, sem `main`) | — | — | relatório com 6 medidas |
| prog-med | jogador-robô que caminha e mede as 4 parcelas | — | 1 | tabela de tempos |
| C2-doc | Contrato 2 final | E1 | docs | seu aceite |
| LW-150 | regras de combate sem tela | C2-doc, E2 | 2 ou 3, revisor | determinismo, estamina, armadura |
| LW-151 | intenção de ataque pela ponte | 150 | 2, revisor | alcance e recarga conferidos na simulação |
| LW-153 | ataque do jogador (controles com diff aprovado) | 151, E1d | 3, revisor | jogável na janela: **seu** playtest |
| LW-153b | HUD de vida, estamina e alvo | 153 | 2, revisor | UiProbe e captura |
| instr-1 a 4 | economia, ligação, ponte, painel | E5 | 2 ou 3, revisor | dinheiro conservado; F5/F9 |

Regras de todos: CI verde no commit exato, revisão independente quando houver código, testes sem afrouxar, referências de determinismo só com sua ordem (DEC-175), tela só com UiProbe e captura autorizada.
