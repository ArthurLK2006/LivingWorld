# Testes manuais de Arthur: registro e roteiros

> **Teste funcional não é aceite visual.** Este arquivo guarda os roteiros dos testes que só Arthur faz (no Godot, com janela) e o registro do que ele respondeu. O **aceite visual** (o jogo está claro e bonito o bastante?) só vale quando Arthur o dá por escrito; nada aqui o presume, e testes automáticos do Maestro (sempre sem janela) nunca o substituem. O Maestro **não abre a janela do Godot** sem autorização expressa de Arthur para aquela execução.

## Registro

| Data | O que foi testado | Quem testa | Resultado funcional | Aceite visual |
|---|---|---|---|---|
| 01/12/2026 | Coleta jogável (LW-160a a 160f), roteiro 1 abaixo | Arthur | **PENDENTE**: Arthur não pôde testar em 01/12/2026 e deixou o desenvolvimento seguir sem ele | **NÃO DADO** |
| 01/12/2026 | F5 e F9, salvar e carregar rápidos com o jogador (LW-176a e LW-176b), roteiro 2 abaixo | Arthur | **PENDENTE**: o Maestro provou o F9 por testes automáticos (mesmo personagem, posição, saldo, mochila, proficiência e coleta em andamento), **sem janela**; falta a prova na tela | **NÃO DADO** |

## A cópia jogável

- Fica na pasta `.worktrees/jogar-coleta` do repositório, no ramo `jogar-coleta`, **sempre igual ao `main`** e já importada, para Arthur rodar sem mexer no checkout dele. O comando: `"/Applications/Godot 2.app/Contents/MacOS/Godot" --path <pasta do repositório>/.worktrees/jogar-coleta`.
- **O Maestro a mantém atualizada:** depois de cada integração que muda o jogo, ele atualiza o ramo (`git merge --ff-only origin/main`) e roda a importação. Arthur não precisa fazer nada.
- O jogo **ainda não tem tela de salvar e carregar** (LW-176). O salvar e o carregar rápidos de desenvolvimento (**F5 salva, F9 carrega**, só em desenvolvimento, num slot de teste separado dos salvamentos normais) foram autorizados em 01/12/2026 (P11): a LW-176a trouxe as teclas e a LW-176b faz o F9 devolver também o jogador (posição, mochila, proficiência e coleta em andamento). O roteiro é o 2, abaixo.

## Roteiro 1: coleta (madeira e minério)

**Teclas:** W A S D andam, Shift corre, **E interage**, P pausa, 1 e 2 mudam a velocidade.

1. **Abrir a cópia.** Você nasce em (100, 512) olhando para o leste. Há marcadores ciano em x=120 e x=220 (teste de alcance).
2. **Comprar a ferramenta.** Vá à praça do povoado A (o mercado fica em (313, 556)), aperte **E** perto dele e compre a ferramenta (valor base 26; você começa com 100 moedas).
3. **Ir ao bosque.** Ele fica a 88 m a oeste e 19 m ao sul da praça, em (225, 575); o marcador é verde-musgo.
4. **Chegar a até 3 m.** Aparece o aviso **"[E] Coletar"**.
5. **Apertar E.** Aparece a barra **"Coletando Madeira... N%"**. A coleta dura 10 minutos de jogo, cerca de 12,5 s a 1× (6 s com a tecla 2).
6. **Receber.** No fim a madeira entra sozinha na mochila (a linha "Mochila" mostra os itens e o peso, por exemplo "Peso: 17 de 60"). O rendimento é **3** madeiras como Aprendiz, **4** como Profissional e **6** como Mestre.
7. **Conferir a proficiência.** A linha **"Coleta: Aprendiz, nível N, pontos: P"** sobe a cada coleta. (Chegar a Profissional leva umas 2,6 horas reais a 1×: é o que o playtest deve dizer se está lento.)
8. **Cancelar.** Aperte **E**, e no meio da barra ande mais de 3 m (segure S por cerca de 1 s): a barra some e aparece **"Você se afastou: a coleta foi cancelada."**; nada entra na mochila.
9. **Encher a mochila.** Repita até encher (4 a 5 coletas): aparece **"Você não consegue carregar mais nada."**. Se a coleta já estava pronta, foi recusada por peso e você se afastou, o aviso de cancelamento também aparece.
10. **Minério.** A jazida fica a leste, em (760, 625) (marcador cinza-azulado); funciona igual e rende **2**, **3** e **4** por patamar.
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
