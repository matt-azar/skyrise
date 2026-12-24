extends Prop
## The visitors' book. Whoever signs is not the last to sign.

const ROWS: Array[Array] = [["Name", "In", "Out", "To see"], ["Marguerite L.", "7:05", "7:40", "the view"], ["Two from 17", "7:20", "7:21", "wrong floor"], ["Oda B.", "8:00", "", "on watch"],
	["R. Sands", "8:15", "8:50", "their own desk"], ["IVY", "8:16", "", "R. Sands"]]
const MOST := 9

## The times when somebody signed, such as "9:40".
var signed_at: Array[String] = []

var _book: Document
var _pen: Node3D


func _ready() -> void:
	remember()
	rounded(Vector3(0.47, 0.018, 0.33), 0.004, Vector3(0, 0.009, 0), "#1f4a34 r0.6")
	for side: float in [-1.0, 1.0]:
		var leaves := box(Vector3(0.215, 0.012, 0.3), Vector3(side * 0.108, 0.022, 0), "#e6dcc4 r0.95")
		leaves.rotation.z = side * 0.02
	_book = Document.new()
	_book.name = "Book"
	_book.text = "security_gate/visitors"
	_book.position = Vector3(0, 0.032, 0)
	add_child(_book)
	_pen = pivot(Vector3(0.3, 0.012, 0.02))
	_pen.rotation = Vector3(0, 0.3, 0)
	cylinder(0.006, 0.13, Vector3.ZERO, "#1c1a18 r0.2", _pen).rotation.x = PI / 2.0
	cylinder(0.0065, 0.02, Vector3(0, 0, 0.02), "hotel_brass", _pen).rotation.x = PI / 2.0
	var pen := handle("Sign the book", Vector3(0.11, 0.09, 0.24), Vector3(0.3, 0.03, 0.02), func(_player: Player) -> void: sign_in())
	pen.name = "Pen"
	_write()


func sign_in() -> void:
	var now := Time.get_datetime_dict_from_system()
	signed_at.append("%d:%02d" % [(int(now.hour) + 11) % 12 + 1, int(now.minute)])
	if signed_at.size() > 20:
		signed_at.pop_front()
	sound("security_gate_pen", _pen.position, -8.0)
	Captions.say(self, "Signed. Welcome to Building Security." if signed_at.size() == 1 else "Signed again. You are being very thorough.")
	var home := _pen.position
	var write := create_tween().set_trans(Tween.TRANS_SINE)
	write.tween_property(_pen, "position", Vector3(-0.02, 0.06, 0.06), 0.2)
	write.tween_property(_pen, "position", Vector3(0.1, 0.06, 0.06), 0.7)
	write.tween_property(_pen, "position", Vector3(0.3, 0.012, 0.02), 0.25)
	if home.distance_to(Vector3(0.3, 0.012, 0.02)) > 0.2:
		_pen.position = Vector3(0.3, 0.012, 0.02)
	_write()


func _write() -> void:
	var rows: Array = ROWS.duplicate()
	for time: String in signed_at:
		rows.append(["You", time, "", "it"])
		rows.append(["IVY", time, "", "you"])
	while rows.size() > MOST:
		rows.remove_at(1)
	_book.data = {"name": "the visitors' book", "style": "letter", "size": [0.42, 0.3], "pages": [[{"title": "Visitors", "points": 42}, {"line": true}, {"points": 25, "columns": rows}]]}
	_book._draw_page()


func capture() -> Array:
	return signed_at.duplicate()


func restore(state: Variant) -> void:
	signed_at.assign((state as Array).map(func(one: Variant) -> String: return String(one)))
	_write()
