extends Prop
## A clipboard on a nail. `text` is a document, 21 by 28 cm or smaller.

@export var text := "aquarium_keepers/handover"


func _ready() -> void:
	var note := Document.new()
	note.name = "Note"
	note.text = text
	note.lying = false
	var shape: Array = Document.find(text).get("size", [0.21, 0.28])
	note.position = Vector3(0, 1.625 - float(shape[1]) / 2.0, 0.019)
	add_child(note)
