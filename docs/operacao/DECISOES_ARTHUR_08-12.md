# Orientações e decisões de Arthur em 08 e 09/12/2026 (chat; registro fiel)
**Nada abaixo é aceite de tarefa**, salvo onde está dito. Segue valendo: custo adicional **ZERO**, arquivos protegidos, integridade dos saves, revisão independente e CI. Placar formal: 98 de 192.

## 09/12/2026, no chat do Maestro (vale sobre o que está abaixo)
1. **Escala das telas (P43):** encerrada (#340 no `main`, CI verde). Sem novos trabalhos de escala, salvo defeito real.
2. **Cancelar coleta (#341):** "Autorizo seguir a integração pelo procedimento normal", com o HEAD ainda igual ao código revisado, sem conflitos ou regressões, e sem misturar com outras mudanças de gameplay. Integrado em 09/12 (HEAD `16a9b596`).
3. **Inventário 2.0 (P47):** "CONFIRMO A AUTORIZAÇÃO PARA INTEGRAR AS FATIAS TÉCNICAS #333, #334 e #335." #333: fontes, licenças e verificações; #334 e #335 juntas (imagens provisórias e gerador). Condições: revisão independente e CI do resultado combinado; nenhuma ativação automática; nenhuma substituição do inventário atual; nenhum aceite de gameplay em nome dele; custo zero. Vale só para esses componentes: tema, janela, interações e integração final seguem seus portões. A interface avança para **uma demonstração consolidada e visualmente verificável**, com a escala nova e sem nova rodada de alternativas. Integração combinada: [#346](https://github.com/ArthurLK2006/LivingWorld/pull/346).
4. **Arte (P48, P49):** peças novas de equipamento só vão ao repositório público depois do aceite visual específico dele, com procedência e licença conferidas; as ainda não aprovadas ficam isoladas. Sem visual aceito para a armadura pesada, não mostrar a leve como se fosse a pesada: usar um estado visual provisório, honesto e documentado, preservando o equipamento funcional. A produção continua (pano, couro e a matriz de materiais), sem antecipar sistemas de gameplay.
5. **Economia:** o #336 (documentos) segue pelas regras normais (integrado em 09/12). Fundição (#338) e lenha dos moradores (#342) seguem **experimentais**: não entram no jogo só por passar nos testes isolados (**superado em parte pelo item 8**, mensagem posterior do mesmo dia). A frente apresenta o **menor conjunto de mudanças** que corrija os bloqueios reais de dinheiro, metal e progressão. A matriz de dez materiais e dez elementos fica como proposta de evolução, não como pacote da v0.1.
6. **Combate:** a Prova 1 segue como o próximo grande aceite de gameplay; preservar a cópia jogável e os PRs, sem aprovação automática. Depois do feedback dele: corrigir só os problemas concretos, reconciliar a cadeia de PRs com o `main`, rodar os testes necessários, preparar a integração pelos portões e começar a planejar a Prova 2 (inimigo que reage, com possibilidade de derrota). O comportamento de combate não espera a integração visual final dos personagens.
7. **Coordenação:** quatro frentes independentes e coordenadas; evitar testes pesados repetidos e respeitar a fila compartilhada; progresso formal em 98/192 até novos aceites válidos; sem relatórios longos que repitam o estado (atualizar o documento existente). Metas imediatas: combate jogável, Inventário 2.0 visualmente aprovado e funcional, personagem modular visível com equipamentos reais; em paralelo, a economia destrava a fabricação e a progressão. Custo adicional absolutamente zero.
8. **Pacote econômico (mensagem posterior, mesmo dia, vale sobre o item 5):** "Autorizo registrar a emenda à DEC-248 para três lenhas por semana e a aprovação do pacote econômico composto por consumo de lenha, dia de feira, folha salarial proporcional às horas de serviço e rentabilidade da fundição." "Autorizo também a regravação dos valores de referência conforme DEC-175, exclusivamente para as alterações intencionais desse pacote, após as verificações finais." "Coordene a integração dos PRs #338, #342, #354 e #356 com a frente de Economia, respeitando suas dependências, revisões, contratos e testes." "A aprovação é incremental e não representa aceite definitivo da sustentabilidade econômica. As pendências de circulação monetária, fabricação, ferramentas e progressão permanecem abertas." "Não autorizo a reserva de caixa nem a redução dos critérios de qualidade." "A frente de Economia deverá avançar imediatamente para o balanceamento da fabricação e da progressão profissional, sem aguardar meus testes manuais." Registrado: emenda na DEC-248 (`DECISIONS.md`, versão 0.26). **Relatado pela frente de Economia (chat dela, não o do Maestro):** condições dele antes de integrar: revisões independentes de #338, #342 e #354; `check_all` completo da versão final; determinismo com 3 lenhas por semana; as 3 compras semanais em regras e testes; correspondência entre horas pagas, jornadas e disponibilidade dos serviços; validação cruzada dos dados e contratos atualizados; o aviso de eventos pendentes esclarecido sem enfraquecer a integridade; resultados e hashes anteriores preservados, regravando só o consequente comprovado; nenhum teste ou critério alterado para esconder regressão; os 67% da ferramenta esclarecidos; "Se as verificações finais confirmarem os resultados apresentados, não será necessário me consultar novamente sobre a ativação." A Fase 4 não é solução comprovada, e o esgotamento do caixa de B e C (75º ao 125º dia) é projeção, não medição.

## No chat do Maestro (08/12)
1. **Guerreira.** "Autorizo os 10" (juntar os 10 PRs, na ordem da arte, com testes e revisão). Feito pelo #332.
2. **Salto.** "Autorizo o salto"; auto-merge ligado a pedido dele (#330).
3. **Lenha.** "Autorizo registrar" a decisão no DECISIONS.md (DEC-248, #337); auto-merge a pedido dele.
4. **Escala da tela (P43).** "Autorizo a escala" e, em mensagem formal, "inclusive ao main". Só o bloco `[display]` (`canvas_items`, `expand`), o script que impede o painel do executor de testes de interferir nos cliques e o ajuste em `tools/run_tests`. Condições: PR isolado, revisão independente, CI completo, conferir main, combate e inventário em 1152x648, 1440x900 e 1920x1080, sem enfraquecer testes nem esconder falha real. Nada além disso (controles, resolução-base, regras, saves).
5. **Cancelar coleta.** O defeito (cancelar a coleta derrubava a fabricação) ganha correção própria com teste de regressão, separada da escala.
6. **Progressão: planejamento, não implementação** (seção abaixo).
7. **Próximo relatório**, quando a escala entrar e houver marco novo: main e CI; Prova 1; economia e progressão; integração visual; Inventário 2.0; próximas dependências; decisões que pedem o aceite dele.

## Relatados pelas frentes (ditos no chat delas; não no do Maestro)
- **Arte:** guerreira aceita no visual; salto "ta perfeito"; armaduras fora do jogo; matriz inicial de 10 materiais; depois do piloto de ferro pesado, "Pano e couro"; sobre o pano, "quero ver o pano quando ficar pronto".
- **Interface:** Inventário 2.0 "Aprovo o visual" e passa a ser o padrão depois de integrado e validado, com o antigo de alternativa por um tempo; Mercado 2.0, proposta A e "Telas aprovadas" (desenho), sem preços de outros povoados e sem gerador de contratos; oficina, formato B (quadro de receitas); coleta, formato 2 (cartão no canto). Escolha de formato não é aceite de tela.
- **Coleta:** o tempo passará a variar com ferramenta e perícia "Depois, com ferramentas" (junto da P45); sem fórmula.
- **Economia:** "Aceito as quatro" (regra da fundição e lenha em ramo isolado, sem integrar; estudar a volta do dinheiro antes da forja; números da P22 só no ramo de demonstração; baú depois) e "Aprovo a decisão da lenha". Correção da frente: os 99,8% das moedas do E1 são de moradores **e** comerciantes (só moradores: 90%).

## Direção de progressão (resumo das palavras dele)
- Materiais, como famílias possíveis de equipamento e recurso: tecido reforçado, couro, osso, cobre, bronze, ferro, aço, obsidiana, mithril, cristal.
- Elementos, como estilos e especializações (não escala linear): terra, vento, água, fogo, gelo, relâmpago, natureza, sombra, luz, éter.
- Armaduras leves, médias e pesadas. Qualidade de fabricação, raridade e encantamento são conceitos separados.
- Não autoriza trinta armaduras, dez cadeias novas nem magia no v0.1. Não mudar os dez bens nem as quatro cadeias de referência; nenhum campo de save, regra de combate ou espaço de equipamento por antecipação.
- Donos: economia, regras de materiais, obtenção, progressão e equilíbrio; arte, visual e equipamento modular; interface, apresentação ao jogador; Maestro, compatibilidade, dependências e momento.
- Ordem: (1) primeiro ciclo de combate validado; (2) bloqueios graves de economia e fabricação; (3) integração visual de personagem e equipamento; (4) piloto pequeno e mensurável de material, com contrato aprovado; (5) magia e encantamento nas expansões.

## Verificação curta de compatibilidade (Maestro, 08/12)
**Onde cai no que já existe**

| Parte | Lugar | Hoje |
|---|---|---|
| Bens, receitas, produção, mercados | Fase 3 | em curso |
| Progressão por uso | LW-147 | em implementação |
| Equipamento, qualidade, durabilidade | LW-148 | em implementação |
| Efeito de arma e armadura no combate | LW-150 a LW-156 | LW-152 concluída; o resto em implementação (combate em rascunho) |
| Aprender com instrutor | LW-161 | em implementação |
| Trajetória jogável | LW-184 | teste futuro |
| Magia, alquimia, encantamento | Expansão A | adiada |
| Talentos, pontos de atributo, redistribuição | Expansão B | adiada |
| Mundo ampliado (viagem, chuva, casa, criaturas) | Expansão D | adiada |

**Nomes a ajustar:** o pacote de progressão registrado é a Expansão **B**; a D é o mundo ampliado e não inclui o catálogo. O catálogo do v0.1 é compacto, com acréscimo só de dados (`docs/decisions/0018`, item 24; GDD 16.5: 5 a 6 armas e 3 a 4 níveis de armadura).

**Já cabe sem retrabalho**
- Qualidade é de cada peça e já vai no save; raridade é campo da definição do item (hoje sempre `common`).
- A peça salva guarda o `def_id`: material ou elemento postos na **definição** são dados e não mexem no save.
- O combate em rascunho já tem sem armadura, leve e pesada em dados; "média" é mais uma linha, com item e receita.
- A tabela item → peças visuais deve usar o id do item como chave: material novo vira item novo, sem mudar o montador.

**Pedirá mudança no seu tempo (não fazer agora)**
- Encantamento por peça: campo novo na peça salva, com contrato e compatibilidade com saves antigos.
- Elemento no combate: não há tipo de dano nem resistência; é regra nova de combate.
- Peça de cabeça: só existem os espaços `weapon` e `armor`, e o montador não tem espaço de equipamento para a cabeça.
- Liga (bronze, aço): a receita da forja gasta **um** bem só; dois insumos pedem formato novo.
- Vários materiais na produção dos NPCs: cada local de produção tem uma receita (informado pela economia).
