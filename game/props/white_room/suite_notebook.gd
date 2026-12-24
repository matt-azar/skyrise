extends Prop
## The guest's notebook. Each age adds an entry, in a hand that gets older. The
## entries of earlier lives stay in it.

var notes: WhiteRoomNotes


func _ready() -> void:
	notes = WhiteRoomNotes.new()
	notes.name = "Station"
	notes.text = "white_room_suite/notebook"
	add_child(notes)
	notes.position.y = 0.014
	box(Vector3(0.156, 0.012, 0.216), Vector3(0, 0.006, 0), "#e9e4d4 r0.9")
	box(Vector3(0.162, 0.003, 0.222), Vector3(0, 0.0015, 0), "#59705f r0.7")
