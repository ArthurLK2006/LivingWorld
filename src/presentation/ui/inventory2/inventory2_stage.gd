class_name Inventory2Stage
extends Container
## O palco da ficha grande: a placa QUADRADA no meio (cresce com o que sobra, até o teto, sem aumentar o mínimo que a janela pede) e o carimbo, girado, sobre o canto de baixo dela. O filho que é rótulo é o carimbo; o outro, a placa.

## Medidas [HIP] (px) e o giro do carimbo.
const PLATE_MIN_PX: float = 96.0
const PLATE_MAX_PX: float = 230.0
const STAMP_TURN_DEG: float = -12.0
const STAMP_INSET_PX: Vector2 = Vector2(8.0, 14.0)


func _get_minimum_size() -> Vector2:
	return Vector2(PLATE_MIN_PX, PLATE_MIN_PX)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func _arrange() -> void:
	var side: float = floorf(minf(minf(size.x, size.y), PLATE_MAX_PX))
	var square: Rect2 = Rect2(((size - Vector2(side, side)) * 0.5).floor(), Vector2(side, side))
	for child: Node in get_children():
		var stamp: Label = child as Label
		if stamp == null:
			fit_child_in_rect(child as Control, square)
			continue
		var needed: Vector2 = stamp.get_combined_minimum_size()
		fit_child_in_rect(stamp, Rect2((square.end - needed - STAMP_INSET_PX).floor(), needed))
		# O `fit_child_in_rect` zera o giro: ele vem depois.
		stamp.pivot_offset = needed * 0.5
		stamp.rotation_degrees = STAMP_TURN_DEG
