class_name Inventory2Detail
extends RefCounted
## O que a ficha (o cartão compacto da grade ou a ficha grande do livro-razão) mostra da entrada escolhida: imagem e nome; da peça, o estado, o carimbo, a raridade (se não for a comum), as linhas chave/valor, a comparação com a equipada (se não for ela) e o botão; do bem, só as linhas. Lê o `InventoryViewModel` e manda no `Inventory2Card`.

const KEY: String = "ui.inventory2.%s"
## A raridade que a ficha não precisa dizer.
const PLAIN_RARITY: String = "common"

var _card: Inventory2Card
var _texts: UiText


func _init(card: Inventory2Card, texts: UiText) -> void:
	_card = card
	_texts = texts


## A faixa e o número da qualidade de uma peça, como nas linhas e no "Vestindo agora".
static func tier_and_number(texts: UiText, item: InventoryViewModel.ItemRow) -> String:
	return texts.get_text(KEY % "value.tier_number", {"tier": texts.get_text(InventoryView.KEY_QUALITY_TIER % item.quality_tier), "quality": item.quality})


func show(model: InventoryViewModel, entry: Inventory2Entries.Entry, is_paused: bool) -> void:
	if entry == null:
		_card.show_nothing(_word("detail.none"))
		return
	_card.show_entry(entry.icon_id, entry.name)
	if entry.good != null:
		_field("type", _word("type." + entry.good.category))
		_field("quantity", str(entry.quantity))
		_field("weight", str(entry.weight))
		return
	var item: InventoryViewModel.ItemRow = entry.item
	var place: String = "equipped" if item.is_equipped() else "backpack"
	_card.show_state(_word(("state.broken_" if item.is_broken else "state.") + place), item.is_broken)
	# O carimbo só aparece na ficha grande; quebrada vale mais que em uso.
	if item.is_broken or item.is_equipped():
		_card.show_stamp(_word("stamp.broken" if item.is_broken else "stamp.equipped"))
	if item.rarity != PLAIN_RARITY:
		_card.show_rarity(_word("rarity." + item.rarity), item.rarity)
	_field("type", _word("type." + item.slot))
	_field("quality", _word("value.quality", {"tier": _texts.get_text(InventoryView.KEY_QUALITY_TIER % item.quality_tier), "quality": item.quality}), Inventory2Theme.tier_color(item.quality_tier))
	_field("durability", _word("value.durability", {"durability": item.durability, "durability_max": item.durability_max}))
	_field("weight", str(entry.weight))
	if not item.is_equipped():
		_show_comparison(item, model.equipped_in(item.slot))
	# Peça quebrada não equipa, mas a que já está no slot pode sair.
	var can_act: bool = not is_paused and not (item.is_broken and not item.is_equipped())
	_card.show_action(_word("unequip" if item.is_equipped() else "equip"), can_act)


## "Em relação ao equipado": cada número que muda, verde se a peça é melhor nele e vermelho se é pior.
func _show_comparison(item: InventoryViewModel.ItemRow, worn: InventoryViewModel.ItemRow) -> void:
	_card.show_comparison(_word("compare.title"))
	if worn == null:
		_card.add_comparison(_word("compare.nothing"), Inventory2Theme.COLOR_MUTED)
		return
	var differences: Array[Inventory2Compare.Difference] = Inventory2Compare.differences(item, worn)
	if differences.is_empty():
		_card.add_comparison(_word("compare.same"), Inventory2Theme.COLOR_MUTED)
		return
	for difference: Inventory2Compare.Difference in differences:
		var color: Color = Inventory2Theme.COLOR_TIER_WELL_MADE if difference.is_better else Inventory2Theme.COLOR_WARN
		_card.add_comparison(_word(difference.text_suffix(), {"delta": absi(difference.delta)}), color)


## No cartão compacto a durabilidade usa o nome curto do cabeçalho de coluna, como na maquete; a ficha grande tem lugar para o nome inteiro.
func _field(field: String, value: String, color: Color = Inventory2Theme.COLOR_TEXT) -> void:
	var key: String = "column." + field if field == "durability" and not _card.is_large else "field." + field
	_card.set_field(field, _word(key), value, color)


func _word(suffix: String, values: Dictionary = {}) -> String:
	return _texts.get_text(KEY % suffix, values)
