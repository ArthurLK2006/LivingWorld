#!/usr/bin/env python3
"""E4b, flag G (EXTRA, NÃO pedida; motivada pela medição de A+B: local parado continua comprando manutenção e sangra o capital): a manutenção só é comprada por quem tem lotes a fazer (em operação) e o local parado no fim do dia não envelhece
(`end_of_day` o pula: nem o prazo da manutenção avança nem a eficiência muda). Sem estado novo (usa o `KEY_STOPPED` que já existe). Edita `production_book.gd` do worktree (idempotente: se já aplicada, não faz nada)."""
import os
from pathlib import Path

path = Path(os.environ["WORKTREE"]) / "src/sim/economy/production/production_book.gd"   # WORKTREE: a copia descartavel do jogo
text = path.read_text(encoding="utf-8")
if "E4b flag G" in text:
    print("G ja aplicada")
    raise SystemExit
old1 = """	for rule: UpkeepRule in recipe.upkeep:
		if int(upkeep[rule.good_id]) >= rule.period_days:
			_buy(site_id, market_id, rule.good_id, rule.quantity - _goods.quantity_of(site_id, rule.good_id))"""
new1 = """	for rule: UpkeepRule in recipe.upkeep:
		# E4b flag G (EXTRA): a manutenção só é comprada por quem tem lotes a fazer (em operação); parado não gasta.
		if ExpFlags.has("G") and batches < 1:
			break
		if int(upkeep[rule.good_id]) >= rule.period_days:
			_buy(site_id, market_id, rule.good_id, rule.quantity - _goods.quantity_of(site_id, rule.good_id))"""
old2 = """	for site_id: int in site_ids():
		var state: Dictionary = _sites[site_id]
		var unpaid_due: bool = false"""
new2 = """	for site_id: int in site_ids():
		var state: Dictionary = _sites[site_id]
		# E4b flag G (EXTRA): local parado no fim do dia não envelhece (o prazo da manutenção não avança e a eficiência não muda).
		if ExpFlags.has("G") and bool(state[KEY_STOPPED]):
			continue
		var unpaid_due: bool = false"""
assert text.count(old1) == 1 and text.count(old2) == 1
path.write_text(text.replace(old1, new1).replace(old2, new2), encoding="utf-8")
print("G aplicada")
