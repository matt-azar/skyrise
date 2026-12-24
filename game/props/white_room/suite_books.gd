extends Prop
## Books made by someone who had only ever seen the covers.

## Ids in data/documents/white_room_suite.json, with commas between them.
@export var texts := "birds,winter,cooking"

const CLOTH: Dictionary[String, String] = {"birds": "#4f6f78 r0.6", "winter": "#3a4250 r0.6", "cooking": "#8a4f3c r0.6", "directory": "#7f7f62 r0.75"}


func _ready() -> void:
	var number := 0
	for id: String in texts.split(","):
		var book := HotelVolume.new()
		book.name = id.to_pascal_case()
		book.text = "white_room_suite/" + id
		book.cover = CLOTH[id]
		book.thick = 0.045 if id == "directory" else 0.028
		add_child(book)
		book.position = Vector3(number * 0.2, 0, [0.0, 0.03, -0.02][number % 3])
		book.rotation.y = [0.12, -0.16, 0.2][number % 3]
		number += 1
