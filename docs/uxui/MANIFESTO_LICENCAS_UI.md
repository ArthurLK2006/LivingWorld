# Manifesto de licenças da interface (`assets/ui/`)

Origem, licença, tamanho e SHA-256 de **todo** arquivo versionado em `assets/ui/`. O teste `tests/unit/test_ui_assets_manifest.gd` falha se um arquivo ficar sem registro, mudar de conteúdo ou sumir. Os `.import` são gerados pelo Godot e não entram na tabela.

Total: **31 arquivos, 3.464.787 bytes** (letras 1.798.333; imagens de itens 1.200.446; imagens da personagem 418.028; texturas 47.980).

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

## 2. Imagens e texturas

Todas geradas **neste projeto**, por `tools/uxui/render_inventory_art.py` (Blender em modo sem janela, custo zero, sem download). Duas origens:

- **P (própria):** geometria e textura criadas pelo próprio script; não há fonte de terceiros.
- **D (derivada):** renderização das peças da guerreira feitas pela frente de Arte (ART-13b), hoje no `main` em `assets/characters/lwae/guerreira/`. As imagens foram geradas a partir do commit `4ec831c1`, cujas peças (`.glb`) são idênticas às do `main` (conferido em 08/12/2026). Aquelas peças são obra do projeto sobre o corpo **CC0** da Quaternius Universal Base Characters e estão registradas em `docs/arte/MANIFESTO_LICENCAS.md`, seção 8.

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
| `assets/ui/personagem/guerreira_com_espada_provisorio.png` | 216576 | `93285f7d9c614f837089c6566b3db1be87d36149564d80bf1a3316e2e8d601a7` | D: as sete peças |
| `assets/ui/personagem/guerreira_sem_espada_provisorio.png` | 201452 | `cf2db4bddd933f403ddd273ae70f3318e403e96904a3ae5685f02837a5f7b70a` | D: as seis peças do corpo |

**Origem A (Arte), ferramentas do piloto, 15/12/2026:** terceira origem, fora de `tools/uxui/render_inventory_art.py`. Os oito ícones das ferramentas, quatro picaretas (`pickaxe_stone`, `pickaxe_bronze`, `pickaxe_iron`, `pickaxe_steel`) e quatro machados (`axe_stone`, `axe_bronze`, `axe_iron`, `axe_steel`), com os ids da Economia (512x512 RGBA, fundo transparente), vêm de `~/LivingWorld-ArtDirection/40_ferramentas_15-12/entrega_uxui/` (pasta local da Arte, fora do repositório). Segundo as listas da Arte, são render próprio dela (gerador Living World, Blender, Cycles CPU, semente 0), no padrão dos dez bens (mesma câmera, luz e contorno), sem download e sem modelo, textura ou fonte de terceiros. Segundo a Arte, Arthur aceitou o padrão das picaretas e os quatro machados em 15/12/2026 (relato dela, sem registro próprio ainda). Cópia sem alteração: o SHA-256 de cada uma é o das listas `SHA256_picaretas_15-12.txt` e `SHA256_machados_15-12.txt` da Arte. Só `pickaxe_stone` e `pickaxe_bronze` são necessários no primeiro trecho jogável; os outros seis esperam os bens correspondentes da Economia.

| Arquivo | Bytes | SHA-256 | Origem |
|---|---|---|---|
| `assets/ui/itens/pickaxe_stone.png` | 56328 | `a34d061d6842180db0e2334100aa11e2d6895b00b1354a292f379fefe9c5dde2` | A: ícone da Arte (gerador Living World), bem `pickaxe_stone` (picareta de pedra) |
| `assets/ui/itens/pickaxe_bronze.png` | 59062 | `cf50d23c0aea981e5863aa850c5d8d6c2826a39bd96d9178a3ae564915153c40` | A: ícone da Arte (gerador Living World), bem `pickaxe_bronze` (picareta de bronze) |
| `assets/ui/itens/pickaxe_iron.png` | 52186 | `d2defa62002c41ef22559042141d573abbc170d2db71e8da8ad418e3e6a12db6` | A: ícone da Arte (gerador Living World), bem `pickaxe_iron` (picareta de ferro) |
| `assets/ui/itens/pickaxe_steel.png` | 47979 | `d3c22bfcf3582766ee60504f0d2cb241e39afb70f0e02a73d85a968696b0acca` | A: ícone da Arte (gerador Living World), bem `pickaxe_steel` (picareta de aço) |
| `assets/ui/itens/axe_stone.png` | 53648 | `707b169ae89f03479f4da35f1d98c268d49f552e28561cc097102a15d2054df8` | A: ícone da Arte (gerador Living World), bem `axe_stone` (machado de pedra) |
| `assets/ui/itens/axe_bronze.png` | 52555 | `99d4d7cf4310d3db5a574e2302d543c68d0e63add825749697bba69336926522` | A: ícone da Arte (gerador Living World), bem `axe_bronze` (machado de bronze) |
| `assets/ui/itens/axe_iron.png` | 51369 | `e34f90a5ae432e5d5f7e71dc25441d9c1d03e9d1c303292d798501b71e293ec6` | A: ícone da Arte (gerador Living World), bem `axe_iron` (machado de ferro) |
| `assets/ui/itens/axe_steel.png` | 51597 | `10cbf0526e36b8b966991cad71cdd488d9fe970605d01d227f14a585e017e6fa` | A: ícone da Arte (gerador Living World), bem `axe_steel` (machado de aço) |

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
