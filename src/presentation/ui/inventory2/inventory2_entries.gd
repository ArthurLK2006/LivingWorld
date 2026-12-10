class_name Inventory2Entries
extends RefCounted
## A lista que o Inventário 2.0 mostra: transforma as linhas do `InventoryViewModel` (a MESMA leitura do painel atual; não há segundo inventário) em entradas e aplica categoria, subfiltro, busca e ordem. Sem nó.

## `ALL` entrou depois (marcador "Tudo" do livro, 07/12): os números das outras não mudaram.
enum Category { EQUIPMENT, CONSUMABLES, RESOURCES, MISSION, ALL }
enum Subfilter { ALL, WEAPONS, ARMORS, ACCESSORIES, OTHERS }
enum Order { NAME, WEIGHT, QUALITY, QUANTITY }

const FOOD_CATEGORY: String = "food"
const ITEM_KEY: String = "item_%d"
const GOOD_KEY: String = "good_%s"
const SUBFILTER_SLOTS: Dictionary[int, String] = {Subfilter.WEAPONS: "weapon", Subfilter.ARMORS: "armor"}
const PLAIN_LETTERS: Dictionary[String, String] = {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "è": "e", "ê": "e", "ë": "e", "í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o", "ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "c"}


## Uma peça (`item`) ou uma pilha de um bem (`good`); o outro campo é nulo. Peça tem quantidade 1 e bem tem qualidade 0.
class Entry:
	extends RefCounted

	var key: String
	var icon_id: String
	var name: String
	var weight: int
	var quality: int = 0
	var quantity: int = 1
	var item: InventoryViewModel.ItemRow
	var good: InventoryViewModel.GoodRow


static func all(model: InventoryViewModel, texts: UiText) -> Array[Entry]:
	var entries: Array[Entry] = []
	for row: InventoryViewModel.ItemRow in model.item_rows():
		var piece: Entry = _entry(ITEM_KEY % row.item_id, row.def_id, texts.get_text(row.name_key), row.weight)
		piece.quality = row.quality
		piece.item = row
		entries.append(piece)
	for row: InventoryViewModel.GoodRow in model.goods():
		var pile: Entry = _entry(GOOD_KEY % row.good_id, row.good_id, texts.get_text(row.name_key), row.weight)
		pile.quantity = row.quantity
		pile.good = row
		entries.append(pile)
	return entries


## As entradas da categoria (e, nos equipamentos, do subfiltro) cujo nome contém a busca, na ordem pedida: nome crescente; peso, qualidade e quantidade do maior para o menor.
static func filtered(entries: Array[Entry], category: int, subfilter: int, query: String, order: int) -> Array[Entry]:
	var wanted: String = folded(query.strip_edges())
	var found: Array[Entry] = []
	for entry: Entry in entries:
		if _in_category(entry, category, subfilter) and (wanted.is_empty() or folded(entry.name).contains(wanted)):
			found.append(entry)
	found.sort_custom(func(a: Entry, b: Entry) -> bool: return _comes_before(a, b, order))
	return found


static func find(entries: Array[Entry], key: String) -> Entry:
	for entry: Entry in entries:
		if entry.key == key:
			return entry
	return null


## Minúsculas e sem acento, para a busca e a ordem por nome.
static func folded(text: String) -> String:
	var plain: String = text.to_lower()
	for letter: String in PLAIN_LETTERS:
		plain = plain.replace(letter, PLAIN_LETTERS[letter])
	return plain


static func _entry(key: String, icon_id: String, name: String, weight: int) -> Entry:
	var entry: Entry = Entry.new()
	entry.key = key
	entry.icon_id = icon_id
	entry.name = name
	entry.weight = weight
	return entry


static func _in_category(entry: Entry, category: int, subfilter: int) -> bool:
	match category:
		Category.ALL:
			return true
		Category.EQUIPMENT:
			return entry.item != null and (subfilter == Subfilter.ALL or entry.item.slot == SUBFILTER_SLOTS.get(subfilter, ""))
		Category.CONSUMABLES:
			return entry.good != null and entry.good.category == FOOD_CATEGORY
		Category.RESOURCES:
			return entry.good != null and entry.good.category != FOOD_CATEGORY
	return false


static func _comes_before(a: Entry, b: Entry, order: int) -> bool:
	var first: int = _number(a, order)
	var second: int = _number(b, order)
	if first != second:
		return first > second
	if folded(a.name) != folded(b.name):
		return folded(a.name) < folded(b.name)
	return a.key.naturalnocasecmp_to(b.key) < 0


static func _number(entry: Entry, order: int) -> int:
	match order:
		Order.WEIGHT:
			return entry.weight
		Order.QUALITY:
			return entry.quality
		Order.QUANTITY:
			return entry.quantity
	return 0
