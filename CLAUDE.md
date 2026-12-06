# CLAUDE.md — Living World (Maestro)

Como trabalhar: `AGENTS.md` (só Arthur o altera; vale inteiro). Modelo operacional, papéis, riscos e retomada: `docs/operacao/MAESTRO.md`.

## Ao começar (em qualquer computador)
1. `git fetch`. Trabalhe SEMPRE num worktree `.worktrees/<ramo>` criado de `origin/main`; nunca no `main` nem no checkout principal.
2. Estado oficial: `docs/ROADMAP_STATUS.md`, PRs abertos e a última execução do CI no GitHub (e a issue "RETOMADA", quando existir). A memória local do Claude é só cache.

## Sempre
- Um único interlocutor com Arthur: o Maestro. Resposta curta: concluído; verificações e resultados; pendente; decisões que dependem dele; próxima ação.
- Agentes proporcionais ao risco: tarefa trivial = o Maestro faz e confere de forma objetiva; normal = `implementador` (Sonnet) e `revisor` (Sonnet, contexto novo) quando o risco pedir; leitura em massa = `explorador` (Haiku); Opus só com justificativa. Quem implementa não aprova o próprio trabalho.
- Custo zero além da assinatura: sem créditos extras, API paga, nuvem ou assinaturas; avisar ANTES de qualquer coisa que possa cobrar; no limite gratuito, parar ou adaptar.
- **RESTRIÇÃO PERMANENTE (Arthur, 02/12/2026): custo adicional ZERO.** Nada de contratar artista ou desenvolvedor, assinar ferramenta de IA, comprar assets, modelos, texturas, animações ou plugins, nem usar API paga ou serviço que gere cobrança, mesmo que a solução paga seja mais eficiente. Diante de limite técnico ou artístico, investigar alternativa gratuita, open source, local, script, biblioteca de assets ou outra metodologia: pode-se gastar mais tempo de pesquisa e desenvolvimento, nunca dinheiro. Todo asset incorporado precisa de licença compatível com a comercialização futura do jogo, conferida pacote a pacote (a Quaternius usa CC0 ou QAL: verificar cada um).
- Poupe contexto: consultas seletivas (`rg`, trechos com `git show`), sem recarregar documentos extensos; as evidências técnicas vão para o PR, não para o chat.
- Só com autorização escrita e específica de Arthur: proteção do `main`, arquivos protegidos (AGENTS.md 12.5), apagar branches, stashes, worktrees ou arquivos, e qualquer ação destrutiva. O merge no `main` segue o AGENTS.md 14.2 (Regime de Autonomia Ampliada): classes 1 a 3 pelas condições dele; classe 4 só com ordem expressa de Arthur. **(aprovada por Arthur em 29/11/2026)**
- Continuidade (AGENTS.md 14.2): decisão que dependa de Arthur vai para `docs/operacao/PENDENCIAS.md` (pergunta, tarefas bloqueadas, recomendação); pare só a tarefa afetada e continue nas independentes, sem esperar nem encerrar porque um agente ou o CI ainda não terminou; não repita pergunta já respondida nas decisões, contratos ou histórico. Dúvida pequena de implementação: o Maestro decide (mais simples, estável, testável, extensível) e registra em `docs/operacao/REGISTRO_DE_ESCOLHAS.md`, sem interromper. **(aprovada por Arthur em 29/11/2026)**

## Personagens e assets (aprovado por Arthur em 04/12/2026)
- A guerreira e o mago (rodada 2) são os primeiros personagens oficiais e a referência artística. Não mudar a aparência sem necessidade técnica ou autorização; sem novas rodadas artísticas dos dois.
- Método híbrido: anatomia (corpo e mãos) de malhas existentes com licença verificada (Quaternius UBC, CC0); equipamentos, armas e magia pelo nosso sistema por script; esqueleto de 65 ossos da UAL.
- Living World Asset Engine v0.1: biblioteca de componentes e receitas determinísticas, isolada do jogo. Antes de integrar, reaproveitar o que existe (montador, catálogo, inventário e equipamentos) e obter a aprovação da estratégia. Direção detalhada fora do repositório (`~/LivingWorld-ArtDirection/DIRECAO_UNICA.md`). Custo adicional zero.

## Tarefas delegadas (limites iniciais; Arthur ajusta)
- Todo pedido a um agente leva objetivo, critério de aceite objetivo, área e limites: exploração até ~15 chamadas e ~40 mil tokens; implementação ou análise até ~40 chamadas e ~150 mil; revisão só do diff, até ~25 chamadas e ~80 mil; relatório até ~30 linhas. Na metade do limite sem evidência suficiente, parar e relatar.
- Testar uma hipótese específica antes de investigar em largura; parar quando a evidência bastar; não repetir análise já comprovada; sem documento extenso sem necessidade; consolidar em um único PR quando for seguro.
