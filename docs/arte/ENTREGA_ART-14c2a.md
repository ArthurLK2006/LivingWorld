# Entrega ART-14c-2a: a receita das posturas armadas e o leitor `ArmedStance` (frente artística → Maestro)

07/12/2026. PR em rascunho (base `art-14c-estados`, #317), sem auto-merge. **Não integrar** antes da revisão do Maestro e da aprovação expressa de Arthur. Só um arquivo de configuração sob `assets/` e o leitor dele; nada aqui liga animação armada ao jogo.

## 1. PR e commit
Ramo `art-14c-2a-receita` (base `ceeb185d`, o último commit de código do `art-14c-estados`) · código `ec121c81` · contrato e parágrafo único `172bd6e7` · correções da revisão independente `0c8f7a3b` (último commit com código) · este arquivo no commit seguinte.

## 2. Arquivos alterados
- `src/presentation/world_view/characters/armed_stance.gd` (+ `.uid`), novo: `ArmedStance` (`load_file`, `from_json`, `key_of`, `LoadResult`).
- `tests/unit/test_armed_stance.gd` (+ `.uid`), novo: 6 testes, 641 asserts, 141 casos de recusa.
- `assets/characters/quaternius/animations/armed_states.json`, novo, 436 bytes: a postura `sword` (clipes `Sword_Idle` e `Sword_Attack`, `contact_s`, a cadeia do braço direito a travar, o que compor, velocidades e misturas).
- `docs/arte/MANIFESTO_LICENCAS.md` (UMA linha de hash), `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md` (status e "como ficou") e o parágrafo único de `docs/modules/presentation.md`.
- Nada em `data/`, simulação, ponte, saves, `project.godot`, `tools/check_*` nem em teste existente.
- Tamanho (AGENTS 5.2, sem comentário, linha em branco nem `.uid`): 145 linhas em `src` + 169 em testes = 314, mais 16 do JSON. Passa das ~300 e fica dentro da tolerância de 450.

## 3. Contratos afetados
Nenhum contrato existente muda. Nasce o formato do arquivo `armed_states.json`, versão 1 FECHADA (chave desconhecida em qualquer nível é erro), descrito no contrato da ART-14c. O leitor não confere se o GLB existe: quem cruza receita e ativo é o driver (14c-2c). O catálogo público (`data/presentation/character_catalog.json`, protegido) não muda.

## 4. Asset e licença
O JSON é configuração nossa, sem conteúdo de terceiros; aponta para o `UAL1_Armed_Subset.glb` da ART-14b (Quaternius, CC0 1.0), que não está neste ramo. Entra no teto de 20 MiB de `assets/characters/quaternius` (436 bytes; depois da 14b a folga fica perto de 71,5 KB) e no manifesto de hashes.

## 5. Testes
- `test_armed_stance.gd`: os valores entregues campo a campo, determinismo, uma recusa por regra (141 casos, contados exatamente), NaN e infinito nos 4 campos numéricos, as bordas de cada faixa, e que uma postura ruim falha o arquivo inteiro.
- `tools/check_all`: VERDE em `391ccf19`, antes de reposicionar o ramo sobre `ceeb185d` (440 scripts, 3.469 testes, 3.461 aprovados, 8 pendentes, 393.194 asserções, 1.117 s), e no topo da pilha `158920c1`, que contém este ramo já reposicionado: 441 scripts, 3.482 testes, 3.474 aprovados, 8 pendentes (o modelo Ice Warrior, fora do Git), 393.901 asserções, 984 s; GDScript sem avisos. PR empilhado: sem CI do GitHub (o workflow só roda com base no `main`).
- Mutantes (um ponto por vez): 19, todos mortos (17 na primeira rodada e 2 sobre as correções).
- Revisão independente (revisor de contexto novo, só leitura, 30 entradas hostis numa sonda): sem bloqueio; 1 importante e 4 menores. O importante: a ordem de `speeds` igual à de `compose` não era provada (nos casos do teste o texto e o `compose` vinham na mesma ordem), provada agora com o texto que traz `jog` antes de `walk`. Menores aplicados: `Variant` justificado, número exato de casos e um id de uma letra, e a frase do cabeçalho sobre avisos do parser de JSON do motor. Não aplicado: a frase de tamanho total do manifesto (ver 7).
- Sem janela do Godot (tudo `--headless`).

## 6. Desempenho disponível
Não medido. Um JSON de 436 bytes lido uma vez na ligação; nada por quadro.

## 7. Pendências técnicas
- As velocidades `walk` 0,99 e `jog` 5,87 m/s (pé de apoio colado) e o `contact_s` 0,4333 s vieram de medições desta frente sobre os clipes retargetados da guerreira, com script descartável que não ficou versionado; a revisão não pôde verificá-las e elas seguem [HIP]. Pretendo medi-las de novo num teste da 14c-2c, que carrega os clipes e a guerreira reais.
- As velocidades são as da guerreira: outro corpo precisará de outra receita (ou de uma versão 2 por corpo).
- A frase "Tamanho final" e o item "Animações" do manifesto não citam o JSON: ficam para a 14c-2c, que junta a 14b (a 14b muda a mesma frase; mexer aqui criaria conflito).
- O parser de JSON do Godot pode avisar por conta própria (literais fora da faixa, escape `\u0000`), comum a todos os leitores do projeto.

## 8. Autorizações necessárias (Arthur; para o Maestro registrar em PENDENCIAS)
1. Merge. Sem aceite visual neste PR e sem arquivo protegido.

## 9. Possíveis conflitos
- `docs/arte/MANIFESTO_LICENCAS.md` (a 14b muda a tabela da UAL e a frase do tamanho; aqui só há uma linha de hash).
- `docs/modules/presentation.md` (o mesmo parágrafo se atualiza em cada PR da pilha) e `docs/arte/CONTRATO_ESTADOS_ANIMACAO.md`.
- Nenhum arquivo em comum com combate, saves, economia nem Inventário 2.0.
