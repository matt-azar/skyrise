extends Prop
## The warden's bookcase. Pull a book out for a line of it.

const SPOTS: Array[Vector3] = [Vector3(-0.7, 1.45, 0.0), Vector3(0.55, 1.45, 0.0), Vector3(-0.3, 1.05, 0.0), Vector3(0.35, 0.66, 0.0), Vector3(-0.75, 0.66, 0.0)]
const LINES: Array[String] = [
	"\"Keeping a Building, Volume 4.\" The chapter on stairs has been read the most.",
	"\"The Watcher's Almanac.\" Every day in it says: much the same.",
	"\"Chess by Post.\" A bookmark at the chapter called Patience. Nothing after it has been opened.",
	"\"Birds of the Inside.\" There is one. It is brass.",
	"\"A History of Looking Away.\" The portraits are on the cover.",
	"\"How to Be Alone in a Large Room.\" Two readers have written in the margins, and they agree.",
	"\"Eighty-Eight Chairs.\" It has eighty-nine chapters.",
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
