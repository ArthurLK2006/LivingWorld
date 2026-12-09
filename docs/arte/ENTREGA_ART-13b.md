# Entrega ART-13b: guerreira em peças e espada separada (frente artística → Maestro)

06/12/2026. PR em rascunho, sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Atende ao `docs/operacao/PEDIDO_ARTE_PREVIA_3D.md` (prévia 3D do inventário); nada aqui liga a guerreira ao jogo.

## 1. PR e commit
PR em rascunho · ramo `art-13b-guerreira-pecas` (base `7a9e504`, o `main` com o ferreiro) · código `4ec831c` · teste do controle negativo `f90ccd5` · o commit de documentos (este arquivo e o cabeçalho da 13a) vem depois.

## 2. Arquivos alterados
- Ativos novos: `assets/characters/lwae/guerreira/` com `head`, `hair`, `eyebrow`, `torso_arms`, `legs`, `boots` e `espada_larga` (`.glb` e `.import`); 1,4 MB no total.
- Editor: `tools/visual/lwae/lw_post_import.gd` (passa a manter a malha de sombra e a compressão de atributos quando o importador as gera: a espada importada tem as duas e as malhas com esqueleto não as têm hoje no Godot 4.7.2; era um menor da revisão da 13a).
- Teste novo: `tests/unit/test_character_pieces_guerreira.gd` (13 testes).
- Docs: `docs/arte/MANIFESTO_LICENCAS.md` (seção 8: SHA-256 dos 7 arquivos), `docs/arte/ENTREGA_ART-13a.md` (cabeçalho e um menor) e este arquivo.
- Nada em `src/`, `data/`, simulação, economia, ponte, saves, profissões ou rotinas.

## 3. Contratos afetados
- Nenhum. O catálogo público NÃO ganha linhas da guerreira: acrescentar um traje à tabela mudaria a roupa sorteada dos NPCs femininos (a escolha é determinística). O teste monta a guerreira com o catálogo real mais quatro linhas feitas na memória (`lwae_guerreira`, `guerreira`, `guerreira_cabelo`, `guerreira_sobrancelhas`); quando o Maestro quiser a guerreira no catálogo (V2a), copia essas linhas.
- O `CharacterAssembler` monta as seis peças sem mudança (esqueleto da primeira peça, pele por nome de osso, `swap_part` por peça).

## 4. Asset e licença
- Obra própria gerada por script do projeto sobre o corpo CC0 da Quaternius Universal Base Characters (seção 7.1 do manifesto); sem texturas (cor por vértice, ligada pelo mesmo pós-importador do ferreiro); aparência da guerreira R2, referência oficial aprovada por Arthur em 04/12/2026. Arquivos-mestres, receitas e a engine ficam FORA do repositório.
- Pedido x entrega: seis peças (`torso_arms`, `legs`, `boots`, `head`, `hair`, `eyebrow`), 65 ossos na mesma ordem, uma superfície cada, no repouso; espada separada, sem pele, +Y para a ponta, com a **origem no ponto que a mão segura** (pomo 6,5 cm abaixo, ponta a 1,265 m; o cabo vai de 1,5 a 13 cm acima da origem, então o ponto seguro fica perto da base do cabo e o meio geométrico do cabo está 6 cm acima: trocar isso é só mudar o deslocamento e o encaixe); personagem inteiro com 9.042 triângulos (5.966 tronco e braços, 1.274 pernas, 744 botas, 458 cabeça, 568 cabelo, 32 sobrancelha) e 9.220 com a espada, abaixo do teto de 10 mil; altura 1,783 m (topo do cabelo); SHA-256 e licença no manifesto.

## 5. Testes
- `test_character_pieces_guerreira.gd`: 13 de 13, 207 asserts. Cobre: as seis peças (65 ossos, mesma ordem, uma superfície, cor de vértice em sRGB, sem UV nem textura), a montagem real pelo montador com o orçamento de triângulos, cada peça no seu espaço, altura e escala (uma figura no dobro do tamanho reprova), a sola no repouso (as botas ficam 8 mm abaixo do chão; o limite do teste é 1 cm), o contrato do pé do montador (idle e walk), o teto da sola deformada por clipe, a troca e a retirada de peça, a espada rígida (com a malha de sombra), a empunhadura nos três clipes, o controle negativo do encaixe antigo e a convenção das 16 posições (exemplo feito à mão, leitura direta e a direção da lâmina no idle) com o `BoneAttachment3D`.
- A empunhadura é conferida em 24 quadros de idle, walk e jog pelo oco do punho fechado (círculo pelas juntas de cada dedo, raio de 2,46 cm): eixo do cabo a menos de 12° do eixo do punho (o ajuste é 10°), origem da espada a menos de 5 mm do centro do oco, espada a mais de 2 cm acima do chão. **Com a empunhadura da versão 1 (o `soquete_v1` aprovado na primeira prova, o do "antes" das imagens) a mesma conferência reprova** (teste próprio, controle negativo, com a malha original da espada): o cabo fica a 82° do eixo do punho, a origem a 3,8 cm do oco e a espada entra 9,8 cm no chão. É o mesmo tipo de defeito que Arthur apontou no martelo do ferreiro, o cabo fora da mão.
- Pós-importador: teste novo, com malha sintética, e a espada importada de verdade guarda a malha de sombra e a compressão; o ferreiro foi reimportado do zero com o script novo e seus 7 testes passam; um GLB não reimporta só porque o script mudou (verificado). Clone limpo do commit de código (importação do zero, duas vezes): os 3 testes de arte passam (guerreira, ferreiro e catálogo de ativos) e o Godot não reescreveu nenhum arquivo versionado.
- `tools/check_all` no commit de código `4ec831c`: VERDE (436 scripts, 3.436 testes, 3.428 passando, 8 pendentes por falta do ativo do Ice Warrior, que fica fora do Git; 392.011 asserts). A primeira execução ficou VERMELHA por um aviso de divisão inteira no teste novo (o projeto exige zero avisos de compilação e proíbe `@warning_ignore`); corrigido antes de `4ec831c`. O commit `f90ccd5` só troca o controle negativo do teste (13 de 13, 207 asserts, varredura de avisos sem avisos); o CI do PR roda no commit final.
- Sem janela do Godot (regra do projeto: janela só com autorização de Arthur para aquela execução): as imagens que acompanham o PR são renderizações Blender (Workbench) das mesmas peças com as poses do jogo.
- Revisão independente (revisor de contexto novo, só leitura, sobre o diff): sem item bloqueante; os achados (texto, teto da sola por clipe, controle negativo do encaixe da versão 1, convenção das 16 posições e malha de sombra da espada) foram tratados antes do commit de código.

## 6. Desempenho disponível
- 6 malhas por figura (uma por peça) mais a espada; 9.220 triângulos; 1,4 MB; sem texturas.
- Não medido no jogo (sem janela, sem GPU). A prévia do inventário mostra uma figura só.

## 7. Pendências técnicas
- **Empunhadura só vale para o idle.** Medido em Blender (corpo deformado pelos clipes do jogo, 6 quadros por clipe): idle 0 de 6 quadros com guarda ou lâmina atravessando o corpo; walk 3 de 6 (até 22 faces da espada); jog 6 de 6 (até 24 faces, e em parte do ciclo a lâmina cruza cabelo e cabeça). Mais de 2 mil combinações (lado, ponto do cabo, inclinação, rolagem) não acharam uma sem choque nos três clipes: a guarda de 36 cm cruza a saia e o braço quando a mão balança. Caminhos: um soquete por estado, que a 13a já anotava (no jog sozinho existem combinações limpas, por exemplo inclinação 20° e rolagem 30° com a mão 4 cm mais perto da guarda; no walk a melhor ainda cruza 2 de 6 quadros) ou os clipes de combate/porte `Sword_*` da UAL completa (o subconjunto do repositório só tem idle, walk, jog, talk, interact e pick_up). A espada NÃO deve ser aprovada em movimento.
- **O montador ainda não prende arma à mão** (V2b). O encaixe de porte (`CARRY` no teste, 16 números por linha, malha da espada para `hand_r`, como filho de um `BoneAttachment3D`) é uma proposta de dado; o formato é decisão do Maestro. Soquete de combate: não entregue (sem clipes).
- **Sola sem trava de chão no montador.** O osso do pé segue o contrato do montador (2 cm), mas a sola das botas deformada afunda 2,0 cm no idle, 3,4 cm no walk e 0,3 cm no jog (o ferreiro afunda no máximo 0,5 cm porque a figura inteira usa a trava de chão com pontos de contato). O teste guarda um teto por clipe (o medido mais 5 mm); a correção é do montador (passar `ground_lock` e `ground_points` ao `CharacterRetarget`); os pontos de contato das botas saem da malha quando o Maestro pedir.
- Só a base aprovada: as variações leve e pesada da armadura (receitas existem na engine) esperam a decisão visual de Arthur; hoje só há `item_sword`, `item_armor_light` e `item_armor_heavy` nos dados. O que mostrar enquanto a pesada não tem visual aceito: seção 10.
- Cor: mesma ordem do ferreiro (8 bits ainda linear antes do sRGB; tons escuros diferem até 11/255 da conversão direta).
- A espada da engine foi deslocada em +12,5 cm ao longo de Y (script fora do repositório) para a origem cair no ponto seguro; os bytes do repositório são os do manifesto.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Aceite visual das peças e da empunhadura em idle (imagens no PR).
2. Decidir como tratar walk e jog com a espada (soquete por estado ou clipes de combate).
3. Aprovar a guerreira como linha do catálogo público quando o Maestro tiver o V2a.
4. Merge.

## 9. Possíveis conflitos
- `docs/arte/MANIFESTO_LICENCAS.md` (seção 8, fim do arquivo) e `docs/arte/ENTREGA_ART-13a.md` podem receber edição de outros PRs de arte; `tools/visual/lwae/lw_post_import.gd` só muda aqui.
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0 (conferir os PRs abertos antes do merge).

## 10. Armadura pesada sem visual aceito: estado provisório (proposta P49 · 09/12/2026)
**PROPOSTA da arte.** Quem decide é Arthur; ligar ao jogo é do Maestro, depois da Prova 1. Nada aqui muda dados, regras, saves nem arquivos do jogo.

- **Regra (P48 e P49, 09/12).** Peça nova de equipamento só entra no repositório público depois do aceite visual específico de Arthur, com procedência e licença conferidas (seção 8 do `MANIFESTO_LICENCAS.md`); até lá fica isolada, fora do repositório. Sem visual aceito para a armadura pesada, não se mostra a leve como se fosse a pesada: usa-se um estado provisório, honesto e documentado, e o equipamento continua funcional.
- **Hoje no repositório:** só o conjunto aprovado da guerreira, que é o visual da armadura leve. A pesada e o estado sem armadura não estão publicados.
- **Proposta: "maquete" (recomendada).** Com `item_armor_heavy` equipado e nenhum visual aceito para ele:
  1. cabeça, cabelo, sobrancelha, pernas, botas e a arma ficam como estão; só a peça `torso_arms` (tronco, gola, ombros, mangas, braçadeiras, luvas, cinto, bolsas, baldrico, painel e saia: uma malha só, com um material e cor por vértice) troca de aparência;
  2. as malhas dela recebem um material único e neutro de maquete: cinza-pedra fosco, sem cor de vértice e sem detalhe (por exemplo albedo `#8C8A86`, rugosidade 1, não metálico). Lê-se de relance como peça sem acabamento, e não como a leve. A pele dos braços também fica cinza, porque a cor vem por vértice na mesma malha;
  3. sem modelo novo, sem triângulo novo e sem arquivo fora do aprovado: o ponto de ligação é o gancho `CharacterAssembler.set_paint` (peças montadas ou trocadas daqui em diante) ou `CharacterPainter.apply` (o que já está montado); filtrar o `torso_arms` fica com quem liga. Não testado no Godot;
  4. a interface mostra nome e números da armadura pesada normalmente e uma nota curta de visual provisório no cartão e na prévia 3D (texto e lugar: Maestro e UX/UI);
  5. o equipamento funcional não muda: continua equipável, com o mesmo peso e a mesma defesa. É só apresentação.
- **Recusado.** (a) A leve no lugar da pesada, ou a leve com ombreiras: é o que a P49 proíbe. (b) Sem armadura visível: parece que a equipagem falhou e obriga a publicar antes o estado sem armadura, que espera o aceite específico (P48). (c) Esconder o personagem ou trocar por ícone: perde a prévia 3D com equipamento real.
- **Guarda contra o engano (para quem liga).** Teste sem janela: com a pesada equipada e sem visual aceito, o material do `torso_arms` é o de maquete e difere do da leve; com a leve equipada, é o aprovado. Se a pesada passar a usar as peças da leve, o teste falha.
- **Fim do estado provisório.** Quando Arthur aceitar um visual da pesada (candidatos fora do repositório: ferro, pano e couro), a arte publica as peças num PR próprio, com SHA-256 e procedência na seção 8 do `MANIFESTO_LICENCAS.md` (obra do projeto sobre o corpo CC0, como a guerreira); o Maestro liga o visual aceito ao item (a tabela item → peças ainda não existe) e a maquete deixa de valer para ele. Esta seção é atualizada nesse momento.
- **Depende de Arthur.** (1) Aprovar a maquete como estado provisório, ou escolher outro; (2) qual visual da matriz será o da `item_armor_heavy`; (3) o aceite específico para publicar o estado sem armadura.
