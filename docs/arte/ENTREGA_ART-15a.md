# Entrega ART-15a: armaduras pesadas em peças (frente artística → Maestro)

14/12/2026. PR sem auto-merge; a integração é decisão do Maestro e de Arthur. Nada aqui liga as armaduras ao jogo.

## 1. O que entra
- `assets/characters/lwae/armaduras/`: bronze, ferro, aço, osso e cristal, mulher e homem, em `torso_arms`, `legs` e `boots` (o formato das peças da ART-13b,
  65 ossos, uma superfície, cor por vértice, sem textura); cabeça, sobrancelhas e barba do homem em `homem/`; `conjuntos.json` com as linhas no formato do
  catálogo. A mulher reaproveita a cabeça e as sobrancelhas da guerreira (arquivos idênticos).
- Teste novo `tests/unit/test_character_armor_sets.gd` e a seção da ART-15a no `MANIFESTO_LICENCAS.md` (SHA-256 de cada arquivo).
- Aprovação: Arthur, 14/12: bronze "Aprovado" (o homem refeito com peitoral, saia e capa próprios); as outras quatro "não precisam de nova rodada"; e "Sim,
  publicar".
- Fora: lança e escudo, o catálogo público, a ligação ao jogo, a engine, as receitas e os arquivos-mestres.

## 2. Tamanho (P44)
**Aceito por Arthur em 14/12:** "Aceito o acréscimo de 11,7 MiB, mantendo os cinco materiais e os dois corpos. Concordo com o orçamento específico de 12 MiB
para esta entrega, sem transformá-lo em um limite definitivo de toda a biblioteca artística." Nenhuma compressão ou otimização agora.

| | bytes |
|---|---|
| Armaduras (33 GLB e `conjuntos.json`) | 12.307.998 (11,7 MiB) |
| Ativos da Quaternius, os que o teste de 20 MiB conta (não mudam) | 19.593.386 (folga de 1.378.134) |
| `assets/characters/lwae` antes deste PR | 2.633.984 |

- **Por que a pasta é separada da contada:** `assets/characters/lwae/` é a pasta da obra própria desde a ART-13 (ferreiro e guerreira); o teste de 20 MiB soma só
  o pacote de terceiros. As armaduras **não caberiam** no teto de 20 MiB: são um acréscimo real de 11,7 MiB ao jogo. Nada foi movido para fugir de verificador, e
  o teto de 20 MiB não mudou.
- **Teto desta entrega:** o teste novo limita a pasta das armaduras a 12 MiB (12.582.912).
- **O que dá para reduzir** (não aplicado):
  - pesos da pele em 16 bits em vez de 32: cerca de 1,7 MB, sem perda visível (conversão na exportação);
  - publicar só um sexo: cerca de 6,1 MB (mulher) ou 6,2 MB (homem), em vez de 12,3 MB;
  - publicar só o bronze, os dois sexos: cerca de 2,6 MB.

## 3. Limites
- Visual conferido em renderizações do Blender (mesmas peças e animações); nenhuma janela nem captura do Godot.
- O homem de ferro, aço, osso e cristal usa a forma feminina ajustada ao esqueleto dele; só o do bronze foi refeito no corpo masculino.
- Sem arquivo de contato das botas (`boots.ground.json`): a trava de chão do montador não foi ligada para estas peças.

## 4. Testes
- `test_character_armor_sets.gd`: 4 testes (33 peças com os mesmos 65 ossos; os dez conjuntos montados abaixo de 10.000 triângulos, na altura e no chão; troca
  de armadura sem mexer no esqueleto; teto da pasta). Com `test_character_assets.gd`: 10 de 10.
- `tools/check_all`: os 3.722 testes sem falha (8 pendentes do Ice Warrior, ativo fora do Git), mas a execução saiu VERMELHA por um aviso de compilação no teste
  novo (variável com o nome de um método do GUT). Corrigido; `check_gdscript_warnings` (965 scripts, sem avisos) e os dois arquivos de teste refeitos depois. A
  verificação completa sobre o commit final é a do CI.
