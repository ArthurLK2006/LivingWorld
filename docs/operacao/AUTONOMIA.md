# Regime de Autonomia Ampliada: guia em linguagem simples

> **GOVERNANÇA APROVADA por Arthur em 29/11/2026 ("Autorizo e aprovo").** Vale a partir da integração do PR de governança no `main`. Quem manda é o [AGENTS.md](../../AGENTS.md), seção 14.2 e emendas correlatas; este guia só explica, em palavras simples, e em conflito vale o `AGENTS.md`.

## 1. O que é e por quê
Em 29/11/2026 Arthur pediu um regime **permanente** de autonomia ampliada: o LivingWorld é um projeto pessoal, ele prioriza velocidade, produtividade e execução autônoma, e o modelo anterior pedia aprovações demais e parava o trabalho nas ausências dele. Na prática: o Maestro e os agentes **fazem o que já está combinado**, **decidem e registram** as dúvidas pequenas e **só perguntam** nos casos de uma lista fechada, **sem parar o resto** enquanto esperam. Sem custo adicional e sem contornar limites de uso ou de segurança. Arthur pode suspender ou revogar o regime a qualquer momento, por mensagem.

## 2. O que já está autorizado (sem nova ordem)
- analisar e modificar arquivos do projeto (os protegidos só como diz a seção 6);
- implementar o que um **contrato aprovado** já prevê; refatorações locais; corrigir bugs;
- criar testes, mutantes e verificações; rodar Godot (só `--headless`), GUT, lints e o CI;
- criar worktrees, ramos e commits, enviar o ramo da tarefa e abrir PRs;
- pedir revisão independente a outros agentes e corrigir o que ela e os testes apontarem;
- **integrar PR no `main`**, quando valer a seção 3;
- **preparar** os próximos contratos técnicos que derivam de decisões já tomadas (**aprovar** o contrato continua sendo dele);
- atualizar a documentação operacional que não é protegida.

O que não está nesta lista continua precisando de autorização, como antes.

## 3. Quando um PR entra no `main` sem pedir o "APROVADO" (classe 3)
Classes: 1 = sem efeito no jogo (docs, testes novos, ferramentas, CI); 2 = código num módulo, testado, sem mexer em contrato, save, evento, valor [HIP] nem design; 3 = contratos, save, eventos, balanceamento, design ou vários módulos; 4 = irreversível, custo, dependência, serviço, arquivo protegido ou tag. A classe é do Maestro e, na dúvida, sobe.

Na classe 3 valem **as seis condições juntas**; **se uma falhar, o trabalho continua no ramo, sem merge**, e o motivo vai para as pendências:

| # | Condição | Em palavras simples |
|---|---|---|
| 1 | Escopo definido antes | o PR só faz o que um contrato aprovado ou uma decisão existente já prevê |
| 2 | CI verde no commit final | os testes automáticos do GitHub passaram no código que de fato entra (vale a regra 10.11) |
| 3 | Revisão independente sem bloqueio | outro agente, com contexto novo, revisou e nada impede o merge |
| 4 | Testes e invariantes preservados | nenhum teste apagado ou enfraquecido; nenhum valor de referência de hash mudou (DEC-175) |
| 5 | Sem mudança de arquitetura não aprovada | o PR não mexe em camadas, `api`, dono de cada dado nem nos três canais |
| 6 | `main` protegida | o GitHub exige PR e `check_all` verde (ativo desde 14/11/2026); o Maestro confere que continua |

Classes 1 e 2: valem as regras da 14.1 (CI verde na base atualizada; na classe 2, também revisão sem achado importante), agora sem precisar de mandato. Classe 4: só com ordem expressa dele, antes e depois.

## 4. Quando o Maestro pergunta a Arthur (lista fechada)
1. mudança significativa no design do jogo;
2. alteração de uma das 38 decisões aprovadas (DEC-245; [texto](../decisions/0018-anexo-texto-das-38-decisoes.md));
3. funcionalidade grande que não estava prevista;
4. exclusão permanente de sistema planejado;
5. mudança incompatível em saves ou contratos públicos;
6. risco relevante de perda de dados;
7. necessidade de novo custo;
8. mudança em arquivo protegido fora de uma autorização expressa;
9. conflito técnico que as decisões já documentadas não resolvem.

**Fora dessa lista é dúvida pequena de implementação:** o Maestro decide pela alternativa mais simples, estável, testável e extensível, registra em [REGISTRO_DE_ESCOLHAS.md](REGISTRO_DE_ESCOLHAS.md) e segue, sem interromper. Na dúvida entre pequena e consulta, é consulta.

## 5. Continuidade: o que acontece quando há uma pergunta
1. a pergunta vai para [PENDENCIAS.md](PENDENCIAS.md), em uma frase, com as tarefas bloqueadas e a recomendação do Maestro;
2. o Maestro identifica quais tarefas dependem dela;
3. segue **na hora** nas tarefas independentes;
4. não fica esperando enquanto houver trabalho autorizado;
5. não repete pergunta cuja resposta já esteja nas decisões, nos contratos ou no histórico.

Com o CI rodando, avança em testes, revisão, documentação ou outros módulos; não encerra a execução só porque um agente ou uma verificação ainda não terminou.

## 6. O que o regime NÃO muda
- **Classe 4** (irreversível, custo, dependência, serviço, arquivo protegido, tag): só com ordem expressa dele.
- **Regravar valor de referência de hash** (DEC-175): autorização específica dele (hoje, P2 em [PENDENCIAS.md](PENDENCIAS.md)).
- **Portões de fase e aceite formal** das tarefas (hoje, P5): continuam dele.
- **Proibições do 10.6** (`push --force`, `reset --hard`, `clean`, `rebase`, apagar ramos e tags, mexer no `.git`, reescrever histórico).
- **Arquivos protegidos** (`AGENTS.md`, GDD, arquitetura, `DECISIONS.md`, roadmap, `project.godot`, `.gitignore`, `addons/`, `tests/fixtures/`, `data/` fora do escopo) e a regra de só alterá-los quando a tarefa mandar expressamente.
- **Apagar** branches, stashes, worktrees ou arquivos e qualquer ação destrutiva (hoje, a limpeza dos worktrees, P6).
- **Godot com janela** (capturas, vídeo): não está na lista da seção 2; só `--headless`, e janela só com ordem dele.
- **Custo zero** além da assinatura; nenhum limite de uso ou de segurança é contornado.

## 7. Como auditar
- [PENDENCIAS.md](PENDENCIAS.md): o que espera uma resposta dele (id, pergunta, tarefas bloqueadas, recomendação, estado). Responder uma linha libera as tarefas dela.
- [REGISTRO_DE_ESCOLHAS.md](REGISTRO_DE_ESCOLHAS.md): cada escolha pequena que o Maestro fez (data, tarefa e PR, escolha, alternativas, motivo). Discordou de uma? Diga a data e a tarefa: o Maestro a ajusta em PR e registra a mudança.
- Cada integração fica no histórico do GitHub (PR, revisão, CI) e o relatório seguinte diz o que foi iniciado ou integrado sob o regime.

## 8. Configuração recomendada do Claude Code (a aplicar por Arthur; o Maestro NÃO altera as próprias permissões)
Só texto proposto, verificado na documentação oficial em 29/11/2026; **nada foi aplicado** e este PR não toca `.claude/`. Fatos que decidem: `auto` só vale no settings **do usuário** (ou escolhido na sessão), não no do projeto; regras `ask` perguntam em **todos** os modos, até no Auto; a ordem é `deny`, `ask`, `allow` (a primeira que casar decide); regra por texto de comando é frágil, então é camada extra: a proteção real é a do GitHub (condição 6). No Auto o sistema volta a perguntar depois de 3 bloqueios seguidos (ou 20 no total).

**1. No seu `~/.claude/settings.json`** (vale para todos os seus projetos; mantenha o `theme` que já existe), ou escolhendo "Auto" no seletor da sessão:
```json
{ "permissions": { "defaultMode": "auto" } }
```
**2. No `.claude/settings.json` do projeto** (trocar o conteúdo):
```json
{
  "permissions": {
    "allow": [
      "Bash(git status:*)", "Bash(git diff:*)", "Bash(git log:*)", "Bash(git show:*)",
      "Bash(git grep:*)", "Bash(git ls-tree:*)", "Bash(git ls-remote:*)", "Bash(git rev-parse:*)",
      "Bash(git rev-list:*)", "Bash(git merge-base:*)", "Bash(git cherry:*)", "Bash(git branch --list:*)",
      "Bash(git worktree list:*)", "Bash(gh pr view:*)", "Bash(gh pr list:*)", "Bash(gh pr checks:*)",
      "Bash(gh run list:*)", "Bash(gh run view:*)", "Bash(rg:*)", "Bash(tools/check_all:*)",
      "Bash(git fetch *)", "Bash(git add *)", "Bash(git commit *)", "Bash(git push origin *)",
      "Bash(git push -u origin *)", "Bash(git worktree add *)", "Bash(gh pr create *)", "Bash(gh pr edit *)",
      "Bash(gh pr ready *)", "Bash(gh pr merge *)", "Bash(gh run *)", "Bash(tools/*)", "Bash(python3 -I *)"
    ],
    "ask": [
      "Edit(./AGENTS.md)", "Edit(./docs/GDD.md)", "Edit(./docs/TECHNICAL_ARCHITECTURE.md)",
      "Edit(./docs/DECISIONS.md)", "Edit(./docs/DEVELOPMENT_ROADMAP.md)", "Edit(./project.godot)",
      "Edit(./.gitignore)", "Edit(./addons/**)", "Edit(./tests/fixtures/**)",
      "Bash(git merge:*)", "Bash(git merge *)", "Bash(git rebase:*)", "Bash(git rebase *)",
      "Bash(git tag:*)", "Bash(git tag *)", "Bash(git branch -d:*)", "Bash(git branch -d *)",
      "Bash(git branch -D:*)", "Bash(git branch -D *)", "Bash(git stash drop:*)", "Bash(git stash drop *)",
      "Bash(git stash clear:*)", "Bash(git stash clear *)", "Bash(git push --delete:*)", "Bash(git push --delete *)",
      "Bash(git push * --delete*)", "Bash(git push origin :*)",
      "Bash(git worktree remove:*)", "Bash(git worktree remove *)", "Bash(git worktree prune:*)", "Bash(git worktree prune *)"
    ],
    "deny": [
      "Bash(git push --force:*)", "Bash(git push --force *)", "Bash(git push -f:*)", "Bash(git push -f *)",
      "Bash(git push * --force*)", "Bash(git push * -f)", "Bash(git push * -f *)", "Bash(git push origin +*)",
      "Bash(git reset --hard:*)", "Bash(git reset --hard *)", "Bash(git clean:*)", "Bash(git clean *)",
      "Bash(rm -rf:*)", "Bash(rm -rf *)", "Bash(sudo:*)", "Bash(sudo *)",
      "Read(./.env)", "Read(./.env.*)", "Read(~/.ssh/**)", "Read(~/.aws/**)", "Read(~/.config/gh/**)"
    ]
  }
}
```
- **`allow` (sem perguntar):** as leituras de hoje mais o que o regime pré-autoriza e dá para desfazer (`fetch`, `add`, `commit`, `push` do ramo, `worktree add`, `gh pr create/edit/ready/merge`, `gh run`, `tools/*`, `python3 -I`). `gh pr merge` sai de `ask` e entra aqui: a configuração **não distingue** PR de classe 3 de PR de classe 4 (como este PR de governança); quem impede é a regra escrita (14.2) e o freio técnico é a proteção do GitHub. Quer mais um freio? Deixe `gh pr merge *` em `ask`. `tools/*` e `python3 -I *` são as mais amplas (rodam qualquer script).
- **`ask` (sempre pergunta):** editar arquivo protegido; `git merge`, `rebase`, `tag`; apagar branch, stash, worktree ou branch remoto. `git rebase *` fica aqui (o 10.6 proíbe `rebase` sem pedido expresso). Atenção: `git merge *` também pergunta para `git merge origin/main`, que a regra 10.11 usa para atualizar a base (ponto A9).
- **`deny` (nunca):** force push, `reset --hard`, `clean`, `rm -rf`, `sudo` e ler segredos. Acrescentei as variantes com a opção no fim (`git push origin ramo --force`, `+ramo`, `--delete`, `:ramo`), porque `git push origin *` em `allow` as deixaria passar. **[A CONFIRMAR]** no teste manual do `MAESTRO.md` seção 8: esses padrões não foram testados.

**3. Sandbox: opcional, só depois de testar com `/sandbox`.** Sem teste, não ative: o Godot e a pasta temporária do app podem falhar com "Operation not permitted" (mais atrito, não menos).
```json
{ "sandbox": { "enabled": true, "autoAllowBashIfSandboxed": true, "allowUnsandboxedCommands": false,
    "excludedCommands": ["gh *", "git *"],
    "filesystem": { "allowWrite": ["~/Library/Application Support/Godot", "~/Library/Logs", "/private/tmp/claude-501"] },
    "network": { "allowedDomains": ["github.com", "api.github.com"] } } }
```
**4. No GitHub (opcional):** ligar "Allow auto-merge" (Settings, General, Pull Requests). O PR marcado com `--auto` integra sozinho quando o `check_all` fechar verde, sem o Maestro acordar; ele só marca depois da revisão independente sem bloqueio. Limite: com "exigir base atualizada" desligado, o `main` pode mudar entre a marcação e o merge; a regra 10.11 fica por conta do Maestro.

**Nas ausências:** o que está em `ask` continua pedindo confirmação mesmo no Auto e prende a sessão até ele responder. Recomendação: o Maestro não tenta essas ações com Arthur ausente; registra a pendência e segue nas independentes.

## 9. Pontos que o texto de Arthur não resolve (aprovados com a leitura abaixo; reabra qualquer um por mensagem)
O que está no `AGENTS.md` é a leitura mais conservadora de cada ponto; a recomendação diz o que eu manteria.
- **A1. Quem aprova um contrato novo?** O texto autoriza *preparar*. Mantido: Arthur aprova (como no 14.1, alínea a). Recomendação: aprovar em bloco, como em P1; o Maestro segue nas tarefas independentes.
- **A2. Limites sem definição:** "dúvida pequena" x "design significativo" e "arquitetura relevante" (condição 5). Mantido: na dúvida, consulta; arquitetura = camadas, `api`, dono de cada dado e três canais (AGENTS.md, seção 11). Recomendação: manter.
- **A3. Classes 1 e 2:** o texto só dá as seis condições ao risco médio. Mantido: as regras da 14.1, sem mandato. Recomendação: manter.
- **A4. Suspender ou revogar:** o texto diz "permanente". Incluí "por mensagem de Arthur", como no 14.1. Recomendação: manter.
- **A5. Remoção x 12.4:** o 12.4 exige aprovação prévia para qualquer remoção; o regime pré-autoriza refatoração local. Mantido o 12.4 (16.2: remover = consulta). Recomendação: emenda curta ao 12.4 para remover código interno de um módulo, dentro de refatoração local coberta por testes, como "decida e registre" (não incluída: fora da lista).
- **A6. Vários "PARE":** 0.2, 3.1 a 3.3, 10.9, 13.2 e a regra "contrato primeiro". Resolvi os que são de consulta com uma frase na 14.2 (Continuidade) em vez de emendar cada um; 10.9 (árvore suja) e 13.2 (3 tentativas) ficaram como estão. Recomendação: manter.
- **A7. Seção 11, linha 4 e 10.10:** "revisão independente e aprovação de Arthur (DEC-093)", "Agentes propõem; nunca aprovam" e "sem autorização expressa, nada é enviado". Entendi "aprovação" como aceite formal, "aprovar" como decidir o que construir e "enviado" como visibilidade ou novo destino do repositório (não o `push` do ramo da tarefa, pré-autorizado); não emendei. Recomendação: manter.
- **A8. Versão e DEC:** o `AGENTS.md` segue "Versão 0.4". Recomendação: depois da aprovação, subir para 0.5 e registrar uma DEC (`DECISIONS.md` é protegido: PR de classe 4 à parte).
- **A9. Configuração:** `gh pr merge` em `allow` (objetivo do regime) e `git merge origin/main` em `ask` (atrito na 10.11). Recomendação: liberar `gh pr merge`; trocar `git merge *` por permitir só `git merge origin/main` e manter o resto em `ask`. `git rebase` ficou em `ask`, diferente da proposta verificada.
- **A10. Mandato 1 e `FILA.md`:** o 14.1 e o Mandato 1 ficam como estão (o regime cobre as mesmas tarefas e mais); as regras da `FILA.md` ainda descrevem a classe 3 antiga. Recomendação: o Maestro atualiza a fila depois da aprovação.
