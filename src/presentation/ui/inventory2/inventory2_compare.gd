class_name Inventory2Compare
extends RefCounted
## A comparação de uma peça da mochila com a equipada no mesmo lugar ("Em relação ao equipado", das maquetes). Só números que o jogo já tem: qualidade, durabilidade e peso. Sem nó.

enum Field { QUALITY, DURABILITY, WEIGHT }

## A chave de texto de cada diferença: [quando a peça tem mais, quando tem menos].
const TEXT_SUFFIXES: Dictionary[int, Array] = {
	Field.QUALITY: ["compare.quality_up", "compare.quality_down"],
	Field.DURABILITY: ["compare.durability_up", "compare.durability_down"],
	Field.WEIGHT: ["compare.weight_up", "compare.weight_down"],
}


class Difference:
	extends RefCounted

	var field: Field
	## Valor da peça menos o da equipada; nunca zero.
	var delta: int
	var is_better: bool

	func text_suffix() -> String:
		return TEXT_SUFFIXES[field][0 if delta > 0 else 1]


## Só os números diferentes, na ordem qualidade, durabilidade e peso. Mais qualidade e durabilidade é melhor; menos peso é melhor.
static func differences(piece: InventoryViewModel.ItemRow, worn: InventoryViewModel.ItemRow) -> Array[Difference]:
	var found: Array[Difference] = []
	_add(found, Field.QUALITY, piece.quality - worn.quality, true)
	_add(found, Field.DURABILITY, piece.durability - worn.durability, true)
	_add(found, Field.WEIGHT, piece.weight - worn.weight, false)
	return found


static func _add(found: Array[Difference], field: Field, delta: int, more_is_better: bool) -> void:
	if delta == 0:
		return
	var difference: Difference = Difference.new()
	difference.field = field
	difference.delta = delta
	difference.is_better = (delta > 0) == more_is_better
	found.append(difference)
