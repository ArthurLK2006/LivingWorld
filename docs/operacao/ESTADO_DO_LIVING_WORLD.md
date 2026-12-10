# ESTADO DO LIVING WORLD — 07/12/2026 (tarde)

Relatório central e único: atualizado a cada marco, neste arquivo. As quatro sessões avisam o Maestro e ele consolida aqui ([MAESTRO.md](MAESTRO.md) §9; a fila em [FILA.md](FILA.md); as suas orientações de 06/12 em [DECISOES_ARTHUR_06-12.md](DECISOES_ARTHUR_06-12.md)). **Nenhum aceite foi registrado em seu nome além do visual do ferreiro (06/12), que não é tarefa do roadmap; o placar segue 98 de 192 e o `ROADMAP_STATUS.md` não foi alterado.**

## Atualização de 08/12/2026, revista em 09/12 (vale sobre o painel abaixo, que é de 07/12)
- **Entrou no `main`:** a guerreira e o salto animado (os dois ainda desligados: nada muda no que você vê); a lenha dos moradores (DEC-248); a escala das telas (a interface cresce junto com a janela; em 1152x648 nada muda); em 09/12, a correção do cancelar coleta (#341: cancelar a coleta já não derruba a fabricação; ainda não há botão de cancelar no jogo) e os documentos da economia (#336); também em 09/12, as três fatias técnicas do Inventário 2.0 (letras, imagens provisórias e gerador; [#346](https://github.com/ArthurLK2006/LivingWorld/pull/346)), sem ativar nada.
- **Em andamento:** interface prepara uma demonstração consolidada (integrar o resto da pilha dela espera o seu aceite visual); **economia: você aprovou o pacote em 09/12** (três lenhas por semana, pela emenda da DEC-248; dia de feira em comum; folha dos postos só nas horas de serviço; fundição que só produz se compensa), em integração na ordem #338, #342, #354, com a ativação por último, revisões independentes e `check_all`; não é aceite definitivo da sustentabilidade (circulação monetária, fabricação, ferramentas e progressão seguem abertas) e a reserva de caixa não está autorizada; a Economia já segue para o balanceamento da fabricação e da progressão; arte nas armaduras de pano e couro.
- **Efeito da escala no Inventário 2.0 (ainda fora do `main`):** em tela grande o painel novo ocupa a mesma proporção da janela pequena (cerca de 94% da largura em 1920x1080, contra 73% sem escala); o teto de tamanho do estudo B quase não atua. A interface decide com você se quer mais mundo em volta.
- **Espera você:** o teste da Prova 1 (prioridade). P47, P48 e P49 foram respondidas em 09/12 ([DECISOES_ARTHUR_08-12.md](DECISOES_ARTHUR_08-12.md)).
- **Metas imediatas (09/12):** combate jogável; Inventário 2.0 visualmente aprovado e funcional; personagem modular visível com equipamentos reais; em paralelo, a economia destrava a fabricação e a progressão.
- **Placar:** 98 de 192, sem aceite novo.

## Painel (os oito pontos que você pediu)
**1. Progresso oficial do roadmap.** 98 de 192 tarefas aceitas por você (51,0%; último aceite em 14/11). Dez estão prontas sem o seu aceite (seção 3). Percentual de tarefas **não é** tempo restante.

**2. O que você já joga hoje.** Andar e correr pelos 3 povoados; NPCs com rotinas (cápsulas); mercado, coleta, oficina (só a espada), mochila (tecla I), venda de peça, F5 e F9 de desenvolvimento. **Ainda não joga:** combate, o inventário novo, o personagem 3D (segue cápsula), armas e equipamentos visíveis. O ferreiro 3D está no jogo, desligado.

**3 e 4. Trabalho atual e próxima entrega de cada frente**
| Frente | Trabalho atual | Próxima entrega | Depende de | Bloqueio |
|---|---|---|---|---|
| `lw-maestro` (gameplay e coordenação) | Prova 1 do combate: C-3a (#298), C-3b (#299), C-4a (#302), C-4b (#303) e C-5 ([#309](https://github.com/ArthurLK2006/LivingWorld/pull/309)) revisadas, em rascunho; C-6a ([#310](https://github.com/ArthurLK2006/LivingWorld/pull/310)) liga o controlador ao HUD e prova na cena principal real, sem janela | você abre a cópia jogável e testa a Prova 1 (roteiro no [#310](https://github.com/ArthurLK2006/LivingWorld/pull/310)) | o seu teste | só você abre a janela |
| `lw-arte` | ART-13b: guerreira em 6 peças e espada separada (#300); ART-14a (arma na mão, #306 em rascunho) e 14b (clipes de espada, #308 em rascunho) | **demonstração da personagem modular pronta para você abrir** (antes de integrar o que depende dela); animações por estado e trava de chão em rascunho; texturas menores no #322 | o seu aceite visual do #300 | o seu aceite do #300 |
| `lw-economia` | **E1 concluído** ([#312](https://github.com/ArthurLK2006/LivingWorld/pull/312), no `main`): segundo ela, em 6 rodadas de 90 dias, no jogo atual o dinheiro fica parado nos moradores (99,8%) e, nas regras antigas, nos locais de produção (64,1%, e os comerciantes quebram): a moeda precisa de um destino de consumo além da comida e/ou de uma saída para o lucro dos locais. A régua (9 testes medidos; o jogo atual reprova 6, as regras antigas 8) está no `main` como **proposta** ([#304](https://github.com/ArthurLK2006/LivingWorld/pull/304)). Em curso: o medidor com 6 colunas opcionais e o E2, só em cópia | E2 e plano entregues (#326) e respondidos por você (07/12): preparar e testar a reserva de caixa em cópia, sem integrar; E4 (metal) e E5 (renda inicial) | nada | nenhum |
| `lw-uxui` | Inventário 2.0 V1 sobre o #280: segundo ela, você escolheu o estudo B (janela centralizada, de tamanho máximo), o que não é aceite visual; UX-1 (#305) e a UX-2 inteira (#307, #313 e #314: peças, abas, rodapé de peso e moeda, cartão do item) em rascunho, empilhadas; segue a UX-3 (equipar com Enter e duplo clique; dicas nas teclas) | você **rejeitou o visual** das 7 imagens (07/12) e pediu 5 opções, publicadas no seu Canvas; falta a sua escolha. Lógica e testes ficam | a sua escolha | o seu aceite visual |

**5. Dependências entre elas.** A prévia 3D do inventário (V2) espera o seu aceite do V1 e as peças e o encaixe da arte; o jogador visível espera a V2; a leitura do item equipado no adaptador da arte espera a Prova 1; a economia não depende de ninguém agora, mas só chega ao jogo pelos portões (você decide).

**6. Bloqueios reais.** Nenhum impede o trabalho em curso. Esperam por você: **o teste da Prova 1 (prioridade)**, o aceite visual do V1 e do #300, a escolha do visual do Inventário 2.0, P42 (trocar de arma), P37 e P38 (derrota e esquiva, antes das Provas 2 e 3) e P43 (escala das telas).

**7. Próximo marco integrado: a Prova 1 do combate jogável** (seção 10): selecionar o boneco de treino, ligar o ataque automático, usar as habilidades 1 a 4, ver vida, estamina e alvo, salvar e carregar no meio da luta. Depois do seu retorno, nesta ordem (sua, 07/12): corrigir e integrar o primeiro combate; Prova 2 (inimigo que reage e derrota); aceite visual do Inventário 2.0; primeira personagem modular e prévia 3D; avaliar o E2; demais dependências da v0.1 sem ampliar o escopo.

**8. Decisões e testes que dependem de você** (agrupados; nenhum vale como aceite automático)
- **A cópia jogável da Prova 1 está pronta** (só você abre a janela; comando e roteiro no PR [#310](https://github.com/ArthurLK2006/LivingWorld/pull/310) e na minha resposta; cerca de 10 minutos). Depois me diga: **aprovada, aprovada com correções ou reprovada**. Nenhum aceite é registrado por mim.
- **Para ver agora (opcional):** o ferreiro 3D (comando na seção 11). O inventário novo vem numa só demonstração, quando estiver consolidado.
- **Decisões que virão:** depois da Prova 1 (integrar o combate; P42; P37 e P38); depois de ver o ferreiro no NPC 24 (ativação definitiva, que mexe em arquivo protegido); depois do V1 (escala global das telas, P43); e as da economia, quando o E2 trouxer opções com recomendação.

## Sistemas (sem percentual inventado)
| Sistema | Formal (roadmap) | Funcional hoje | Visual | Próximo passo |
|---|---|---|---|---|
| Combate | LW-150 a 157: nenhuma aceita | módulo, save, ponte, controles, boneco e HUD em rascunho (#293 a #295, #298, #299, #302, #303 e [#309](https://github.com/ArthurLK2006/LivingWorld/pull/309)); a cena real foi provada sem janela ([#310](https://github.com/ArthurLK2006/LivingWorld/pull/310)) | boneco e HUD feitos em código; nada visto por você | a sua Prova 1 |
| Economia | Fase 3 em andamento (aceites até 14/11) | roda e conserva moeda; só a comida tem demanda; locais parados | painel de leitura (Shift+Tab) | régua e experimentos (`lw-economia`) |
| Inventário e equipamento | LW-148 parcial, aceite pendente | painel atual no jogo (I); V1 novo só em rascunho | V1 aguarda o seu aceite | UX-1 a UX-4, depois V2 |
| Profissões e progressão | parcial | forja e coleta com habilidades; instrutor bloqueado; longe do ritmo de 6 a 10 h | sem tela própria | `lw-economia` |
| Arte e personagens | fora da contagem de tarefas | ferreiro no `main` (desligado); guerreira em peças no #300 | 1 figura aprovada; o jogador ainda é cápsula | ART-14a, 14b, 14c |
| Criaturas, facções, política, militar | Fases 4 e 5, não iniciadas | — | — | só depois da Prova 1 |
| Finalização (menus, salvar e carregar na tela, desempenho, exportar) | LW-175 a 188, não iniciadas | F5 e F9 de desenvolvimento | — | quando o roadmap liberar |

**Eficiência e retrabalho (06/12, sem percentual):** nenhuma entrega jogável nova ainda desde 05/12 (a Prova 1 será a primeira). Retrabalho: as revisões da C-2b e da C-3b acharam e corrigiram um defeito importante cada (recuperação cortada ao trocar de arma, que virou P42; arma atrasada na pausa). Conflito: o NPC do ferreiro (24 ou 29), resolvido em uma mensagem. Cota semanal em 7%. A C-3b (475 linhas) e a C-5 (1.073 com as correções e a prova na cena real; coesa) passaram da meta de 450 linhas e a C-4 (698) foi dividida em C-4a e C-4b (cerca de 410 cada) por ordem da revisão; a C-4, a C-5 e a correção da C-5 também passaram do limite de chamadas dos agentes (57, 58 e 66 contra 40); tudo registrado em `REGISTRO_DE_ESCOLHAS.md`, e a revisão julga.

---
## Detalhes (o relatório anterior segue abaixo)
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
