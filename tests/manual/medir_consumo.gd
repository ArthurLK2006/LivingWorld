extends "res://tests/manual/diag_locais.gd"
## EXPERIMENTO consumo (06/12/2026), SÓ no worktree descartável `exp-comida`: o `diag_locais.gd` (mesmas opções, mesmo jogo, mesmas linhas) mais, COM a flag J ligada, as linhas `j` (por dia e por bem: pedidos, unidades, moedas e o motivo de cada
## compra que não saiu: `no_funds`, `no_stock`, `no_room`, `quote_refused`, `short`) e `pop,residents` (contas ABERTAS do tipo `npc`, para as médias por morador). SEM a flag J não acrescenta nada: o CSV sai byte a byte igual ao do `diag_locais.gd`.
## Uso (o mesmo do `medir_comida.gd`): `-s res://tests/manual/medir_consumo.gd -- --days 60 --seed 1 --player 0 --shock 0 --out /caminho/absoluto.csv`


func _record_meters(day: int) -> void:
	if ExpFlags.has("J"):
		var keys: Array = ExpFlags.meters.keys()
		keys.sort()
		for key: String in keys:
			if key.begins_with("j|"):
				_emit(day, "j", key.trim_prefix("j|"), ExpFlags.meters[key])
		var book: OwnerBook = _game.economy()._state.book
		var residents: int = 0
		for owner_id: int in book.owner_ids():
			residents += int(book.kind_of(owner_id) == "npc" and not book.is_closed(owner_id))
		_emit(day, "pop", "residents", residents)
	super._record_meters(day)
