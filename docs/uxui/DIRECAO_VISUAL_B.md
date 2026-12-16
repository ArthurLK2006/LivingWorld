# Direção visual B (Arthur, 15/12/2026)

Registro do que Arthur decidiu em 15/12 ao mandar uma imagem de inventário. **Vale como alvo visual, não como aceite da implementação.** Substitui a identidade "Clareira" (R3, 11/12) no que ela decidia. A imagem não está no repositório (público); fica só no computador de Arthur e no meu, em `~/LivingWorld-UX-Referencias/direcao_b_inventario_15-12.webp`.

## 1. O que Arthur decidiu

Ele partiu do inventário que o jogo tem hoje, melhorou numa imagem e disse que é "exatamente isso que eu busco". O que a imagem traz e ele quer:

| Parte | Decisão |
|---|---|
| Identidade | a mesma organização e o mesmo acabamento **para todas as telas** do jogo |
| Barra de cima | Inventário, Equipamentos, Habilidades, Missões, Mapa, Diário (e talvez Estatísticas, ou outra coisa útil); serve para pular entre telas com o mouse ou as setas, além dos atalhos de tecla (ex.: M abre o mapa) |
| Título central | a placa que diz "Opção B" passa a dizer **Inventário** |
| Marca | o "Living World" do canto de cima à esquerda **pode ser a marca definitiva** (decide Arthur, com a Arte) |
| Equipamento | prévia da personagem, casas Cabeça, Ombros, Capa, Tronco, Arma, Mãos, Pernas, Botas |
| Atributos | Vida, Defesa, Ataque e Movimento ficam; talvez ganhem companhia (na mochila ou na barra de cima) |
| Mochila | Tudo, Equipamentos, Consumíveis, Recursos, Missão (itens de missão); ordenar, buscar, grade e ficha embaixo |
| Equipar | **arrastar** a peça da mochila até a casa dela (mãos, pernas...) |

## 2. O que sai da imagem

- "Opção B" (vira Inventário).
- Tudo que parece controle de videogame: os botões LB e RB, a faixa de baixo com A, X, Y, LT, RT, B e o "A" dentro do botão Equipar. Arthur joga no computador.

## 3. O que não entra (regra "não inventar")

- **Números de Vida, Defesa, Ataque e Movimento**: o jogo ainda não tem combate. As quatro casas aparecem como na imagem, mas com "—" até a simulação fornecer o valor. A imagem mostra números de exemplo.
- **Telas que não existem** (Habilidades, Missões, Mapa, Diário, Equipamentos, Estatísticas): a barra mostra o nome, apagado e com "em breve". Nenhuma tela é inventada para preencher.
- Só aparecem itens e bens que o jogo tem.

## 4. Ferramentas com níveis (pedido para a Economia, não é da interface)

Arthur quer ferramentas que progridem como as armaduras: picareta de pedra, machado de pedra e assim por diante, **cada uma um item separado** (não um conjunto "Ferramenta" com tudo junto), comprada ou fabricada, cada nível pedindo minérios novos. Hoje o jogo tem um único bem "Ferramenta". A interface vai mostrar o que os dados disserem; a lista, os níveis e as receitas são da Economia (que está pausada nisso até o aceite da primeira experiência).

## 5. Como a frente vai fazer

1. Ramo novo `ux-visual-b`, empilhado sobre o #377 (rascunho: PR #393): o #377 deixa de ser o visual final.
2. Primeiro o inventário, em duas entregas: aparência e estrutura; depois o arrastar.
3. Componente comum nasce com o segundo uso (regra do Maestro): nada de kit antecipado. Coleta, oficina e mercado adotam a identidade quando o inventário estiver aceito.
4. Imagens da Arte entram pelo manifesto de licenças; o que for desenhado em código fica como provisório. A marca "Living World" é recriada em código até a marca da Arte entrar no jogo (a Arte entregou a marca-base em 15/12, PR #399, ainda sem uso).
5. Sem janela do Godot: a conferência é a árvore de controles redesenhada ao lado da imagem. Uma foto real da tela só com autorização de Arthur para aquela execução.

## 6. Em aberto (decisão de Arthur)

- Marca: a Arte desenhou a base e Arthur respondeu "Serve como base" (15/12, relato da Arte; PR #399). Falta o nome comercial definitivo (segue provisório) e o aval do Maestro para publicar a marca e para trocar a desenhada em código.
- O que cada aba da barra de cima mostrará quando existir (principalmente "Equipamentos", que hoje já está dentro do Inventário) e se entra "Estatísticas".
- A lista (livro-razão) continua como alternativa à grade? A imagem só mostra a grade; por ora ela fica como botão pequeno.

## 7. Estado da implementação do inventário (15/12)

Em rascunho no PR #393 (ramo `ux-visual-b`, empilhado sobre o #377). **Sem aceite de Arthur à implementação**; nada disto está no jogo até o Maestro integrar.

- **Identidade B só no inventário.** Classes novas: `Inventory2ThemeB` (tema), `Inventory2Glyphs` (ícones vetoriais desenhados em código), `Inventory2Backdrop` (placa e faixas), `Inventory2Brand` (marca provisória). A Clareira (`Inventory2Theme`) fica intacta para coleta, oficina e mercado, que ainda não migraram.
- **Tela.** Barra de abas no alto (só "Inventário" abre; as outras aparecem desligadas, com a dica "Em breve"), placa central "Inventário", páginas cor de creme com cantos de cobre, oito cartões de lugar em volta da personagem (nome da peça, "Vazio" ou "Em breve"), atributos com "—", carga com barra e moedas. Mochila com ordenar, busca, filtros (inclui "Missão"), grade e ficha. Sem barra de dicas e sem botões de controle de videogame. O modo Lista (livro-razão) segue como alternador pequeno, vestido com o estilo B.
- **Janela.** O conteúdo pede 889 x 544 e cabe no mínimo de 900 x 570 (`Inventory2Window.MIN_SIZE`).
- **Arrastar e soltar.** Peça da mochila até o cartão do lugar que a serve: equipa (havendo outra no lugar, troca). Peça do cartão até qualquer ponto da página da mochila (grade, casas vazias, ficha): guarda. Bem (pão, madeira...) não se arrasta; lugar vazio ou "Em breve" não leva nada; lugar errado e o próprio lugar da peça não aceitam. Nenhuma regra nova: o soltar chama o `equip` e o `unequip` de hoje, então peça quebrada e jogo pausado valem como no botão Equipar. Com a peça no ar, os cartões que a aceitam ganham a beirada verde. No modo Lista não há cartões de lugar, então o arrastar vale na grade.
- **Conferência sem janela.** Testes unitários `test_inventory2_*` (inclui `test_inventory2_drag`, com o mouse de verdade num `SubViewport`), integrações do inventário e a jornada do jogador. A aparência vista foi conferida pela árvore de controles redesenhada ao lado da imagem, não por foto da janela.
- **Fica no código sem uso na tela:** `Inventory2Hints` e as chaves `ui.inventory2.hint.*` (a barra de dicas saiu). Apagar é decisão do Maestro com Arthur.
- **Imagens da Arte em rascunho (15/12).** Ícones dos dez bens no PR #398 (o inventário já usa `<id>.png` antes do `_provisorio`, então a imagem troca sozinha quando entrar) e a marca-base no PR #399 (sem uso ainda; trocar a marca de `Inventory2Brand` pela imagem é um commit pequeno, só com o aval do Maestro). "Aprovar os dez" e "Serve como base" são relato da Arte, sem registro próprio.
- **Falta:** foto real da janela (precisa da autorização de Arthur para aquela execução); migrar coleta, oficina e mercado, só depois do aceite do inventário; as decisões da seção 6.

## 8. Coleta no visual B (escolha de Arthur, 15/12/2026)

Arthur escolheu a **opção 1, a cápsula verde-azulada** (resposta direta "Opção 1" à frente UX/UI, 15/12/2026 à noite), entre duas pranchas só de imagem; a outra era uma plaquinha creme. A prancha fica só local (o repositório é público). O #371 segue como está: a pintura entra em PR separado, o #407 (ver o último item).

- **Comportamento e dados não mudam** em relação ao que ele escolheu em 11/12 (I1): barra curta sobre o recurso, sem cartão fixo; × para parar; "N de M"; aviso curto; "+N Bem" que sobe e some. Mesmos tamanhos, tempos e textos de hoje (`ActivityIndicator` e `pt_br.json`); muda só a pintura.
- **Cápsula da barra:** fundo verde-azulado da barra de abas (`NAV`, levemente translúcido) com filete `NAV_EDGE`; trilho mais escuro; enchimento dourado do tema (`GOLD`) com brilho; contagem "N de M" em `NAV_TEXT` (seminegrito na prancha; no jogo, o peso do tema de fonte que a tela da coleta usar); × em círculo de cobre (`COPPER`, aro `COPPER_DARK`) com a cruz em creme (`BANNER_TEXT`).
- **Aviso curto** (por exemplo "Você ficou com 1 de 3."): pílula verde-azulada com filete de cobre e texto `NAV_TEXT`. Essa mensagem (`ui.gather.short`) só aparece quando a entrega vem menor que a anunciada; "você se afastou" e "coleta cancelada" são outras mensagens e ficam como estão.
- **"+N Bem":** o ícone oficial do bem (`assets/ui/itens/<id>.png`, da Arte) dentro de um medalhão creme (`PAGE`) com aro de cobre; o texto em creme-dourado com contorno escuro, para ler sobre qualquer cenário.
- **Cores** (`Inventory2ThemeB`, PR #393): `NAV` 153e40, `NAV_EDGE` 2f7068, `NAV_TEXT` f4ead2, `GOLD` f6c767, `COPPER` c47a3c, `COPPER_DARK` 6e3d1c, `PAGE` fdf0dc, `BANNER_TEXT` fff8e6.
- **Em andamento (16/12/2026):** Arthur mandou começar já ("Começar já"). A pintura vive no `ActivityIndicator` (ramo `ux-coleta`, PR #371) e entra no PR separado #407 (ramo `ux-coleta-b`, rascunho, empilhado no #371), com as cores de `Inventory2ThemeB` copiadas como constantes e sem depender do #393. Falta o aceite de Arthur olhando na janela, junto das telas do inventário B; a fonte passa a ser a do tema B quando o #393 estiver no `main`. Vale a regra de não inventar: nenhum dado, tempo ou texto novo.
