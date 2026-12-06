extends "res://tests/manual/medir_comida.gd"
## DIAGNÓSTICO dos locais parados (05/12/2026), SÓ no worktree descartável `exp-comida`: o `medir_comida.gd` (mesmas opções, mesmo jogo) mais, por local e por dia, o motivo de cada hora (`diag_hours`), as parcelas da conta da flag A (`diag_margin`,
## somas das horas com equipe: receita/lista/insumos em moedas, folha/manutenção/ganho em milésimos), o fim do dia do local (`diag_site`) e quem comprou ou vendeu em cada mercado (`diag_trade`: unidades; `buy` tira do mercado, `sell` põe).


func _initialize() -> void:
	ExpFlags.diag = true
	super._initialize()


func _record_day(day: int) -> void:
	super._record_day(day)
	var tags: Dictionary[int, String] = {}
	for settlement: String in SETTLEMENTS:
		tags[_game.market_of(settlement)] = _tag(settlement)
	var keys: Array = ExpFlags.diag_counts.keys()
	keys.sort()
	for key: String in keys:
		var parts: PackedStringArray = key.split("|")
		var amount: int = ExpFlags.diag_counts[key]
		match parts[0]:
			"h":
				_emit(day, "diag_hours", "%s|%s" % [_site_labels[int(parts[1])], parts[2]], amount)
			"m":
				_emit(day, "diag_margin", "%s|%s" % [_site_labels[int(parts[1])], parts[2]], amount)
			"t":
				_emit(day, "diag_trade", "%s:%s:%s:%s" % [tags.get(int(parts[1]), parts[1]), parts[2], parts[3], parts[4]], amount)
			_:
				_emit(day, "diag_other", parts[0], amount)
	ExpFlags.diag_counts.clear()
	var state: EconomyState = _game.economy()._state
	var site_ids: Array[int] = []
	site_ids.assign(_site_labels.keys())
	site_ids.sort()
	for site_id: int in site_ids:
		var site: Dictionary = state.production._sites[site_id]
		var recipe: RecipeDef = state.production._recipes[site[ProductionBook.KEY_RECIPE]]
		var label: String = _site_labels[site_id]
		_emit(day, "diag_site", label + "|balance", state.ledger.balance_of(site_id))
		_emit(day, "diag_site", label + "|efficiency", site[ProductionBook.KEY_EFFICIENCY])
		_emit(day, "diag_site", label + "|workers", (site[ProductionBook.KEY_WORKERS] as Array).size())
		for good_id: String in recipe.inputs:
			_emit(day, "diag_site", "%s|in_%s" % [label, good_id], state.goods.quantity_of(site_id, good_id))
		for good_id: String in recipe.outputs:
			_emit(day, "diag_site", "%s|out_%s" % [label, good_id], state.goods.quantity_of(site_id, good_id))
