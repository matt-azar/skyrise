class_name CathedralNaveLectern
extends Prop
## The brass gull that holds the Bible. Five places in it are marked, and its leaves turn between
## them. The words come from tools/cathedral/nave_words.py.

const DATA := "res://data/cathedral/nave_lessons.json"

var lesson := 0

var _lessons: Array = []
var _leaves: CathedralNaveLeaves
var _station: PropStation


func _ready() -> void:
	remember()
	_lessons = Building.read_json(DATA).lessons
	var slope := pivot(Vector3(0, 1.305, 0.005))
	slope.rotation_degrees.x = 24.0
	_leaves = CathedralNaveLeaves.make(slope, Vector3.ZERO, Vector2(0.54, 0.38), _paint, "#4a2c1e r0.6")
	_station = station("Read the lesson", "[A] [D]  Another marker      [Esc]  Step away", Vector3(0.6, 0.3, 0.5), Vector3(0, 1.36, 0), Vector3(0, 1.80, 0.30), Vector3(0, 1.32, 0.015))
	_station.field_of_view = 60.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	handle("Pat the gull", Vector3(0.18, 0.18, 0.22), Vector3(0, 1.30, -0.22), func(_player: Player) -> void:
		sound("cathedral_nave_gull", Vector3(0, 1.3, -0.2), -6.0)
		Captions.say(self, "Its head is worn smooth. Everyone does it.", 3.0))


func turn(by: int) -> void:
	lesson = posmod(lesson + by, _lessons.size())
	sound("page", _station.position, -8.0, 0.82)
	_leaves.redraw()


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on)
	var found: Dictionary = _lessons[lesson]
	var half := on.size.x / 2.0
	CathedralNaveLeaves.write(on, found.book, Vector2(70, 40), half - 130, "serif_bold", 46, Color("7a2a22"), HORIZONTAL_ALIGNMENT_CENTER)
	CathedralNaveLeaves.write(on, str(int(found.chapter)), Vector2(half + 60, 40), half - 130, "serif_bold", 46, Color("7a2a22"), HORIZONTAL_ALIGNMENT_CENTER)
	var y := 122.0
	var x := 70.0
	var points := 37
	for verse: Array in found.verses:
		var words_here := "%d  %s" % [int(verse[0]), verse[1]]
		var tall := Lettering.font("serif").get_multiline_string_size(words_here, HORIZONTAL_ALIGNMENT_LEFT, half - 130, points).y
		if y + tall > on.size.y - 40.0 and x < half:
			x = half + 60.0
			y = 122.0
		y += CathedralNaveLeaves.write(on, words_here, Vector2(x, y), half - 130, "serif", points) + 14.0


func capture() -> Variant:
	return {"lesson": lesson}


func restore(state: Variant) -> void:
	lesson = clampi(int((state as Dictionary).get("lesson", 0)), 0, _lessons.size() - 1)
	_leaves.redraw()
