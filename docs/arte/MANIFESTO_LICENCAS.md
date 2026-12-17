# Manifesto de licenças de arte (Fase 0)

**Status:** PROPOSTA (pesquisa de 13/11/2026, só leitura; os pacotes da Quaternius foram baixados em 14/11/2026 e o subconjunto processado entrou no repositório (seção 7.1)). Define a política e lista os candidatos. A DEC-021 (origem da arte) foi **APROVADA por Arthur em 14/11/2026 como direção híbrida** (o áudio segue PENDENTE); a escolha de cada pacote continua sujeita às verificações deste manifesto e ao aceite visual de Arthur. **Registro de pacotes baixados: seção 7.** "n/i" = não informado na página.

## 1. Política (recomendada em 13/11/2026; o núcleo foi adotado pela DEC-021 em 14/11/2026: só CC0 confirmado na página oficial, registro de origem, tamanho, licença e hash, sem bibliotecas inteiras, serviços pagos, cadastro nem IA 3D de terceiros, e só os downloads autorizados; os demais itens seguem como recomendação)
1. Só entra no repositório asset com licença **CC0** (ou domínio público) confirmada na página oficial do pacote, com URL e data.
2. Cada pacote usado ganha uma linha de registro: nome, autor, URL, licença e onde foi declarada, edição (Free ou Standard), data do download, tamanho, hash SHA-256 do zip, formatos, peças usadas e modificações (script de normalização).
3. Versões pagas (Pro, Extra, Source) ficam fora: a regra é custo zero. Só as versões gratuitas.
4. Licença própria, CC-BY ou que proíba redistribuir os arquivos (o repositório é público) não entra.
5. No máximo 2 autores por cena, para manter a coerência de estilo; paleta e materiais normalizados por script.
6. Nenhum asset de jogos comerciais; nenhum serviço de IA 3D de terceiros (conta, licença incerta).
7. O zip original não vai para o Git: só as peças usadas (glTF e textura), já normalizadas, em `assets/characters/quaternius/` (e, para outros kits, `assets/kits/<pacote>/`) com o texto da licença; este manifesto é o índice. Orçamento de tamanho do repositório [HIP] a definir.

## 2. Candidatos (licença conforme a página oficial de cada pacote)
| Pacote (autor) e página | Licença (onde) | Tamanho grátis | Formatos | Cobertura e limites | Adeq. |
|---|---|---|---|---|---|
| Medieval Village MegaKit (Quaternius) quaternius.com/packs/medievalvillagemegakit.html | CC0 v1.0 (página do itch e do site) | Standard 153 MB | FBX, OBJ, glTF | paredes, pisos, telhados, portas, janelas, móveis, props, folhagem; sem animação; barraca, barril, carroça, poço, bandeira n/i | B |
| Fantasy Props MegaKit (Quaternius) quaternius.com/packs/fantasypropsmegakit.html | CC0 (link da licença na página) | n/i | FBX, OBJ, glTF | 211 peças low-poly, 4 conjuntos de textura; barracas de mercado, vegetais, baús, ferramentas, poções; barril, caixote, saco, cesta, lampião, carroça, bandeirola n/i; Standard = 60 a 70% | A |
| Stylized Nature MegaKit (Quaternius) quaternius.itch.io/stylized-nature-megakit | CC0 v1.0 (campo da página) | Standard 99 MB | FBX, OBJ, glTF | estilo Ghibli, texturizado; 40 árvores, 35 plantas e flores, 27 rochas, grama, arbustos; cogumelos e cristais n/i; facetado n/i | B |
| Medieval Hexagon Pack (KayKit) kaylousberg.itch.io/kaykit-medieval-hexagon | CC0 v1.0 (campo da página; sem exigir atribuição) | Free 33 MB | FBX, glTF, OBJ | 200+ peças, atlas de gradiente 1024x1024; casas, taverna, mercado, poço, ferreiro, estradas, árvores, rochas; malha hexagonal; cavalos e veículos só na Extra paga; pede não revender cópias sem modificação | B |
| Forest Nature Pack (KayKit) kaylousberg.com/game-assets/forest-nature-pack | CC0 (a página diz uso livre, sem atribuição) | n/i | FBX, glTF, OBJ | árvores, arbustos, grama, rochas, atlas de gradiente 1024x1024; contagem inconsistente na página; pinheiros em camadas, cogumelos, cristais, flores n/i | B |
| Fantasy Town Kit 2.0 (Kenney) kenney.nl/assets/fantasy-town-kit | CC0 (campo License; a página de suporte confirma) | n/i (3,9 MB em espelho) | n/i | 160 arquivos; cidade, muros, edifícios; barracas, caixotes, lampiões n/i | B |
| Nature Kit (Kenney) kenney.nl/assets/nature-kit | CC0 (campo License) | n/i | n/i | 330 arquivos; árvores, rochas, folhagem; cogumelos e cristais n/i | B |
| Castle Kit 2.0 (Kenney) | CC0 (campo License) | n/i | n/i | 75 arquivos; muralhas, torres; não é mercado | B |
| Ultimate Nature Pack e Medieval Village Pack (Quaternius) | CC0 (link na página) | n/i | FBX, OBJ, Blend (sem glTF) | 150 e 44 peças; sem animação; categorias n/i | B |

Adequação: A = serve direto (licença, formato e cobertura no texto da página); B = parcial ou dado-chave n/i; C = não serve. As notas vêm só do texto das páginas: **nenhuma aparência foi vista**.

## 3. Fora da política
- **Shuriken Studio (Low-Poly World 3D Models):** licença própria que proíbe compartilhar os arquivos dos modelos; incompatível com repositório público.
- **Pro, Extra e Source** dos pacotes acima (US$ 9,99 a 14,99+): fora da regra de custo zero.
- **heyheythere** (CC BY 4.0 segundo busca, exige crédito) e itens avulsos do OpenGameArt (páginas deram HTTP 403; CC0 só em trecho de busca): não verificados, não entram.
- **Poly Haven:** CC0 confirmado, mas sem evidência de modelos estilizados (útil para céus e texturas, a avaliar).

## 4. Combinações mínimas (até 3 pacotes, só versões grátis) e ordem sugerida
1. **Quaternius** Medieval Village + Fantasy Props + Stylized Nature (um autor, mais rico; 153 + 99 MB + n/i). Lacunas: barril, caixote, saco, lampião, bandeirola, poço, carroça, cogumelo e cristal n/i.
2. **KayKit** Medieval Hexagon Free (33 MB) + Forest Nature (um autor, leve; mesmo atlas, sem retexturizar). Lacunas: layout preso a hexágonos; poucos adereços soltos.
3. **Kenney** Fantasy Town Kit + Nature Kit + **Quaternius** Fantasy Props (base leve com CC0 bem documentado; 2 autores).
Ordem sugerida pela pesquisa: 1, 3, 2. As combinações 1 e 3 dependem de as barracas estarem na versão grátis do Fantasy Props (n/i).

## 5. Riscos e o que NÃO foi confirmado
- A licença é declarada **por pacote**, não pelo site: registrar URL, data e hash do zip; os arquivos de licença dentro dos zips da Quaternius foram lidos (seção 7).
- Coerência: Kenney (paleta chapada), KayKit (atlas de gradiente) e Quaternius (texturas compartilhadas) diferem em saturação, escala, densidade de polígonos e facetamento. Mitigação: no máximo 2 autores por cena, cena de teste lado a lado, material ou atlas único e a mesma iluminação.
- Não confirmado: aparência e facetamento real de qualquer pacote; barris, caixotes, sacos, cestas, carroças, lampiões, bandeirolas, ruas de pedra, pinheiros em camadas, cogumelos e cristais; quais peças entram nas versões grátis; tamanhos de Kenney, Fantasy Props, Ultimate Nature, Village Pack e Forest Nature; outros pacotes de Quaternius e Kenney.

## 6. Próximo passo (depende de Arthur)
Para decidir pela aparência, falta **baixar uma amostra pequena de cada candidato e ver o render**. Proposta mínima, só versões grátis: Kenney Fantasy Town Kit 2.0 (cerca de 4 MB), KayKit Medieval Hexagon Free (33 MB) e Quaternius Fantasy Props MegaKit Standard (tamanho n/i, estimado abaixo de 100 MB). Cada download será informado antes (pacote, fonte, licença e tamanho) e registrado aqui com hash.

## 7. Registro de pacotes baixados (DEC-021: origem, tamanho, licença e hash por pacote, e só as peças usadas)
| Pacote | Autor e origem | Licença | Baixado | Zip | Conteúdo | Peças usadas |
|---|---|---|---|---|---|---|
| **Fantasy Town Kit 2.0** | Kenney, `kenney.nl/assets/fantasy-town-kit` (página oficial) | **CC0 1.0** (`License.txt` do pacote: "Creative Commons Zero"; a página diz "Creative Commons CC0"); crédito opcional | por Arthur, em 14/11/2026 (arquivo `kenney_fantasy-town-kit_2.0.zip`) | 3.854.691 bytes; SHA-256 `1a7530c09f4d2fa2cdee259876f089334f8b1f27fa86a0c4f54ef86cdd8676ef` | 167 modelos em GLB (e os mesmos em FBX e 335 arquivos OBJ), uma textura de paleta (`variation-a.png`, 11 KB), cerca de 26 mil triângulos no total (média de 157 por peça), módulos de 1 unidade, **sem personagens**; categorias: paredes 63, telhados 26, escadas 13, fonte 10, rua 9, sebes 6, pinheiros 5, barracas 5, cercas 4, pedras 3, carroças 2, estandartes 2, lampião 1, moinhos | **amostra de 37 modelos GLB** (paredes de madeira e de pedra, telhados, chaminé, barracas, carroça, estandartes, lampião, fonte, cerca, sebe, pinheiros, pedras, calçamento, tábuas) só nos protótipos ART-8 e ART-9, **fora do Git** até o aceite visual de Arthur |
| **Modular Character Outfits: Fantasy [Standard]** | Quaternius, `quaternius.itch.io/modular-character-outfits-fantasy` (página oficial) | **CC0 1.0** (`License_Standard.txt` do zip: "CC0 1.0 Universal (CC0 1.0) Public Domain Dedication"; a página: "Asset license: Creative Commons Zero v1.0 Universal"); crédito opcional | em 14/11/2026 (ART-11), arquivo `Modular Character Outfits - Fantasy[Standard].zip`, **fora do Git** | 294.347.394 bytes; SHA-256 `c3468b18871cc8c8f05ab14df7712baf22cb9f389cbd870babf130e595187f70` | 4 roupas (Peasant e Ranger, masculina e feminina) e 20 peças soltas, em glTF e FBX; texturas de 4096 px (cor, normal e ORM); esqueleto de 65 ossos | **as 22 peças das 4 roupas** (dos `Outfits/*.gltf`), processadas em `assets/characters/quaternius/outfits/` (ver 7.1) |
| **Universal Base Characters [Standard]** | Quaternius, `quaternius.itch.io/universal-base-characters` (página oficial; o pacote cita `quaternius.com/packs/universalbasecharacters.html`) | **CC0 1.0** (`License_Standard.txt` do zip: "CC0 1.0 Universal (CC0 1.0) Public Domain Dedication"; a página: "Asset license: Creative Commons Zero v1.0 Universal"); crédito opcional | em 14/11/2026 (ART-11), arquivo `Universal Base Characters[Standard].zip`, **fora do Git** | 128.968.391 bytes; SHA-256 `fdbf1804c90dfc1ea03e992bff7da2dfd1a79318e13270a660180f9308455f40` | 2 corpos "Superhero" (cerca de 14,3 e 15,1 mil triângulos com olhos e sobrancelhas), 6 cabelos (um é a barba) e 2 sobrancelhas, em glTF e FBX; texturas de 2048 px; mesmo esqueleto de 65 ossos | **cabeça e olhos dos 2 corpos**, **6 cabelos e 2 sobrancelhas** (versão presa ao osso da cabeça), em `base/` e `hair/` (ver 7.1) |
| **Universal Animation Library [Standard]** | Quaternius, `quaternius.itch.io/universal-animation-library` (página oficial) | **CC0 1.0** (`License.txt` do zip: "CC0 1.0 Universal (CC0 1.0) Public Domain Dedication"; a página: "Asset license: Creative Commons Zero v1.0 Universal"); crédito opcional | em 14/11/2026 (ART-11), arquivo `Universal Animation Library[Standard].zip`, **fora do Git** | 15.904.933 bytes; SHA-256 `cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724` | 43 animações em GLB e FBX, em duas versões (sem e com movimento de raiz, `_RM`), no mesmo esqueleto de 65 ossos | **8 das 43 animações** (versão sem movimento de raiz: 6 no subconjunto Standard e 2 no armado, ART-14b), em `animations/` (ver 7.1) |

Escala: na escala humana do jogo (habitante de 1,7 m) o fator de uso é **2,5** (confirmado na ART-9b). **Textura:** os GLB referenciam `Textures/colormap.png`, mas o pacote traz só `variation-a.png` (a variação A, pastel); nos protótipos ela foi copiada com o nome `colormap.png`. A paleta padrão das prévias (telhados vermelho e verde-azulado) **não** vem no zip. O zip original não vai para o Git (política 7).

### 7.1 Quaternius: subconjunto processado e versionado (ART-12, entrega 2; 15/11/2026)
Autorização de Arthur (14/11/2026): incluir no Git o subconjunto PROCESSADO (cerca de 17 MB comprimidos), só o necessário, com a procedência CC0 verificada, sem redundância e sem depender de `Downloads`. Os zips originais seguem preservados FORA do Git e o projeto roda sem eles. Destino: `assets/characters/quaternius/` (`README.md`, `License_*.txt`, `outfits/`, `base/`, `hair/`, `animations/`); catálogo: `data/presentation/character_catalog.json`; teste: `tests/unit/test_character_assets.gd`; script que regenera tudo a partir dos zips: `tools/assets/process_quaternius` (confere o SHA-256 dos zips; duas execuções seguidas deram os 60 arquivos gerados idênticos byte a byte, com o Godot 4.7.2).

**Evidência de licença (citações de até 15 palavras).** (a) Nos três zips, `License_Standard.txt` (Fantasy e Base Characters) e `License.txt` (Animation Library): "CC0 1.0 Universal (CC0 1.0) Public Domain Dedication", com a URL `https://creativecommons.org/publicdomain/zero/1.0/`; copiados (só com o fim de linha convertido de CRLF para LF) para `License_Fantasy_Standard.txt`, `License_UBC_Standard.txt` e `License_UAL.txt`. (b) Páginas oficiais do itch.io: "Asset license: Creative Commons Zero v1.0 Universal" e "Free to use in personal, educational and commercial projects. (CC0 License)"; páginas do `quaternius.com`: "License CC0". **As citações (b) vêm da verificação feita em 14/11/2026 e NÃO foram relidas nesta entrega (sem rede).** O CC0 dispensa crédito; os arquivos de licença trazem só um convite de apoio no Patreon, sem efeito legal.

**O que entrou e por quê (só o necessário para o contrato "Personagens animados do mundo", `docs/modules/presentation.md`).**
- Roupas (22 arquivos em `outfits/`): as 4 roupas, uma peça por arquivo e com os nomes originais: tronco e braços juntos (`*_Body_Arms`: a manga e a mão só fazem sentido com o tronco), pernas, botas e, só no Ranger, capuz, ombreira, braceleira e dois cintos. Fonte: `Outfits/*.gltf` (a braceleira e os cintos só existem neles). NÃO entraram: `Modular Parts/` (as mesmas peças repetidas), os FBX, as pastas `Textures/` (cópias das mesmas texturas) e as peles claras (o contrato varia só o pano).
- Cabeça (2 arquivos em `base/`): só cabeça e pescoço do corpo-base, mais os olhos. O corpo nu NÃO é necessário: as roupas cobrem tronco, braços, mãos, pernas e pés, e ele atravessaria o pano (o `Readme.txt` do pacote Fantasy: "only the head of the model is required"). A cabeça tem 3.620 (masculina) e 3.838 (feminina) triângulos, contra 12.566 e 12.812 do corpo. As sobrancelhas embutidas no corpo foram removidas (vêm dos arquivos de cabelo, sem repetição).
- Cabelos, barba e sobrancelhas (8 arquivos em `hair/`): 5 cabelos (`Hair_Buzzed`, `Hair_SimpleParted`, `Hair_BuzzedFemale`, `Hair_Buns`, `Hair_Long`), 1 barba (`Hair_Beard`: pelo facial, para combinar com um cabelo; no catálogo ela fica na lista OPCIONAL `beards`, e não em `hair`, e só os homens a recebem) e as 2 sobrancelhas (`Eyebrows_Regular`, do gênero `male` no catálogo, e `Eyebrows_Female`, do gênero `female`; leitura feita pelos nomes dos arquivos), na versão presa ao osso da cabeça (acompanham a animação).
- Animações (1 arquivo, `animations/UAL1_Standard_Subset.glb`): 6 das 43, da versão sem movimento de raiz (quem move o NPC é a simulação): `Idle_Loop` e `Walk_Loop` (o mínimo: ações `wait` e `go_to_place`), `Jog_Fwd_Loop` (pressa e `flee`), `Idle_Talking_Loop` (`talk` e `talk_player`), `PickUp_Table` (`buy` e `sell`) e `Interact` (`work`). O Godot as importa como `Idle`, `Walk`, `Jog_Fwd`, `Idle_Talking` (repetem) e `PickUp_Table`, `Interact` (não repetem). Ficaram de fora: combate, magia, arma de fogo, natação, direção, pulo, rolamento, agachar, sentar, dança, morte, T-pose e `Fixing_Kneeling` (5,2 s, cerca de 0,45 MB e sem ação de NPC que a use hoje), a versão `_RM` (repetida) e a malha-manequim do arquivo (só o esqueleto é necessário).
- Animações armadas (ART-14b; 1 arquivo, `animations/UAL1_Armed_Subset.glb`): 2 das 43, da versão sem movimento de raiz, o par que o estado armado do personagem pede (`docs/arte/ENTREGA_ART-13b.md`): `Sword_Idle` (idle com a espada, 1,667 s) e `Sword_Attack` (ataque com a espada, 1,533 s), só com as trilhas que o `CharacterRetarget` lê (no GLB, a rotação dos 65 ossos e a translação de `root` e `pelvis`; depois da importação sobram 54 trilhas de rotação e a da pelvis, porque o Godot tira as que nunca mudam; a escala e a translação dos demais ossos ele ignora e não entram: 60% dos dados do clipe, 153.788 bytes em vez de 358.632, o que mantém o diretório dentro do teto de 20 MiB do teste de tamanho). O Godot as importa com os mesmos nomes, `Sword_Idle` e `Sword_Attack`; como não levam o sufixo `_Loop`, ele NÃO liga o laço (`loop_mode` chega em `LOOP_NONE`): quem tocar o `Sword_Idle` em laço precisa ligá-lo (a primeira e a última chave de rotação coincidem: 0,0° de salto). Ficam em arquivo à parte, para o `UAL1_Standard_Subset.glb` seguir byte a byte como estava; mesmo esqueleto de 65 ossos, sem malha. São a exceção ao "combate" que ficou de fora acima. Seguem de fora (golpe recebido, morte, rolamento, agachar e magia) porque nada no jogo as usa: entram quando houver inimigos e magias. A receita das posturas que usa esses clipes é nossa (`animations/armed_states.json`, ART-14c).
- Animações do salto (ART-14e; 1 arquivo, `animations/UAL1_Jump_Subset.glb`): 3 das 43, da versão sem movimento de raiz: `Jump_Start` (saída, 1,333 s), `Jump_Loop` (no ar, 2,500 s) e `Jump_Land` (aterrissagem, 1,267 s), só com as trilhas que o `CharacterRetarget` lê. O Godot as importa como `Jump_Start`, `Jump` (em laço) e `Jump_Land`. São a exceção ao "pulo" que ficou de fora acima: o jogo já pula (`PlayerBody`) e a figura ficava parada ou correndo no ar. A física, a altura e a velocidade do salto não mudam. Os instantes e as durações estão no bloco `jump` de `animations/armed_states.json`.

**Transformações (todas em `tools/assets/process_quaternius`; só o Godot, sem ferramenta externa).**
1. Texturas: 4096 e 2048 px viram 1024 px (filtro Lanczos do `Image.resize`); os olhos (256 px) ficam como estão. Formato **WebP SEM perdas**, e não PNG: os mesmos pixels e 5,1 MB a menos (12,13 MB contra 17,27 MB em PNG de 1024 px), no esforço máximo do compressor (método 6, fator 100; em 07/12/2026, P44: 1.538.958 bytes a menos que o padrão do Godot, método 2 e fator 25, com os pixels decodificados e a textura importada idênticos). O Godot lê WebP direto (os glTF apontam para o arquivo por caminho relativo, `textures/...`); um visualizador de glTF que não conheça WebP não mostraria as texturas, o que não afeta o jogo. O canal alfa, todo opaco nos mapas de normal, foi descartado. Cada textura existe UMA vez por pasta, compartilhada pelas peças (os originais a repetem em várias pastas). As três licenças (`License_*.txt`) tiveram os fins de linha convertidos de CRLF para LF, como o `.gitattributes` (`* text=auto eol=lf`) as guarda: o SHA-256 do manifesto é o do arquivo versionado. Regenerar o subconjunto por cima troca os `uid` dos 57 `.import` (o molde do script não os traz): nada referencia por `uid` (o catálogo usa caminhos `res://`), mas o diff fica sujo; regenere só se for preciso.
2. Modelos: cada peça virou um GLB com o esqueleto de 65 ossos inteiro (nomes de ossos, nós, malhas e materiais inalterados) e só as malhas da peça, com os dados copiados byte a byte para buffers novos e compactos. As camadas de UV e de cor sem uso (`TEXCOORD_1` a `4` e `COLOR_1` a `3`) foram removidas: os materiais só usam `TEXCOORD_0` (`COLOR_0` foi mantida).
3. Cabeça: ficam os triângulos cujos 3 vértices têm como osso de maior peso `Head` ou `neck_01` (a regra do protótipo da ART-12); vértices e índices recompactados, `min` e `max` de `POSITION` recalculados.
4. Animações: dados das trilhas copiados sem alteração; ficam só o esqueleto, o `skin` e as 6 animações.
5. Referência quebrada do original: os glTF do corpo citam `T_Eye_Normal_png.png`, que não existe no zip; usa-se `T_Eye_Normal.png` (agora em WebP).
6. Importação do Godot, nos `.import` versionados (o cache `.godot/` não é versionado): texturas com `compress/mode=2` (VRAM Compressed; o Godot gera S3TC, aceito pelo Compatibility, pelo Mobile e pelo Forward+), `mipmaps/generate=true` e, nos mapas de normal, `compress/normal_map=1`; cenas com `meshes/generate_lods=true`, `meshes/create_shadow_meshes=true` e `meshes/ensure_tangents=true`. Depois de trazer o ramo, rode `godot --headless --path . --import`.
7. Subconjunto armado (ART-14b): a regra da 4 (só o esqueleto, o `skin` e as 2 animações, valores copiados sem alteração), mas só com as trilhas que o `CharacterRetarget` lê: a rotação de todo osso e a translação de `root` e `pelvis` (`READ_MOVING` no script, que o teste do armado confere contra `CharacterRetarget.MOVING_BONES`); a escala e a translação dos demais ossos ficam de fora, e os `samplers` que ficariam sem canal também. O arquivo do Standard não passa por esse filtro. Com o mesmo molde de `.import` do Standard. Regerar SÓ este arquivo, sem os zips do Fantasy e do UBC (o modo confere apenas o SHA-256 do zip da UAL): `godot --headless --path . -s res://tools/assets/process_quaternius.gd -- --armed <ual.zip> [pasta_de_saida]`, com o zip em caminho absoluto (o Godot roda dentro da pasta do projeto), e depois `godot --headless --path . --import`. Duas execuções seguidas deram o mesmo arquivo (Godot 4.7.2). A regeneração completa (os 3 zips) também escreve este arquivo, logo depois do Standard.
8. Subconjunto do salto (ART-14e): a regra da 7 aplicada às 3 animações do salto, em arquivo à parte, para os outros dois seguirem byte a byte; mesmo esqueleto de 65 ossos, sem malha, mesmo molde de `.import`. Regerar SÓ ele: `godot --headless --path . -s res://tools/assets/process_quaternius.gd -- --jump <ual.zip> [pasta_de_saida]` e depois `godot --headless --path . --import`. A regeneração completa também o escreve.

**Tamanho final.** 124 arquivos e 19.593.910 bytes (18,7 MiB; a conversão das licenças para LF tirou 54 bytes de CR; o teto do teste é 20 MiB e sobram 1.377.610 bytes): 65 de conteúdo (24 texturas WebP, 12,13 MB; 35 GLB, 7,40 MB; as receitas `armed_states.json` e `gather_states.json`; 3 licenças e o README) e 59 `.import`. Compactado (`tar | gzip` do diretório): cerca de 15,1 MB (14,4 MiB). Na GPU, com S3TC, mipmaps e 1024 px, a ART-12a mediu cerca de 17 MB.

**Arquivos versionados e SHA-256.** O teste confere que este manifesto cita o SHA-256 de cada um (os `.import` são gerados pelo Godot e ficam de fora). Os hashes valem para os arquivos do Git; regenerar em outro sistema pode dar WebP e GLB com bytes diferentes (bibliotecas de compressão).

| Arquivo (em `assets/characters/quaternius/`) | Bytes | SHA-256 |
|---|---|---|
| `License_Fantasy_Standard.txt` | 708 | `9eddea33ca29a6d3918a2a6fa62e0441e6ecc4626c73a18d752e2a35ae4bb22f` |
| `License_UAL.txt` | 320 | `d77329b05c4c206e76c83285ecdd1e5f2b3df2350ec80657ebdb5a706a0fc0de` |
| `License_UBC_Standard.txt` | 784 | `e08f717c3cfd999f4b44f2be4522b11a3ac3c0e5b6364b3a8788d25d4c90ff94` |
| `README.md` | 1901 | `1744778e2f70989c04cf8b41151708364059388287096f39eb3594ad542c5561` |
| `animations/UAL1_Armed_Subset.glb` | 153788 | `d95d523db0bd3415003203563781f342d47af49e2fe9f3352bd1a1477a1395fa` |
| `animations/UAL1_Jump_Subset.glb` | 230784 | `70e13b7b934526dc8835e8e396ca6e91385ee560ac06cbcbe18c98fbe4a21887` |
| `animations/UAL1_Standard_Subset.glb` | 1111172 | `f2d72a837477931922f74c32e40af62588eddda415a90cf2fa06646ae0dad7f3` |
| `animations/armed_states.json` | 674 | `943b2182229f225f5f07c8df4b8bf2ee750f95f2a740010c9c3513718881e6aa` |
| `animations/gather_states.json` | 524 | `69950429402a5dd781d0feec1c17ca62dbe49bc914c12299f8d6ec1d3600365a` |
| `base/Superhero_Female_Head.glb` | 171040 | `ae3fd5c00632f1753fd1f9903e30d069836a9ff356f0f789033f0d35a8b7f6d5` |
| `base/Superhero_Male_Head.glb` | 163472 | `45c08c2ef19f467d13748cd64fe6807c5742d0f0715ba64964a08a3e28c0a660` |
| `base/textures/T_Eye_Brown.webp` | 20792 | `d59e2920dc9cd6529b324b1d1bb55c24a597ddddf8df6e8f2e4f11d3fd4ef879` |
| `base/textures/T_Eye_Normal.webp` | 9056 | `465e0998ae887ae3799d061a6a9f867478e280bba66ba76d1738c5f668f5f29a` |
| `base/textures/T_Superhero_Female_Dark_BaseColor.webp` | 327468 | `c84c5dd47b10122c48eb56e074fc17ef7d4fcc6a4c23460f5b3989577b33f1ac` |
| `base/textures/T_Superhero_Female_Normal.webp` | 568218 | `a94e3864dcfc4ddfd2d202119abe079c01a930056e4134304b7eb9955da5f998` |
| `base/textures/T_Superhero_Female_Roughness.webp` | 475908 | `53197b39a2451013126442ab530a9a819a1e29eecb55061ed346c582eb330d38` |
| `base/textures/T_Superhero_Male_Dark.webp` | 339022 | `5332c6fff68103070b8c374b0c52d6ec9b5db917a9383e2b4e40b3d1de59e000` |
| `base/textures/T_Superhero_Male_Normal.webp` | 672016 | `257e4f2beb2a4dcb94092cdbda161fb76a07346d6b4215a9f69c011b8f2cc7e9` |
| `base/textures/T_Superhero_Male_Roughness.webp` | 453724 | `2ada6fac9d1817a6748ef1eb007078f8646205a3255cab154b5b2e2497e8b8a6` |
| `hair/Eyebrows_Female.glb` | 81636 | `19e8c400d1e3a5b70807fdcc00cd71b0fb9f9d95538dc6b888eac8567b91d318` |
| `hair/Eyebrows_Regular.glb` | 60312 | `8c99ab8eea1d9a832ec64ba60c49ced36c4ede4552401eb8cc7c958807c8d12f` |
| `hair/Hair_Beard.glb` | 58008 | `88456f81b3f35f81658dae3451912a77614f30567d516be051ad095eee4e74cf` |
| `hair/Hair_Buns.glb` | 223276 | `42b48e6a0481ee2eff00a141ce5bddd8da6de03ed7e303a67a7dbc86d3e34bee` |
| `hair/Hair_Buzzed.glb` | 50028 | `c4da7fe0a28d816a6951f4e763b78564a9a45b8551a0171c0e4243d287cae4e7` |
| `hair/Hair_BuzzedFemale.glb` | 50700 | `8aa69cb631554892e357007c43d3ea1258a6f8c12005d7a0b5b50ed9401e4c4d` |
| `hair/Hair_Long.glb` | 199116 | `77987c7e28db57f76ce97092bfa765cb704530b2032dad4ab83e0a0f0fa79919` |
| `hair/Hair_SimpleParted.glb` | 67984 | `40c07b5e03ab498a3f0a3b1e22d4ebf8549977c530b96e4b6e038622e02f8231` |
| `hair/textures/T_Hair_1_BaseColor.webp` | 486292 | `41bed36d951f3be06a464b426a5732482a5c16c7f42cfef21d93c3ffd4819d5e` |
| `hair/textures/T_Hair_1_Normal.webp` | 820154 | `d6fc8d690bea6e60041ddc01770305382e048e641998a0bae26fd2c9f72c62f7` |
| `hair/textures/T_Hair_2_BaseColor.webp` | 571868 | `4ba4be65327870f9953c965eef3622393c5d26fec6814ce9873570bedcc4d1db` |
| `hair/textures/T_Hair_2_Normal.webp` | 1017646 | `1835c2b58a21f46495ab31b0ccdc2dbae70d8daae22caa4d62df46078829c54e` |
| `outfits/Female_Peasant_Body_Arms.glb` | 456700 | `251b48e200c721c4c600fe1c1f7c3cdaef9f64b3e484a09c06cdb07134d83f44` |
| `outfits/Female_Peasant_Feet.glb` | 143280 | `e7038d1152be44a0d067d62556280228040f80ecd7538998af4833c6519d0cf7` |
| `outfits/Female_Peasant_Legs.glb` | 91852 | `e3bf8106d1682d8a607bb6a8860c6a70392ea536425f5f64eae2220515d3ecc0` |
| `outfits/Female_Ranger_Acc_Pauldrons.glb` | 91208 | `46d9f3fd5eefb430ace63f0eb3bd5ca013f184620858831297e706d0c19fccf2` |
| `outfits/Female_Ranger_Arms_Bracer.glb` | 267624 | `7a264279da7e98bde1697995fca0b35708857ec45730f2802b9a8493debbd924` |
| `outfits/Female_Ranger_Body_Arms.glb` | 394500 | `6b7e991fe2131a0465555adc3be3697dc79957d525fac18d13f6984ad6ff8ae1` |
| `outfits/Female_Ranger_Body_Belt_1.glb` | 78584 | `1c2a6853a995fcf6c4f08c1e2ba108c94bd045a8002be4d8c2e9cedf45849fed` |
| `outfits/Female_Ranger_Body_Belt_2.glb` | 78584 | `aa34f06cd27d3e8ebec7e767dbcfe91b5b565030f5c7cca80f1e7e80139880fa` |
| `outfits/Female_Ranger_Feet.glb` | 646584 | `63c67754a30641aa8de21fcfb42fe603dd4f07c64cc7e4f67793b4e0c85b10e2` |
| `outfits/Female_Ranger_Head_Hood.glb` | 104052 | `f95fef75400ebe9ad87c2d3fe251854822bd62313e6aa04bfbba897c879bef73` |
| `outfits/Female_Ranger_Legs.glb` | 67356 | `ef1c10ff8a75c1a7907e9f77269fa7fdb0c9efe5da5bff3c03a67b653496c5fa` |
| `outfits/Male_Peasant_Body_Arms.glb` | 433344 | `fee17e444711a56e21f8f48911202478c0ca997bd4729ee59d84ff24b10e8485` |
| `outfits/Male_Peasant_Feet.glb` | 141832 | `b849d142a66f0afb7a11a336f4a1001a8b5f814240525d7d713f9fe02e9fbeb1` |
| `outfits/Male_Peasant_Legs.glb` | 64528 | `40f16605fa4d5f53d770c42cd2163959fdcdd6dad13c0c9f446dc6eeddf9f190` |
| `outfits/Male_Ranger_Acc_Pauldron.glb` | 86012 | `fa9e87f1693d91fb5ef94a4bb2fc954041bafcb10f7780b8e3cbb8cf951389b2` |
| `outfits/Male_Ranger_Arms_Bracer.glb` | 266960 | `3f2293d41fad8c99517649147c8072372afa72c4e5430b6c88ab39617d7893eb` |
| `outfits/Male_Ranger_Body_Arms.glb` | 400308 | `ca5bdab6649026beaedfb0c72ef933442cd9bbe83602519e2006fcf3d752fc07` |
| `outfits/Male_Ranger_Body_Belt_1.glb` | 74044 | `561cf2a29555f73ad461a6f55dd211a2ebab3d69dbb23cc35565603020da3acb` |
| `outfits/Male_Ranger_Body_Belt_2.glb` | 74048 | `42eddb523fa006eccb9d70074270dc72709f2dd7fad3fa5b55e211f91dff23e5` |
| `outfits/Male_Ranger_Feet_Boots.glb` | 645932 | `68f41e55a523f36d934e9f8dd2f53e8c28a442691a09772a5ee590b9c1ec9f5a` |
| `outfits/Male_Ranger_Head_Hood.glb` | 103384 | `228491bd20f3ccd1135038aac0b6b6cf960b503516cb811eb967e8c4c86147dc` |
| `outfits/Male_Ranger_Legs.glb` | 63940 | `e78afb4801b250787be1d29baa9e63b78f5d32cb22da6185640a89c272d1ea8f` |
| `outfits/textures/T_Peasant_BaseColor.webp` | 482756 | `bd10d30e7cad2f5808f86880be314c223769258edcb384166453d3f7bdf0d87c` |
| `outfits/textures/T_Peasant_Normal.webp` | 667032 | `9af374558ea1cd0e36cb538ebd0d70d64e2d76ecacf858035584f9ebc6aad97a` |
| `outfits/textures/T_Peasant_ORM.webp` | 464286 | `0c475cddfe7ae684cbfc391f8233ba525e2d624233535d8735fd41289185d0f2` |
| `outfits/textures/T_Ranger_BaseColor.webp` | 629872 | `7aff9b74133260a614da71f8743d8502327038690f3d5da6b072758a2565e500` |
| `outfits/textures/T_Ranger_Normal.webp` | 745522 | `d01a6ded6dedbc2668ce9fd34adc274e3e8f900208d246c140e25f6d886b6d6f` |
| `outfits/textures/T_Ranger_ORM.webp` | 613644 | `921d50ff2da136a66c9dba1049295f8333338c0ce0fce857e4d056b0ae122e24` |
| `outfits/textures/T_Regular_Female_Dark_BaseColor.webp` | 335046 | `58941de9827389375f435e6c191d85f24681a85fa9c0178860733cad3df5b7e6` |
| `outfits/textures/T_Regular_Female_Normal.webp` | 568598 | `b00bde6aed40149a75dc0605fa069e45f62935ec9035026de52055c6557d2611` |
| `outfits/textures/T_Regular_Female_Roughness.webp` | 472712 | `b879d67dece8ddbae30e2295180bbb62400548272b6672c111f4908f9d28ea01` |
| `outfits/textures/T_Regular_Male_Dark_BaseColor.webp` | 325386 | `05f069e8c670f9b8ef3e8cfe036daa2417b31c3e3d455fe5ac1c00875293bf26` |
| `outfits/textures/T_Regular_Male_Normal.webp` | 604896 | `5d84de3c762ee2dc08cfb14bd1f81fc5f7ead964cc10a528c89d642790212321` |
| `outfits/textures/T_Regular_Male_Roughness.webp` | 453354 | `539c23f974f7f7fda6b8a1fa2940f40ca9815222b5b171e3095afe4404281af7` |

## 8. Obra própria do projeto

Arquivos gerados pelo próprio projeto (não são pacote baixado), em `assets/characters/lwae/`.

- **Ferreiro (ART-13a):** modelo gerado por script do projeto sobre o corpo CC0 da Quaternius Universal Base Characters (licença copiada em `assets/characters/quaternius/License_UBC_Standard.txt`, seção 7.1); sem texturas (cor por vértice). A aparência e a publicação no repositório público foram APROVADAS por Arthur em 05/12/2026, assim como, no mesmo dia, a correção da empunhadura do martelo (cabo dentro do punho; só o martelo mudou). A importação ajusta a cena por `tools/visual/lwae/lw_post_import.gd`; os bytes do GLB não são alterados.

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `ferreiro/personagem_ferreiro.glb` | 1204336 | `084dc1c498dba87f8ca5e23d9956bd6a05e31ecca066df1ce0bc9ee05dbdc9ad` |

- **Guerreira em peças (ART-13b):** peças e espada gerados por script do projeto (a engine LWAE, fora do repositório) sobre o corpo CC0 da Quaternius Universal Base Characters (mesma licença do ferreiro, seção 7.1); cabeça, cabelo, sobrancelha, tronco e braços, pernas e botas no formato do `CharacterAssembler` (esqueleto de 65 ossos, no repouso) e a espada larga como malha rígida separada (origem no ponto que a mão segura, +Y para a ponta; deslocada em +12,5 cm ao longo de Y em relação à exportação da engine); sem texturas (cor por vértice). A aparência é a da guerreira R2, referência oficial aprovada por Arthur em 04/12/2026; entram só os ativos finais pedidos em `docs/operacao/PEDIDO_ARTE_PREVIA_3D.md`, sem arquivos-mestres, receitas nem ferramentas. A importação ajusta a cena por `tools/visual/lwae/lw_post_import.gd` (cor de vértice em sRGB; mantém a malha de sombra e a compressão de atributos que o importador gerar, e a espada importada tem as duas); os bytes dos GLB não são alterados. O `espada_larga.attach.json` (ART-14a) é dado, não modelo: o osso `hand_r` e a empunhadura de porte da espada (16 números, os da conferência do punho fechado da ART-13b), obra própria, no formato fechado de `docs/arte/CONTRATO_ATTACH_WEAPON.md`. O `boots.ground.json` (ART-14d) também é dado, não modelo: os pontos de contato da sola no espaço dos ossos, obra própria, gerado por `tools/assets/measure_ground_contacts.gd` a partir do `boots.glb`.

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `guerreira/boots.glb` | 101196 | `2655c74c219ca3a4cc83c8a9dc3ea16b037fda0df27be11d2d17d1dcc1ead3f3` |
| `guerreira/boots.ground.json` | 527 | `711e87bec3a354b09e8581c7ded76196a655d7b4935f74da9886d39c606ea253` |
| `guerreira/espada_larga.attach.json` | 208 | `59e608ac63f1220812767e91a6e5bfc2634fa048a4cfb77742071782cf2647e5` |
| `guerreira/espada_larga.glb` | 13456 | `bb5b4ce1d121990076edbdab8a328db3eff02c4cbb2026e6256f74d3fcecff13` |
| `guerreira/eyebrow.glb` | 26596 | `763444ef0abf3e2ce7f1ef52ddce1fcd82924a34d4423530e7b697f7a3205658` |
| `guerreira/hair.glb` | 112304 | `6653672a35d72fbf6d26fbc51f7f82a4fcfcab204f907b40706b6b2c48ec94c6` |
| `guerreira/head.glb` | 90896 | `fc04a56c574c33285ead852f24abe6a5fdeb13e294ce5bfd2aef4f37ce56b8a5` |
| `guerreira/legs.glb` | 211396 | `b0d7f5234a0c80eb39fdefe9347fd604edeb5485f2df84fdce04f7d04ac8fda9` |
| `guerreira/torso_arms.glb` | 863364 | `1154a14be66d5dde53c0faa5ecdb1bd638357b085faba56deea0d26d07cb1cc0` |

- **Armaduras pesadas em peças (ART-15a):** bronze, ferro, aço, osso e cristal, mulher e homem, aprovadas por Arthur em 14/12/2026 e publicadas por ordem dele (14/12). Geradas por script do projeto (a engine LWAE, fora do repositório, assim como receitas e arquivos-mestres) sobre o corpo CC0 da Quaternius Universal Base Characters (mesma licença do ferreiro, seção 7.1); cor por vértice, sem textura. Lança e escudo não entraram. `conjuntos.json` são as linhas no formato do catálogo, fora do catálogo público; a mulher reaproveita a cabeça e as sobrancelhas da guerreira. Total: 12307998 bytes em 34 arquivos, **fora** do teto de 20 MiB (que conta só os ativos da Quaternius) e com orçamento próprio de 12 MiB no teste, aceito por Arthur em 14/12 para esta entrega (não é o limite da biblioteca artística).

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `armaduras/aco_homem/boots.glb` | 163548 | `22e8d4fa2c8b40818a819ee56fb93934b3c8998b3851a017402b178c2674c7dd` |
| `armaduras/aco_homem/legs.glb` | 216812 | `21cd916f65a9dc237b670fcae2132166f9c8b75a269fd84c9beae14712d4f412` |
| `armaduras/aco_homem/torso_arms.glb` | 822836 | `bc894097900552b8458b89c91591cc261f094330a812369f91cc83a36a8fdcc8` |
| `armaduras/aco_mulher/boots.glb` | 160984 | `5a77f7ced61b4573852c04dede247883e669ed4ec2bff5f9164a40f4011645e2` |
| `armaduras/aco_mulher/legs.glb` | 212304 | `c54d6ab5be20dee659f084892cb64d6320f1282dffb2b9c7a20757917a20b280` |
| `armaduras/aco_mulher/torso_arms.glb` | 827624 | `6a056af97ab5c24c609c7207c713e2b839bfb105a334749f5a5979f82abf83b5` |
| `armaduras/bronze_homem/boots.glb` | 157036 | `c6aff156cdb16ac75001d56fa8d295f58d3a789eaece8b380dde7813f9168ea2` |
| `armaduras/bronze_homem/legs.glb` | 210652 | `488581c0b1b0a415cbc547cb10e1252ca410b9ba47160b7629351d1330327948` |
| `armaduras/bronze_homem/torso_arms.glb` | 851380 | `588878fa8eb80fd0eb181611191966f39fbff578a5a5c9b2d89d5186ed21b1b1` |
| `armaduras/bronze_mulher/boots.glb` | 154476 | `f96b01197ef37760872f7606f7fd2ef910012d05875d439a1f88b8705feb6493` |
| `armaduras/bronze_mulher/legs.glb` | 206148 | `926c9d1a19dcb663b93e90c48bfc9bf7eb2bf26a684575b506dc1afc23ea71f0` |
| `armaduras/bronze_mulher/torso_arms.glb` | 844764 | `8207a03f9715b65f0ecb2711320262f36a3a5697ebd49ba45d624beae343a666` |
| `armaduras/conjuntos.json` | 5647 | `cbf64fb686e2d99d626e9f1ef0d8ece8638513c095a5d03f9baf894580df224c` |
| `armaduras/cristal_homem/boots.glb` | 153492 | `ef477ad5e76b097dbed974a668a2fab1f980c5000cc15b685ab1647d6da3edff` |
| `armaduras/cristal_homem/legs.glb` | 219052 | `3012cd45c4c89a80832c67873d119abf63f809b19d0acdc15a6655cde2e812c4` |
| `armaduras/cristal_homem/torso_arms.glb` | 844780 | `381ee5a73c8766c539df27c345eae32605c9b163390dc394e329b4fc783c981d` |
| `armaduras/cristal_mulher/boots.glb` | 150932 | `4cf49632c0b361b14a3decb4e382a818700d2a7f25374e25cf33003964ff28a3` |
| `armaduras/cristal_mulher/legs.glb` | 214544 | `1a925a4e1c00cc0958579e2a567da46dfd4fb0c8d88cb2437008f71dc0109c23` |
| `armaduras/cristal_mulher/torso_arms.glb` | 849568 | `5b75cc7dd891c2c428fbb3dd8539a35291b3a0ad02b2ecd8909341d53ed5107d` |
| `armaduras/ferro_homem/boots.glb` | 164400 | `ce948c0b624d70ba60d9a7ad3b32e19295e8daae39be67817256dad52f2c9019` |
| `armaduras/ferro_homem/legs.glb` | 239188 | `ab9604a11adb0002546060ecdd50ad97c4ada3764e2daf1e4ebac8265b3010d3` |
| `armaduras/ferro_homem/torso_arms.glb` | 831256 | `885db94fcd47bbb3bcc83ad51abbd14ee091a7fd6622bdc1c23dc075c04e726c` |
| `armaduras/ferro_mulher/boots.glb` | 161840 | `ce37198f5f108abdc48ad129fb482ea7caeb76a4153beecaa0583fb52b303f2d` |
| `armaduras/ferro_mulher/legs.glb` | 234684 | `0e4636d29168e8913177a00ed14b4ad11c2d3fe44da027fa8d0dab21b34a6419` |
| `armaduras/ferro_mulher/torso_arms.glb` | 836040 | `a58aee20f4a3c4b510b6e9774191ac3d01af84bb554461cbea2ecc7788c76988` |
| `armaduras/homem/beard.glb` | 55540 | `da8a41e18ccf17dddc720909f45a4c1750791fa7e0da50bb5c89cbd608feb009` |
| `armaduras/homem/eyebrow.glb` | 26772 | `86f3322697ba17ed8de1b2b92fad778fd22f29fb310209ad0b6f186ca4f99478` |
| `armaduras/homem/head.glb` | 84864 | `8b5dd9d7055df1937f2d88f8edf59874406730395e2d3d855e8c182da74e94ff` |
| `armaduras/osso_homem/boots.glb` | 170636 | `a1621f238dde10725324defa8531e86ada56d63e6cc357b3ad388e56bce7a3a9` |
| `armaduras/osso_homem/legs.glb` | 249220 | `1ac02c7f333d02a02a7a5a506592ca5b28a4607f8ccc9f186b25df78d189e07d` |
| `armaduras/osso_homem/torso_arms.glb` | 785244 | `55ec6be21d1bb2c817adc1af6bebb59b9eb54a881ac4a338dbc4af5338f78920` |
| `armaduras/osso_mulher/boots.glb` | 168084 | `08cc7e79ed6a6628499a654a9431dc6ce64bda5fdfc2697ded866eb2871d3f25` |
| `armaduras/osso_mulher/legs.glb` | 244716 | `a67cb40e8502412a024411f4c0ab24b6da22c92ebe28958218b7aca2a7412f48` |
| `armaduras/osso_mulher/torso_arms.glb` | 790032 | `2b0021e6c738ad755568846080fa0d99ed1868fbc84442c5e0e067ee8e2cc4a4` |

- **Armadura leve de bronze (ART-15c):** mulher e homem, aprovadas por Arthur (a da mulher em 10/12/2026; a do homem, peça própria, em 14/12/2026), e os contatos de chão das botas de bronze (leve e pesada). Mesma origem e licença da pesada. A mulher usa o cabelo da guerreira. A linha de `conjuntos.json` acima já é a nova.

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `armaduras/bronze_homem/boots.ground.json` | 915 | `ee495abee578a54f54cd7f0d35f645265f44cff575a0155c991f59878b3a331e` |
| `armaduras/bronze_leve_homem/boots.glb` | 101168 | `3fbc7779804f7a5b0ebcd22c0aacefb80b0c7ecf9ed413e335fbfae0204f50c7` |
| `armaduras/bronze_leve_homem/boots.ground.json` | 535 | `fd65194feed4f99a52aaecfbb78968caab4245771a18a346bd5d6434d796c661` |
| `armaduras/bronze_leve_homem/legs.glb` | 223220 | `a8de65f477450a47a71ad3d99922204b467900803f564f6c680b684d1ef2be02` |
| `armaduras/bronze_leve_homem/torso_arms.glb` | 645656 | `b2b800108e91797b57b4469bd475fb7ff52b57ed4c522c9a367b0c6e2eed8978` |
| `armaduras/bronze_leve_mulher/boots.glb` | 101196 | `a207184f950bf68df6616ff7b146a1757a004b7f642c0070c73379e9f4a7c716` |
| `armaduras/bronze_leve_mulher/boots.ground.json` | 527 | `711e87bec3a354b09e8581c7ded76196a655d7b4935f74da9886d39c606ea253` |
| `armaduras/bronze_leve_mulher/legs.glb` | 218724 | `915f6e6acce819a1d0f6d581e69663bdd858b35d159961e3aa360f61dcdbb470` |
| `armaduras/bronze_leve_mulher/torso_arms.glb` | 644412 | `b91bb49945de4e67f279160509308187bd46b06afcbe3a7a525db0b5f0966fd2` |
| `armaduras/bronze_mulher/boots.ground.json` | 786 | `50d1003c5ea66e649ac1dc48b23e8344c6bc21a71b78796df50bbc3fccc20b0c` |
| `armaduras/homem/hair.glb` | 111172 | `174c4a841f3f0f93cbc565454d2358c3972073f8a6555395755c34f9eb8d6e77` |

Pasta `armaduras/` com a leve: 14357406 bytes em 45 arquivos. O teto próprio do teste passa de 12 para 14 MiB, aceito por Arthur em 15/12/2026 ("Sim, publicar"); o teto de 20 MiB (só a Quaternius) não muda.

- **Jazida de bronze (`poi_ore_b`):** modelo do ponto de coleta do minério de bronze, para `assets/world/jazidas/` (fora de `assets/characters/lwae/`; a tabela traz o caminho completo). Aceito por Arthur em 16/12/2026 ("Aceitar a família"; relato da lw-arte). Obra própria: geometria gerada por script do projeto (a engine LWAE, fora do repositório) e exportada pelo Blender 5.3 (exportador glTF); rochas e pepitas calculadas no próprio script, com as cores do projeto em cor por vértice (`COLOR_0`), sem textura nem imagem; sem modelo, textura, fonte nem HDRI de terceiros. As imagens de referência que Arthur enviou serviram só de guia de estilo e ficam fora do repositório: nada delas foi copiado, traçado nem importado. 780 triângulos em dois nós: `deposit_ore_bronze` (764) e `deposit_ore_bronze_base`, o disco de terra (16). As jazidas de ferro e de pedra ficam fora por ora; cada uma ganha a sua linha quando entrar.

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `assets/world/jazidas/deposit_ore_bronze.glb` | 52908 | `bfd7b063f896838c771bc99cf2af4846d25799745f6db9105469f07c0ff7ec2d` |

- **Clipes de coleta (ART-16a):** `gather_chop` (cortar madeira com o machado, 1,2 s) e `gather_mine` (minerar com a picareta, 1,3 s), aceitos por Arthur em 16/12/2026 ("Aceitar os dois") depois de ver as tiras de quadros. Gerados por script do projeto (a engine LWAE, fora do repositório, assim como scripts e receitas), em Python puro: cinemática inversa dos braços e das pernas, giro da coluna e olhar sobre o esqueleto de 65 ossos da Universal Animation Library da Quaternius (CC0, seção 7.1, `assets/characters/quaternius/License_UAL.txt`); os ossos que o script não move ficam na pose do quadro 0 do `Idle_Loop` da mesma biblioteca. No formato do `UAL1_Armed_Subset.glb`: só o esqueleto, o `skin` e uma animação, com a rotação de todo osso e a translação de `root` e `pelvis`, 30 quadros por segundo, laço fechado, sem malha. O `gather_states.json` (ART-16a) é dado, não modelo: obra própria, no formato fechado descrito em `docs/arte/ENTREGA_ART-16a.md`; fica em `assets/characters/quaternius/animations/`, ao lado do `armed_states.json`, e por isso a linha dele está na tabela da seção 7.1, não nesta. O `gather_pick` dele aponta para o `PickUp_Table` que já está no `UAL1_Standard_Subset.glb` (nenhum arquivo novo).

| Arquivo | Bytes | SHA-256 |
|---|---|---|
| `animacoes/gather_chop.glb` | 72940 | `5ffcb97655b987f59a09c458f0484b21a9fa53a2b83cb1fb8cc9b94a152363ed` |
| `animacoes/gather_mine.glb` | 76144 | `bd49ce9bc469b2be5885adf12e12da77641a9c74e23020f9ca6ca308b753b057` |

Pasta `animacoes/`: 149084 bytes em 2 arquivos (fora do teto de 20 MiB, que conta só os ativos da Quaternius, e do orçamento das armaduras).
