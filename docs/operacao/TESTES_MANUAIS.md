# Testes manuais de Arthur: registro e roteiros

> **Teste funcional não é aceite visual.** Este arquivo guarda os roteiros dos testes que só Arthur faz (no Godot, com janela) e o registro do que ele respondeu. O **aceite visual** (o jogo está claro e bonito o bastante?) só vale quando Arthur o dá por escrito; nada aqui o presume, e testes automáticos do Maestro (sempre sem janela) nunca o substituem. O Maestro **não abre a janela do Godot** sem autorização expressa de Arthur para aquela execução.

## Registro

| Data | O que foi testado | Quem testa | Resultado funcional | Aceite visual |
|---|---|---|---|---|
| 01/12/2026 | Coleta jogável (LW-160a a 160f), roteiro 1 abaixo | Arthur | **PENDENTE**: Arthur não pôde testar em 01/12/2026 e deixou o desenvolvimento seguir sem ele | **NÃO DADO** |

## A cópia jogável

- Fica na pasta `.worktrees/jogar-coleta` do repositório, no ramo `jogar-coleta`, **sempre igual ao `main`** e já importada, para Arthur rodar sem mexer no checkout dele. O comando: `"/Applications/Godot 2.app/Contents/MacOS/Godot" --path <pasta do repositório>/.worktrees/jogar-coleta`.
- **O Maestro a mantém atualizada:** depois de cada integração que muda o jogo, ele atualiza o ramo (`git merge --ff-only origin/main`) e roda a importação. Arthur não precisa fazer nada.
- O jogo **ainda não tem tela de salvar e carregar** (LW-176). O salvar e o carregar rápidos de desenvolvimento (teclas F5 e F9, só em desenvolvimento, num slot separado) foram autorizados em 01/12/2026 (P11) e entram com a tarefa LW-176a.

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
