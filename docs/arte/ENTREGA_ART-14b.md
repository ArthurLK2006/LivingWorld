# Entrega ART-14b: subconjunto armado da UAL, `Sword_Idle` e `Sword_Attack` (frente artística → Maestro)

06/12/2026. PR em rascunho (base `art-13b-guerreira-pecas`, #300), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só dados de animação e a ferramenta que os gera; nada aqui liga animação armada ao jogo.

## 1. PR e commit
PR em rascunho · ramo `art-14b-armed-clips` (base `39caeb6`, a ponta do `art-13b-guerreira-pecas`) · código `6b946ad7` (o primeiro, `ebc66e5c`, subia o teto de tamanho e foi substituído; ver 7) · correções da 2ª revisão `9a4d65a3` · o commit de documentos (este arquivo) vem depois.

## 2. Arquivos alterados
- Ativos novos: `assets/characters/quaternius/animations/UAL1_Armed_Subset.glb` (153.788 bytes) e o `.import`. O `UAL1_Standard_Subset.glb` segue byte a byte como estava (SHA-256 `f2d72a83…`).
- Ferramenta: `tools/assets/process_quaternius.gd` (modo novo `--armed <ual.zip> [saida]`: confere só o SHA-256 do zip da UAL e escreve só o arquivo armado; a regeneração completa dos 3 zips também o escreve, logo depois do Standard; o arquivo armado leva só as trilhas que o `CharacterRetarget` lê) e o wrapper `tools/assets/process_quaternius` (repassa `--armed`).
- Teste novo: `tests/unit/test_character_animations_armed.gd` (10 testes, 161 asserts). `tests/unit/test_character_assets.gd` NÃO muda (o teto de 20 MiB do diretório fica como estava).
- Docs: `docs/arte/MANIFESTO_LICENCAS.md` (tabela da UAL, 7.1, transformação 7 com o comando de regeneração, tamanho final e SHA-256), `assets/characters/quaternius/README.md` e este arquivo.
- Nada em `src/`, `data/`, simulação, economia, ponte, saves, profissões ou rotinas.

## 3. Contratos afetados
Nenhum. O catálogo público (`data/presentation/character_catalog.json`, protegido) NÃO ganha chave nem caminho do arquivo armado: os dois clipes serão pedidos por `CharacterRetarget.library_for(destino, {chave: {"path": ..., "name": ...}})` ou pelo `add_clips` da ART-14c, ou entram no catálogo quando o Maestro decidir.

## 4. Asset e licença
Dois dos 43 clipes da Universal Animation Library [Standard] (Quaternius, **CC0 1.0**; `License_UAL.txt` já está no diretório; o zip, de 15.904.933 bytes e SHA-256 `cc73fc4e…`, fica FORA do Git e é conferido pela ferramenta). Ficam o esqueleto de 65 ossos (mesmos nomes e ordem do Standard), o `skin` e as 2 animações, sem malha; as trilhas são cópias sem alteração (versão sem movimento de raiz), só que apenas as que o retarget lê: a rotação de todo osso e a translação de `root` e `pelvis` (a escala e a translação dos demais ossos ele ignora, e eram cerca de 60% dos dados). SHA-256 do arquivo: `d95d523db0bd3415003203563781f342d47af49e2fe9f3352bd1a1477a1395fa`.
- Nomes depois da importação: `Sword_Idle` (1,667 s) e `Sword_Attack` (1,533 s). Os dois chegam em `LOOP_NONE` (não levam o sufixo `_Loop`): quem tocar o idle em laço precisa ligá-lo (primeira e última chave de rotação coincidem: 0,0° de salto).
- A ferramenta é determinística: duas execuções seguidas deram o mesmo arquivo (`cmp` idêntico). Conferência contra o arquivo anterior (completo, 358.632 bytes), chave a chave no Godot: 5.249 chaves, 0 diferenças.

## 5. Testes
- `test_character_animations_armed.gd`: 10 de 10, 161 asserts. Cobre: só os 2 clipes, com os nomes e comprimentos medidos; o mesmo esqueleto do Standard (65 ossos, nomes e ordem); toda trilha apontando para um osso existente; as trilhas que o retarget lê (rotação com piso de 50, translação só em `root` e `pelvis` com a pelvis presente, nenhum outro tipo); a cadeia do braço direito (`clavicle_r`, `upperarm_r`, `lowerarm_r`, `hand_r`) com rotação nos dois clipes, com controle negativo; a lista `READ_MOVING` da ferramenta igual à `MOVING_BONES` do retarget; nenhuma malha; o `Sword_Idle` sem salto no laço (limite de 0,5°, medido 0,0°), com o controle negativo de um salto sintético de 10°; e o teto de tamanho do arquivo (240.000 bytes).
- `tools/check_all` no commit de código `6b946ad7`: **VERDE** (`EXIT=0`). 437 scripts, 3.444 testes, 3.436 passando e 8 pendentes por falta do ativo local do Ice Warrior (fica fora do Git), 392.161 asserts, 989 s. GDScript sem avisos de compilação (897 scripts verificados).
- O commit seguinte (`9a4d65a3`) só mexe no manifesto e em `test_character_animations_armed.gd` (mais dois testes e um limite de laço mais justo); conferido com esse teste (10 de 10) e `test_character_assets.gd` (6 de 6, 489 asserts) rodados isolados, com a varredura de avisos do GDScript (897 scripts, sem avisos) e com um mutante (o `READ_MOVING` da ferramenta sem a pelvis), que o teste novo mata; correção posterior: este PR empilhado NÃO tem CI (o workflow só roda em PR com base no `main`), então o commit final não passou pela suíte completa; o CI roda quando a base virar `main`.
- Revisão independente (revisor de contexto novo, só leitura, duas rodadas): 1ª rodada (`ebc66e5c`): sem bloqueio; 1 achado importante (subir o teto para 21 MiB era ajustar o teste para passar, AGENTS 9.5 nº 5), resolvido trocando a saída em `6b946ad7` (teste intocado, arquivo enxuto), e 4 menores (números velhos da entrega, o tamanho do `tar.gz`, a ordem das checagens do wrapper numa máquina sem Godot e lacunas do teste novo), tratados, menos o do wrapper, que segue a ordem do modo antigo. 2ª rodada (delta `ebc66e5c..6b946ad7`): sem bloqueio; o ramo novo da ferramenta confere, o do Standard é idêntico ao de antes e o teste de tamanho segue com 0 bytes de diferença; 4 menores, tratados em `9a4d65a3`: o total do manifesto (20.899.548, folga de 71.972; antes 20.899.512 e 72.008), a frase "o teste confere os dois" (agora existe o teste do `READ_MOVING`), a cobertura da cadeia do braço direito e esta entrega, que ainda descrevia a rodada anterior. O que ele não pôde verificar sem Godot (compilação e testes) está coberto pelas execuções acima; `--armed` contra o zip original segue sem rodar (o zip não está nesta máquina).
- Sem janela do Godot (regra do projeto).

## 6. Desempenho disponível
Só dado: 154 KB em disco (cerca de 72 KB compactado) e 2 clipes de trilhas de rotação (sem custo de execução até alguém os tocar). Não medido no jogo.

## 7. Pendências técnicas
- **Teto de tamanho (para o Maestro e Arthur): folga de 71.972 bytes (0,3%).** O diretório `assets/characters/quaternius` (que `test_character_assets.gd` mede inteiro, `.import` e licenças incluídos) fecha em 20.899.548 bytes contra o teto de 20 MiB (20.971.520). A primeira versão desta entrega (arquivo completo, 358.632 bytes) estourava o teto em 132.836 bytes e subi o teto para 21 MiB; a revisão apontou, com razão, que isso era ajustar o teste para passar (AGENTS 9.5 nº 5). Troquei: o teste voltou ao original e o arquivo armado ficou com só as trilhas que o retarget lê. A próxima adição de cerca de 72 KB neste diretório (outro clipe armado, por exemplo) volta a esbarrar no teto; as saídas são mover os clipes para fora do diretório, trocar o teto por um orçamento por tipo de arquivo ou enxugar outro ativo. Decisão deles; não mexi no teste.
- Os clipes ainda não estão em catálogo nem ligados a estado: a máquina de estados e o andar e o correr armados (compostos com o braço do `Sword_Idle`) são da ART-14c.
- O modo completo da ferramenta (3 zips) não foi executado nesta máquina (faltam os zips do Fantasy e do UBC); o trecho da UAL foi simulado num script de apoio fora do repositório: o Standard saiu com o SHA-256 versionado (`f2d72a83…`) e o armado com o novo. `--armed` contra o zip original também não rodou aqui pelo mesmo motivo (a revisão não pôde confirmar "trilhas sem alteração" por esse caminho; a conferência chave a chave contra o arquivo anterior cobre a cópia).
- O teste não fixa o número exato de trilhas de rotação (piso de 50, medido 54): o importador do Godot tira as trilhas que nunca mudam e o número pode mudar com a versão do motor; o que ele garante é a cadeia do braço direito, a pelvis e o tipo das trilhas.
- Ficam de fora até haver inimigos e magias (nada no jogo os usa): golpe recebido, morte, rolamento, agachar e magia.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Merge. Sem aceite visual (só dados) e sem arquivo protegido.

## 9. Possíveis conflitos
- `docs/arte/MANIFESTO_LICENCAS.md` (tabela da UAL, 7.1, tamanho final e a tabela de hashes) e `assets/characters/quaternius/README.md` podem receber edição de outro PR de arte; a ART-14a mexe no mesmo manifesto em outras linhas (a de hashes da guerreira e uma frase).
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
