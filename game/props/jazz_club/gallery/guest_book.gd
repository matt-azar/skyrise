extends Prop
## The guest book, open at tonight. The player can sign it.

const BEFORE: Array[String] = [
	"The Pells, Larkspur St. - Lovely", "J. Oates - Which one is you, dear?", "T. Marsh - Got here late", "Finch - I know that dog",
	"B. Kane - Hung these myself", "Mrs. Tibbs - Needs a cake in it", "S. Ellery - No picture of me", "T. Marsh - Got here later",
]
const OURS: Array[String] = ["A friend of the band - 1:47", "The same friend - Still 1:47", "Just looking again"]
const LINE := 0.031

var signed := 0

var _ours: Label3D
var _station: PropStation


func _ready() -> void:
	remember()
	var page := pivot(Vector3(0, 1.012, 0.02))
	page.rotation.x = deg_to_rad(-68.0)
	for side: float in [-1.0, 1.0]:
		var lines := BEFORE.slice(0, 5) if side < 0.0 else BEFORE.slice(5)
		var label := words("\n".join(lines), 0.021, Vector3(side * 0.146 - 0.12, 0.13, 0.026), Color("1f2c5a"), "hand", page)
		_lay(label)
	_ours = words("", 0.021, Vector3(0.146 - 0.12, 0.13 - LINE * 3.0, 0.026), Color("3a2018"), "hand", page)
	_lay(_ours)
	words("Tonight", 0.024, Vector3(-0.146, 0.158, 0.026), Color("7a2a22"), "script", page)
	_station = station("Read the guest book", "[Space]  Sign it     [Esc]  Step away", Vector3(0.6, 0.12, 0.4), Vector3(0, 1.03, 0.02),
			Vector3(0, 1.46, 0.24), Vector3(0, 1.03, 0.03))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.get(&"_armed"):
			sign_it())
	_show()


func _lay(label: Label3D) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.line_spacing = 4.0
	label.shaded = true
	label.visibility_range_end = 5.0


func sign_it() -> void:
	if signed >= OURS.size():
		_station.say_hint("The page is full.     [Esc]  Step away")
		return
	signed += 1
	sound("yellow_pencil", Vector3(0, 1.05, 0), -8.0)
	fact("jazz_guest_book")
	_show()


func _show() -> void:
	_ours.text = "\n".join(OURS.slice(0, signed))


func capture() -> Variant:
	return signed


func restore(state: Variant) -> void:
	signed = clampi(int(state), 0, OURS.size())
	_show()
