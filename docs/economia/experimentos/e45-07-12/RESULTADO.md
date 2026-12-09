# O que limita o primeiro ciclo: metal, renda, forja e o dinheiro dos mercados — 07 e 08/12/2026

> Frente Economia e Progressão. Medido em cópias descartáveis, com um jogador roteirizado, só `--headless`. **Nada integrado; nenhum parâmetro oficial alterado.** A proposta de correções está em `../../PROPOSTA_CORRECOES_08-12.md`.
> 40 dias de jogo são 20 horas reais (1 dia = 30 minutos). "3 sementes" = três mundos iniciais diferentes; as faixas são o menor e o maior valor. "Dezena" = bloco de 10 dias de jogo.

## Resposta curta
- **O limite comum a tudo:** o salário vai para os moradores e não volta aos mercados. Já no jogo de hoje os três mercados começam com 9 mil moedas e chegam a 0 a 6 no 40º dia.
- **Metal:** na bancada, moradores comprando lenha **mais regras só na fundição** (a principal: só produzir quando a venda paga) mantêm o metal por cerca de 30 dias de jogo (15 horas reais). Medido em 3 sementes com duas regras e em 1 só com a principal. Depois a fundição quase para, porque o mercado não tem dinheiro.
- **Reserva de caixa (corrijo o que eu disse antes, que ela não era necessária):** não faz diferença para chegar à forja 20, mas faz depois do 30º dia: com ela a fundição e as peças continuam até o 40º. Custa salário de posto e renda do coletor, e não resolve o fundo do problema.
- **Renda inicial:** com a lenha, o coletor passa de 95% do tempo parado para 19% a 22%. A espera que sobra vem dos mercados, não de falta de recurso, mochila ou roteiro (1 semente).
- **Fabricação para iniciante:** hoje **não há caminho viável** (o aprendiz perde 18 a 28 moedas por espada). Com os números já propostos (P22) há um, que chega ao Profissional em 3,3 a 3,5 horas, mas só enquanto existe metal: ele acaba no 15º dia (2 sementes). **Não servem como estão.**
- **Aviso de integridade:** um aviso interno fica na fila entre uma ação do jogador (como entregar a coleta) e o minuto de jogo seguinte; nada se perde. Nesse intervalo de cerca de 1 segundo o salvamento rápido é recusado.

## 1. Comprovado (3 sementes, ou conferido no código oficial)

### 1.1 O jogo de hoje
| Quem joga | Dinheiro no fim (começa com 100) | Habilidade no fim | Parado esperando |
|---|---|---|---|
| Coletor | 291 a 292 | coleta 11 | 95% |
| Ferreiro | 38 | forja 8 (8 espadas) | 95% |
| Mercador | 687 a 844 | — | 82% a 83% |

- Depois do 2º ao 11º dia nenhum mercado compra a lenha e o minério do jogador (estoque no teto).
- A fundição faz 16 lotes no 1º dia (22 quando um coletor vende minério), gasta o caixa em salários, termina com 5 moedas e nunca volta.
- Mercador: 100 viram 332 a 391 em 3 dias e 637 a 816 em 10; depois as diferenças de preço somem (a última viagem cai entre o 23º e o 32º dia). Os comerciantes NPC terminam mais pobres: 1.284 a 1.554 moedas, contra 2.000 a 2.800 nas outras corridas.
- **Os mercados esvaziam** (9 corridas): de 7,8 a 8,3 mil moedas no 1º dia para 0 a 6 no 40º. Os moradores terminam com 88% a 90% de todas as moedas. Os postos pagam 6,3 a 6,5 mil nos primeiros 10 dias e 43 a 808 nos últimos 10.
- **Para onde vai:** em 40 dias os mercados pagam aos moradores 7,4 a 8,0 mil moedas a mais do que recebem deles (salário dos postos). O jogador pesa menos e varia com o que faz: o ferreiro de hoje até deixa 62 nos mercados, o mercador tira 0,6 a 0,7 mil.
- Nos dias 31 a 40, 91% a 97% das refeições saem **de graça para moradores que tinham dinheiro** (a refeição provisória do jogo). Isso confirma, agora com o jogador, o que o E1 de 06/12 já tinha medido sem ele: moradores e comerciantes chegam a 99,8% das moedas em 90 dias (só os moradores, 90%), 95% desse acúmulo nos primeiros 30 (`../e1-06-12/RESULTADO.md`). Cobrar deles junto com as quatro regras antigas só mudou o lugar onde o dinheiro para (nos locais de produção).

### 1.2 Metal: o que é indispensável (ferreiro, 40 dias)
| Arranjo | Metal produzido por dezena de dias | Forja no fim | Horas até forja 20 | Peças | Parado |
|---|---|---|---|---|---|
| hoje | 48 · 0 · 0 · 0 | 8 | não chega | 8 | 95% |
| só reserva de caixa | 48 · 0 · 0 · 0 | 8 | não chega | 8 | 95% |
| só moradores comprando lenha | 48 · 0 · 0 · 0 | 13 | não chega | 20 | 42% a 53% |
| só duas regras na fundição | 42 · 0 · 0 · 0 | 7 | não chega | 6 | 96% |
| **lenha + regras na fundição** | **81–84 · 111–129 · 72–126 · 3–24** | **22 a 23** | **9,2 a 10,0** | **97 a 122** | **22% a 31%** |
| reserva + lenha + regras na fundição | 66–90 · 123–126 · 123–129 · 114–129 | 23 | 9,1 a 10,0 | 147 a 156 | 12% a 19% |

As duas regras: (A) a fundição só produz na hora em que a venda paga insumos, salários e manutenção; (G) se termina o dia parada, não gasta nem compra peças de manutenção, e o prazo e a eficiência ficam congelados.

- **Indispensáveis:** a procura por lenha (é a renda do jogador) **e** regra na fundição (é o metal). Uma sem a outra não basta. Qual das duas regras é a necessária está na seção 2 (1 semente).
- Com a combinação, o jogador comprou 291 a 366 metais e não ficou sem metal nos 40 dias, mas **no fim o estoque já está caindo** (12 a 24 no 40º dia) e a produção quase parou.
- Os outros locais produzem o mesmo ou mais (254 a 269 lotes contra 246 a 256).

### 1.3 Reserva de caixa (pacote isolado `eco-reserva`, não integrado)
- **Até o 30º dia** ela não muda o nível: a forja 20 chega no mesmo tempo, por volta do 19º dia.
- **Do 31º ao 40º dia**, sem ela a fundição fica travada 223 a 237 das 240 horas porque o mercado não tem dinheiro para comprar o metal: 3 a 24 metais (com ela, 114 a 129) e 3 a 14 peças do ferreiro (com ela, 42 a 47).
- Com ela os mercados terminam com 1.345 a 1.633 moedas e **ainda caindo**: não há prova de que aguente depois do 40º dia.
- **Sem choque:** sem a reserva, em 16% a 39% dos dias com venda alguma venda do ferreiro trava por falta de caixa (com lenha + fundição; 9% a 21% só com a lenha; coletor 8% a 14%); com a reserva, 0%. **Com choque de escassez** (medido sem a lenha) ela não evita: trava em 59% e 78% dos dias em duas sementes e em 0% na terceira.
- **O que custa:** salário de posto em 40 dias 2,5% a 6% menor (ferreiro com lenha + fundição), 14% a 15% menor (coletor com lenha) e 11% a 14% menor sem a lenha (ferreiro e mercador). O coletor termina com menos dinheiro (1.4).
- A combinação lenha + fundição, sem reserva, paga aos postos mais que o jogo de hoje (ferreiro, por dia: 649 a 650 / 440 a 460 / 263 a 315 contra 643 a 646 / 399 a 416 / 212 a 241 nos dias 1–10 / 11–20 / 21–40).
- O pagamento parcial quase não deixa trabalhador sem pagar em posto que conta como funcionando (53 a 72 horas de trabalhador contra 13 mil pagas).
- Provas do pacote: sem o arquivo de dados, hash idêntico ao `main`; 10 testes e 4 sabotagens; bateria verde (3.441 testes).

### 1.4 Renda do coletor (40 dias)
| Arranjo | Dinheiro no fim | Coleta no fim | Andando | Parado |
|---|---|---|---|---|
| hoje (a reserva não muda nada) | 291 a 292 | 11 | 4% | 95% |
| moradores comprando lenha | 2.204 a 2.827 | 18 | 68% a 70% | 19% a 22% |
| reserva + lenha | 1.445 a 1.547 | 20 | 72% a 73% | 14% a 16% |

- Com a lenha as vendas do coletor crescem a cada dezena (366 a 1.156 moedas), mas os mercados chegam a 2 a 6 moedas no 40º dia: não está provado que continue.
- De onde vem a espera: seção 2.

### 1.5 Forja hoje
- Preço médio do metal pago nas corridas: 17,5 hoje (só o 1º dia), 16 a 19 com a fundição funcionando, 26 a 27 quando ela para. A espada leva 3 unidades: **48 a 58 de metal (cerca de 80 em falta) para uma revenda de 30: prejuízo de 18 a 28 por espada** (cerca de 50 em falta).
- Mesmo no Profissional o ganho de hoje é quase nada: a espada sai "bem feita" e vende por 60 (sobram 2 a 12; em falta, prejuízo); a armadura leve vende por 70 e leva 4 unidades, cerca de 70 de metal (conta, não medida).
- O aprendiz só fabrica a espada (as armaduras pedem Profissional ou Mestre, ou aula com um artesão: os artesãos existem, mas o jogo ainda não tem como pedir a aula).
- **Para o iniciante, hoje não há caminho viável de fabricação:** toda espada de aprendiz dá prejuízo e o ferreiro só se mantém vendendo o que coleta.
- Profissional na forja (nível 25) pede 228 espadas pela fórmula do jogo (170 delas entre o nível 20 e o 25).
- O jogador não funde minério: coletar o próprio insumo só ajuda vendendo-o para comprar metal.
- O mercado compra peças **sem limite de quantidade e ao mesmo preço** enquanto tiver moedas, e não existe operação para alguém comprar a peça dele (conferido no código da venda). Com os números de hoje isso **não** é o que esvazia os mercados: o ferreiro gasta em metal um pouco mais do que recebe por peças e coleta. Passa a pesar com a forja lucrativa (2.3).

### 1.6 O que o jogador vive em 40 dias (3 sementes)
| | Coletor hoje | Coletor com lenha | Ferreiro hoje | Ferreiro com lenha + fundição |
|---|---|---|---|---|
| horas andando | 0,8 | 13,6 a 14,1 | 0,7 | 11,0 a 12,2 |
| horas coletando, fabricando e negociando | 0,3 | 1,9 a 2,0 | 0,3 | 2,9 a 3,4 |
| horas esperando | 18,9 a 19,0 | 3,9 a 4,4 | 19,0 | 4,4 a 6,1 |
| coletas / peças | 48 a 49 / — | 318 a 330 / — | 32 / 8 | 319 a 358 / 97 a 122 |
| dinheiro no fim (começa com 100) | 291 a 292 | 2.204 a 2.827 | 38 | **6 a 49** |
| níveis no fim | coleta 11 | coleta 18 | coleta 9, forja 8 | coleta 18, forja 22 a 23 |

- Mesmo com o metal resolvido, **o ferreiro vive sem dinheiro**: tudo o que coleta (1.904 a 3.316) some no prejuízo das espadas (gasta 4.850 a 7.010 em metal e recebe 2.880 a 3.630). Termina 8 a 15 dos 40 dias sem o preço de um metal (zero pela primeira vez entre o 10º e o 20º dia) e, no dia em que chega à forja 20, tem 3 a 77 moedas.
- **Tempo ativo até a forja 20** com lenha + fundição (separado da espera, como pedido em 05/12), contado até o fim do dia em que se chega lá: 7,1 a 7,3 horas ativas (5,3 a 5,5 andando) e 2,4 a 2,7 esperando; são 58 espadas pela fórmula do jogo e 185 a 203 coletas.
- Nada se desbloqueia antes do Profissional: 20 horas sem receita, rendimento ou lugar novo.
- Tabela completa em `saida/experiencia.txt`; o que acontece a cada dezena em `saida/por_dezena.txt`.

## 2. Preliminar (menos de 3 sementes, ou precisa ser refeito depois da implementação)

### 2.1 De onde vem a espera do coletor (1 semente; a sonda só lê, e o resultado final é igual ao da matriz)
| Motivo da espera | Hoje (908 esperas) | Com a lenha (203 esperas) |
|---|---|---|
| nenhum mercado compra: estoque no teto | 100% | 68% (119 das 138 nos 10 primeiros dias) |
| nenhum mercado compra: sem dinheiro | 0% | 32% (60 das 65 nos dias 31 a 40) |
| recurso esgotado no ponto, mochila cheia, sem ferramenta, escolha do roteiro | 0% | 0% |

A habilidade não entra: nada se desbloqueia antes do Profissional.

### 2.2 Qual regra da fundição (1 semente, com a lenha)
- Só a (G): não muda nada (16 lotes, como sem regra).
- Só a (A): 93 lotes, forja 20 em 10,1 h, 92 espadas, a fundição termina com 267 moedas.
- As duas: 95 lotes, 9,2 h, 97 espadas, 545 moedas.
- Com uma ou duas, a queda depois do 30º dia aparece.

### 2.3 Forja com os números da P22 (2 sementes; com lenha + regras na fundição)
P22: Profissional no nível 20 e Mestre no 45 (hoje 25 e 60); metal por peça 2, 2 e 4 (hoje 3, 4 e 8).

| | Números de hoje (3 sementes) | Números da P22 (2 sementes) |
|---|---|---|
| Chega à forja 20 (hoje ainda aprendiz; na P22, Profissional) | 9,2 a 10,0 h (7,1 a 7,3 ativas até o fim do dia) | 3,3 a 3,5 h, sem espera |
| Moedas no fim desse dia | 3 a 77 | 28 a 257 |
| Peças em 40 dias | 97 a 122 espadas | 58 espadas e 62 a 81 armaduras leves |
| Recebeu pelas peças / gastou em metal | 2.880 a 3.630 / 4.850 a 7.010 | 6.080 a 7.410 / 5.215 a 6.848 |
| Dinheiro no fim | 6 a 49 | 2.660 a 3.384 |
| Último dia com metal produzido | 40 | 16 a 19 |
| Peças nos dias 21 a 40 | 32 a 56 | nenhuma |

- Quase resolve o prejuízo: o aprendiz passa a perder cerca de 3 moedas por espada (metal a 16,5, o preço medido nesse começo; a 18, o preço normal usado nas contas, seriam 6), coberto pela coleta, e o Profissional ganha com folga na armadura leve. **É o único caminho viável de fabricação medido.**
- Mas fica **mais rápida que a meta de 6 a 10 horas ativas** (o tempo de um humano será maior que o do roteiro) e apressa o esvaziamento: nos primeiros 10 dias a fundição produz o dobro (162 metais contra 81 a 84), o mercado dela chega a zero, o metal falta a partir do 15º dia e o ferreiro para de fabricar. No total ele tira dos mercados 2,6 a 3,3 mil moedas (com os números de hoje, deixa 51 a 94).

### 2.4 Outros
- Encomendas (3 sementes, hoje e com a reserva; modelos guardados ligados só numa cópia; mercador sem sair do caminho por elas): 19 a 23 entregas e 1.007 a 1.219 moedas de recompensa em 40 dias, mas o dinheiro final sobe só 30 a 105, porque a mercadoria entregue deixa de ser vendida no mercado. Complemento pequeno, não substitui consumo (`saida/encomendas.txt`). Os três modelos guardados pedem pão, farinha e grão: nenhum pede lenha, minério, metal ou peça forjada, e o jogo de hoje não posta nenhum.
- Choque de escassez: o pão vai a zero e não volta, com ou sem a reserva.
- Reserva sem jogador (90 dias, semente 1): sem ela o mercado fica abaixo de 100 moedas em 66% a 91% dos dias; com ela, nunca (menor saldo 293 a 600). Produção e serviços param no 2º mês nos dois casos.
- **Ajustes só de dados na fundição não bastaram** (1 semente cada): 2 lotes por hora, salário 1, rendimento 4 metais por lote, mercado comprando metal só até 1,2 vezes o alvo, sem manutenção. Sem procura por lenha ela para até o 11º dia; com procura por lenha e reserva, o último ajuste chega ao 22º dia e o metal falta 301 vezes. Por isso a proposta pede regra no código. As variantes sem "H" no nome rodaram com o roteiro anterior à correção da coleta; as corrigidas dão o mesmo.
- Todas as medições de "lenha" e "regras na fundição" são regras de bancada (código descartável). A versão oficial precisa ser medida de novo.

## 3. Problemas do jogo
1. **O dinheiro não volta aos mercados:** os postos pagam moradores que comem de graça mesmo tendo dinheiro. Depois do 30º dia os pagamentos param.
2. Ninguém consome o que se coleta: os mercados enchem e param de comprar.
3. A fundição quebra no 1º dia e o metal acaba.
4. A espada do aprendiz dá prejuízo; o Profissional exige 228 espadas (forja) ou 748 coletas de lenha (os pontos repõem no máximo 28 coletas por dia de jogo, somando lenha e minério).
5. Nada se desbloqueia entre o nível 0 e o Profissional.
6. Não dá para largar nem guardar mercadoria: quem coleta além do que se compra fica com a mochila cheia.
7. Quando há sempre o que fazer, andar toma de 55% a 73% do tempo (mercados distantes dos pontos).
8. A padaria para no 7º ou 8º dia nas 55 corridas da matriz, com ou sem jogador, e não volta.
9. Salvar logo depois de coletar, fabricar ou vender é recusado até virar o minuto de jogo (seção 6).
10. Os mercados compram peças sem limite e ninguém as compra deles (só pesa se a forja der lucro).

## 4. Problemas e limites do jogador roteirizado (não são do jogo)
- Corrigido antes das corridas finais: coletava o que ninguém comprava e travava a própria mochila.
- Conhece os preços dos três mercados, anda em linha reta a 4 m/s, nunca erra: o tempo de um humano será maior.
- O mercador só entrega encomenda quando já está levando o bem; não viaja atrás dela.
- Não pede aula a artesão (o jogo ainda não tem esse comando), não troca o kit, não guarda nada.
- Quando não há o que fazer, espera em blocos de 60 minutos de jogo (75 segundos reais) antes de olhar de novo.
- O aviso de "integridade" no fim de algumas corridas é do instante em que o roteiro mede (seção 6).

## 5. Hipóteses ainda não comprovadas
- Que a reserva sustente o ciclo depois do 40º dia (os mercados ainda caem).
- Que cobrar a refeição de quem pode pagar, junto com a lenha e a fundição, sustente a economia (com as regras antigas o dinheiro passou a parar nos locais: E1).
- Que alguém comprando ou gastando as peças torne a forja rentável sem esvaziar os mercados (não medido).
- Que o posto pago só nas horas de trabalho, junto com o resto, mantenha os mercados (sozinho, no E2, não mantém).
- Que 2 lenhas por morador por semana seja a quantidade certa (único valor medido).
- Que a fundição se sustente sem nenhum jogador comprando metal por muito tempo (só se viu que fica solvente e parada).
- Que os números da P22 produzam a experiência desejada com um humano jogando.
- Efeito além de 40 dias com jogador (90 sem jogador) de qualquer arranjo.
- Que o comércio dos primeiros dias não vire exploração quando houver mais mercados ou caravanas do jogador.

## 6. O aviso de integridade: o que é
- **O que é:** cada ação do jogador que gera um aviso interno (entregar coleta, concluir fabricação, vender peça) põe esse aviso numa fila que só é entregue no fim do minuto de jogo seguinte. O verificador do mundo acusa "1 evento pendente" se olhar entre os dois.
- **Demonstrado no código oficial** (sem nenhuma regra de bancada), num teste de um arquivo numa cópia: antes de entregar a coleta, nada pendente; logo depois, `EventBus: 1 eventos pendentes` com o evento `GoodsGathered`; o salvamento rápido é recusado; um minuto de jogo depois, fila vazia e salvamento aceito. O próprio projeto prevê isso (`settle()` no apoio de testes de venda).
- **Nas corridas que acusaram:** 9 das 55 corridas da matriz (todas com a procura por lenha ligada; uma delas é a repetição de outra). O roteiro mede logo depois do último comando. Todas as 8 configurações foram conferidas, com o resultado final (hash) igual ao original: sete repetidas com 1 minuto de jogo a mais (o aviso some) e a oitava instrumentada, em que o evento na fila era a entrega de uma coleta (`GoodsGathered`), o salvamento estaria recusado naquele instante e 1 minuto depois a fila estava vazia e o salvamento liberado.
- **Consequência real, pequena:** quem apertar salvar até cerca de 1 segundo depois de agir vê "falhou ao salvar". Com o relógio pausado o jogo não deixa coletar, vender nem entregar, então não fica preso. Se alguém agir e pausar nesse intervalo, salvar fica recusado até despausar. Fica como pedido ao Maestro (persistência), não é erro de economia.

## 7. Régua P29 (instrumento de diagnóstico; os limites são hipóteses)
Nenhum arranjo aprovado em definitivo: refeições grátis de 93% a 97% em todas as corridas. Tabela em `saida/regua_v2.txt`.
- O1 (integridade): as únicas reprovações são as corridas com o aviso da seção 6.
- O4 (recuperar do choque): reprova em todas as corridas com choque (o pão não volta).
- O5 (mercado consegue pagar o jogador): sem choque reprova só sem a reserva, quando o jogador tem o que vender; com choque, reprova também com ela em duas sementes (1.3).
- O7 (comerciantes): passa em todas. O8 (produção volta quando falta): reprova na maioria (pão), passa nas do mercador.

## 8. Unidades e concentração
Ver `CONFERENCIA_E1_E2.md`. Corrigidos no plano e no relatório do E2 os trechos que chamavam de "horas de posto" o que são horas de trabalhador (moedas).

## Como reproduzir
- **Bancada (nunca vai para o `main`):** `origin/exp-comida-nao-integrar` (`1fbd1803`) com `../e2-06-12/k1_bancada.patch`, mais o jogador roteirizado `medir_jogador.gd.txt` (renomear para `tests/manual/medir_jogador.gd`). Só `--headless`; uma corrida de cada vez, com a trava única do projeto (`LW_TRAVA`).
- `rodar_matriz.sh` (matriz principal), `rodar_e4.sh` (variantes de dados da fundição), `rodar_encomendas.sh`, `sonda_postos.sh`, `conferir_integridade.sh`.
- Testes curtos (`testes_curtos/`, cada um para uma decisão): `isolar_fundicao.sh` (regra A sozinha x G sozinha), `motivos_da_espera.sh` com `sonda_espera.py`, `forja_p22.sh` (números da P22), `qual_evento.sh` e `test_aviso_oficial.gd.txt` (o aviso no código oficial: renomear para `tests/integration/test_zz_aviso_eco.gd` numa cópia do `main`).
- As encomendas rodaram com a versão do roteiro anterior à correção da coleta; a diferença está só em `_best_node()`, que o mercador não chama.
- Análises: `analisar_e45.py`, `analisar_e4.py`, `resumo_fundicao.py`, `por_dezena.py`, `experiencia.py`, `regua_v2.py` (`--autoteste`), `concentracao.py`.
- Os CSV brutos não entram no repositório; as saídas das análises estão em `saida/`.
