extends Prop
## A book to read, lying on something. In floor data, `set` its `text`.

@export var text := ""
@export var title := ""
@export var cloth := "#3a1c28"
@export var lies_open := false


func _ready() -> void:
	var reader := HauntedStudyReader.new()
	reader.name = "Book"
	reader.text = text
	reader.spine = title
	reader.cloth = cloth
	reader.lies_open = lies_open
	add_child(reader)
