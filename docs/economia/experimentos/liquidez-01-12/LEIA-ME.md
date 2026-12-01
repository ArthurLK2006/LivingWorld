# Liquidez dos mercados (01/12/2026): scripts e saídas arquivados

Documento: [liquidez-dos-mercados-01-12.md](../../liquidez-dos-mercados-01-12.md). **Nada do jogo foi alterado** em nenhuma destas medições. Jogo real, semente padrão, 30 dias, sem o jogador, só `--headless`.

| Arquivo | O que é |
|---|---|
| `base_oficial_30dias.txt` | A saída CSV de `tools/measure_economy --days 30` (a linha de base oficial: dinheiro movido por motivo do livro-razão, dinheiro por tipo de dono, locais e postos). |
| `liq2.gd.txt` | O script de medição por mercado e por dia (somente leitura; liga o histórico do livro-razão só dentro dele). Opção `--c4` **emula** "o posto paga só as horas de trabalho da rotina" zerando, só em memória e só nas horas sem `work` do ofício, o `wage_per_hour` do posto (nenhum arquivo do repositório é editado; o jogo não sabe). É a "correção K1" do documento. |
| `base_por_mercado_30dias.txt` | A saída de `liq2.gd` sem o `--c4`: A, B e C por dia (entra, sai, folha, saldo). O "ANTES". |
| `k1_emulado_30dias.txt` | A saída de `liq2.gd --c4`. O "DEPOIS" do K1. |
| `teste_food_stub_sem_colheita_30dias.txt` | Teste de CAUSA (não é proposta): `data/food_stub.json` com `work_yield` 0 numa cópia; as compras em A sobem, mas morrem NPC (a comida ainda não se sustenta: é a LW-094). |
| `run_all.sh`, `final.py`, `anal.py` | O roteiro que rodou as quatro medições e as contas das tabelas do documento. |

**Como refazer.** Copie `liq2.gd.txt` para uma pasta FORA do repositório com o nome `liq2.gd`, num worktree descartável de `origin/main` já importado: `GODOT_BIN="/Applications/Godot 2.app/Contents/MacOS/Godot" nice -n 10 "$GODOT_BIN" --headless --path <worktree> -s <pasta>/liq2.gd -- --days 30 [--c4] < /dev/null > saida.out`; depois `python3 final.py` imprime as tabelas. Os caminhos dentro de `run_all.sh` são os do computador de origem: ajuste. (Os arquivos `.txt` não são importados pelo Godot; é o mesmo padrão de `../fluxos.gd.txt`.)
