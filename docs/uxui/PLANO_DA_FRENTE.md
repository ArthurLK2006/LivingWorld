# Plano da frente de UX/UI: panorama por interface e sequência (atualizado em 15/12/2026)

Proposta da frente `lw-uxui`. **Não substitui o roadmap do Maestro**, não registra aceite e não libera tela nenhuma. Os marcos de Arthur (M1 combate, M2 personagem, M3 inventário, M4 economia) seguem valendo. Complementos: `KIT_DE_INTERFACE.md`, `MERCADO_2.md`, `OFICINA_E_COLETA.md`, `PREVIA_3D.md` e `DIAGNOSTICO_DAS_INTERFACES.md`.

## 1. Como ler: as seis etapas (nunca contar uma pela outra)

| Etapa | Quer dizer |
|---|---|
| Desenho | escolhido por Arthur |
| Código | implementado e testado num PR (rascunho ou não) |
| Revisão | revisão independente do código |
| No `main` | integrado pelo Maestro |
| Ativo | ligado na cena; o jogador usa |
| Aceite | Arthur usou jogando e aceitou |

## 2. Panorama (14/12)

| Interface | Desenho | Código | Revisão | No `main` | Ativo | Aceite | Depende de | Próxima entrega |
|---|---|---|---|---|---|---|---|---|
| Identidade Clareira | R3 (11/12), **trocada em 15/12** | #377, rascunho | não | não | não | não | nada: vira etapa | o visual final passa a ser o B |
| Identidade B | imagem de Arthur (15/12), alvo visual; `DIRECAO_VISUAL_B.md` | `ux-visual-b`, começando | não | não | não | não | marca, abas e lista (seção 6 da direção) | inventário na nova aparência, depois arrastar para equipar |
| Inventário 2.0 (M3) | Livro (08/12), aparência agora R3 | no `main` no estilo do livro; R3 no #377, ajustado à maquete (14/12) | feita na junção | sim (#364) | sim; `LW_INVENTORY_CLASSIC=1` volta ao painel antigo | não | #377 | jogar com o R3 |
| Coleta (M4) | barra sobre o recurso, I1 (11/12) | #371, rascunho, com o #376; vale com a regra uma a uma e metade do tempo (#383) | 14/12, achados corrigidos | não | não (tela antiga) | não | avaliação | na versão de teste |
| Oficina (M4) | quadro B (08/12), aberta (11/12) | #372, rascunho (inclui o #371) | 14/12, achados corrigidos | não | não (tela antiga) | não | #371 antes | na versão de teste |
| Mercado de hoje com Clareira (M4) | "Sim, só o visual" (14/12, relatado pelo Maestro) | #382, rascunho (inclui o #377) | não | não | não (tela antiga) | não | #377 | na versão de teste, depois de #371 e #372 |
| Mercado 2.0 (M4) | balcão A (08/12) + Clareira | não | não | não | não (tela antiga) | não | inventário, coleta e oficina avaliados; peso unitário (U2) | peças comuns, com liberação do Maestro |
| Prévia 3D e equipamento (M2) | não | não | não | peças da Arte, desligadas | não | não | catálogo e ligação item → peça (Arte, Maestro) | depois do mercado |
| HUD de combate (M1) | provisório | frente do Maestro | | | | não | Maestro | identidade depois do mercado |
| Perícias, NPCs, diário, mapa, menus | não | telas simples de hoje | | sim | sim | não | roadmap | por último |

**Retorno de Arthur (14/12, relatado pelo Maestro, depois de jogar sem as três telas novas):** inventário, mercado, oficina e coleta ainda não têm a cara que ele quer; a coleta é demorada e os itens não entram aos poucos. A coleta aos poucos foi decidida depois (seção 4); para as telas, nenhuma alternativa antes de ele definir o "como".

**Depois (14/12, relatado pelo Maestro):** o inventário que ele viu era o anterior ao R3; a versão de teste nova (tema, oficina, barra e mercado) ainda não foi comentada. Com o sim do Maestro, o #377 recebeu nove ajustes de aparência para ficar como a maquete (títulos e filetes, cantoneiras e fita, abas, ✕, casas "em breve", sombra, selo de equipado, número de qualidade e ficha). Esperam a opinião de Arthur: a barra de dicas com o botão "Fechar" no rodapé, o texto de peso e capacidade e o aviso "Imagem de exemplo (3D depois)".

## 3. Sequência (pedida por Arthur em 14/12)

Antes de tudo (prioridades de 14/12, item 18): fechar a primeira experiência de RPG completa e jogável, **sem ampliar o escopo** e sem novas alternativas visuais; o Mercado 2.0 só começa depois.

0. **Atenção (15/12):** Arthur trocou o alvo visual (`DIRECAO_VISUAL_B.md`). Coleta e oficina continuam como estão (comportamento); a aparência delas segue o inventário B depois que ele existir.
1. **Consolidar Clareira, inventário, coleta e oficina:** uma única versão de teste (a do Maestro, sem push) com #377, #371 e #372; avaliação de Arthur; correções; junção na ordem **#377, #371, #372** só com a aprovação dele; telas antigas como alternativa (`LW_*_CLASSIC=1`) por um tempo.
2. **Mercado 2.0** (`MERCADO_2.md`, seção 9).
3. Prévia 3D, personagem, equipamentos e atributos.
4. HUD de combate, barras de habilidades e retornos.
5. Profissões, aprendizado, progressão, materiais, poderes e encantamentos.
6. NPCs, contratos, diário, mapa, exploração, menus, configurações e telas estratégicas.

Etapas podem andar em paralelo quando não disputam arquivos com o Maestro, a Arte ou a Economia. Sem datas: o ritmo se mede por entrega jogável.

## 4. Coleta: uma unidade por vez (aprovado em 14/12)

- Arthur, no chat do Maestro (14/12; `DECISOES_ARTHUR_08-12.md`, item 19, ramo `docs-decisoes-14-12`): cada unidade entra na mochila assim que colhida ("Sim, uma a uma"). A Economia implementa (muda o contrato 18.10); a UX só confere que a barra mostra o "+1" a cada unidade e o "N de M" certo, sem outra mudança de tela.
- No `main` desde o #383: cada unidade entra quando se cumpre, e a coleta leva metade do tempo (Arthur: "Sim, pela metade"; madeira 5 minutos de jogo, minério 7; fabricação igual).
- Em aberto: animação ao coletar (Arte).
- Tempo por ferramenta e perícia: depois das ferramentas melhores (P45).

## 5. Dependências e pedidos

| A quem | Pedido | Situação |
|---|---|---|
| Maestro | juntar as três telas na versão de teste e, depois do aceite, no `main` | pedido 14/12 |
| Maestro | U2: peso unitário de cada bem negociado na leitura do mercado | aberto |
| Maestro | U3: guerreira num catálogo e ligação item → arma e armadura (`PREVIA_3D.md`) | aberto |
| Maestro | U4: vida atual e máxima do jogador na leitura do combate | aberto |
| Arte | miniaturas oficiais; peças trocáveis (inclusive armadura pesada e sem armadura); animações de coleta e fabricação; efeito simples de ganho e conclusão | 15/12: ícones da espada e das armaduras leve e pesada entregues e, segundo a Arte, aprovados por Arthur; estão no #377 (o jogo usa sozinho o PNG oficial `assets/ui/itens/<id>.png`). Sem ícone novo pendente da Arte. Imagem de exemplo da personagem segue provisória |
| Economia | avisar antes de mudar leituras ou criar bem | 14/12: mercado novo (#387–#389) ainda desligado; o preço de venda já vem calculado. Um aviso de por que ele caiu seria texto novo: decidir com Arthur quando ligar |
| Arthur | avaliar a versão de teste (mercado respondido em 14/12: só o visual na tela de hoje; coleta uma a uma aprovada) | aguardando |

## 6. Regras desta fase

- Sem pilhas novas, sem proposta visual nova, sem refatoração grande; peça comum só nasce no segundo uso.
- Janela do Godot só com autorização de Arthur para aquela execução; o resto roda sem janela (o que **não** prova a qualidade visual).
- Custo adicional **zero**.

## 7. Relatório a Arthur (formato de 09/12)

Oito pontos, em linguagem simples: 1 onde estamos; 2 o que estamos construindo; 3 o que avançou desde a última entrega; 4 o que já dá para usar no jogo; 5 o que falta para a próxima entrega jogável; 6 bloqueios reais; 7 o que a UX fará em seguida; 8 decisões que dependem dele. Commits, testes, mutantes e medidas ficam nos PRs. Pedidos às outras frentes vão por mensagem curta (`MAESTRO.md` §9).
