# Kit de interface: identidade Clareira (atualizado em 14/12/2026)

Identidade visual compartilhada do Living World. Arthur escolheu a maquete **R3 "Clareira"** e o indicador **I1** em 11/12. Está implementada em rascunho (#377 o tema, #371 a coleta, #372 a oficina). **Vira padrão quando Arthur validar jogando.** Antes dela valia o "Livro do mercador" (08/12): a organização do Inventário 2.0 continua a mesma; o que mudou foi a aparência.

> **15/12/2026: o alvo visual mudou.** Arthur mandou uma imagem de inventário como alvo de todas as telas (`DIRECAO_VISUAL_B.md`). Este kit descreve a Clareira que está no código (#377, #371, #372) até a nova identidade ser implementada (ramo `ux-visual-b`); os valores abaixo serão trocados por ela.

Regra do Maestro: componente comum **nasce com o segundo uso**. Sem motor de interface paralelo, sem classe-base de tela.

## 1. Três níveis de interface (direção de Arthur, 14/12)

| Nível | Telas | Característica |
|---|---|---|
| Gestão | inventário, mercado, fabricação | completa, organizada, com a identidade inteira |
| Mundo | coleta, mineração, interações, andamento da forja | discreta, contextual e temporária, sem cartão fixo |
| Combate | vida, habilidades, inimigos (ainda não feito) | legível, dinâmica, resposta imediata |

## 2. Fundamentos

Valores no código: `src/presentation/ui/inventory2/inventory2_theme.gd` (`Inventory2Theme`).

| Item | Valor |
|---|---|
| Título | **Lora** peso 600 (OFL), 23; nome 18; carimbo 19; coluna 13 |
| Texto | **Figtree** 500 e 700 (OFL), corpo 14, pequeno 12 |
| Capa e moldura | verde-azulado `3a808a`, faixa `4f929a`, filete `cfe9e2`, lombada `2a5c64` |
| Páginas e janela | `fffdf7`; fundo `efe8da`; borda da folha `e0d7c2`; linha `d9d0bd` |
| Texto | `2b2b35`; título `245e66`; apagado `656270` |
| Destaque | verde `2e7d73` (seleção, progresso, foco) |
| Ação principal | coral `d9694a` (apontado `e27a5b`, apertado `c25638`, degrau `a2442b`) |
| Avisos | vermelho `bf3b30`; âmbar `c9820f`; ouro `9a610b` |
| Qualidade e raridade | comum `656270`, bem-feito `2e7d4f`, excelente `9a610b`; raro `2d5a8e` |
| Cantos (arredondados) | botão 9, painel 11, janela 24, cápsula 64 (px) |
| Espaços | margem 8, justo 4; página 16 x 10 (px) |
| Sombras | só onde algo se levanta: casa apontada ou selecionada e a janela |
| Véu | o mundo continua visível atrás da janela |

As texturas de couro e pergaminho e as letras IM Fell e EB Garamond ficaram **sem uso** (ainda no repositório).

## 3. Componentes

| Componente | Padrão | Onde está |
|---|---|---|
| Janela | capa verde-azulada, páginas claras, cantos 24, centralizada (900x570 a 1400x820) | `Inventory2Window`, `Inventory2Layout` |
| Botão principal | coral com degrau de 3 px; apertado desce 2 px | `Inventory2Theme.PRIMARY` |
| Botão comum | branco com linha fina; foco com película verde | tema |
| Abas e filtros | marcadores arredondados só em cima; pílulas | `Inventory2Layout` (ainda dentro do layout) |
| Busca | cápsula | tema (`LineEdit`) |
| Cartão de item | imagem, nome, estado, linhas chave/valor, botão principal | `Inventory2Card`; receita: `Workshop2Card` |
| Casa de grade e linha de lista | imagem, nome, quantidade, selo, quebrada | `Inventory2Tiles`, `Inventory2Ledger` |
| Dica ao pousar | papel claro, texto escuro | tema (`TooltipPanel`/`TooltipLabel`) |
| Barra de progresso na gestão | verde, pontas redondas | `Inventory2Nodes.bar` |
| Indicador no mundo | barra curta sobre o ponto, × para parar, "N de M", "+N" que sobe e some, aviso curto | `ui/world_activity/activity_indicator.gd` (coleta e forja) |
| Ícones | imagem por id em `assets/ui/itens/` (provisórias); sem imagem, forma desenhada | `Inventory2Icon` |
| Teclas | desenhadas como tecla | `Inventory2Hints` |
| Confirmação | **ainda no estilo antigo** (`SaleConfirm`, `AbandonConfirm`); entra no Mercado 2.0 como peça única | `ui/market/` |

## 4. Estados

| Estado | Como aparece | Sem depender só de cor |
|---|---|---|
| Apontado / apertado | fundo claro esverdeado / botão desce | sim (posição) |
| Selecionado | borda verde de 2 px e fundo claro | sim (borda) |
| Foco do teclado | película e borda | sim |
| Equipada | selo redondo com marca | sim (forma) |
| Quebrada | palavra "quebrada" e imagem apagada | sim (palavra) |
| Indisponível | apagado, com texto ("em breve", motivo ou dica) | sim (texto) |
| Vazio | frase curta ("Nada para mostrar.") | sim (texto) |
| Aviso de limite | frase em vermelho; barra com o excesso depois da marca | sim (frase e marca) |

## 5. Retorno de cada ação

Proporcional à importância: apertar mexe o botão; ganhar recurso mostra "+N" com a imagem e some; parar ou afastar-se mostra uma frase curta; recusa fica na tela enquanto a causa durar; concluir na forja mostra a peça pronta e a tecla. O "+N" conta **só o que entrou de fato na mochila**.

## 6. O que ainda não existe

Controle de quantidade no estilo da identidade (o mercado usa o campo padrão do motor), selo de preço, confirmação no estilo Clareira, comparação de equipamentos no mercado, notificação geral (só o aviso no mundo) e tudo do combate.

## 7. Limpeza futura (pequena e separada, depois da validação)

`assets/ui/texturas/couro.webp` e `pergaminho.webp`, as letras IM Fell e EB Garamond (um teste ainda cita a IM Fell) e `gather2_card.gd` com `gather2_card_data.gd` (cartão antigo da coleta) não são mais montados pelo jogo. Manter as telas antigas enquanto as variáveis `LW_*_CLASSIC` forem a alternativa de segurança. Apagar arquivo pede autorização de Arthur.
