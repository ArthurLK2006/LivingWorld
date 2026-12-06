# Decisões de Arthur, 05/12/2026 (segunda mensagem do dia: "Prompt definitivo")

Registro fiel e resumido do que ele decidiu no chat. O que não está aqui **não** foi autorizado. Aspas são palavras dele.

## Combate
- **Direção do Contrato 2 APROVADA**, "condicionada à correção dos conflitos documentais, à revisão das dependências e à apresentação separada dos parâmetros ainda não definidos". Não é integração automática do #207 nem autorização para dados, arquivos protegidos ou decisões anteriores.
- **Esquiva na v0.1** ("a esquiva fará parte da versão 0.1"), **depois** da primeira prova de ataque; Espaço esquiva em combate e pula fora; consome estamina; distância, duração, recarga e invulnerabilidade precisam de proposta; sem fuga indefinida. A emenda da DEC-242 é apresentada com o diff exato antes de alterar o arquivo protegido.
- **Derrota:** penalidade leve e temporária pelo estado **Ferido** existente; volta ao último local seguro; mantém dinheiro, equipamentos e materiais; sem perda de proficiência, dívida, prisão ou penalidade econômica; valores configuráveis e testados.
- **Botão direito:** ação especial **por categoria de arma**; toque curto = especial; segurar e arrastar = câmera; arrastar nunca ataca. Começar pelo menor conjunto que prove o mecanismo.
- **Controles:** habilidades em **1 a 4**; velocidade da simulação em **`-` e `=`**; 1º clique seleciona, 2º liga o ataque automático, interrompível; rolagem zoom; I inventário. **Antes de mudar o `project.godot`: apresentar o diff, a análise de conflitos e os testes.**
- **Bloco técnico aprovado como direção:** seleção e interrupção; intenções pela ponte; NPC decide e o combate resolve; regras determinísticas existentes; arco por alvo sem projétil físico; munição como itens existentes; estados de ferimento; derrota sem perda; sem saque de NPC morto; criaturas do catálogo compacto; armas, armaduras e habilidades configuráveis. **Números sem fonte não estão aprovados.** Faltar número de arma futura não trava a primeira prova.
- **DEC-200 x DEC-247:** o HUD de combate é a DEC-247, ainda PROPOSTA, sujeito à revisão.

## Exceção ao portão (AUTORIZADA)
LW-150, 151, 153 e 153b e, depois da validação da primeira prova e das dependências, LW-155 a 157. Não dispensa contrato, testes, revisão, CI nem autorizações protegidas; não conclui as Fases 3 e 4; não libera militar, facções, crime ou política. Dependência documental sem necessidade técnica: apresentar a justificativa e a emenda, sem remover em silêncio.

## Provas jogáveis
1) combate básico contra alvo de treino (selecionar, ataque automático, alcance, estamina, habilidades, especial, vida/estamina/alvo, arma equipada, pausa e salvar/carregar; figura provisória aceita); 2) inimigo que reage, derrota e retorno, bens íntegros; 3) esquiva (resposta, estamina, distância, interrupções, abuso, leitura). Ele participa do aceite.

## Inventário 2.0
- **Prévia 3D (V2): guerreira aprovada autorizada** no protótipo isolado, local e fora do repositório; não integra ao jogo; preservar originais, licenças e procedência; poder trocar de personagem; mesmo estado da simulação, sem segundo inventário.
- **Uma execução do Godot com janela AUTORIZADA**, só para validar o V1; sem repetir; não integrar o novo inventário antes do aceite visual.
- **Slots futuros visíveis no V1** (Cabeça, Ombros, Tronco, Mãos, Cinto, Pernas, Botas, Capa, Arma, Acessórios, Cosméticos, Extras), claramente indisponíveis; só Arma e Armadura operam; sem mudar dados, saves, regras ou capacidade. Seguir a imagem de referência adaptada ao jogo, sem textos explicativos do mockup.
- Sequência V1 a V5; o inventário atual segue como o do jogo até o aceite.

## Instrutores
Escopo básico aprovado (artesãos existentes, receitas básicas da própria função, em horário de trabalho, pagamento na economia com Ledger, painel simples, especialistas depois). **Implementação depende de medir acesso, preço e materiais.** Tolerância de 3 níveis como hipótese; **400 moedas não está aprovado**. Não pode ficar inalcançável por falta de material nem permitir pular o desenvolvimento. Se continuar inalcançável, manter bloqueado e explicar.

## Economia
Experimentos autorizados em ambiente isolado; **não integrar A+B+F+G**. Hipótese: comida gratuita só para quem não pode pagar. Comparar hoje, quatro regras, hipótese, regras + hipótese; com e sem jogador, sementes e condições adversas; medir produção, compras e consumo, circulação, solvência, materiais, sobrevivência, recuperação, conservação e determinismo. Não vale "todas sobrevivem paradas" nem mortes em massa. Integração exige aprovação específica. Não alterar limiares de proficiência até medir o tempo ativo (fabricação, coleta, preparação, negociação, deslocamento, espera, indisponibilidade).

## Aceites e documentos
- **Nenhum aceite automático.** Roteiro consolidado e fácil, com preparação automatizada quando der; pacote de validação das 10 tarefas por funcionalidade com evidências; contagem 98 de 192 até novos aceites.
- **EP6 AUTORIZADA** (só trocar "(DEC-200)" por "(DEC-247)" na linha da LW-153b), com PR, revisão e CI.
- **`ROADMAP_STATUS`:** pode revisar e preparar a proposta; sem registrar aceites; alteração protegida adicional exige autorização específica.
- **#258:** regra aprovada ("não terá custos adicionais além das assinaturas de IA que já utilizo"); revisar, conferir compatibilidade e integrar pelos portões; o que for protegido ou não coberto vai à parte.
- **#272:** não integrar automaticamente; arte e Asset Engine seguem isoladas.

## Organização
Três frentes (gameplay, prioridade; economia e progressão; inventário e visual), agentes e worktrees quando ajudar. Relatório **ESTADO DO LIVING WORLD** a cada marco com 11 itens e quatro trilhas separadas (formal, funcional, visual, validação do jogador), destacando o que está pronto mas visualmente provisório. Poucas mensagens. Sequência esperada: Contrato 2 revisado; primeira prova de combate; em paralelo, Inventário V1 e experimentos; depois criatura, derrota e esquiva.

---

# Terceira mensagem de 05/12 (resposta à P36): aprovação condicionada

- **Aprovado como direção de produto:** combate híbrido em tempo real; 1º clique seleciona, 2º inicia o ataque automático, interrompível; habilidades 1 a 4; especial por arma no botão direito, arrasto orbita a câmera; esquiva na v0.1 depois da primeira prova; derrota leve ("Ferido"), sem perda de bens, dinheiro ou proficiência; exceção limitada ao portão. O conteúdo técnico do Contrato 2 **orienta** a execução. **Não** autoriza integrar indiscriminadamente arquivos protegidos, parâmetros provisórios ou mudanças de persistência.
- **Saves antigos:** "Não autorizo ainda a regra de recusar todos os saves anteriores ao combate como comportamento definitivo." Investigar: por que o agendador exige a entrada; separar compatibilidade de save e hashes de referência; avaliar migração determinística (estado vazio do combate, sem tocar no resto); comparar migração na leitura, versionamento e alternativas simples; provar que save antigo válido carrega; recusar corrompido ou inválido; preservar o arquivo original; testar save/load em encontro, depois da derrota e sem combate. Se inviável, trazer a evidência. **EP14 e C-2 não são integradas** enquanto isso estiver aberto.
- **Implementação autorizada, isolada:** C-1 (dados e validação), C-2 (em ramo isolado), C-3, C-4 (só com os portões e as emendas protegidas correspondentes autorizadas), C-5 (HUD com a DEC-247 e dados reais), C-6 (prova jogável). Não integrar uma cadeia de PRs antes de saber se a experiência funciona na janela. Nada que torne saves antigos incompatíveis entra sem aceite específico.
- **Emendas EP7 a EP13:** direção alinhada; a aplicação segue os portões e as permissões dos arquivos protegidos ("Não interprete esta mensagem como autorização irrestrita de edição"). Diffs exatos, revisão independente, CI verde, justificativa. Hashes de referência só pelo procedimento da DEC-175.
- **Números:** os da Prova 1 (vida inicial, especial da espada, armadura do alvo, toque × arrasto) valem como **hipóteses em testes isolados**; derrota e esquiva seguem experimentais até as suas provas. Nada está balanceado.
- **Inventário 2.0:** #280 segue rascunho; preparar demonstração para o aceite visual; imagem estática não é a prévia 3D (V2); novos espaços seguem só visuais.
- **Economia e progressão:** continuar o experimento; não integrar A+B+F+G sem sustentabilidade demonstrada; medição de progressão só vale com caminhada e atividade reproduzidas no jogo; separar ativo, deslocamento, espera e falta de material; não mudar limiares.
- **Validação:** preservar a cópia; roteiro de ~20 minutos simples; nenhuma aprovação registrada em nome dele.
- **Operação:** prioridade é a primeira prova jogável de combate; sem auditorias repetidas nem agentes duplicados; perto do limite, preservar contexto e próximos comandos; sem cobrança extra. Próxima entrega: relatório de 10 itens, só com decisões realmente novas.

## Quarta mensagem (05/12/2026): integração das frentes de arte e jogo
- O Maestro passa a **coordenar a integração** da arte (Asset Engine) com o jogo; a arte segue responsável por produzir os assets.
- ART-13a (ferreiro como NPC, ramo isolado, desligada por padrão): analisar a compatibilidade quando o PR existir. **Merge não autorizado.**
- Estabelecer um fluxo permanente; as próximas entregas acompanham o Inventário 2.0, a prévia 3D, a representação do jogador, os equipamentos e o combate.
- Atualizar o planejamento integrado no `ESTADO_DO_LIVING_WORLD.md`, respeitando dependências e autorizações; seguir com economia, inventário e demais tarefas sem interromper o desenvolvimento.
- Sem merge e sem arquivos protegidos sem autorização; custo zero.

## Quinta mensagem (05/12/2026, à noite): P39, P40 e três frentes
- **P39 aprovada:** "APROVO a solução proposta para preservar a compatibilidade dos salvamentos antigos, conforme a EP14 revisada, EP15 e o protótipo #284. Valide a solução com o módulo real de combate antes da integração definitiva."
- **P40 autorizada:** "AUTORIZO as alterações específicas dos controles no project.godot, conforme a EP11 apresentada, exclusivamente no ramo experimental. Quero testar a jogabilidade antes da integração definitiva."
- **Três frentes ao mesmo tempo:** jogabilidade (primeira prova de combate; depois inimigos, derrota e esquiva); economia (circulação de dinheiro e materiais, sustentabilidade, progressão); arte (ferreiro, personagens aprovados, inventário 3D, equipamentos visíveis).
- **Objetivo imediato:** "abrir o Living World, controlar um personagem bonito, andar pelo povoado, interagir com NPCs, coletar materiais, fabricar uma espada, equipá-la, combater um inimigo, comercializar produtos e salvar meu progresso."
- **Organização:** o Maestro coordena; o que depender dele vem em linguagem simples (problema, opções, recomendação, impacto no jogo), agrupado; roteiro de teste objetivo; menos relatório repetido; não registrar aprovação por ele; sem merge que dependa dele; custo zero.
- **Ferreiro:** "Ainda não concedo o aceite visual nem autorizo o merge do PR #287." Rascunho e desligado. Decide depois, em separado: aceite artístico; aceite do `bind_pose` opcional; correção do deslizamento e da animação; em qual NPC ligar; integração. O NPC de aparência fixa **não** prova o equipamento modular; a prévia 3D usa personagens com equipamentos separáveis.
- **Inventário:** #280 isolado até o aceite visual; preparar a etapa da guerreira modular e da arma separada com a arte, sem integrar a arte só para preencher a prévia. A arte avança na guerreira e na espada **só no escopo artístico já autorizado**.
- **Economia:** descobrir por que 10 de 14 locais não produzem; intervenções pequenas, simulações comparáveis, sem criar recurso nem dinheiro; tudo experimental.
- **Progresso formal** segue 98 de 192 até novos aceites válidos. Atualizar o ESTADO nos marcos: o que entrou no `main`, o que ficou jogável, o que espera o aceite dele, o que impede a v0.1, o próximo marco jogável e as decisões importantes.

## Sexta mensagem (05/12/2026, noite): controles aprovados com uma mudança
- **P40 aprovada com mudança:** "REMOVA a habilidade especial do botão direito do mouse. O botão direito deverá servir exclusivamente para controlar a câmera. Nenhum clique curto, longo ou arrasto com o botão direito deverá provocar ataques ou ativar habilidades."
- Controles: WASD anda; Shift corre; 1 a 4 habilidades; Espaço pula fora de combate (esquiva em combate quando existir); botão esquerdo: 1º clique seleciona, 2º liga o ataque automático; botão direito arrastado gira a câmera; roda dá zoom; E interage; I mochila; Esc cancela ou fecha; P pausa; `-` e `=` velocidade.
- **Especial sem tecla por enquanto** ("Podemos avaliar posteriormente sua inclusão entre as habilidades 1 a 4"); o código reutilizável fica.
- Atualizar contratos, EP11, testes e documentos, respeitando os protegidos; implementação experimental dos controles **só no ramo isolado**; ele quer testar antes da integração.
- **P39 aprovada** de novo, com a validação pelo módulo real e a demonstração final: save antigo carrega com o combate vazio, preserva o estado e recusa arquivo corrompido.
- **Aplicado:** contrato do `combat` (#207), EP8, EP9 e a análise da EP11 sem o especial no botão direito; teste novo no #292 que trava o botão direito só na câmera; combate real (#293 a #295) com a prova do save.

## Resposta de 06/12/2026: aceite visual do ferreiro
- À pergunta do Maestro ("A arte registrou que você aceitou o visual do ferreiro. Confirma?") ele respondeu **"Sim, aceitei"**.
- Vale **só o aceite visual** (ART-13a, #287), dado ao Maestro. Seguem sem decisão registrada: o contrato (`bind_pose` opcional), em qual NPC ligar e ligar por padrão. O placar formal (98 de 192) não muda: o ferreiro não é tarefa do roadmap.
- **Merge do #287 (informado pela frente de arte, sem passar pelo Maestro):** juntado ao `main` às 10:14 de 06/12 (`7a9e504`), com o "Sim, pode juntar" que, segundo a frente de arte, você deu no chat dela. O Maestro não recebeu essa ordem e registra só o fato. Entraram juntas as duas mudanças de contrato (`bind_pose` opcional; figura `ferreiro` no catálogo público); a figura segue **desligada** (`character_area.json` vazio no `main`). Fica para você confirmar o contrato e escolher o NPC.
