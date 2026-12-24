class_name RestSalonTable
extends Prop
## The table for thirteen. The cloth and the settings are in the data. This adds the
## cards, each with a reason for staying away, and the head of the table, where a course
## can be served.

const GUESTS := "res://data/restaurant/salon_guests.json"
const TOP := 0.765

## How many cards have been read.
var read: Array[int] = []

var _guests: Array = []


func _ready() -> void:
	remember()
	_guests = Building.read_json(GUESTS).guests
	for i: int in _guests.size():
		_card(i)
	RestPlace.add_to(self, "Place", Vector3(-1.86, TOP + 0.012, 0))


## Six on each side, and the thirteenth at the head, to the west.
static func setting(i: int) -> Transform3D:
	if i == 12:
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-2.1, TOP, 0))
	var north := i < 6
	return Transform3D(Basis(Vector3.UP, PI if north else 0.0), Vector3((i % 6 - 2.5) * 0.66, TOP, -0.6 if north else 0.6))


func _card(i: int) -> void:
	var place := pivot(Vector3.ZERO)
	place.transform = setting(i) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.41))
	var card := pivot(Vector3.ZERO, place)
	rounded(Vector3(0.108, 0.052, 0.0025), 0.001, Vector3(0, 0.026, 0), "#f4eedd r0.7", card).rotation.x = -0.25
	rounded(Vector3(0.108, 0.052, 0.0025), 0.001, Vector3(0, 0.026, -0.0135), "#f4eedd r0.7", card).rotation.x = 0.25
	var title := words(_guests[i].name, 0.0165, Vector3(0, 0.027, 0.0028), Color("1f4f55"), "script", card)
	title.rotation.x = -0.25
	title.visibility_range_end = 4.0
	handle("Read the card: " + String(_guests[i].name), Vector3(0.13, 0.08, 0.06), Vector3(0, 0.035, 0), func(_player: Player) -> void:
		Captions.say(self, _guests[i].says)
		sound("hotel_card_flip", place.position, -14.0)
		var turn := create_tween()
		turn.tween_property(card, ^"position:y", 0.05, 0.14)
		turn.parallel().tween_property(card, ^"rotation:y", card.rotation.y + PI, 0.3)
		turn.tween_interval(1.6)
		turn.tween_property(card, ^"rotation:y", 0.0, 0.3)
		turn.parallel().tween_property(card, ^"position:y", 0.0, 0.3)
		if not read.has(i):
			read.append(i)
			if read.size() == _guests.size():
				await get_tree().create_timer(5.0, false).timeout
				Captions.say(self, "Thirteen cards, twelve regrets.")
		, place)


func capture() -> Variant:
	return {"read": read}


func restore(state: Variant) -> void:
	read.clear()
	for i: Variant in (state as Dictionary).get("read", []):
		read.append(int(i))
