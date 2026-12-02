# Evidências por tarefa, sem aceite (02/12/2026)

> **Este arquivo NÃO declara nenhum aceite.** Arthur determinou em 02/12/2026 que não se registre aceite formal que dependa de validação visual ou manual ainda não realizada. Aqui só se organiza **o que existe de evidência automática** e **o que ainda falta** (teste manual, validação visual ou o aceite escrito dele) para cada tarefa com aceite pendente (P5). Os roteiros manuais estão em `TESTES_MANUAIS.md`.

| Tarefa | Evidência automática que existe | O que falta (validação manual, visual ou o aceite) |
|---|---|---|
| **LW-100** fluxo agregado entre mercados (`TradeFlow`) | PRs #190 a #196, #202 e #203; 75 testes; a chave do fluxo segue desligada no jogo | o aceite formal (P5); não há teste manual listado |
| **LW-147** habilidades por uso | PRs #204, #206 e #211; 39 mais 9 testes | o aceite formal (P5); não há teste manual listado |
| **LW-148** itens, inventário e fabricação | PRs #205, #209, #210, #211 e #242, e os da fabricação e da venda (#231 a #254); receita do ferreiro produz a espada em teste do `main`; o ciclo inteiro tem teste integrado (`test_craft_cycle_bridge`, `test_sale_cycle`) | os roteiros 3 e 4 (oficina e venda) **sem janela** até hoje; a tela de inventário não existe (LW-148b); o aceite formal |
| **LW-149** origens e kit inicial | PRs #218 (dados) e #219 (nascimento); regravação de hash autorizada | o aceite formal; não está em nenhum pacote de aceite e não há roteiro manual |
| **LW-160** coleta | testes automáticos da LW-160 e o `test_sale_cycle` (coleta no ciclo) | o roteiro 1 (coleta jogável) **NÃO DADO** |
| **LW-176** F5 e F9 | o F9 provado por testes sem janela (mesmo personagem, posição, saldo, mochila, proficiência e coleta em andamento) e a trava de salvar | o roteiro 2 (a prova na tela, com o jogador) **NÃO DADO** |

**Resultado funcional e aceite visual dos testes manuais de Arthur:** todos **PENDENTES / NÃO DADOS** (`TESTES_MANUAIS.md`, tabela de registro).

**Frases dos documentos de acompanhamento que foram corrigidas hoje** para não afirmar mais do que existe: o grupo "Concluída e verificada" do `PACOTE_ACEITE_3.md` passou a "Integrada e verificada (aguarda o seu aceite)", e o cenário "teto" da proposta de atualização do `ROADMAP_STATUS` passou a hipotético, com a ressalva de que a LW-149 não está em pacote de aceite. O `ROADMAP_STATUS.md` (arquivo protegido) segue com a data de 14/11/2026 e **não foi alterado**.
