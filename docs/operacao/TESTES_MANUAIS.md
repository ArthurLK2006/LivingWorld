# Testes manuais de Arthur: registro e roteiros

> **Teste funcional não é aceite visual.** Este arquivo guarda os roteiros dos testes que só Arthur faz (no Godot, com janela) e o registro do que ele respondeu. O **aceite visual** (o jogo está claro e bonito o bastante?) só vale quando Arthur o dá por escrito; nada aqui o presume, e testes automáticos do Maestro (sempre sem janela) nunca o substituem. O Maestro **não abre a janela do Godot** sem autorização expressa de Arthur para aquela execução.

## Registro

| Data | O que foi testado | Quem testa | Resultado funcional | Aceite visual |
|---|---|---|---|---|
| 01/12/2026 | Coleta jogável (LW-160a a 160f), roteiro 1 abaixo | Arthur | **PENDENTE**: Arthur não pôde testar em 01/12/2026 e deixou o desenvolvimento seguir sem ele | **NÃO DADO** |
| 01/12/2026 | F5 e F9, salvar e carregar rápidos com o jogador (LW-176a e LW-176b), roteiro 2 abaixo | Arthur | **PENDENTE**: o Maestro provou o F9 por testes automáticos (mesmo personagem, posição, saldo, mochila, proficiência e coleta em andamento), **sem janela**; falta a prova na tela | **NÃO DADO** |
| 01/12/2026 | Oficina jogável: fabricar uma espada (LW-148 T6), roteiro 3 abaixo | Arthur | **PENDENTE**: nada foi visto em janela; há só testes automáticos sem janela | **NÃO DADO** |
| 01/12/2026 | Venda de equipamento na tela de mercado (LW-148c C5-T5), roteiro 4 abaixo | Arthur | **PENDENTE**: nada foi visto em janela; há só testes automáticos sem janela | **NÃO DADO** |
| 02/12/2026 | Mochila e equipamento: equipar, trocar e guardar (LW-148b), roteiro 5 abaixo | Arthur | **PENDENTE**: nada foi visto em janela; há só testes automáticos sem janela | **NÃO DADO** |
| 04/12/2026 | Ciclo completo com a mochila: coletar, fabricar, equipar, vender, salvar e carregar, roteiro 6 abaixo | Arthur | **PENDENTE**: o mesmo ciclo passa em teste automático na cena real, sem janela | **NÃO DADO** |

## A cópia jogável

- Fica na pasta `.worktrees/jogar-coleta` do repositório, no ramo `jogar-coleta`, **sempre igual ao `main`** e já importada, para Arthur rodar sem mexer no checkout dele. O comando: `"/Applications/Godot 2.app/Contents/MacOS/Godot" --path <pasta do repositório>/.worktrees/jogar-coleta`.
- **O Maestro a mantém atualizada:** depois de cada integração que muda o jogo, ele atualiza o ramo (`git merge --ff-only origin/main`) e roda a importação. Arthur não precisa fazer nada.
- O jogo **ainda não tem tela de salvar e carregar** (LW-176). O salvar e o carregar rápidos de desenvolvimento (**F5 salva, F9 carrega**, só em desenvolvimento, num slot de teste separado dos salvamentos normais) foram autorizados em 01/12/2026 (P11): a LW-176a trouxe as teclas e a LW-176b faz o F9 devolver também o jogador (posição, mochila, proficiência e coleta em andamento). O roteiro é o 2, abaixo.

- **Estado em 02/12/2026:** a cópia está no `main` `4114c82`, com o primeiro ciclo inteiro (coletar, comprar metal, fabricar, vender) e importada. Nada foi visto em janela: **tudo abaixo segue PENDENTE de Arthur e o aceite visual NÃO FOI DADO**.

## O ciclo inteiro, de ponta a ponta (a ordem que recomendo)

**Números atualizados em 10/12/2026:** a espada passou a gastar **2 de metal** (eram 3) e a vender por **50** (eram 30). Os roteiros abaixo já usam os novos números.

Para conferir o primeiro ciclo jogável de uma vez, na cópia jogável, **nesta ordem**: (1) **roteiro 1** (coletar: você precisa comprar a ferramenta no mercado, 28 moedas); (2) comprar 2 de metal no mercado (a tela de mercado, aba "Mercado"); (3) **roteiro 3** (fabricar uma espada na oficina); (4) **roteiro 4** (vender a espada na aba "Vender equipamento": o dinheiro deve subir só o que a lista mostrou, uma vez); (5) **roteiro 2** (F5 antes da venda e F9 depois: a peça e o dinheiro voltam, e continua UM só personagem). O que olhar no conjunto: o **dinheiro** (começa em 100; no fim do ciclo da espada Comum ele deve estar em cerca de 87 se você comprou a ferramenta, o metal e vendeu a espada: 100 - 28 - 35 + 50), a **mochila** (a espada nova aparece e some na venda; a ferramenta e a madeira ficam), a **proficiência de forja** (sobe 1 uso por espada) e o **F9** (nada se duplica nem se perde). Os números exatos variam um pouco com o preço do metal do dia; o que não pode acontecer é dinheiro ou peça aparecer ou sumir sem explicação. Depois do ciclo, o **roteiro 5** confere a mochila: equipar a espada, trocar, guardar e tentar vendê-la equipada. O **roteiro 6** faz o ciclo inteiro de uma vez, já com a mochila.

**O que o Maestro já provou sem janela** (testes automáticos no `main`): o ciclo inteiro pela ponte com a conta do dinheiro à mão (`test_sale_cycle`), a conservação do dinheiro e dos bens e a mesma semente dando o mesmo resultado em 3 dias (`test_sale_soak`), a fabricação e as interrupções com F5 e F9 (`test_craft_*`), a venda com F5 e F9 e a falha de integridade travando o salvar (`test_item_sale_interruption`, `test_save_guard`), e a tela da venda (`test_sale_*`). **Não provam** como a tela parece, onde o mouse cai, se o texto cabe nas colunas nem se o Tab anda na ordem que você espera.

## Roteiro 1: coleta (madeira e minério)

**Teclas:** W A S D andam, Shift corre, **E interage**, P pausa, 1 e 2 mudam a velocidade.

1. **Abrir a cópia.** Você nasce em (100, 512) olhando para o leste. Há marcadores ciano em x=120 e x=220 (teste de alcance).
2. **Comprar a ferramenta.** Vá à praça do povoado A (o mercado fica em (313, 556)), aperte **E** perto dele e compre a ferramenta (valor base 26; você começa com 100 moedas).
3. **Ir ao bosque.** Ele fica a 88 m a oeste e 19 m ao sul da praça, em (225, 575); o marcador é verde-musgo.
4. **Chegar a até 3 m.** Aparece o aviso **"[E] Coletar"**.
5. **Apertar E.** Aparece a barra **"Coletando Madeira... N%"**. A coleta de madeira dura 5 minutos de jogo, cerca de 6 s a 1× (3 s com a tecla 2).
6. **Receber.** Cada madeira entra sozinha na mochila assim que é coletada; a última, no fim (a linha "Mochila" mostra os itens e o peso, por exemplo "Peso: 27 de 60": o total soma os bens e as peças do kit, 10). O rendimento é **3** madeiras como Aprendiz, **4** como Profissional e **6** como Mestre.
7. **Conferir a proficiência.** A linha **"Coleta: Aprendiz, nível N, pontos: P"** sobe a cada coleta. (Chegar a Profissional pede cerca de 650 coletas: de barra são perto de 1,3 h a 1×, mas os pontos se renovam devagar e a conta fica em pelo menos umas 11 h reais. É o que o playtest deve dizer se está lento.)
8. **Cancelar.** Aperte **E**, e no meio da barra ande mais de 3 m (segure S por cerca de 1 s): a barra some e aparece **"Você se afastou: a coleta foi cancelada."**; o que já tinha entrado fica na mochila e o resto não entra.
9. **Encher a mochila.** Repita até encher (com o kit e a ferramenta, a **3ª coleta** quase enche e a **4ª já não começa**): aparece **"Você não consegue carregar mais nada."**. Se só parte da coleta couber, entra essa parte e o resto fica no bosque.
10. **Minério.** A jazida fica a leste, em (760, 625) (marcador cinza-azulado); funciona igual, dura 7 minutos e rende **2**, **3** e **4** por patamar.
11. **NPC perto do bosque.** Com um NPC ao alcance, o **E conversa com ele** e não coleta.

**O que anotar (resposta curta basta):** funcionou do começo ao fim? Algo estranho no **jogo** (regra, número, tempo) ou na **tela** (visual)? A barra e o tempo estão confortáveis? O rendimento está bom? O Maestro registra a resposta na tabela acima como **resultado funcional**, e **só marca o aceite visual quando você o der**.

## Roteiro 2: F5 e F9 (salvar e carregar rápidos, só em desenvolvimento)

**Antes:** a cópia jogável precisa estar na versão com a LW-176b (o Maestro avisa). O slot é o **de teste** (`user://dev_saves`), separado de qualquer salvamento normal; o F5 seguinte guarda o anterior como backup (até 3). O F9 carrega **só o arquivo principal** e **recarrega a cena**: a tela pisca e o jogo volta pronto.

1. **F9 sem save (só se nunca usou o F5).** Aperte F9 logo ao abrir: aparece **"Não foi possível carregar o slot de teste: ..."** e o jogo **continua como estava**.
2. **Preparar e F5.** Vá ao bosque (225, 575), colete madeira, confira a **mochila e o peso** e a linha **"Coleta: Aprendiz, nível N, pontos: P"** e anote onde você está (o marcador verde do bosque serve de referência). Aperte **F5**: aparece **"Jogo salvo no slot de teste."**.
3. **Mudar tudo.** Ande uns 30 m para longe, colete mais uma vez (a mochila e os pontos mudam) e comece **outra coleta** sem esperar a barra acabar.
4. **F9.** Aparece **"Jogo carregado do slot de teste."**. Confira que você **volta ao lugar do F5**, que a **mochila e o peso** e o **nível e os pontos da coleta** são os do F5 e que a **barra da coleta** é a do F5 (se havia uma em andamento). Se abrir o painel do mercado (**E** perto dele), a linha **"Dinheiro: N"** também é a do F5.
5. **F9 de novo, três vezes seguidas.** O resultado é **sempre o mesmo**: nenhum personagem em dobro e o dinheiro **não sobe** (sem 100 moedas a mais por F9).
6. **F5 duas vezes seguidas.** Não dá erro (o primeiro salvamento vira backup); o F9 depois devolve o do segundo F5.

**Não volta (limite conhecido, não é falha):** o **giro do corpo e a câmera** (o save não guarda). **O que anotar:** o F9 devolveu **tudo** o que está no passo 4? Houve piscada estranha, erro na tela ou personagem em dobro? Funcionou do começo ao fim?

## Roteiro 3: fabricar uma espada (oficina)

**Antes:** a cópia jogável precisa estar na versão com a LW-148 T6 (o Maestro avisa). Faça numa partida nova (100 moedas; na mochila de equipamentos, a Espada e a Armadura leve do kit). **Teclas:** W A S D andam, Shift corre, **E interage** (e fecha o painel; **Esc** também), P pausa, 1 e 2 mudam a velocidade, **F5 salva e F9 carrega** (só em desenvolvimento).

1. **Abrir a cópia** (o comando está em "A cópia jogável").
2. **Comprar metal.** Vá à praça do povoado A (mercado em (313, 556)), aperte **E** perto dele, escolha **Metal**, quantidade **2**, **Comprar**. No começo do jogo custa **35 moedas** (sobram 65; o preço muda com o tempo). A espada gasta 2 de metal. Feche com **E**.
3. **Ir à oficina.** É o marcador **violeta**, a cerca de 11 m do mercado, em (306, 564). A até 3 m aparece **"[E] Oficina"**.
4. **Abrir o painel (E) e ler.** O boneco e a câmera ficam parados. Confira: **"Forja: Aprendiz, nível 0, pontos: 0"**; **Espada** com "Metal 2 (você tem 2) · 20 min · Qualidade: Comum (30)" e o botão **Fabricar** ativo; **Armadura leve** e **Armadura pesada** com o botão apagado e o porquê ("Travada: patamar Profissional" e "Travada: patamar Mestre"; o instrutor e o preço dele não aparecem, porque ainda não há tela para pagar o instrutor); e **"Na mochila: Espada (Comum) · Armadura leve (Comum)"** (as peças iniciais).
5. **Começar e se afastar (cancelar).** Aperte **Fabricar** na Espada: o painel fecha, aparece **"Você começa a fabricar."** e, no alto da tela, a barra **"Fabricando Espada… N%"** com **"Faltam N min"**. Antes do fim, ande para longe, mais de 3 m (cerca de 1 s segurando **S**): a barra some e aparece **"Você se afastou: a fabricação foi cancelada."** Volte e abra o painel: o metal continua **3** e não há espada nova.
6. **F5 e F9 no meio.** Aperte **Fabricar** de novo. No meio da barra (por exemplo 40%) aperte **F5** ("Jogo salvo no slot de teste."), deixe a barra andar mais um pouco e aperte **F9** ("Jogo carregado do slot de teste."): a tela pisca e a **barra volta como estava no F5**, sem aviso de cancelamento. O giro da câmera não volta (limite conhecido).
7. **Concluir.** A fabricação inteira leva cerca de **25 s** a 1× (a metade com a tecla 2). No fim, perto da oficina, o aviso vira **"[E] Concluir"**; aperte **E**: **"Você fabricou: Espada (Comum)."** (no último minuto o tempo diz "Falta 1 min").
8. **Conferir.** Abra o painel: "Na mochila" termina com a **segunda Espada (Comum)**, "você tem **0**" de metal e os **pontos de Forja subiram** (acima de 0).
9. **Sem metal.** Ainda no painel, aperte **Fabricar**: aparece **"Você não tem material suficiente."** e nada começa.

**O que anotar (resposta curta basta):** funcionou do começo ao fim? Algo estranho no **jogo** (regra, preço, tempo) ou na **tela** (texto cortado, painel ou barra fora do lugar, a barra no alto brigando com o quadro da coleta à direita, o marcador violeta fácil de achar)? O Maestro registra a resposta na tabela acima como **resultado funcional**, e **só marca o aceite visual quando você o der**.

**O que este roteiro NÃO prova:** o aceite visual (é só seu); fabricar as armaduras (travadas: exigem patamar ou instrutor); qualidade acima de Comum; a recusa por mochila cheia, a falha da forja e a falha de integridade (só em testes automáticos); equipar, usar ou vender a espada (a venda tem o roteiro 4 e o equipar, o roteiro 5); o salvamento normal (só o slot de teste do F5 e F9); se preço, tempo e renda são divertidos ou sustentáveis a longo prazo.

## Roteiro 4: vender equipamento (aba "Vender equipamento" do mercado)

**Antes:** a cópia jogável precisa estar na versão com a LW-148c C5-T5 (o Maestro avisa). Faça numa partida nova (100 moedas; na mochila de equipamentos, a Espada e a Armadura leve do kit, **fora de uso**). O mercado compra a peça pela **metade do valor** e **a venda não se desfaz**: o mercado não guarda a peça e você não a recompra. **Teclas:** W A S D andam, Shift corre, **E interage** (e fecha o painel; **Esc** também), P pausa, **F5 salva e F9 carrega** (só em desenvolvimento). A terceira aba se alcança com o mouse ou com **Tab e Shift+Tab**.

1. **Abrir a cópia** (o comando está em "A cópia jogável"), ir à praça do povoado A (mercado em (313, 556)) e apertar **E** perto dele. Confira que o cabeçalho tem **três abas**: "Mercado", "Contratos" e **"Vender equipamento"**.
2. **Ler a lista.** Aperte a aba **Vender equipamento** (ou, pelo teclado, **Shift+Tab** a partir da tabela e **Enter**). Confira: **"Dinheiro: N"** e **"Dinheiro do mercado: N"** no alto; as colunas **Peça, Nível, Valor, O mercado paga e Situação**; a **Espada** com nível "Comum (...)", valor **60** e o mercado pagando **30**; a **Armadura leve** com valor **70** e o mercado pagando **35**; a coluna Situação **vazia** nas duas e o botão **Vender** ativo na linha escolhida.
3. **Voltar não vende.** Escolha a **Espada** e aperte **Vender**: abre o painel **"Vender Espada (Comum) por 50 moedas? A venda não se desfaz."** com **Vender** e **Voltar** (o foco começa em **Voltar**). Aperte **Voltar** (ou **Esc**, ou **E**): o painel fecha, a tela **continua aberta** e **nada muda** (o dinheiro e a lista são os mesmos).
4. **F5 antes de vender.** Com a tela aberta, aperte **F5** ("Jogo salvo no slot de teste.") e anote o **seu dinheiro** e as peças da lista. O **"Dinheiro do mercado"** muda sozinho com o relógio andando (os NPCs negociam nele): **não o compare em nenhum passo**; só o seu dinheiro e a peça valem.
5. **Vender, com clique duplo.** Escolha a **Espada**, aperte **Vender** e, no painel, dê **dois cliques rápidos e seguidos no botão Vender do painel** (o clique duplo é de propósito). Tem de aparecer **uma única venda**: **"Você vendeu Espada (Comum) por 50 moedas."** uma vez só, o **seu dinheiro sobe 50** (nunca 100), a **Espada some da lista** e a **Armadura leve continua nela**. O segundo clique cai na tela de trás: no máximo escolhe outra linha ou abre a pergunta de novo (se abrir, aperte **Voltar**). O "Dinheiro do mercado" também muda, mas **não confira esse número**.
6. **Não se desfaz.** Confira que a Espada **não aparece** em nenhuma lista do mercado (ele não a guarda) e que não há como comprá-la de volta.
7. **F9 depois.** Aperte **F9** ("Jogo carregado do slot de teste."): a tela pisca; abra o mercado (**E**) e a aba **Vender equipamento**. Confira só **duas coisas**: a **Espada voltou à lista** e o **seu dinheiro** é o do passo 4 (o F9 devolve a peça **e** o seu dinheiro). **Não compare o "Dinheiro do mercado"**: ele muda sozinho com o relógio.
8. **Pausa.** Com a aba aberta, aperte **P**: o botão **Vender** fica **apagado**. Se o painel de confirmação estava aberto, ele **fecha sozinho** e nada é vendido. Aperte **P** de novo para voltar.
9. **Peça equipada.** Agora dá para equipar pela mochila (tecla **I**; **roteiro 5**). Com a Espada **equipada**, a linha dela mostra a situação **"Peça equipada: só dá para vender o que não está em uso."** e o botão Vender dela tem de estar **apagado**: o passo 9 do roteiro 5 faz esta conferência inteira.

**O que anotar (resposta curta basta):** funcionou do começo ao fim? O clique duplo vendeu **uma só vez**? O F9 devolveu **a peça e o seu dinheiro**? Algo estranho no **jogo** (valor, preço, o seu dinheiro) ou na **tela** (texto cortado, colunas apertadas, botão ou painel fora do lugar, a terceira aba difícil de achar)? O Maestro registra a resposta na tabela acima como **resultado funcional**, e **só marca o aceite visual quando você o der**.

**O que este roteiro NÃO prova:** o aceite visual (é só seu); a falha de integridade e a venda que falha e se desfaz (só em testes automáticos; o aviso da integridade começa com "O jogo encontrou um erro interno" e manda reabrir o jogo e carregar o último salvamento); o **mercado sem fundos** ("O mercado está sem dinheiro para pagar essa peça."): o mercado começa com 3000 moedas e não dá para esvaziá-lo no jogo de hoje, então só os testes automáticos cobrem; a recusa por estar longe (a tela fica parada junto do mercado); o salvamento normal (só o slot de teste do F5 e F9); o ciclo inteiro (coletar, fabricar e vender), que é o teste da C5-T6; se o valor e o preço da venda são divertidos ou sustentáveis.

## Roteiro 5: mochila e equipamento (tecla I)

**Antes:** a cópia jogável precisa estar na versão com a LW-148b (o Maestro avisa). Faça numa partida nova (100 moedas; na mochila, a Espada e a Armadura leve do kit, **fora de uso**). **Teclas:** W A S D andam, Shift corre, **I abre e fecha a mochila** (**Esc** também fecha), E interage, P pausa, **F5 salva e F9 carrega** (só em desenvolvimento). O painel **não pausa o tempo**; com ele aberto o boneco e a câmera ficam parados.

1. **Abrir (I).** Aperte **I** longe de qualquer outro painel. Confira: o título **"Mochila e equipamento"**; dois cartões, **"Arma"** e **"Armadura"**, os dois com **"vazio"**; a lista **"Mochila"** com **"Espada · Comum (30) · durabilidade 100/100 · peso 4"** e **"Armadura leve · Comum (30) · durabilidade 80/80 · peso 6"**, cada uma com o botão **Equipar**; a linha de peso (o kit pesa 10: **"Peso: 10 / 60"**); e os bens (**"Nenhum bem."** se você não coletou nada).
2. **Equipar.** Aperte **Equipar** na **Espada**: o cartão **"Arma"** passa a mostrar a Espada, a linha do resultado diz **"Você equipou Espada."**, a Espada **sai da lista da mochila** e o **peso não muda** (equipar não mexe no peso). Faça o mesmo com a **Armadura leve** no cartão **"Armadura"**.
3. **Guardar.** Aperte **Guardar** no cartão **"Arma"**: **"Você guardou Espada na mochila."**, o cartão volta a **"vazio"** e a Espada **volta à lista**. Equipe de novo.
4. **Trocar (precisa de uma segunda peça do mesmo tipo).** Faça antes o **roteiro 3**, **no mesmo jogo, sem fechar**, para ter uma **segunda Espada**. Com a primeira equipada, aperte **Equipar** na segunda: **"Você equipou Espada; Espada voltou à mochila."**; o cartão mostra a nova e a **primeira volta à lista**, **nada some nem se duplica** e o peso total não muda. As duas Espadas mostram a mesma linha (mesma qualidade e durabilidade): a troca se vê pela **mensagem** e pela **contagem** (uma no cartão, uma na lista).
5. **Fechar.** **I**, **Esc** e o botão **Fechar** fecham o painel; aberto, o **E** no mundo não faz nada e o relógio **continua andando** (confira a hora no HUD).
6. **Um painel de cada vez.** Perto do mercado, aperte **E** e, com o mercado aberto, **I**: a mochila **não abre**. Feche o mercado e aperte **I**: abre. Com a mochila aberta, **E** perto do mercado ou da oficina **não abre** nada.
7. **F5 e F9.** Com a **Espada equipada**, aperte **F5**; **guarde** a Espada; aperte **F9**: a tela pisca e, ao abrir a mochila (**I**), a **Espada está equipada de novo**; continua **um só personagem**, sem peça em dobro e com o mesmo peso.
8. **Pausa.** Com o painel aberto, aperte **P**: **Equipar** e **Guardar** ficam **apagados** com o aviso **"O jogo está pausado: equipar volta quando ele continuar."**; aperte **P** de novo e voltam.
9. **Vender a peça equipada.** Com uma Espada **equipada**, abra o mercado (**E** perto dele), aba **Vender equipamento**, e **clique na linha cuja Situação diz "Peça equipada: só dá para vender o que não está em uso."** (se houver duas Espadas, a outra continua vendável): o botão **Vender** fica **apagado**. Feche, **guarde** a Espada (**I**, **Guardar**), volte à aba e **clique numa linha de Espada**: a Situação fica **vazia** e o **Vender** fica **aceso** (a Espada Comum rende **30**). Não precisa confirmar a venda.

**O que anotar (resposta curta basta):** funcionou do começo ao fim? A **troca** devolveu a peça de antes, sem duplicar nem perder? Algo estranho no **jogo** (peso, peça, o que o painel diz) ou na **tela** (texto cortado, cartões ou botões fora do lugar, a lista difícil de ler, a tecla **I** fácil de achar)? O Maestro registra a resposta na tabela acima como **resultado funcional**, e **só marca o aceite visual quando você o der**.

**O que este roteiro NÃO prova:** o aceite visual (é só seu); a **peça quebrada** (hoje nada gasta a durabilidade no jogo; só os testes automáticos cobrem a recusa); atributos de combate, soltar no chão, arrastar e soltar, baú e HUD de combate (ficam de fora do v0.1 do inventário); o salvamento normal (só o slot de teste do F5 e F9); se o layout é bonito ou confortável.

## Roteiro 6: o ciclo completo com a mochila

**Antes:** a cópia jogável atualizada (o Maestro avisa) e uma **partida nova**; faça tudo **sem fechar o jogo**. **Teclas:** W A S D andam, Shift corre, **E interage**, **I abre a mochila**, Esc fecha, P pausa, F5 salva e F9 carrega. Os preços mudam um pouco com o tempo de jogo: os números abaixo são os do começo.

1. **Mochila (I):** a Espada e a Armadura leve do kit e **"Peso: 10 / 60"**. Feche.
2. **Mercado** (praça do povoado A, perto de (313, 556), tecla E): compre **1 Ferramenta** (cerca de 28): dinheiro **72**, peso **12**.
3. **Bosque** (225, 575), tecla E: ao terminar, **3 madeiras**, peso **27**, e a linha da coleta com **pontos: 9**.
4. **Mercado:** compre **2 de Metal** (cerca de 35 ao todo): dinheiro **37**, peso **37**.
5. **Oficina** (marcador violeta perto de (306, 564); E): **Fabricar** a Espada. Com a barra andando, abra a mochila (**I**), **equipe** a Espada do kit e feche: **a fabricação continua**. No fim, conclua com **E**: chega a segunda Espada e a forja passa a **nível 2**.
6. **Mochila:** equipe a Espada nova (a do kit volta à lista), guarde, equipe de novo e equipe a Armadura leve. O peso fica **31** o tempo todo e **nada some nem se duplica**.
7. **Oficina (E):** a linha **"Na mochila"** marca as peças **"equipada"**. Feche.
8. **Mercado, aba Vender equipamento:** a peça equipada mostra a situação e o **Vender** fica apagado; venda a **Espada solta** (a do kit), confirmando **"por 50 moedas"**: dinheiro **87**, peso **27**.
9. **F5** (se o jogo recusar salvar logo depois de uma venda ou compra, espere um instante e aperte de novo: ele só salva depois de processar o último acontecimento, e não salva pausado nesse intervalo); guarde a Espada na mochila e compre 1 pão; **F9**: a tela pisca e volta tudo do F5 (equipados, **87** moedas, peso **27**, madeira **3**), com **um só personagem**.

**O que anotar (resposta curta basta):** funcionou do começo ao fim? Algum número, peça ou dinheiro sumiu ou apareceu sem explicação? Algo estranho na **tela** (texto cortado, painel fora do lugar, clique que não pega)? O Maestro registra como **resultado funcional**, e **só marca o aceite visual quando você o der**.

**O que este roteiro NÃO prova:** o aceite visual (é só seu); peça quebrada, falha de integridade, mercado sem fundos; o salvamento normal (só o slot de teste do F5 e F9).
