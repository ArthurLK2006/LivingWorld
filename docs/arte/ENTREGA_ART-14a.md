# Entrega ART-14a: encaixe de arma no montador, `attach_weapon` (frente artística → Maestro)

06/12/2026. PR em rascunho empilhado em `art-13b-guerreira-pecas` (#300), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só apresentação e só aditivo; nada aqui liga a guerreira nem a espada ao jogo.

## 1. PR e commit
PR em rascunho · ramo `art-14a-attach-weapon` (base `39caeb6`, a ponta do `art-13b-guerreira-pecas`) · código `6345d76f` · correções da revisão independente `bca05515` · o commit de documentos (este arquivo) vem depois.

## 2. Arquivos alterados
- `src/presentation/world_view/characters/character_assembler.gd`: três métodos novos (`attach_weapon`, `detach_weapon`, `has_weapon`), o nó `WeaponAttachment` e o campo `_weapon`; `clear()` também o limpa. Nada mais muda.
- Novos: `src/presentation/world_view/characters/weapon_attach.gd` (classe `WeaponAttach`, leitor do `.attach.json` versão 1) e `assets/characters/lwae/guerreira/espada_larga.attach.json` (a empunhadura de porte da espada larga, 16 números, 208 bytes).
- Teste novo: `tests/unit/test_weapon_attach.gd` (12 testes, 309 asserts).
- Docs: `docs/arte/CONTRATO_ATTACH_WEAPON.md` (contrato completo), UM parágrafo em `docs/modules/presentation.md` (autorizado pelo Maestro em 06/12), `docs/arte/MANIFESTO_LICENCAS.md` (a linha com o SHA-256 do `.attach.json`, que o teste de hashes exige para todo arquivo de `assets/characters/lwae`, e uma frase no parágrafo "Guerreira em peças") e este arquivo.
- Nada em `data/`, `src/sim`, `src/bridge`, `src/app`, economia, saves, profissões ou rotinas; o catálogo público não muda.

## 3. Contratos afetados
- `CharacterAssembler` ganha 3 métodos públicos (aditivo; contrato em `docs/arte/CONTRATO_ATTACH_WEAPON.md` e o parágrafo em `presentation.md`). `build`, `swap_part`, `play`, `is_playing`, `current_clip`, `clear` e `set_paint` mantêm assinatura e resultado sem arma presa; um teste compara o montador sem arma com as chaves do catálogo (idle, interact, jog, pick_up, talk, walk).
- Formato novo `<arma>.attach.json`, versão 1 FECHADA: `version`, `bone` e `transform` (16 números, linha a linha, da malha da arma para o osso, última linha 0,0,0,1, base ortonormal de determinante +1). Chave a mais, tipo errado, NaN, infinito ou número fora do float de 32 bits são recusados com mensagem.
- Ressalva registrada no parágrafo de `presentation.md`: a frase "o `CharacterAssembler` NÃO muda" da entrega 6 (figura inteira, Ice Warrior) continua valendo para aquela entrega.

## 4. Asset e licença
Nenhum modelo novo: só o JSON com a empunhadura da espada larga (obra própria, medida na ART-13b no punho fechado do jogo: cabo a 10° do eixo do punho e a menos de 5 mm do centro do oco). Os 16 números são os de `CARRY` do teste da ART-13b. SHA-256 do arquivo: `59e608ac63f1220812767e91a6e5bfc2634fa048a4cfb77742071782cf2647e5`, citado no manifesto.

## 5. Testes
- `test_weapon_attach.gd`: 12 de 12, 309 asserts. Cobre o arquivo entregue (os 16 números de `CARRY`), arquivos válidos (inteiros no texto inclusive) e arquivo ausente, 30 defeitos de arquivo recusados com mensagem (versão, osso, quantidade de números, última linha em 4 posições, base com escala, cisalhada ou espelhada, chave extra, tipos de item, `1e300`, JSON inválido e os dois casos logo fora da tolerância de 1e-3 da base; os dois casos logo dentro dela são aceitos), NaN e infinito com a posição do item, a estrutura montada (`WeaponAttachment` filho do esqueleto; `swap_part` não a toca), a pose da espada no mundo acompanhando o osso da mão em idle e walk (escala 1,0 e 1,2, tolerância 1e-4), o guarda de `res://` com uma cena 3D válida servida da memória, a cena que não é 3D sem nó órfão, recusa que não muda nada nem a arma já presa, trocar a arma (um só encaixe), `detach_weapon` (também sem arma), `build` e `clear` sem nó órfão, o `build` que falha mantendo personagem e arma, e o montador sem arma idêntico ao de antes.
- `tools/check_all` no commit `bca05515` (contém o código `6345d76f`): **VERDE** (`EXIT=0`). 437 scripts, 3.448 testes, 3.440 passando e 8 pendentes (os de sempre: faltam, fora do Git, os ativos locais do Ice Warrior), 392.322 asserts, 1.051 s. GDScript sem avisos de compilação (898 scripts verificados). O total do GUT lista ainda 1 aviso e 1 item obsoleto, de `test_interaction_npc.gd` (comparação float/int) e de `test_app_nodes.gd` (`wait_frames`), arquivos que não toquei.
- Revisão independente (revisor de contexto novo, só leitura, sobre o diff de `6345d76f`): sem defeito no código de montagem; 1 bloqueio, 3 achados importantes e 4 menores, **todos tratados em `bca05515`**. O bloqueio: o manifesto não citava o SHA-256 do `.attach.json`, que o teste de hashes do repositório exige para todo arquivo de `assets/characters/lwae` (o `check_all` ficaria vermelho; ele previu por hash, sem rodar o GUT). Importantes: o guarda de `res://` não era provado por nenhum teste, o caminho da cena que não é 3D não era medido contra nó órfão e a tolerância de 1e-3 da base não tinha casos de fronteira. Menores: recusas de forma que sobreviviam a mutantes, número finito fora do float de 32 bits (`1e300`) virando infinito na origem, `TYPE_INT` aceito sem ser alcançável e duas frases do contrato sobre log e `clear()`. Depois da correção, oito mutantes do código, um a um (sem o guarda de `res://`; cena que não é 3D sem `free()`; tolerância 0,4 e 1e-9; última linha checada só nas posições 12 e 15; sem o teto do float de 32 bits; `build` que limpa antes de validar; sem checar `attach` nulo), foram **todos mortos** pelo `test_weapon_attach.gd`; o que o revisor não pôde verificar sem Godot (compilação, GUT e a contagem de erros do motor nos literais `0e999`/`1e999`) está coberto pela execução verde acima.
- Sem janela do Godot (regra do projeto).

## 6. Desempenho disponível
Um `BoneAttachment3D` e uma malha rígida por personagem armado (a espada larga tem 178 triângulos); nenhum custo quando não há arma. Não medido no jogo (sem janela).

## 7. Pendências técnicas
- **O encaixe vale para a empunhadura de porte em clipes de braço pendurado** (idle, `Sword_Idle` e `Sword_Attack`: 0 colisões da espada com o corpo, medido em Blender nesta frente). No walk e no jog crus o braço balança e a espada cruza o corpo: o andar e o correr armados serão COMPOSTOS (braço direito do `Sword_Idle`) na ART-14c, sem outro encaixe.
- Pinte o personagem ANTES de prender a arma: `CharacterPainter.apply` percorre toda malha do montador, inclusive a da arma já presa (contrato, seção API).
- O montador ainda não tem clipes armados nem estados (ART-14b e ART-14c) nem trava de chão (PR próprio: a sola deformada afunda 2,0 cm no idle e 3,4 cm no walk).
- A espada não está ligada ao item `item_sword` nem ao jogo: a ligação (catálogo e cena do mundo) é do Maestro e da UX/UI; a UX/UI só vai CHAMAR `attach_weapon`.
- Arma nova = malha rígida (origem no ponto seguro) + `<arma>.attach.json` ao lado; nenhum código muda.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Aceite visual da empunhadura nova (imagens já enviadas na ART-13b) e, depois, do encaixe em movimento (quando a ART-14c compuser o andar).
2. Merge.

## 9. Possíveis conflitos
- `src/presentation/world_view/characters/character_assembler.gd` (3 métodos novos, o resto intacto): a ART-14c e a trava de chão também o tocam; a ordem prevista é 14a, 14c, trava de chão.
- `docs/modules/presentation.md` (UM parágrafo, com o aval do Maestro) e `docs/arte/MANIFESTO_LICENCAS.md` (uma linha e uma frase; o ART-14b mexe em outras partes do mesmo arquivo).
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0 (`src/presentation/ui/inventory2/**` é da UX/UI).
