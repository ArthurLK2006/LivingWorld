"""Aplica uma variante de dados da fabricação numa CÓPIA descartável (nunca no repositório). Uso: variante_fab.py copia buyback_bp qtd_metal_espada dificuldade_espada [bonus_prof] [mult_bem_feita] [mult_excelente] [valor_espada]"""
import re, sys
raiz, buyback, qtd, dific = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
def trocar(caminho, antes, depois):
    t = open(caminho, encoding="utf-8").read()
    assert t.count(antes) == 1, (caminho, antes, t.count(antes))
    open(caminho, "w", encoding="utf-8").write(t.replace(antes, depois, 1))
trocar(raiz + "/data/economy/buyback_params.json", '"buyback_bp": 5000', '"buyback_bp": %d' % buyback)
r = raiz + "/data/character/forge_recipes.json"
trocar(r, '"good_id": "metal", "quantity": 3, "quality": 30, "station_kind": "workshop", "duration_minutes": 20, "difficulty": 20,', '"good_id": "metal", "quantity": %d, "quality": 30, "station_kind": "workshop", "duration_minutes": 20, "difficulty": %d,' % (qtd, dific))
if len(sys.argv) > 5:
    trocar(raiz + "/data/character/forge_tiers.json", '{"id": "professional", "quality_bonus": 25}', '{"id": "professional", "quality_bonus": %d}' % int(sys.argv[5]))
if len(sys.argv) > 6:
    q = raiz + "/data/character/quality_tiers.json"
    trocar(q, '"min_quality": 50, "value_bp": 20000', '"min_quality": 50, "value_bp": %d' % int(sys.argv[6]))
    trocar(q, '"min_quality": 80, "value_bp": 25000', '"min_quality": 80, "value_bp": %d' % int(sys.argv[7]))
if len(sys.argv) > 8:
    trocar(raiz + "/data/character/items.json", '"combat_def_id": "weapon_sword", "weight": 4, "base_value": 60,', '"combat_def_id": "weapon_sword", "weight": 4, "base_value": %d,' % int(sys.argv[8]))
print("ok", raiz)
