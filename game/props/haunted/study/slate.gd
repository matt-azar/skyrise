class_name HauntedStudySlate
extends HauntedProp
## A slate and a planchette with chalk in it. Ask it something and it writes
## the answer by itself. It is the house's plainest source of hints.

const BOARD := Vector2(0.44, 0.3)
const Y := 0.035
const LETTER := 0.033
const QUESTIONS: Array[String] = ["Who is here?", "What do they want?", "How does the bookcase open?", "Is anybody behind me?"]

var _station: PropStation
var _planchette: Node3D
var _lines: Array[Label3D] = []
var _writing := 0
var _asked: Dictionary[int, int] = {}


func _ready() -> void:
	for i: int in 3:
		var line := words("", LETTER, Vector3(-BOARD.x / 2.0 + 0.03, Y + 0.002, -0.085 + i * 0.078), Color(0.86, 0.87, 0.84, 0.92), "hand")
		line.rotation.x = -PI / 2.0
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(line)
	_planchette = pivot(Vector3(0.13, Y, 0.1))
	var heart: Array[Vector2] = [Vector2(0, 0.062), Vector2(-0.022, 0.03), Vector2(-0.045, -0.01), Vector2(-0.044, -0.04), Vector2(-0.022, -0.055), Vector2(0, -0.045),
		Vector2(0.022, -0.055), Vector2(0.044, -0.04), Vector2(0.045, -0.01), Vector2(0.022, 0.03)]
	var plate := part(HauntedShapes.prism(PackedVector2Array(heart), 0.007, Blocks.material("#4a2f1a r0.35")), Vector3(0, 0.02, 0), _planchette)
	plate.rotation.x = -PI / 2.0
	for at: Vector2 in [Vector2(-0.028, 0.025), Vector2(0.028, 0.025)]:
		ball(0.008, Vector3(at.x, 0.008, at.y), "haunted_brass", _planchette)
		cylinder(0.003, 0.012, Vector3(at.x, 0.015, at.y), "haunted_brass", _planchette)
	cylinder(0.005, 0.055, Vector3(0, 0.026, -0.045), "#e8e6de r0.95", _planchette)
	_station = station("Ask the slate", "[1] to [4]  Ask      [Esc]  Leave it", Vector3(BOARD.x, 0.12, BOARD.y), Vector3(0, 0.06, 0), Vector3(0, 0.5, 0.26), Vector3(0, 0.02, 0.02))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void: Captions.offer(self, QUESTIONS))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if pick >= 0 and pick < QUESTIONS.size():
			ask(pick))


## What it would write now.
func answer(question: int) -> Array:
	var house := HauntedHouse.of(self)
	var turn: int = _asked.get(question, 0)
	if question >= 2:
		var lines := (HauntedStudy.words("slate") as Dictionary)[QUESTIONS[question]] as Array
		return lines if question == 2 else [lines[turn % lines.size()]]
	var left: Array[String] = []
	for spirit: String in HauntedHouse.data().spirits:
		if house == null or not house.is_rested(spirit):
			left.append(spirit)
	if left.is_empty():
		return HauntedStudy.words("slate_rest") as Array
	# Adelaide first: this is her house. Then the others, by turns.
	left.sort_custom(func(a: String, b: String) -> bool: return a == "adelaide" and b != "adelaide")
	var who := left[turn % left.size()]
	var here := (HauntedStudy.words("slate_here") as Dictionary)[who] as String
	return [here] if question == 0 else [who.to_upper(), (HauntedStudy.words("slate_wants") as Dictionary)[who]]


func ask(question: int) -> void:
	var said := answer(question)
	_asked[question] = int(_asked.get(question, 0)) + 1
	fact("haunted_study_slate")
	_writing += 1
	var mine := _writing
	sound("hotel_wipe", Vector3(0, Y, 0), -12.0)
	for line: Label3D in _lines:
		line.text = ""
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 4.0)
	await _go(Vector2(-BOARD.x / 2.0 + 0.03, -0.085), 0.8)
	for i: int in mini(said.size(), 3):
		var text := String(said[i])
		for letter: int in text.length():
			if not is_inside_tree() or mine != _writing:
				return
			_lines[i].text = text.left(letter + 1)
			var wide := _lines[i].font.get_string_size(_lines[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, _lines[i].font_size).x * _lines[i].pixel_size
			if letter % 3 == 0:
				sound("penthouse_chalk", Vector3(0, Y, 0), -16.0, randf_range(0.9, 1.2))
			await _go(Vector2(-BOARD.x / 2.0 + 0.03 + wide, -0.085 + i * 0.078 + sin(letter * 2.3) * 0.008), 0.085)
		if i + 1 < said.size() and mine == _writing:
			await _go(Vector2(-BOARD.x / 2.0 + 0.03, -0.085 + (i + 1) * 0.078), 0.5)
	if is_inside_tree() and mine == _writing:
		_go(Vector2(0.15, 0.1), 0.9)


## Moves the chalk to a point on the slate.
func _go(to: Vector2, seconds: float) -> void:
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(_planchette, ^"position", Vector3(to.x, Y, to.y + 0.05), seconds).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_planchette, ^"rotation:y", randf_range(-0.2, 0.2), seconds)
	await tween.finished
