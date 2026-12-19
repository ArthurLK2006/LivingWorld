# Manifesto de licenças da interface (`assets/ui/`)

Origem, licença, tamanho e SHA-256 de **todo** arquivo versionado em `assets/ui/`. O teste `tests/unit/test_ui_assets_manifest.gd` falha se um arquivo ficar sem registro, mudar de conteúdo ou sumir. Os `.import` são gerados pelo Godot e não entram na tabela.

Total: **46 arquivos, 5.358.444 bytes** (letras 2.082.052; imagens de itens 2.449.519; imagens da personagem 418.028; texturas 47.980; marca 360.865).

## 1. Letras

Download autorizado por Arthur em 07/12/2026 ("Autorizo"), só estes três arquivos e os textos de licença, do repositório oficial `github.com/google/fonts`, commit `1179807583d55291a13604e30b6affd988d08bb4` (pastas `ofl/imfellenglishsc/` e `ofl/ebgaramond/`). Licença **SIL Open Font License 1.1** (uso comercial e distribuição junto do jogo permitidos; a letra não pode ser vendida sozinha). Os bytes das letras são os do repositório de origem; só o nome da EB Garamond perdeu os colchetes (`EBGaramond[wght].ttf` e `EBGaramond-Italic[wght].ttf`).

- IM Fell English SC: Copyright (c) 2010, Igino Marini. Nome reservado: "IM FELL English SC".
- EB Garamond: Copyright 2017 The EB Garamond Project Authors.
- `OFL-IMFellEnglishSC.txt`: única mudança, fim de linha de CRLF para LF (original: 4.452 bytes, SHA-256 `2a3ca501fc4d5efcad9798531e3e06962b1e20c60e464f6cbd6c17630112c773`).
- A TTF do IM Fell traz "© 2007" no seu campo de nome, e o texto da licença do repositório de origem diz 2010: inconsistência do original, mantida. Ao exportar o jogo, os dois `OFL-*.txt` vão junto (créditos).
- **Origem conferida em 09/12/2026** (Maestro, só metadados do GitHub, sem novo download): o SHA-1 de blob git de cada letra e do `OFL-EBGaramond.txt` é idêntico ao do repositório de origem no commit fixado; o `OFL-IMFellEnglishSC.txt` é idêntico depois de restaurar o fim de linha CRLF.

| Arquivo | Bytes | SHA-256 | Licença |
|---|---|---|---|
| `assets/ui/fontes/IMFeENsc28P.ttf` | 183932 | `102324fb5434bb5da7963533426b0ad44c85bbc9e7755067535c9d11464a176b` | OFL 1.1 |
| `assets/ui/fontes/EBGaramond-wght.ttf` | 851176 | `ef9512f92f6d579e5dc75af59a5a4b1b8b47d2eda89e00b954d44520e5369027` | OFL 1.1 |
| `assets/ui/fontes/EBGaramond-Italic-wght.ttf` | 754468 | `bba2c4499c93c9612b90b9825d32b07da52fce2fe57562a1eb6b833553f93c4e` | OFL 1.1 |
| `assets/ui/fontes/OFL-IMFellEnglishSC.txt` | 4359 | `8548dead93b1e3272e6f107452f8f3698627b21172b91f7b0fbd505c394bd6d2` | texto da licença |
| `assets/ui/fontes/OFL-EBGaramond.txt` | 4398 | `0985066662eb755ed3683ae5482a81a9195b49ce3f7e165cc2388b3dbece7dd7` | texto da licença |
| `assets/ui/fontes/Lora-wght.ttf` | 212196 | `822a6621ccbe8d97d20ac88c1c41f5615c9c2c202eaa75f272cd452aac6475a7` | OFL 1.1 |
| `assets/ui/fontes/Figtree-wght.ttf` | 62712 | `26ad3db9b31ff7dde67a91ff515d022d2f495cd506590699cf264f0bfe6fb714` | OFL 1.1 |
| `assets/ui/fontes/OFL-Lora.txt` | 4423 | `1d9a970809ac804b582a6ce7f0ebc4e7fefcbfd7ff6299cad35ee656a21be716` | texto da licença |
| `assets/ui/fontes/OFL-Figtree.txt` | 4388 | `140d37233e7f3ce7313798befa9600893bcceaf41a55fa0fa5ad52f7f657a268` | texto da licença |

**Letras da direção R3 (11/12/2026).** Download autorizado por Arthur ("Sim, baixe"), só estes dois arquivos de letra e os dois textos de licença, de `github.com/google/fonts`, commit `97b86ff6f36da243cc5de16185f9e82eebec2970` (pastas `ofl/lora/` e `ofl/figtree/`), idênticos aos de origem (SHA-1 de blob conferido). Só o nome do arquivo mudou (`[wght]` virou `-wght`). Lora: Copyright 2011 The Lora Project Authors, nome reservado "Lora". Figtree: Copyright 2022 The Figtree Project Authors. As quatro letras e os textos acima da R3 ficam no projeto; a IM Fell e a EB Garamond não são mais usadas pelo tema (não foram apagadas).

## 2. Imagens e texturas

Todas geradas **neste projeto**, por `tools/uxui/render_inventory_art.py` (Blender em modo sem janela, custo zero, sem download). Duas origens:

- **P (própria):** geometria e textura criadas pelo próprio script; não há fonte de terceiros.
- **D (derivada):** renderização das peças da guerreira feitas pela frente de Arte (ART-13b), hoje no `main` em `assets/characters/lwae/guerreira/`. As imagens foram geradas a partir do commit `4ec831c1`, cujas peças (`.glb`) são idênticas às do `main` (conferido em 08/12/2026). Aquelas peças são obra do projeto sobre o corpo **CC0** da Quaternius Universal Base Characters e estão registradas em `docs/arte/MANIFESTO_LICENCAS.md`, seção 8.

**Origem A (Arte), 15/12/2026:** as três miniaturas sem sufixo (`item_sword.png`, `item_armor_light.png`, `item_armor_heavy.png`, 512x512) vêm de `~/LivingWorld-ArtDirection/29_miniaturas/png/` (script `gerar.sh`), obra da frente de Arte gerada pela LWAE a partir dos modelos aprovados, sobre o corpo CC0 da Quaternius. Segundo a Arte, Arthur as aprovou em 15/12/2026 (relato dela, sem registro próprio ainda). Cópia sem alteração (mesmo SHA-256 da origem). O jogo usa `<id>.png` antes de `<id>_provisorio.png`; os três provisórios correspondentes continuam aqui: só se apaga arquivo com autorização escrita de Arthur.

**Origem A (Arte), dez bens, 15/12/2026:** as dez miniaturas dos bens (`grain`, `flour`, `bread`, `wood`, `plank`, `ore`, `metal`, `wool`, `fabric`, `tool`; 512x512 RGBA, fundo transparente) vêm da mesma pasta, `~/LivingWorld-ArtDirection/29_miniaturas/png/` (renders de 08/12/2026 do `gerar.sh`, mesma câmera, luz e contorno das três). Segundo o `LEIA-ME.md` da Arte, geometria, paleta e alfabeto da prancha são do projeto, sem nenhum modelo, textura ou fonte de terceiros. Segundo a Arte, Arthur as aprovou em 15/12/2026 ("Aprovar os dez", no chat dela; relato dela, sem registro próprio ainda). Cópia sem alteração: o SHA-256 de cada uma é o da lista `29_miniaturas/amostras_15-12/SHA256_dez_bens_aprovados_15-12.txt` da Arte. A moeda (`moeda.png`) **não** entra: não foi aprovada. Os dez provisórios correspondentes continuam aqui: só se apaga arquivo com autorização escrita de Arthur.

**Origem A (Arte), marca, 15/12/2026:** as três imagens da marca "Living World" (`marca_living_world.svg`, mestre vetorial 657x328 só com caminhos e degradês, sem fonte embutida; `marca_living_world.png`, 1314x656 RGBA; `marca_living_world_380.png`, 380x189 RGBA, para o HUD de cerca de 190 px em 2x) vêm de `~/LivingWorld-ArtDirection/38_marca_15-12/entrega_uxui/` (scripts `contorno_titulo.py` e `compor_marca.py`, na pasta de cima). Segundo a Arte, o emblema (aldeia sob montanhas, polígonos facetados), o degradê, o contorno e a sombra são desenho original dela, sem terceiros. O título usa os contornos da EB Garamond (SIL OFL 1.1, a mesma letra da seção 1; o texto da licença está em `assets/ui/fontes/OFL-EBGaramond.txt` e não declara nome reservado), no peso normal engrossado por traço e extraídos com Blender: viram desenho, e a letra em si não é redistribuída por estes arquivos. Segundo a Arte, Arthur aprovou como **base** em 15/12/2026 ("Serve como base", no chat dela; relato dela, sem registro próprio ainda); o **nome comercial segue provisório**. Cópia sem alteração (mesmo SHA-256 da lista `SHA256_marca_15-12.txt` da Arte).

**Origem A (Arte), minérios e barras, 16/12/2026:** cinco miniaturas (`ore`, `metal`, `iron_ore`, `iron_bar`, `steel_bar`; 512x512 RGBA, fundo transparente, mesma câmera, luz e contorno dos dez) vêm de `~/LivingWorld-ArtDirection/42_minerios_jazidas_16-12/entrega_uxui/`, renderizadas no Blender por script (`miniaturas/scripts/render.py`, `ore_v5` e `iron_ore_v4`) a partir de geometria do projeto. `ore` (minério de bronze, NOVO desenho) e `metal` (barra de bronze) SUBSTITUEM as de 15/12; `iron_ore`, `iron_bar` e `steel_bar` são novas e ainda sem bem na economia (a figura é achada pelo id, `<id>.png`; sem o bem, o arquivo fica sem uso). Segundo a Arte, Arthur aceitou a família em 16/12/2026 (relato dela e do Maestro, sem registro próprio ainda). Cópia sem alteração: o SHA-256 de cada uma é o da lista `42_minerios_jazidas_16-12/entrega_uxui/SHA256_minerios_16-12.txt` da Arte. **Origem e licença, segundo a Arte (declaração de 16/12/2026, conferida por ela nos scripts; relato dela):** renderizado no Blender 5.3.0 por script, geometria e cores do projeto (barras em `_lingotes`, minérios em `_lapidado`, cor chapada em código, três luzes solares criadas por script, fundo liso); sem modelo, textura, fonte nem HDRI de terceiros, e nenhum texto dentro dos PNG. As imagens de `referencias_16-12/` (alvo mostrado por Arthur) foram só guia de estilo e comparação e NÃO entram: nenhum script as lê, e o pacote pago que aparece nelas não foi comprado nem baixado.

As imagens com `_provisorio` no nome são provisórias: valem até a Arte entregar as miniaturas oficiais e Arthur aprovar. **Nenhuma delas é arte oficial.** As duas texturas (`pergaminho.webp` e `couro.webp`) não levam o sufixo, mas têm o mesmo estatuto: provisórias, sem aceite visual de Arthur; nada no jogo as usa hoje.

| Arquivo | Bytes | SHA-256 | Origem |
|---|---|---|---|
| `assets/ui/texturas/pergaminho.webp` | 28710 | `50cb1e73eb9f57dcdde7f8a5c3b11cc4e13afe95f7bae2869b95e07d4a5ee46a` | P |
| `assets/ui/texturas/couro.webp` | 19270 | `e68cd68b40f76329e7bdf620d605c9d023431e2eaa2f7ddaceb569c7c4aec7e3` | P |
| `assets/ui/itens/bread_provisorio.png` | 50961 | `a006e9aca95db257fd47ec558857089935c72e033556030ce08f90f86cf5b74f` | P |
| `assets/ui/itens/coin_provisorio.png` | 59459 | `ffb2243796a1e020ed32b976bef509ef5a43112beba463e7eedfc6188488e5c2` | P |
| `assets/ui/itens/fabric_provisorio.png` | 58254 | `61ae9161dfafdadb3c72092d0f54e9ab2a65453d6c7d2708f76eb1f9c3d165a7` | P |
| `assets/ui/itens/flour_provisorio.png` | 52925 | `2b53dcb36c5664f54edf88fef254cf05d3b15e7002d496ac723ce8d02b3c1cd1` | P |
| `assets/ui/itens/grain_provisorio.png` | 53265 | `af5e59aea7b76ce9bd982935a913667415d00b51ba6815d678045d6d4b80ccb5` | P |
| `assets/ui/itens/metal_provisorio.png` | 50069 | `207a0c38e210b24b95916316cfdc2612b95e3c6fbd0c0875047ec5b66501d5ef` | P |
| `assets/ui/itens/ore_provisorio.png` | 63742 | `841f336bada778ebe96f37a0073b303b13cb6e192f35c9f7195b44d6df805219` | P |
| `assets/ui/itens/plank_provisorio.png` | 50842 | `6ca20cd5a8e2e40d1ba387cfd18666474ebdcdc8cbca2b85e0c8dd2fbf973f60` | P |
| `assets/ui/itens/tool_provisorio.png` | 49017 | `53c326ad22c7781a0883b33c08ae215377557141a238eb599ed6507efb081502` | P |
| `assets/ui/itens/wood_provisorio.png` | 57792 | `b3faf37cdf3f1425c3fbf4effb16cc6f0cda52b9bb3e7f5fe8b180d75ef18ffa` | P |
| `assets/ui/itens/wool_provisorio.png` | 57859 | `1954ac3680920f04d7e803a9bbe8f07a165564201dbd4db590ff6b1d2ffe3b19` | P |
| `assets/ui/itens/item_sword_provisorio.png` | 45190 | `21eb65b95f112e4e4433888a4700b21f3140157079bc9926b0ef1e3f24c10af6` | D: `espada_larga.glb` |
| `assets/ui/itens/item_armor_heavy_provisorio.png` | 64555 | `5884a39a5f955147ba13b86a05784a72db70fa7dd781aca76c02a44dc02af5f3` | D: `torso_arms.glb`, aparado |
| `assets/ui/itens/item_armor_light_provisorio.png` | 61792 | `0025a797c402c030b7b7ceb32bb9994927aa15cdcdb16766ea3a2894ee03201c` | D: `torso_arms.glb`, aparado e recolorido em couro |
| `assets/ui/itens/item_sword.png` | 42127 | `830c5d92cd9789e5d716fd19c967b87d946e1a717477c9c6208bfe70129a1292` | A: miniatura oficial da Arte (LWAE), `espada_larga.glb` |
| `assets/ui/itens/item_armor_light.png` | 110878 | `e4e6a44b5fb7098968f9ae7c0704ebf2a4d0803a5800b9ec61be8c0960ddd2aa` | A: miniatura oficial da Arte (LWAE), armadura leve de bronze da mulher |
| `assets/ui/itens/item_armor_heavy.png` | 171395 | `61bb81494d26faa43ba774e1310e31eac69c7017c8ac2ec5dc9f487881cb1dac` | A: miniatura oficial da Arte (LWAE), armadura pesada |
| `assets/ui/itens/grain.png` | 143264 | `f1b711ec81c111457ce3ad57e7d10f1ed4df7a7f041d55cd2218ca565ae2d897` | A: miniatura oficial da Arte (LWAE), bem `grain` |
| `assets/ui/itens/flour.png` | 120465 | `4ec96c9f9065bc5d0ae1d0e7b42f297d236eae6a416659daf60b088af6b76fba` | A: miniatura oficial da Arte (LWAE), bem `flour` |
| `assets/ui/itens/bread.png` | 126385 | `2fc14eec51db73ef33005ccf52665d76357e9cf909edd27d1903a8876fb5c6f4` | A: miniatura oficial da Arte (LWAE), bem `bread` |
| `assets/ui/itens/wood.png` | 102722 | `0f0166cab486746157afc6ede25594c281b7ce6a600572bb3efa210f5ebecc71` | A: miniatura oficial da Arte (LWAE), bem `wood` |
| `assets/ui/itens/plank.png` | 81453 | `ae02d7054604f954620ce5a6c59f27416cf0c9f4e2ef77836d2ab4e4ece15c0f` | A: miniatura oficial da Arte (LWAE), bem `plank` |
| `assets/ui/itens/ore.png` | 111985 | `c696b08a48563a678e9db00e6bc9d300528b424fbe170fffa096966a63cac037` | A: miniatura oficial da Arte (LWAE), bem `ore` (minério de bronze, `ore_v5`, refeito em 16/12) |
| `assets/ui/itens/metal.png` | 70936 | `5cd42d67950c42edab7da47211526f927277f5b44b7e9e293dc6fb69e1716208` | A: miniatura oficial da Arte (LWAE), bem `metal` (barra de bronze, `metal_v2`, refeita em 16/12) |
| `assets/ui/itens/wool.png` | 183270 | `e63940a8b0624806628af357e93d2fb93dd7892dca9b4e1d76f1d1e3a2e45585` | A: miniatura oficial da Arte (LWAE), bem `wool` |
| `assets/ui/itens/fabric.png` | 110021 | `215b595de968f51bb8442d2bd1b725d06739c0b11a41b42b887b6e298b70797b` | A: miniatura oficial da Arte (LWAE), bem `fabric` |
| `assets/ui/itens/tool.png` | 59555 | `26d2f85d7efd969a212ee4fc99440b51f4def26dd0fe7c6aa517da1b3292483c` | A: miniatura oficial da Arte (LWAE), bem `tool` (martelo genérico; a Economia vai separar picaretas e machados por nível, então pode ser trocado) |
| `assets/ui/itens/iron_ore.png` | 104890 | `96d379bb7766c7af8c66707fa11dd76ab6e73c6990741fc1932c58794a5d0a35` | A: miniatura oficial da Arte (LWAE), minério de ferro (`iron_ore_v4`); ainda não há bem com esse id na economia |
| `assets/ui/itens/iron_bar.png` | 62573 | `ca456e54022de2223f4de1c256f3f52c19fb5696faf35d59ecdd97e65a7a059a` | A: miniatura oficial da Arte (LWAE), barra de ferro; ainda não há bem com esse id na economia |
| `assets/ui/itens/steel_bar.png` | 71878 | `5622b1331c96b0970a57deb8f90df0d067370d2f9d171b0655765b17b1ea7edc` | A: miniatura oficial da Arte (LWAE), barra de aço; ainda não há bem com esse id na economia |
| `assets/ui/marca/marca_living_world.svg` | 83197 | `136184b40d02d6f903c1fbc4f5488fa8da42550945cc05bd20d66fab85dd6f45` | A: marca-base da Arte, mestre vetorial 657x328 (emblema próprio; título com contornos da EB Garamond, OFL 1.1) |
| `assets/ui/marca/marca_living_world.png` | 216714 | `a46696d79999e3d99d6620f4b63d6f4155cabfc28d41072e002d7bb562cbe6c0` | A: marca-base da Arte, 1314x656 RGBA (mesmo desenho do mestre vetorial) |
| `assets/ui/marca/marca_living_world_380.png` | 60954 | `ba4cc5f726ffc1b4f90d2997d19b03de7c56800b9d86f7c9c1703b2a6e7f7dea` | A: marca-base da Arte, 380x189 RGBA, para o HUD de cerca de 190 px em 2x |
| `assets/ui/personagem/guerreira_com_espada_provisorio.png` | 216576 | `93285f7d9c614f837089c6566b3db1be87d36149564d80bf1a3316e2e8d601a7` | D: as sete peças |
| `assets/ui/personagem/guerreira_sem_espada_provisorio.png` | 201452 | `cf2db4bddd933f403ddd273ae70f3318e403e96904a3ae5685f02837a5f7b70a` | D: as seis peças do corpo |

SHA-256 das peças de origem (iguais aos do manifesto da Arte):

- `head.glb` `fc04a56c574c33285ead852f24abe6a5fdeb13e294ce5bfd2aef4f37ce56b8a5`
- `hair.glb` `6653672a35d72fbf6d26fbc51f7f82a4fcfcab204f907b40706b6b2c48ec94c6`
- `eyebrow.glb` `763444ef0abf3e2ce7f1ef52ddce1fcd82924a34d4423530e7b697f7a3205658`
- `torso_arms.glb` `1154a14be66d5dde53c0faa5ecdb1bd638357b085faba56deea0d26d07cb1cc0`
- `legs.glb` `b0d7f5234a0c80eb39fdefe9347fd604edeb5485f2df84fdce04f7d04ac8fda9`
- `boots.glb` `2655c74c219ca3a4cc83c8a9dc3ea16b037fda0df27be11d2d17d1dcc1ead3f3`
- `espada_larga.glb` `bb5b4ce1d121990076edbdab8a328db3eff02c4cbb2026e6256f74d3fcecff13`

## 3. Como refazer as imagens

```
Blender -b --factory-startup -P tools/uxui/render_inventory_art.py -- assets/ui <pasta das peças da guerreira> [texturas bens espada armaduras personagem]
```

A pasta de saída precisa existir; o script cria só `itens`, `personagem` e `texturas` dentro dela. Sem argumento, com parte desconhecida, com pasta inexistente ou com peça `.glb` faltando, ele recusa com mensagem e código 2, antes de desenhar.

Refazer pode mudar os bytes: atualizar as tabelas (o teste avisa).
