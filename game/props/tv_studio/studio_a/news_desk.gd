extends Prop
## The anchor's desk. Take the chair and read what the prompter gives you, with
## the station's own picture of the desk in view beside it.

const SEAT_EYE := Vector3(-0.7, 1.41, -0.64)
## The console at the anchor's left hand.
const CONSOLE := Vector3(-1.17, 0.89, -0.03)

var _station: PropStation
var _prompter: StudioPrompter
var _voice: Voice
var _went_live := false
var _named := false
var _drawer: Node3D
var _drawer_open := false
var _note: Document
var _pull: Interactable
var _signed_on := false


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, Vector3(-3.5, 2.0, 4.0), 2.0)
	_voice.earshot = 14.0
	_build_console()
	_build_drawer()
	_papers(Vector3(-0.72, 0.895, 0.1), 0.0)
	_papers(Vector3(0.72, 0.895, 0.1), 0.0)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.98, 0.89, 0.36)
		handle("Tap the microphone", Vector3(0.12, 0.3, 0.16), at + Vector3(0, 0.16, -0.05), func(_player: Player) -> void:
			sound("tv_mic_tap", at, 2.0, randf_range(0.95, 1.05)))
	handle("Straighten the papers", Vector3(0.36, 0.07, 0.28), Vector3(0.72, 0.91, 0.1), func(_player: Player) -> void:
		sound("page", Vector3(0.72, 0.9, 0.1), -8.0, 1.2)
		await get_tree().create_timer(0.35, false).timeout
		sound("tv_mic_tap", Vector3(0.72, 0.9, 0.1), -12.0, 2.4))
	_station = station("Read the news", "", Vector3(0.36, 0.08, 0.28), Vector3(-0.72, 0.915, 0.1), SEAT_EYE, Vector3(-6.0, 0, 0))
	_station.name = "ReadTheNews"
	_station.field_of_view = 27.0
	_station.began.connect(_sit_down)
	_station.finished.connect(_get_up)
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(_find_prompter)


func capture() -> Variant:
	return _drawer_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)


func _find_prompter() -> void:
	_prompter = StudioPrompter.near(self)
	if _prompter != null:
		_prompter.changed.connect(_describe)
		_prompter.asked.connect(func(answers: Array) -> void:
			if _station.in_use():
				Captions.offer(self, answers))
		_prompter.finished.connect(_story_over)


func _sit_down() -> void:
	if _prompter == null:
		_find_prompter()
	if _prompter == null:
		return
	# Between the prompter and the monitor beside it.
	var eye := to_global(SEAT_EYE)
	var middle := _prompter.global_position + Vector3(0, 1.36, 0) + global_basis.x * 0.62
	_station.view.global_transform = Transform3D(Basis.looking_at(middle - eye, Vector3.UP), eye)
	var net := TvNet.of(self)
	if net.program == &"card": # Somebody has to be on.
		for camera: StringName in [&"cam2", &"cam1"]:
			if net.has(camera):
				net.cut(camera)
				break
	if not net.on_air:
		net.go_live(true)
		_went_live = true
	if net.caption.is_empty():
		net.set_caption("Tonight's anchor", "Evening Edition")
		_named = true
	if not _prompter.question.is_empty():
		Captions.offer(self, (_prompter.question.answers as Array).map(func(pair: Array) -> String: return pair[0]))
	_describe()


func _get_up() -> void:
	if not is_inside_tree():
		return
	_clear_answers.call_deferred() # The floor may be on its way out.
	if _prompter != null and _prompter.running:
		_prompter.stop()
	var net := TvNet.of(self)
	if _went_live:
		net.go_live(false)
	if _named and net.caption.get("title", "") == "Tonight's anchor":
		net.set_caption("")
	_went_live = false
	_named = false


func _clear_answers() -> void:
	if is_inside_tree():
		Captions.offer(self, [])


func _on_pressed(event: InputEvent) -> void:
	if _prompter == null:
		return
	var which := Captions.picked(event)
	if which >= 0 and not _prompter.question.is_empty():
		_prompter.answer(which)
	elif event.is_action_pressed(&"fire"):
		if not _prompter.running and _prompter.id() == "top" and not _signed_on:
			_signed_on = true
			_voice.speak("tv_studio_a/sign_on")
		_prompter.toggle()
	elif event.is_action_pressed(&"extra"):
		sound("page", Vector3(-0.72, 0.9, 0.1), -6.0, randf_range(0.95, 1.05))
		_prompter.answer_cue()
	elif event.is_action_pressed(&"forward"):
		_prompter.change_speed(1)
	elif event.is_action_pressed(&"back"):
		_prompter.change_speed(-1)
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		var rolling := _prompter.running
		_prompter.choose(1 if event.is_action_pressed(&"right") else -1)
		if rolling:
			_prompter.stop()


func _describe() -> void:
	if _station.in_use():
		_station.say_hint("[Space]  %s     [Q]  Do what it says     [W] [S]  Speed %d     [A] [D]  Story     [Esc]  Leave the desk" % [
				"Stop" if _prompter.running else "Read", _prompter.speed + 1])


func _story_over(_id: String) -> void:
	if not _station.in_use():
		return
	Captions.say(self, "Clear. %d of %d cues.  %s" % [_prompter.kept, _prompter.passed,
			"One viewer stayed to the end." if _prompter.watching < 3 else "%d people were watching." % _prompter.watching], 4.0)


## The box beside the script: the same controls for anyone sitting at the desk.
func _build_console() -> void:
	var top := pivot(CONSOLE)
	top.rotation.y = deg_to_rad(152)
	rounded(Vector3(0.3, 0.05, 0.17), 0.012, Vector3(0, 0.02, 0), "#121316 r0.45", top)
	box(Vector3(0.28, 0.002, 0.15), Vector3(0, 0.0455, 0), "#5b5e63 r0.4 m0.5", top)
	var keys: Array[Array] = [
		[Vector3(-0.1, 0.05, 0.02), "#d06a28 r0.3", "START", "Start or stop the prompter", func() -> void: _prompter.toggle()],
		[Vector3(-0.03, 0.05, 0.02), "#d9cfb8 r0.4", "SLOW", "Slow the prompter", func() -> void: _prompter.change_speed(-1)],
		[Vector3(0.035, 0.05, 0.02), "#d9cfb8 r0.4", "FAST", "Speed up the prompter", func() -> void: _prompter.change_speed(1)],
		[Vector3(0.105, 0.05, 0.02), "#2f6f73 r0.4", "STORY", "Next story", func() -> void: _prompter.choose(1)],
	]
	for key: Array in keys:
		var cap := rounded(Vector3(0.042, 0.016, 0.042), 0.005, key[0], key[1], top)
		var label := words(key[2], 0.013, (key[0] as Vector3) + Vector3(0, -0.0025, -0.045), Color("#121316"), "bold", top)
		label.rotation.x = -PI / 2.0
		handle(key[3], Vector3(0.06, 0.05, 0.08), key[0], func(_player: Player) -> void:
			sound("click", CONSOLE, -10.0)
			var tween := create_tween()
			tween.tween_property(cap, ^"position:y", 0.045, 0.04)
			tween.tween_property(cap, ^"position:y", 0.05, 0.1)
			if _prompter == null:
				_find_prompter()
			if _prompter != null:
				(key[4] as Callable).call(), top)


func _papers(at: Vector3, turn: float) -> void:
	var pile := pivot(at)
	pile.rotation.y = PI + turn
	for i: int in 4:
		box(Vector3(0.21, 0.0016, 0.28), Vector3(0, i * 0.0018, 0), ["#e2d8c2 r0.8", "#d9cfb8 r0.8"][i % 2], pile).rotation.y = [0.09, -0.05, 0.03, 0.0][i]
	var lines := words("EVENING EDITION\n\nGood evening. It is almost six\no'clock. This is Evening Edition,\non Channel 45.\n\nI am sitting in for the regular\nanchor.", 0.011, Vector3(0, 0.0078, -0.02), Color("#1c1c20"), "typed", pile)
	lines.rotation.x = -PI / 2.0


## A shallow drawer between the two chairs, with a note from the last anchor.
func _build_drawer() -> void:
	_drawer = pivot(Vector3(0, 0.71, 0.0))
	rounded(Vector3(0.44, 0.13, 0.02), 0.005, Vector3(0, 0, -0.075), "#4a3424 r0.5", _drawer)
	rounded(Vector3(0.14, 0.014, 0.02), 0.006, Vector3(0, 0, -0.094), "#b08a45 r0.3 m1", _drawer)
	box(Vector3(0.4, 0.01, 0.3), Vector3(0, -0.05, 0.08), "#3a2a1e r0.7", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.09, 0.3), Vector3(side * 0.2, -0.01, 0.08), "#3a2a1e r0.7", _drawer)
	for i: int in 3:
		var pencil := cylinder(0.0035, 0.16, Vector3(0.12 + i * 0.012, -0.04, 0.06), ["#c79a3a r0.5", "#c9652a r0.5", "#2f6f73 r0.5"][i], _drawer)
		pencil.rotation = Vector3(PI / 2.0, 0, 0.1 * i)
	_note = Document.new()
	_note.name = "Note"
	_note.text = "tv_studio_a/drawer"
	_note.position = Vector3(-0.07, -0.042, 0.05)
	_note.rotation.y = PI
	_drawer.add_child(_note)
	_pull = handle("Open the drawer", Vector3(0.44, 0.14, 0.06), Vector3(0, 0, -0.09), func(_player: Player) -> void: _slide(not _drawer_open), _drawer)
	_slide(false, true)


func _slide(now: bool, instant := false) -> void:
	_drawer_open = now
	_pull.prompt = "Close the drawer" if now else "Open the drawer"
	_note.enabled = now
	var out := -0.27 if now else 0.0
	if instant:
		_drawer.position.z = out
		return
	sound("door_open" if now else "door_close", _drawer.position, -18.0, 1.6)
	create_tween().tween_property(_drawer, ^"position:z", out, 0.35).set_trans(Tween.TRANS_SINE)
