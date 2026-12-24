extends Prop
## The warden's bookcase. Pull a book out for a line of it.

const SPOTS: Array[Vector3] = [Vector3(-0.7, 1.45, 0.0), Vector3(0.55, 1.45, 0.0), Vector3(-0.3, 1.05, 0.0), Vector3(0.35, 0.66, 0.0), Vector3(-0.75, 0.66, 0.0)]
const LINES: Array[String] = [
	"\"Keeping a Building, Volume 4.\" It is about stairs and elevators.",
	"\"The Guard's Almanac, 1974.\" It has a page for each week.",
	"\"Chess by Post.\" The bookmark is in the chapter on the Ruy Lopez.",
	"\"Mechanical Birds and Their Repair.\" The chapter on springs is marked in pencil.",
	"\"Portrait Painting in Oils.\" It belonged to C. Temperley.",
	"\"Night Work and Good Health.\" It is a library book, due back on May 6.",
	"\"A Catalog of Office Chairs.\" Model 88 is circled.",
]

var _next := 0


func _ready() -> void:
	for i: int in SPOTS.size():
		var book := pivot(SPOTS[i])
		box(Vector3(0.045, 0.25, 0.2), Vector3(0, 0, 0.01), ["#7a2f26 r0.7", "#1f4a34 r0.7", "#2f3f58 r0.7", "#8a6a34 r0.7", "#4a2f4a r0.7"][i], book)
		box(Vector3(0.046, 0.04, 0.002), Vector3(0, 0.05, 0.111), "#c9a45a r0.4 m0.6", book)
		handle("Pull out a book", Vector3(0.5, 0.32, 0.24), Vector3(0, 0, 0.04), func(_player: Player) -> void: _read(book), book)


func _read(book: Node3D) -> void:
	Captions.say(self, LINES[_next % LINES.size()], 5.0)
	_next += 1
	sound("page", book.position, -8.0)
	var pull := create_tween().set_trans(Tween.TRANS_SINE)
	pull.tween_property(book, "position:z", 0.12, 0.25)
	pull.parallel().tween_property(book, "rotation:x", 0.25, 0.25)
	pull.tween_interval(1.6)
	pull.tween_property(book, "position:z", 0.0, 0.3)
	pull.parallel().tween_property(book, "rotation:x", 0.0, 0.3)
