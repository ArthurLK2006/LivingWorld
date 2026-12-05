# Experimento E3 (02/12/2026): aplica e restaura os DADOS CANDIDATOS do metal numa cópia (o worktree do experimento), sem tocar em `src/`.
# Uso: python3 -I candidatos_metal.py <worktree> <pasta-de-backup> apply <k1|k2|...|k1k3>   (guarda os originais na primeira vez e aplica a(s) troca(s))
#      python3 -I candidatos_metal.py <worktree> <pasta-de-backup> restore                 (devolve os arquivos aos originais guardados)
# Cada troca é uma substituição EXATA de uma linha (falha alto se a linha não existe); nada além dos 5 arquivos abaixo é lido ou escrito.
import os
import shutil
import sys

FILES = ["data/economy/recipe_inputs.json", "data/economy/owner_kinds.json", "data/economy/market_targets.json", "data/economy/recipe_outputs.json", "data/economy/recipes.json"]
# Cada candidato: lista de (arquivo, texto antigo, texto novo).
CANDIDATES = {
    # k1: o minério por lote de fundição cai de 4 para 2 (custo do lote cai ~15 moedas).
    "k1": [("data/economy/recipe_inputs.json", '"good_id": "ore", "quantity": 4}', '"good_id": "ore", "quantity": 2}')],
    # k2: o saldo inicial de TODO local de produção sobe de 200 para 600 (capital de giro; cria moeda no início do jogo para os 14 locais).
    "k2": [("data/economy/owner_kinds.json", '{"id": "site", "weight_capacity": 400, "initial_balance": 200}', '{"id": "site", "weight_capacity": 400, "initial_balance": 600}')],
    # k3: o estoque alvo do metal em C sobe de 30 para 60 (o preço do metal em C fica mais alto no mesmo estoque; teto de compra 60 -> 120).
    "k3": [("data/economy/market_targets.json", '"good_id": "metal", "target_stock": 30, "initial_stock": 30', '"good_id": "metal", "target_stock": 60, "initial_stock": 30')],
    # k4: cada fundição rende 6 de metal em vez de 3.
    "k4": [("data/economy/recipe_outputs.json", '"good_id": "metal", "quantity": 3}', '"good_id": "metal", "quantity": 6}')],
    # k6: o teto de compra do metal em C cai de 2x o alvo (20000 bp) para 1x (10000 bp): o fundidor só vende (e só compra insumo) até o estoque 30, a faixa em que o metal paga mais que o lote custa.
    "k6": [("data/economy/market_targets.json", '"good_id": "metal", "target_stock": 30, "initial_stock": 30, "buy_cap_bp": 20000', '"good_id": "metal", "target_stock": 30, "initial_stock": 30, "buy_cap_bp": 10000')],
    # k5: o salário da fundição cai de 2 para 1 por hora e trabalhador.
    "k5": [("data/economy/recipes.json", '"id": "smelt_metal", "name_key": "recipe.smelt_metal.name", "occupation_id": "artisan", "workers_per_batch": 3, "max_batches_per_hour": 1, "wage_per_hour": 2}', '"id": "smelt_metal", "name_key": "recipe.smelt_metal.name", "occupation_id": "artisan", "workers_per_batch": 3, "max_batches_per_hour": 1, "wage_per_hour": 1}')],
}


def main():
    worktree, backup, action = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(backup, exist_ok=True)
    if action == "restore":
        for name in FILES:
            saved = os.path.join(backup, name.replace("/", "__"))
            if os.path.exists(saved):
                shutil.copyfile(saved, os.path.join(worktree, name))
        print("restaurado")
        return
    for name in FILES:
        saved = os.path.join(backup, name.replace("/", "__"))
        if not os.path.exists(saved):
            shutil.copyfile(os.path.join(worktree, name), saved)
    # Parte sempre dos originais (restaura antes de aplicar).
    for name in FILES:
        shutil.copyfile(os.path.join(backup, name.replace("/", "__")), os.path.join(worktree, name))
    keys = [part for part in sys.argv[4].replace("k", " k").split() if part]
    for key in keys:
        for name, old, new in CANDIDATES[key]:
            path = os.path.join(worktree, name)
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            if text.count(old) != 1:
                print("ERRO: a linha antiga de %s não aparece exatamente uma vez em %s" % (key, name))
                sys.exit(2)
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(text.replace(old, new))
    print("aplicado", " ".join(keys))


main()
