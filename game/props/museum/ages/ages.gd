class_name MuseumAges
## The thirteen marks on the Hall of Ages' timeline. The dial, the brass line in
## the floor and the display cases all follow `turn_to`.

const GROUP := &"museum_ages"
## Name, and age in words. The last mark has neither.
const AGES: Array[Array] = [
	["Cambrian", "510 million years ago"], ["Devonian", "400 million years ago"],
	["Carboniferous", "305 million years ago"], ["Permian", "280 million years ago"],
	["Triassic", "245 million years ago"], ["Jurassic", "150 million years ago"],
	["Cretaceous", "75 million years ago"], ["Eocene", "48 million years ago"],
	["Oligocene", "33 million years ago"], ["Miocene", "10 million years ago"],
	["Pleistocene", "20 thousand years ago"], ["Today", "now"], ["", ""],
]


## Turns the whole hall to one age. Everything in the group follows.
static func turn_to(from: Node, age: int) -> void:
	from.get_tree().call_group(GROUP, &"show_age", age)


static func describe(age: int) -> String:
	return "" if String(AGES[age][0]).is_empty() else "%s, %s" % AGES[age]
