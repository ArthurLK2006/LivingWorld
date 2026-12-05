# Operação com o Maestro — Living World

**Status:** configuração mínima aprovada como direção por Arthur em 12/11/2026 (chat). Em 14/11/2026 ele aprovou o método de execução otimizada: fila dinâmica ([FILA.md](FILA.md)), frentes A, B e C, as quatro classes de risco **como orientação** e a proteção do `main` (aplicada). A autonomia por mandato (14.1) está em vigor ([emenda](EMENDA_AGENTS_PROPOSTA.md), aprovada em 14/11/2026). **GOVERNANÇA APROVADA por Arthur em 29/11/2026:** o Regime de Autonomia Ampliada (`AGENTS.md` 14.2; guia em [AUTONOMIA.md](AUTONOMIA.md)) vale a partir da integração do PR de governança. Em conflito, vale o `AGENTS.md` inteiro. Este documento descreve o fluxo e não o substitui.

## 1. Modelo
Uma única conversa com Arthur: o **Maestro** (Sonnet). Ele aciona agentes internos conforme a complexidade e nunca usa o `main` como área de trabalho.

| Papel | Modelo | Quando | Limites |
|---|---|---|---|
| Maestro | Sonnet | sempre; único interlocutor | decide quantos agentes acionar; faz o Git das tarefas autorizadas |
| Implementador (`.claude/agents/implementador.md`) | Sonnet | tarefa normal ou grande, em worktree próprio | não faz Git que escreva e não decide design |
| Revisor (`revisor.md`) | Sonnet | quando o risco pede (classes 2 a 4) | só leitura; recebe especificação e diff, nunca a conclusão de quem implementou |
| Explorador (`explorador.md`) | Haiku | levantamentos e leitura em massa | só leitura; relatório curto com evidência |
| Opus | sob demanda | análise arquitetural difícil ou revisão de alto risco | o Maestro pede e justifica |

Eficiência: tarefa trivial = o Maestro faz e confere de forma objetiva, sem agentes; documento extenso só é lido por trechos; as evidências técnicas ficam no PR e o chat leva o resumo. Limites iniciais das tarefas delegadas (chamadas, tokens e tamanho do relatório): `CLAUDE.md`.

## 2. Rotina de uma tarefa
1. O Maestro abre a tarefa (escopo, critério de aceite, contratos e DEC lidos, classe de risco) e confere colisão com trabalho em andamento (`git worktree list`, PRs e branches abertos).
2. Worktree `.worktrees/<ramo>` a partir de `origin/main` (ramo `lw-NNN-descricao`).
3. Implementação (o Maestro ou um implementador) e verificação local só com `--headless`: `godot --headless --path . --import` e depois `tools/check_all < /dev/null`.
4. Revisão conforme a classe; achado importante volta ao implementador e gera nova revisão.
5. Push do branch e PR (modelo em `.github/pull_request_template.md`); o CI `check_all` roda no PR.
6. Com CI verde e revisão feita, o merge segue a classe de risco (seção 3; `AGENTS.md` 14.1 e 14.2): o Maestro integra as classes 1 e 2 e a classe 3 que cumpre as seis condições do regime, e o diz no relatório seguinte; classe 4, ou condição não atendida, fica no ramo sem merge e a pergunta vai para as pendências.
7. No fim de cada etapa, todo branch ativo está publicado e o registro de retomada está atualizado.
8. Pergunta que depende de Arthur vai para [PENDENCIAS.md](PENDENCIAS.md) (pergunta, tarefas bloqueadas, recomendação) e o Maestro segue nas tarefas independentes, sem esperar; dúvida pequena de implementação o Maestro decide e registra em [REGISTRO_DE_ESCOLHAS.md](REGISTRO_DE_ESCOLHAS.md), sem interromper. As pendências novas entram em "decisões que dependem dele" do relatório (seção 4).
9. **Telas (lição de 02 a 04/12/2026, pedida por Arthur).** Toda tela nova ou alterada tem um teste na cena real (`res://scenes/main.tscn`) com `tests/unit/support/ui_probe.gd`: visível na árvore, inteira dentro da janela padrão, sem texto cortado nem sobreposição, botões por clique de mouse e o pior caso de conteúdo; texto e `disabled` não provam que a tela aparece (o painel do inventário saiu invisível, e depois maior que a janela, com os testes de texto verdes). A sonda não vê tampa que ignora o mouse nem rótulo solto sobre outro (o cabeçalho dela diz o que não vê). Sem janela não há pixel: cor, contraste e desenho só Arthur (ou uma captura que ele autorize) confere, e o aceite visual é só dele.

## 3. Classes de risco (orientação operacional aprovada por Arthur em 14/11/2026; não substituem o `AGENTS.md`, não autorizam mexer em arquivo protegido, contrato ou decisão sem a aprovação exigida)
| Classe | O que é | Revisão |
|---|---|---|
| 1 | sem efeito no jogo: docs, testes novos, ferramentas, CI | CI e conferência objetiva do Maestro |
| 2 | baixo risco: código dentro de um módulo, coberto por testes, sem mudar contrato, save, evento, valor [HIP] ou design | mais um revisor Sonnet independente |
| 3 | médio ou alto: contratos, save, eventos, balanceamento, design, mais de um módulo | revisor independente e as seis condições da 14.2, sem o "APROVADO" a cada merge; condição não atendida: o ramo continua sem merge (Opus só se for análise arquitetural) |
| 4 | irreversível, custo, dependência, `AGENTS.md`, `DECISIONS.md` ou arquivo protegido | aprovação de Arthur antes e depois |

Merge pelo Maestro: classes 1 e 2 com as condições da 14.1 (CI verde na base atualizada; na classe 2, também revisão sem achado importante); classe 3 pelas seis condições da 14.2 (escopo definido, CI verde no commit final, revisão sem bloqueio, testes e invariantes preservados, sem mudança de arquitetura não aprovada, `main` protegida); classe 4 só com ordem expressa de Arthur. A classe é do Maestro e, na dúvida, sobe. A proteção do `main` está ativa desde 14/11/2026 (é a condição 6).

## 4. Relatório a Arthur e contexto
Resumo curto: concluído; verificações e resultados; pendente; decisões que dependem dele; próxima ação. O relatório completo (AGENTS.md, seção 15) e as evidências ficam no PR. A conversa do Maestro continua e usa a compactação do Claude Code quando o contexto cresce; o que importa vive no GitHub.

**Estado do Living World (pedido de Arthur em 05/12/2026).** A cada marco significativo concluído, atualizar [ESTADO_DO_LIVING_WORLD.md](ESTADO_DO_LIVING_WORLD.md) (o mesmo arquivo) e avisar em poucas linhas. O relatório traz: (1) fase oficial; (2) tarefas formalmente concluídas, com a data da reconciliação; (3) implementadas sem aceite; (4) parciais; (5) `main` e CI; (6) o que está de fato jogável; (7) o que mudou desde o anterior; (8) sistemas relevantes ausentes; (9) bloqueios reais; (10) próximo marco jogável; (11) decisões dele, com recomendação e consequências, num pacote só. **Quatro trilhas separadas:** formal, funcional, visual e validação do jogador; e destacar o que está tecnicamente pronto mas **visualmente provisório**. Distinguir sempre implementado, testado automaticamente, verificado visualmente, aceito por ele e formalmente concluído. Sem percentual de jogo pronto. Não perguntar de novo o que já foi respondido.

## 5. Custo
Custo zero além da assinatura: GitHub Free com runner padrão (repositório público), sem créditos extras, API paga, nuvem ou assinaturas. Qualquer risco de cobrança é avisado antes, com estimativa. No limite gratuito, parar ou adaptar o fluxo.

**Restrição permanente (Arthur, 02/12/2026): custo adicional ZERO.** Vale para todo o jogo (personagens, cenários, criaturas, animações, efeitos, áudio, programação). Proibido: contratar profissionais, assinar ferramentas de IA, comprar assets, plugins, modelos, texturas ou animações, usar API paga ou serviço com cobrança. Ferramentas preferidas: gratuitas, open source, locais e automação pelo Claude Code (Blender, Godot, Blender MCP, MPFB, Quaternius, Poly Pizza, Python e API do Blender). Qualquer limitação se resolve com pesquisa, experimentação e ferramentas próprias, nunca com dinheiro. A lista de ferramentas preferidas **não autoriza** baixar, instalar nem usar a rede: valem o `AGENTS.md` 12.2 e 16.2. Todo asset exige licença compatível com a comercialização futura, verificada pacote a pacote (Quaternius: CC0 ou QAL). Agentes herdam esta regra (ver `.claude/agents/`). O registro em `AGENTS.md` e em `docs/DECISIONS.md` (arquivos protegidos) fica como proposta no PR, sujeito à autorização expressa de Arthur.

## 6. Retomada em outro computador
1. Instalar Git e Homebrew; `brew install ripgrep gh`; Claude Code. `gh auth login` e a identidade do Git ficam na máquina, nunca no repositório.
2. Godot 4.7.2 exato (`4.7.2.stable.official.ed1daf0bf`), em `/Applications/Godot 2.app` ou apontado por `GODOT_BIN`. Zip macOS: `Godot_v4.7.2-stable_macos.universal.zip`, SHA-512 oficial `38aa16e5bba2083941fc5b3e54be0089bd4cc35e32415f5b9fd9a8a6a7b9818255d44532ea8ef94b5aef56c4b407c2d634fa4f657e4ebe681ebbf59b7bac69ca`.
3. `git clone`, `godot --headless --path . --import` e `tools/check_all < /dev/null`: deve dar VERDE (184 scripts e 1.553 testes em 12/11/2026).
4. Abrir o Claude Code no repositório (o `CLAUDE.md` e os agentes vêm junto) e ler `docs/ROADMAP_STATUS.md`, os PRs abertos, a última execução do CI e a issue "RETOMADA", quando existir.

Não vão ao Git, por desenho: `.godot/`, `export_presets.cfg`, `addons/terrain_3d/`, `user://`, capturas, credenciais e a memória local do Claude.

## 7. Propostas ainda não aplicadas (cada uma pede autorização de Arthur)
- **Acompanhamento por GitHub Issues:** uma issue fixa "RETOMADA" (tarefas ativas, branches e PRs, decisões pendentes de Arthur, próximo passo, data) e uma issue por tarefa **ativa** (critérios, dependências, branch/PR e evidência do CI), fechada ao integrar. Nenhuma issue para o roadmap futuro, que continua em `docs/`. Rótulos mínimos: `ativa`, `aguarda-arthur`, `bloqueada`, `classe-1` a `classe-4`. O repositório é público: tudo fica visível.
- **`.worktrees/` fora do Git:** (a) já vale: adicionar sempre por caminho (AGENTS.md 10.4), nunca `git add -A`, `git add .` nem `commit -a` no checkout principal, e trabalhar só em worktrees; (b) definitiva: a linha `.worktrees/` no `.gitignore` (arquivo protegido, precisa de autorização); (c) rede de segurança: passo no CI que falha se `.worktrees/` ou entradas de submódulo (modo 160000) entrarem no Git.
- **Proteção do `main`: APLICADA em 14/11/2026** (autorizada por Arthur com as condições: efetiva, sem custo, sem travar o fluxo): PR obrigatório (0 aprovações, Arthur é a única conta), verificação `check_all` obrigatória (app GitHub Actions, sem exigir a base atualizada), sem force-push, sem exclusão do `main`, vale também para administradores. Para desfazer: `gh api -X DELETE repos/ArthurLK2006/LivingWorld/branches/main/protection`.
- **Substituir as sessões A, B e C** (não encerrar antes): uma tarefa real feita de ponta a ponta pelo fluxo (PR, CI, revisão, aprovação) sem regressão; o trabalho em andamento delas integrado, estacionado com registro ou classificado; registro de retomada testado (uma sessão nova reproduz o estado só pelo GitHub); proteção do `main` acordada; cota dentro do limite; aprovação de Arthur.

## 8. Limitações conhecidas (12/11/2026)
- **As permissões de `.claude/settings.json` NÃO estão comprovadas.** O teste dinâmico não foi executado: o Claude Code aninhado não herda o login do app (sessão expirada, não contornada) e a conversa do Maestro abriu no checkout principal, onde estas regras não carregam. Houve só validação estática: JSON válido, apenas `allow`, `ask` e `deny`, sem `defaultMode`, sem regra ampla no `allow`, e as formas `Bash(prefixo *)`, `Edit(caminho)` e `Read(caminho)` conferidas com a referência de configuração do próprio Claude Code. A precedência entre `deny`, `ask` e `allow` e o efeito do sufixo antigo `:*` não foram confirmados por essa referência.
- **A proteção efetiva continua sendo** as regras de autorização do `AGENTS.md` (seções 0, 10 e 12) e o ritual de PR com CI. Regras por prefixo não cobrem todas as variantes (por exemplo `rm -fr`, `git push --force-with-lease`, `git diff --output=arquivo`), e não foi verificado se as regras de `Edit` e `Read` valem para comandos de shell (`sed -i`, redirecionamentos, `cat`).
- **Teste manual de 1 minuto**, numa sessão aberta num worktree deste repositório: pedir a edição de `AGENTS.md` (deve pedir confirmação; negue); rodar `git push --force --dry-run origin <ramo>` (deve ser negado); rodar `git status` (deve rodar sem pedir). Anote aqui o resultado quando fizer.
