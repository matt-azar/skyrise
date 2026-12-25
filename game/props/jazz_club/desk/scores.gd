class_name LullDeskScores
extends LullDeskPapers
## The wall of parts. Sixteen of its scores have something written on the cover.

const HOLES: Array[Vector3] = [Vector3(-0.394, 1.363, 0), Vector3(0, 1.363, 0), Vector3(0.394, 1.363, 0)]
const COLORS: Array[String] = ["efe6cf", "e2c9a0", "c9d2c4", "e4b8a4", "cbd3e0"]

var _scores: Array = []


func _ready() -> void:
	remember()
	_scores = Building.read_json(LullDeskTable.WORDS).scores
	for i: int in HOLES.size(): # Folders standing on edge.
		for j: int in 11:
			var folder := box(Vector3(0.012 + 0.006 * (j % 3), 0.17 + 0.012 * (j * 7 % 3), 0.28), HOLES[i] + Vector3(-0.15 + j * 0.029, -0.012, 0.02 + 0.008 * (j * 5 % 3)), "#%s r0.9" % COLORS[(i + j * 3) % COLORS.size()])
			folder.rotation.z = 0.05 * (1.0 if (i + j) % 4 == 0 else 0.3)
	const EYE := Vector3(0, 1.62, 0.9)
	_make_page(Vector3(0, 1.45, 0.42), EYE, 0.52)
	_station = station("Leaf through the scores", "", Vector3(1.16, 0.24, 0.1), HOLES[1] + Vector3(0, 0, 0.16), EYE, Vector3(0, 1.45, 0.42))
	_station.field_of_view = 60.0
	_station.began.connect(func() -> void:
		_page.visible = true
		_show())
	_station.finished.connect(func() -> void: _page.visible = false)
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return which


func restore(state: Variant) -> void:
	which = clampi(int(state), 0, _scores.size() - 1)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		_turn(1, _scores.size())
	elif event.is_action_pressed(&"left"):
		_turn(-1, _scores.size())
	elif event.is_action_pressed(&"fire"):
		_hear()
	else:
		return
	_show()


## Some are in the piano, and some in the band's book.
func _hear() -> void:
	var score: Dictionary = _scores[which]
	var piano := Piano.near(self)
	var tune := _tune(String(score.title))
	if score.has("roll") and piano != null:
		if piano.playing and piano.roll_id == String(score.roll):
			piano.stop_roll()
		else:
			piano.play_roll(String(score.roll))
	elif not tune.is_empty():
		LullBand.of(self).play(tune)


func _tune(title: String) -> String:
	var band := LullBand.of(self)
	if band != null:
		for tune: String in band.tunes():
			if String(band.about(tune).get("title", "")).replace("'", "’").to_lower() == title.to_lower():
				return tune
	return ""


func _show() -> void:
	var score: Dictionary = _scores[which]
	leaf.heading = String(score.title)
	leaf.by = "%s, %d" % [score.by, int(score.year)]
	leaf.note = String(score.note)
	leaf.paper = Color(COLORS[which % COLORS.size()])
	_refresh()
	var line := "[A] [D]  Leaf through"
	if score.has("roll"):
		line += "   [Space]  Play it on the piano"
	elif not _tune(String(score.title)).is_empty():
		line += "   [Space]  Ask the band for it"
	_station.say_hint(line)
