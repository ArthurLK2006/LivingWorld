# Entrega P44: texturas dos personagens menores, sem perda · 07/12/2026

## O que mudou
- As 24 texturas WebP de `assets/characters/quaternius/` foram regravadas com o compressor no esforço máximo (método 6, fator 100; antes, o padrão do Godot, 2 e 25).
- `tools/assets/process_quaternius.gd` passa a gravar por `encode_texture`, com os mesmos valores (ajuste só durante a gravação; o `project.godot` não muda).
- Teste novo `tests/unit/test_character_texture_encoding.gd` (3 testes, 17 verificações): a ferramenta grava no método 6, fator 100 (comparado com uma codificação feita na mesma máquina, porque os bytes do WebP podem variar entre sistemas), as texturas de olho versionadas têm o tamanho desse esforço (bem menores que o padrão do Godot, o controle), não há perda, os ajustes voltam ao que eram e imagem vazia dá bytes vazios. 7 mutantes da ferramenta reprovados; uma textura com perdas no lugar da versionada também é reprovada.
- `docs/arte/MANIFESTO_LICENCAS.md`: as 24 linhas (bytes e SHA-256), o total do diretório e o tamanho compactado.
- Nada mais: nenhum GLB, animação, `.import` ou licença mudou, o teto do teste continua 20 MiB e nenhum arquivo saiu do lugar.

## Antes e depois (sobre `origin/main` 9e875b7; o diretório não mudou desde cb89e1d6, de onde o ramo saiu)
| | antes (bytes) | depois (bytes) |
|---|---|---|
| 24 texturas WebP | 13.664.226 | 12.125.268 |
| diretório (118 arquivos) | 20.744.328 | 19.205.370 |
| folga até o teto de 20 MiB | 227.192 | 1.766.150 |
| `tar.gz` do diretório | 16.223.012 | 14.934.056 |

## Provas (Godot 4.7.2, sem janela)
1. Pixels decodificados, formato e dimensões idênticos aos do `main`: 24 de 24.
2. Calibração: regravar os pixels decodificados com o padrão do Godot reproduz os arquivos antigos byte a byte, 24 de 24. Como todos são RGB (sem alfa), a ferramenta, lendo os originais, grava exatamente os arquivos novos.
3. Textura importada para a placa de vídeo (`.s3tc.ctex`) idêntica antes e depois: 24 de 24, com a reimportação confirmada (o md5 da origem mudou nas 24).
4. `tools/check_all`: VERDE no commit anterior ao rebase e aos dois ajustes do teste: 436 scripts, 3.426 testes (3.418 passando, 8 pendentes do Ice Warrior), 391.810 verificações, sem avisos (896 scripts). Depois dele mudaram o teste e a base (9e875b7, que não toca nada daqui); teste e avisos (898 scripts) conferidos de novo e o CI roda o conjunto na base atual.
5. Revisão independente: duas do código e das texturas, sem achado bloqueante nem importante; uma do teste reescrito, com 1 importante (uma textura com perdas passaria), corrigido e confirmado pelo mesmo revisor. Fica aceito que o tamanho só separa do padrão do Godot, não do esforço exato.

## Não verificado
- A ferramenta não rodou de ponta a ponta: o zip do pacote Fantasy não está neste Mac e baixar exige autorização. A prova 2 cobre a equivalência.

## Fora desta entrega
- Filtrar as trilhas do `UAL1_Standard_Subset.glb` (mais cerca de 658 mil bytes, medidos numa reconstrução fora do jogo) depende do código que o #308 cria; entra depois dele, para não colidir.

## Colisão com a pilha do #300
- Ensaio de junção (`git merge-tree`): #300, #306, #317, 14c-2a e 14c-2b entram limpos. Só o #308 colide, em dois parágrafos do manifesto (item 1 e "Tamanho final"); quem entrar por último ajusta os dois à mão. Com os dois no `main`, o diretório fica com 19.360.590 bytes (antes das linhas da 14c-2a).
