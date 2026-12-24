class_name LullDeskTuesdays
extends LullDeskPapers
## The drawer of unfinished songs, "Tuesday 1" to "Tuesday 31". Each is a bar long. Laid end
## to end on the piano they are "The Lull", with one bar missing.

const TEMPO := 84.0
const LAST := "Eb4:6"
const FRONT := Vector3(0, 0.82, 0.29)

var found := false

var _bars: Array = []
var _slide: Node3D
var _all := false
var _playing := false
var _beat := 0.0 # In eighths, since this bar began.
var _next := 0
var _ends: Array[Array] = []


func _ready() -> void:
	remember()
	_bars = Building.read_json(LullDeskTable.WORDS).tuesdays
	_slide = pivot(FRONT)
	rounded(Vector3(1.02, 0.13, 0.02), 0.004, Vector3.ZERO, "jazz_wood_loose", _slide)
	for side: float in [-0.34, 0.34]:
		rounded(Vector3(0.1, 0.014, 0.018), 0.005, Vector3(side, 0.0, 0.022), "#c77a55 r0.3 m0.9", _slide)
	box(Vector3(0.2, 0.034, 0.002), Vector3(0, 0.0, 0.011), "#e8dcbc r0.85", _slide)
	words("TUESDAYS", 0.02, Vector3(0, 0.0, 0.0125), Color("26241f"), "typed", _slide)
	box(Vector3(0.98, 0.008, 0.5), Vector3(0, -0.05, -0.26), "#6a4a32 r0.8", _slide)
	for i: int in 9: # The pile, in folders.
		var folder := box(Vector3(0.36, 0.005, 0.3), Vector3((i % 3 - 1) * 0.31, -0.042 + i / 3 * 0.006, -0.22), ["#efe6cf r0.9", "#e6dabd r0.9", "#dccfae r0.9"][i % 3], _slide)
		folder.rotation.y = sin(i * 2.9) * 0.05
	for i: int in 4:
		LullBoothDrawer.add(self, str(i + 1), Vector3(0, 0.665 - i * 0.162, 0.292), Vector3(1.02, 0.146, 0.5), "jazz_wood_loose", ["scores", "papers", "scores", "papers"][i],
				["Finished ones. They are thinner than the unfinished ones.", "Blank paper, already sorted by mood.", "Parts for a second trumpet. There has never been a second trumpet.", "The electric bill, set for strings."][i])
	const EYE := Vector3(0, 1.62, 0.62)
	_make_page(Vector3(0, 1.22, 0.36), EYE, 0.46)
	_station = station("Look through the Tuesdays", "[A] [D]  Leaf through   [Space]  Try it on the piano   [Q]  Lay them end to end", Vector3(1.02, 0.14, 0.08), FRONT + Vector3(0, 0, 0.02), EYE, Vector3(0, 1.22, 0.36))
	_station.field_of_view = 60.0
	_station.began.connect(_open.bind(true))
	_station.finished.connect(_open.bind(false))
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"which": which, "found": found}


func restore(state: Variant) -> void:
	which = clampi(int((state as Dictionary).get("which", 0)), 0, _bars.size() - 1)
	found = bool((state as Dictionary).get("found", false))
	_show()


func _open(now: bool) -> void:
	if not is_inside_tree():
		return
	sound("jazz_desk_drawer", FRONT, -10.0, 1.0 if now else 1.15)
	create_tween().tween_property(_slide, "position:z", FRONT.z + (0.34 if now else 0.0), 0.4).set_trans(Tween.TRANS_SINE)
	_page.visible = now
	if not now:
		hush()
	else:
		_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		hush()
		_turn(1 if event.is_action_pressed(&"right") else -1, _bars.size())
		_show()
	elif event.is_action_pressed(&"fire"):
		play(false)
	elif event.is_action_pressed(&"extra"):
		if _playing:
			hush()
		else:
			which = 0
			play(true)


## Plays this bar, or this one and every one after it.
func play(all: bool) -> void:
	hush()
	var piano := Piano.near(self)
	if piano != null:
		piano.stop_roll()
		piano.strings.warm_up()
	_all = all
	_playing = true
	_beat = -0.6
	_next = 0
	_show()


func hush() -> void:
	_playing = false
	leaf.lit = -1
	var piano := Piano.near(self)
	if piano != null:
		for end: Array in _ends:
			piano.keys.release(int(end[1]))
	_ends.clear()


func _process(delta: float) -> void:
	if not _playing:
		return
	_beat += delta * TEMPO / 30.0
	var piano := Piano.near(self)
	for i: int in range(_ends.size() - 1, -1, -1):
		_ends[i][0] = float(_ends[i][0]) - delta * TEMPO / 30.0
		if float(_ends[i][0]) <= 0.0:
			if piano != null:
				piano.keys.release(int(_ends[i][1]))
			_ends.remove_at(i)
	var notes := LullDeskLeaf.read(String(_bars[which].bar))
	while _next < notes.size() and float(notes[_next].at) <= _beat:
		leaf.lit = _next
		_refresh()
		if piano != null:
			for down: Array in [[int(notes[_next].note), 0.55]] + ([[int(notes[_next].note) - 15, 0.24]] if _next == 0 else []):
				piano.keys.press(down[0], down[1])
				_ends.append([float(notes[_next].length) * 0.95, down[0]])
		_next += 1
	if _beat < 8.0:
		return
	if not _all:
		hush()
		_refresh()
	elif which < _bars.size() - 1:
		which += 1
		_beat -= 8.0
		_next = 0
		_show()
	else:
		hush()
		_refresh()
		_miss()


## It stops one bar short. Then somebody finishes it, softly, and no key goes down.
func _miss() -> void:
	Captions.say(self, "It stops one bar short. There is no Tuesday 32.", 4.0)
	await get_tree().create_timer(4.5, false).timeout
	if not is_inside_tree():
		return
	var piano := Piano.near(self)
	if piano != null:
		for note: int in [39, 51, 58, 63]:
			piano.strings.strike(note, 0.26)
		found = true
		fact("jazz_desk_tuesdays")
		await get_tree().create_timer(4.0, false).timeout
		if is_inside_tree() and is_instance_valid(piano):
			for note: int in [39, 51, 58, 63]:
				piano.strings.let_go(note)


func _show() -> void:
	leaf.heading = "Tuesday %d" % (which + 1)
	leaf.bar = String(_bars[which].bar)
	leaf.note = String(_bars[which].note)
	leaf.lit = -1
	_refresh()
