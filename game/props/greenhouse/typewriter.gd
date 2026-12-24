extends Prop
## The herbarium's typewriter. Any key types, but the machine picks the letter.

const LETTER := 0.0062 # Width of one letter on the paper.
const LINE := 0.0135
const SHEETS: Array[String] = [
	"SPECIMEN 581\nName: Visitor\nHabit: upright, wandering\nFound: at the door, late\nLight: low\nWater: offered\nNotes: Reads everything.\nReturns.",
	"Dear Sir or Madam,\nThank you for your letter\nabout the tree. It was here\nwhen we built the building.\nWe have checked twice.\nYours, the Society",
	"TO DO\n1. Water the ferns. Done.\n2. Water the palms. Done.\n3. Find out who is\n   doing the watering.\n4. Water the ferns.",
	"You type very well.\nMost people only press\nthe keys.\nThe one in the corner\nwould like to be read to.\nAnything will do.",
	"Ivy,\nYour cutting has taken.\nIt has also taken the\nlamp, the stool and most\nof the east window.\nWe are so proud.",
]

var sheet := 0
var typed := 0

var _station: PropStation
var _carriage: Node3D
var _paper: MeshInstance3D
var _text: Label3D


func _ready() -> void:
	remember()
	_carriage = pivot(Vector3(0, 0.143, -0.075))
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.rod(Vector3(side * 0.13, 0, 0), Vector3(side * 0.152, 0, 0), 0.021, "#26352f r0.35 m0.3", 14), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(-0.135, 0, 0), Vector3(0.135, 0, 0), 0.018, "#1c1e1d r0.8", 16), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(-0.15, 0.004, 0.01), Vector3(-0.17, 0.02, 0.06), 0.003, "#c8ccc8 r0.25 m1", 6), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(-0.12, 0.022, 0.012), Vector3(0.12, 0.022, 0.012), 0.0025, "#c8ccc8 r0.25 m1", 6), Vector3.ZERO])
	part(Ironwork.join(pieces, "typewriter carriage"), Vector3.ZERO, _carriage)
	var page := pivot(Vector3(0, 0.006, 0.019), _carriage)
	page.rotation.x = deg_to_rad(-14)
	_paper = box(Vector3(0.2, 1.0, 0.0008), Vector3.ZERO, "#efe8d6 r0.95", page)
	_text = words("", 0.0105, Vector3(-0.092, 0, 0.0012), Color("26241f"), "typed", page)
	_text.shaded = true
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_station = station("Type something", "[Any key]  Type", Vector3(0.36, 0.2, 0.32), Vector3(0, 0.12, 0.01), Vector3(0, 0.4, 0.34), Vector3(0, 0.15, -0.06))
	_station.pressed.connect(_pressed)
	_show()


func capture() -> Variant:
	return [sheet, typed]


func restore(state: Variant) -> void:
	sheet = posmod(int(state[0]), SHEETS.size())
	typed = clampi(int(state[1]), 0, SHEETS[sheet].length())
	_show()


## Types the next letter, or starts a fresh sheet after the last one.
func strike() -> void:
	var words_here := SHEETS[sheet]
	if typed >= words_here.length():
		sheet = (sheet + 1) % SHEETS.size()
		typed = 0
		sound("page", Vector3(0, 0.2, 0), -8.0)
		_show()
		return
	typed += 1
	while typed < words_here.length() and words_here[typed - 1] == " " and words_here[typed] == " ":
		typed += 1
	if words_here[typed - 1] == "\n" or typed == words_here.length():
		sound("greenhouse_type_return", Vector3(0, 0.15, 0), -8.0)
	else:
		sound("greenhouse_type", Vector3(0, 0.12, 0.05), -7.0, randf_range(0.94, 1.06))
	if typed == words_here.length():
		_station.say_hint("[Any key]  Fresh sheet")
		fact("greenhouse_typed:%d" % sheet)
	elif typed == 1:
		_station.say_hint("[Any key]  Type")
	_show()


func _pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed(&"leave"):
		return
	if (key != null and key.pressed and not key.echo) or (key == null and event.is_action_pressed(&"fire")):
		strike()


func _show() -> void:
	var done := SHEETS[sheet].left(typed)
	_text.text = done if not done.ends_with("\n") else done + " "
	var lines := done.split("\n")
	_carriage.position.x = 0.092 - lines[lines.size() - 1].length() * LETTER
	var tall := 0.03 + lines.size() * LINE
	_paper.scale.y = tall
	_paper.position = Vector3(0, tall / 2.0 - 0.012, 0)
