class_name HotelMotelCard
extends Prop
## The registration card in room 2508. It is in the player's name.

const TEXT := "hotel_odd/card"


func _ready() -> void:
	var hotel := Hotel.of(self)
	_lay(hotel)
	if hotel != null:
		hotel.restored.connect(_lay.bind(hotel))
		hotel.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"checked_in":
				_lay(hotel))


## Writes the name on the card and puts it down again.
func _lay(hotel: Hotel) -> void:
	var full := String(hotel.memory.get("name", "")) if hotel != null else ""
	for block: Dictionary in (Document.find(TEXT).pages as Array)[0]:
		if block.has("hand"):
			block["hand"] = full if not full.is_empty() else "Guest"
	var old := get_node_or_null(^"Card") as Document
	if old != null:
		if old.player != null:
			return
		remove_child(old)
		old.queue_free()
	var card := Document.new()
	card.name = "Card"
	card.text = TEXT
	add_child(card)
