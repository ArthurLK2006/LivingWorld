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
