extends SceneTree
## EXPERIMENTO comida (05/12/2026): roda o jogo real N dias (semente padrão, sem jogador) e imprime o `state_hash`. NÃO usa nada do experimento, para o mesmo arquivo rodar igual numa cópia do `main` (ver provar_neutralidade.sh).
## Uso: `-s res://tests/manual/hash_curto.gd -- --days 5`


func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var days: int = int(arguments[1]) if arguments.size() == 2 and arguments[0] == "--days" else 5
	var game: SaleCycleGame = SaleCycleGame.open("exp_hash")
	if not game.problems.is_empty():
		printerr("hash_curto: %s" % [game.problems])
		quit(1)
		return
	game.advance_to(game.minute() + days * 1440)
	print("HASH dias=%d %s" % [days, game.world_hash()])
	game.release()
	quit(0)
