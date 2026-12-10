extends GutTest
## O palco da ficha grande (`Inventory2Stage`): a placa quadrada no meio e o carimbo, girado, sobre o canto dela. Só medidas: o desenho não é conferido.

## Áreas com meio pixel de sobra: o palco tem de arredondar para baixo, em vez de deixar a placa em posição e tamanho fracionários.
const SMALL: Vector2 = Vector2(201.0, 150.5)
const BIG: Vector2 = Vector2(901.0, 701.0)
const STAMP_TEXT: String = "Equipada"
const WIDE_CHILD: Vector2 = Vector2(300.0, 300.0)
const ANGLE_SLACK: float = 0.01


func test_the_plate_is_square_centered_and_stops_at_the_maximum() -> void:
	var plate: Control = Control.new()
	var stage: Inventory2Stage = await _stage(SMALL, [plate])
	assert_eq([plate.position, plate.size], [Vector2(25.0, 0.0), Vector2(150.0, 150.0)], "o lado é o menor da área, em pixels inteiros")
	stage.size = BIG
	await wait_process_frames(2)
	var side: float = Inventory2Stage.PLATE_MAX_PX
	assert_eq([plate.position, plate.size], [((BIG - Vector2(side, side)) * 0.5).floor(), Vector2(side, side)], "no máximo o teto")


func test_the_stamp_sits_turned_over_the_corner_of_the_plate() -> void:
	var plate: Control = Control.new()
	var stamp: Label = Label.new()
	stamp.text = STAMP_TEXT
	await _stage(BIG, [plate, stamp])
	var needed: Vector2 = stamp.get_combined_minimum_size()
	assert_gt(needed.x, 0.0, "o tamanho do carimbo vem do texto, como no jogo")
	var corner: Vector2 = plate.position + plate.size
	assert_eq([stamp.position, stamp.size], [(corner - needed - Inventory2Stage.STAMP_INSET_PX).floor(), needed])
	assert_eq(stamp.pivot_offset, needed * 0.5)
	assert_almost_eq(stamp.rotation_degrees, Inventory2Stage.STAMP_TURN_DEG, ANGLE_SLACK)


func test_a_big_child_does_not_raise_the_minimum_of_the_stage() -> void:
	var plate: Control = Control.new()
	plate.custom_minimum_size = WIDE_CHILD
	var stage: Inventory2Stage = await _stage(BIG, [plate])
	assert_eq(stage.get_combined_minimum_size(), Vector2(Inventory2Stage.PLATE_MIN_PX, Inventory2Stage.PLATE_MIN_PX))


func _stage(area: Vector2, children: Array[Control]) -> Inventory2Stage:
	var stage: Inventory2Stage = Inventory2Stage.new()
	for child: Control in children:
		stage.add_child(child)
	add_child_autofree(stage)
	stage.size = area
	await wait_process_frames(2)
	return stage
