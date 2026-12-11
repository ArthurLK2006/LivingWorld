# Economia híbrida simplificada: análise do redirecionamento (11/12/2026)

**PROPOSTA para alinhar com o Maestro. Nada muda no jogo com este documento.** Responde ao redirecionamento de Arthur de 11/12. Usa as medições já feitas ([PR candidato #368](https://github.com/ArthurLK2006/LivingWorld/pull/368), com `PACOTE_INTEGRADO_11-12.md`) e leitura pontual do código; nada novo foi simulado.

## Em resumo

- **Dá para fazer pequeno.** O livro-caixa já cria e destrói dinheiro com motivo, salva os contadores e confere que as contas fecham; o estoque já cria bens com motivo. Falta uma etapa no fim do dia, uma tabela de dados e dois motivos novos. Os NPCs não mudam.
- **Cuidado 1:** o mercado paga pela peça sempre o mesmo (metade do valor). Com o orçamento renovando, forjar vira renda sem fim: o jogador esvazia o caixa a cada renovação. A prova já precisa fazer o preço da peça cair com as vendas.
- **Cuidado 2:** o estoque de metal decide o lucro. A espada nova (#365) de qualidade comum só dá lucro com pelo menos 8 metais à venda em A (alvo 10): o metal precisa ser reposto até o alvo ou perto dele.

## 1. O que preservar

Livro-caixa (transferir, criar, destruir), estoques e inventários, preço por estoque com 10% de diferença entre compra e venda e teto de compra, recompra de equipamento, fabricação e proficiência, contratos, preços de instrutor nos dados, produção e rotinas dos NPCs, os comerciantes que carregam bens entre povoados, save e medidores.

A proficiência já faz o ofício render mais: a espada nova é paga a 50 para o aprendiz, 100 para o profissional e 125 para o mestre, com o mesmo metal.

## 2. O que simplificar

| Dependência de hoje | Simplificação |
|---|---|
| O mercado só paga o jogador enquanto tiver caixa (medido com a espada nova: A seca no dia 4 ou 5, C perto do 20, B perto do 35) | Orçamento renovável |
| A oferta depende de locais que param (a padaria fica sem caixa perto do dia 10; a ferramentaria para nos primeiros dias) | Piso de estoque |
| Guardas e estalajadeiros recebem do mesmo caixa (DEC-164) | A renovação cobre; quem paga não muda |
| O dinheiro parado com os moradores trava o resto | Deixa de importar; o código fica |

## 3. A menor alteração

Uma etapa no fim do dia, **antes** de o mercado recalcular os preços (depois, o bem reposto sairia mais barato que o normal):
1. A cada N dias, se o caixa do mercado estiver abaixo do teto, completar até o teto. Nunca somar acima dele.
2. Nos bens listados, se o estoque estiver abaixo do piso, completar até o piso.

Dados novos: teto, período e pisos por povoado. Sem a tabela, o jogo precisa ficar idêntico (a prova confere pelo estado final). Usa o mercado que cada povoado já tem. Comerciantes especialistas (ferreiro, alquimista) ficam para depois, cada um com conta própria: hoje há um caixa por povoado.

## 4. No livro-caixa

| Movimento | Como | Motivo |
|---|---|---|
| Troca entre donos | `transfer` (existe) | `trade`, `salary`, `item_sale` |
| Receita comercial de fora (emissão) | `mint` no mercado | novo: `external_trade` |
| Reposição de bens | criação no estoque | novo: `external_supply` |
| Retirada de circulação (opcional: caixa acima do dobro do teto) | `burn` | novo: `external_expense` |
| Aula do instrutor | `transfer` do jogador à oficina | novo: `instruction` (P26) |

Integridade: **saldos = criado − destruído** (o dinheiro inicial conta como criado). O save já confere isso. As contas continuam em inteiros e na mesma ordem, então o determinismo se mantém.

## 5. Preços e escassez

Ficam como estão: o preço sobe quando o estoque cai (até 3 vezes) e desce quando sobra (até a metade), um pouco por dia. A reposição só garante um mínimo: entre uma e outra o preço sobe com o consumo, os bens sem piso continuam faltando como hoje, e o que os NPCs produzem acima do piso barateia. O piso é por bem e por povoado; guerra e eventos mudariam alvo e piso, depois.

## 6. Contra dinheiro sem fim e arbitragem

- **Mais dinheiro não encarece nada aqui:** o preço depende só do estoque. O risco é o jogador enriquecer rápido demais.
- **Teto e período:** o que um mercado paga por ciclo tem limite.
- **Preço da peça que cai** a cada compra recente daquela peça e se recupera com os dias. É a única regra de comércio nova.
- **Diferença entre compra e venda** (já existe): comprar e revender no mesmo mercado perde.
- **Reposição só até o piso e uma vez por período:** quem compra tudo encontra preço alto até a próxima. Equipamento não é reposto; quando houver loja de equipamento, ela vende pelo valor cheio e recompra pela metade.
- **Dois testes de abuso:** um robô que só compra o que foi reposto e revende em outro povoado, outro que só forja e vende. A renda por dia de cada um precisa ficar abaixo de um limite a escolher.

## 7. Decisões a rever

| Registro | Muda? |
|---|---|
| DEC-046 (economia funcional) | **Sim, esclarecer:** a reposição de fora convive com a produção real, que continua mexendo em estoque e preço. A decisão pede para evitar economia cosmética |
| DEC-047 (inteiros e livro-razão) | **Não:** já pede conservação verificável com fontes e sumidouros explícitos |
| DEC-133 (dinheiro inicial) | Não; a renovação entra como decisão nova |
| DEC-149 (conta do mercado) | **Sim:** hoje é "dinheiro inicial e receita das vendas", sem sumidouro na Fase 3 |
| DEC-164 (folha dos postos) | Não |
| P29 (régua) | **Sim:** sai a moeda fixa; caixa mínimo, circulação e dinheiro parado perdem o sentido; entram indicadores do jogador e os testes de abuso |
| Contrato do módulo `economy` | **Sim:** motivos novos, o dinheiro deixa de só circular, preço da peça (18.12) |
| Proibição de 10/12 de repor caixa | Substituída por esta direção |

## 8. Impacto no roadmap

- Saem da prioridade: fechar o circuito do dinheiro (P23), a prova final da P29 e a correção da manutenção de locais parados.
- Entra: a prova pequena. Sugiro antes do instrutor (P26), porque ela define quanto o jogador ganha.
- Impostos e tesouro (Fase 4) deixam de ser condição para o dinheiro funcionar.
- Ferramentas seguem adiadas (07/12), mas entraram nas prioridades de progressão: falta decidir quando.
- Arquivos protegidos, fila e pendências: com o Maestro.

## 9. Implementação mínima para o primeiro ciclo

1. **Prova no mercado de A** (onde fica a oficina), desligada por padrão: orçamento renovável e piso do metal, com testes de compra, venda, renovação, estoque e forja. Ponto de partida, a calibrar: teto de 3.000 (o inicial de hoje), a cada 2 dias, metal reposto até o alvo (10). Com o preço já assentado, cada reposição rende na forja cerca de 20 moedas ao aprendiz e 165 ao profissional (repondo só até 8: 5 e 100). Ou seja: a coleta sustenta o começo, e a forja passa a render de verdade no patamar Profissional.
2. Na mesma prova, o preço da peça que cai com as vendas.
3. As candidatas, avaliadas dentro da prova:
   - **Espada (#365): provavelmente necessária.** Com a antiga, o aprendiz recebe 30 e gasta mais de 50 de metal, e mais dinheiro no mercado não muda isso. Com a nova, ganha cerca de 15 por peça com o metal no alvo.
   - **Regra da mina e dos cortadores: guardar e comparar com e sem ela.** No modelo atual reduz o prejuízo do ferreiro, mas gasta mais ferramentas.
4. Depois: os três mercados, o instrutor e uma **loja que venda equipamento** (hoje o mercado só recompra, e falta ao jogador em que gastar).

## 10. O que deixar preparado, sem implementar

- Escrever a renovação como **procura e oferta de fora, por povoado**: a loja do jogador usa a mesma conta, com preço, qualidade e reputação.
- Cada local de produção **já tem dono, conta e estoque:** a propriedade do jogador é um local dele, contratar é atribuir trabalhador e a produção por hora já automatiza.
- Motivos separados para receita e despesa de negócio.

## Decisões de Arthur, depois do alinhamento

A prova pequena Arthur já pediu: começa depois do alinhamento. Ficam:
1. Aprovar o modelo (orçamento renovável com emissão registrada, piso de estoque e preço da peça que cai), com o registro nas decisões pelo Maestro.
2. Quando entram as ferramentas e a loja de equipamento.
