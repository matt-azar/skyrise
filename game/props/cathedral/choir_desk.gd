class_name CathedralChoirDesk
extends Prop
## Dr. Hale's desk. Whoever stands here conducts: raise a voice, beat the pace, and
## the choir, which nobody can see, follows. Four books on the shelf hold the music.
##
## The conductor stands on the desk's +Z side and looks over it, toward -Z. The
## trebles and tenors are to the left, the altos and basses to the right.

signal raised(part: String, level: float)

const GROUP := &"cathedral_choir_desk"
const NAMES: Dictionary[String, String] = {"treble": "Trebles", "alto": "Altos", "tenor": "Tenors", "bass": "Basses"}
const MARKS: Array[String] = ["silent", "very softly", "softly", "well out", "full voice"]
## How they stand, from left to right. An empty name is all of them.
const ORDER: Array[String] = ["tenor", "treble", "", "alto", "bass"]
## Where each part stands, from the desk.
const PLACES: Dictionary[String, Vector3] = {"treble": Vector3(-2.75, 1.25, -3.6), "tenor": Vector3(-3.9, 1.5, -3.4), "alto": Vector3(0.15, 1.25, -3.6), "bass": Vector3(1.3, 1.5, -3.4)}
const EYE := Vector3(-0.98, 1.68, 0.72)
const BOOKS: Array[String] = ["canon", "song13", "melita", "conditor"]
const BINDINGS: Array[String] = ["#1f3f94 r0.6", "#7d1d2a r0.6", "#23483a r0.6", "#4a2c1e r0.6"]

var chosen := 2 ## In ORDER.
var singers: CathedralChoirSingers
var is_conducting := false ## The player has beaten time in this piece.
var sung: Array[String] = [] ## Pieces brought to a close.

var _station: PropStation
var _baton: Node3D
var _books: Array[Node3D] = []
var _takes: Array[Interactable] = []
var _title: Label3D
var _composer: Label3D
var _aim := Transform3D.IDENTITY
var _fire := 0.0 # Seconds that the beat has been held down.


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	singers = CathedralChoirSingers.new()
	singers.name = "Singers"
	add_child(singers)
	for part: String in PLACES:
		singers.stand(part, PLACES[part])
	singers.line_began.connect(_on_line)
	singers.last_chord.connect(func() -> void:
		if _station.in_use():
			Captions.say(self, "Hold it. Beat once more to close.", 5.0))
	singers.finished.connect(_on_finished)
	_make_music()
	_station = station("Conduct the choir", "", Vector3(0.62, 0.34, 0.12), Vector3(0, 1.16, 0.12), EYE, EYE + Vector3(0, -0.12, -1.0))
	_station.field_of_view = 72.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_left)
	_station.pressed.connect(_on_pressed)
	_make_baton()
	_open("canon", true)
	set_process(false)


func _make_music() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.44, 0.31)
	var sheet := StandardMaterial3D.new()
	sheet.albedo_texture = load("res://art/textures/cathedral_choir/page.webp") as Texture2D
	sheet.roughness = 0.9
	quad.material = sheet
	part(quad, Vector3(0, 1.138, 0.0)).rotation.x = deg_to_rad(-70)
	# The title leaf stands on the slope, over the open book.
	var leaf := pivot(Vector3(0, 1.235, -0.13))
	leaf.rotation.x = deg_to_rad(-24)
	box(Vector3(0.20, 0.13, 0.002), Vector3.ZERO, "#e4dabd r0.9", leaf)
	_title = words("", 0.017, Vector3(0, 0.018, 0.002), Color("7d1d2a"), "serif_bold", leaf)
	_composer = words("", 0.0085, Vector3(0, -0.028, 0.002), Color("2c221c"), "serif_italic", leaf)
	for label: Label3D in [_title, _composer]:
		label.width = 0.185 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.visibility_range_end = 6.0
	for i: int in BOOKS.size():
		var book := pivot(Vector3(-0.19 + i * 0.055, 0.70, 0.10))
		book.rotation.z = [0.0, 0.0, 0.03, 0.12][i]
		rounded(Vector3(0.036, 0.22, 0.17), 0.004, Vector3(0, 0.11, 0), BINDINGS[i], book)
		box(Vector3(0.028, 0.206, 0.165), Vector3(0, 0.11, 0.0035), "#d8cba6 r0.95", book)
		for y: float in [0.05, 0.17]:
			box(Vector3(0.037, 0.004, 0.17), Vector3(0, y, 0.001), "#c79a45 r0.4 m0.8", book)
		_books.append(book)
		var id := BOOKS[i]
		_takes.append(handle("Put up “%s”" % singers.about(id).title, Vector3(0.05, 0.23, 0.18), Vector3(0, 0.11, 0.02), func(_player: Player) -> void: _open(id), book))
	handle("Take a peppermint", Vector3(0.13, 0.08, 0.13), Vector3(0.2, 0.735, 0.08), func(_player: Player) -> void:
		sound("cathedral_choir_tin", Vector3(0.2, 0.76, 0.08), -6.0)
		Captions.say(self, ["Very strong. Your ears ring a little.", "“For trebles who watch the beat,” says the lid.", "One left. There is always one left."].pick_random() as String))


func _make_baton() -> void:
	_baton = pivot(Vector3(0.17, -0.2, -0.42), _station.view)
	var stick := cylinder(0.0022, 0.30, Vector3(0, 0.0, -0.15), "#e6dcc4 r0.5", _baton)
	stick.rotation.x = deg_to_rad(-90)
	var grip := ball(0.012, Vector3.ZERO, "#8a5a30 r0.5", _baton)
	grip.scale = Vector3(1, 1, 1.7)
	_baton.hide()


## Puts a piece on the desk.
func _open(id: String, quietly := false) -> void:
	if singers.is_singing:
		Captions.say(self, "Not in the middle of a piece.")
		return
	singers.open(id)
	var about := singers.about(id)
	_title.text = about.title
	_composer.text = about.by
	for i: int in BOOKS.size():
		_books[i].position.y = 0.70 if BOOKS[i] != id else 0.735
		_takes[i].enabled = BOOKS[i] != id
	if not quietly:
		sound("cathedral_choir_page", Vector3(0, 1.1, 0), -4.0)
		Captions.say(self, "%s. %s." % [about.title, about.by])


func _on_began() -> void:
	chosen = 2
	_aim = _look(chosen)
	_baton.show()
	_fire = -1.0
	set_process(true)
	if not singers.is_singing:
		sound("cathedral_choir_tap", Vector3(0, 1.1, 0), -4.0)
		_call_to_their_feet()
	_station.say_hint("[A] [D]  Turn to a voice      [W] [S]  Raise or lower it      [Space]  Beat time. Hold it to hold a chord")


## They get up as a choir does: everyone's seat, not quite together. The seats are
## found tipped up afterward, by whoever was not looking.
func _call_to_their_feet() -> void:
	for stalls: Node in get_tree().get_nodes_in_group(CathedralChoirStalls.GROUP):
		(stalls as CathedralChoirStalls).rise()


func _on_left() -> void:
	_baton.hide()
	if singers.is_singing:
		singers.is_held = false
		if singers.place < singers.beats():
			Captions.say(self, "They will finish by themselves. Go and stand among them.", 5.0)
	else:
		set_process(false)


func _look(at: int) -> Transform3D:
	var focus := Vector3(-0.98, 1.25, -4.0)
	if not ORDER[at].is_empty():
		focus = PLACES[ORDER[at]] + Vector3(0, -0.15, 0.4)
	return Transform3D(Basis.looking_at(focus - EYE), EYE)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_turn(-1)
	elif event.is_action_pressed(&"right"):
		_turn(1)
	elif event.is_action_pressed(&"forward"):
		_raise(1)
	elif event.is_action_pressed(&"back"):
		_raise(-1)
	elif event.is_action_pressed(&"fire"):
		beat()
		_fire = 0.0
	elif event.is_action_released(&"fire"):
		_fire = -1.0
		singers.is_held = false
	else:
		var digit := Captions.picked(event)
		if digit >= 0 and digit < 4: # A quick way to bring one voice in or out.
			var part := CathedralChoirSingers.PARTS[digit]
			set_level(part, 0.0 if singers.levels[part] > 0.0 else 0.75)


func _turn(by: int) -> void:
	chosen = clampi(chosen + by, 0, ORDER.size() - 1)
	_tell()


func _raise(by: int) -> void:
	var parts: Array = CathedralChoirSingers.PARTS if ORDER[chosen].is_empty() else [ORDER[chosen]]
	for part: String in parts:
		if by < 0 or singers.levels[part] < 1.0:
			set_level(part, singers.levels[part] + by * 0.25, true)
	_tell()


func set_level(part: String, level: float, quietly := false) -> void:
	singers.levels[part] = clampf(level, 0.0, 1.0)
	raised.emit(part, singers.levels[part])
	if not quietly:
		_station.say_hint("%s: %s" % [NAMES[part], MARKS[roundi(singers.levels[part] * 4.0)]])


func _tell() -> void:
	if ORDER[chosen].is_empty():
		var each := PackedStringArray()
		for part: String in ORDER:
			if not part.is_empty():
				each.append("%s: %s" % [NAMES[part], MARKS[roundi(singers.levels[part] * 4.0)]])
		_station.say_hint("Everyone.      " + "      ".join(each))
	else:
		_station.say_hint("%s: %s" % [NAMES[ORDER[chosen]], MARKS[roundi(singers.levels[ORDER[chosen]] * 4.0)]])


## The hand comes down.
func beat() -> void:
	if singers.is_singing:
		singers.beat()
		return
	var anyone := false
	for part: String in singers.levels:
		anyone = anyone or singers.levels[part] > 0.0
	if not anyone:
		Captions.say(self, "Nobody has been brought in. Raise a voice first.")
		return
	is_conducting = true
	singers.begin()


func _on_line(index: int) -> void:
	var lines: Array = singers.about(singers.piece).lines
	Captions.say(self, "“%s”" % lines[index], 60.0 / singers.pace * 8.0)


func _on_finished(piece: String, parts: Array[String]) -> void:
	is_conducting = false
	if parts.is_empty():
		Captions.say(self, "Nobody was left to finish it.")
		return
	if not piece in sung:
		sung.append(piece)
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"sung", {"piece": piece})
	if parts.size() == 4:
		Captions.say(self, "The last chord goes round the roof and comes back.", 4.0)
		get_tree().create_timer(3.5, false).timeout.connect(func() -> void:
			if is_inside_tree():
				Cathedral.keep(self, "evensong"))
	else:
		var missing := PackedStringArray()
		for part: String in CathedralChoirSingers.PARTS:
			if not part in parts:
				missing.append(NAMES[part].to_lower())
		Captions.say(self, "Sung without the %s. Bring in all four." % " and the ".join(missing), 5.0)


func _process(delta: float) -> void:
	if _station.in_use():
		_aim = _aim.interpolate_with(_look(chosen), 1.0 - exp(-5.0 * delta))
		_station.view.transform = Transform3D(_aim.basis, _aim.origin - _station.position)
		if _fire >= 0.0 and _station.is_held():
			_fire += delta
			if _fire > 0.4 and not singers.is_waiting():
				singers.is_held = singers.is_singing
		_wave()
	elif not singers.is_singing:
		set_process(false)


## The baton follows the beat: down, in, out and up.
func _wave() -> void:
	var tip := Vector2(0, 0.03)
	if singers.is_singing and singers.place < singers.beats():
		var beat_at := fposmod(singers.place, 4.0)
		var path: Array[Vector2] = [Vector2(0, -0.10), Vector2(-0.10, -0.04), Vector2(0.12, -0.04), Vector2(0.02, 0.10)]
		var now := path[int(beat_at)]
		var then := path[(int(beat_at) + 1) % 4]
		var share := fposmod(beat_at, 1.0)
		tip = now.lerp(then, smoothstep(0.1, 1.0, share)) + Vector2(0, sin(share * PI) * 0.035)
	elif singers.is_waiting():
		tip = Vector2(0.02, 0.09 + 0.006 * sin(Time.get_ticks_msec() * 0.004))
	_baton.rotation = Vector3(tip.y * 3.2 + 0.25, -tip.x * 3.0 + 0.22, 0)


func capture() -> Variant:
	return {"piece": singers.piece, "sung": sung}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var id := String(saved.get("piece", "canon"))
	_open(id if id in BOOKS else "canon", true)
	sung.assign(saved.get("sung", []))
