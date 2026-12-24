extends Prop
## A chrome microphone. Step up behind it, and the room says back what it hears.
## Usually.

const HINT := "[1] - [4]  Speak      [Space]  Tap it      [Q]  Switch off"
const HEAD := Vector3(0, 1.47, 0)
const LINES: Array[String] = ["Testing.", "Last call.", "Good night, everybody.", "Is this on?"]
const ECHOES: Array[String] = ["testing...   testing...", "last call...   last call...", "everybody...   everybody...", "is this on...   this on..."]
const QUESTION := 3

@export var switched_on := false

var _station: PropStation
var _light: MeshInstance3D
var _head: Node3D
var _hum: AudioStreamPlayer3D
var _answered := false
var _busy_until := 0


func _ready() -> void:
	remember()
	_make_head()
	Sounds.set_up()
	_hum = loop("bowling_music_mic_hum", HEAD, -34.0, 9.0)
	_hum.stream = _hum.stream.duplicate()
	(_hum.stream as AudioStreamOggVorbis).loop = true
	# The singer stands at -Z and looks out over the room.
	_station = station("Step up to the microphone", HINT, Vector3(0.34, 0.6, 0.34), Vector3(0, 1.35, 0), Vector3(0, 1.62, -0.42), Vector3(0, 1.36, 2.2))
	_station.began.connect(_step_up)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return switched_on


func restore(state: Variant) -> void:
	switched_on = bool(state)
	_show()


func _step_up() -> void:
	_answered = false
	if not switched_on:
		_switch(true)
	Captions.offer(self, LINES)


func _on_pressed(event: InputEvent) -> void:
	var line := Captions.picked(event)
	if line >= 0 and line < LINES.size():
		if not switched_on:
			_switch(true)
		_speak(line)
	elif event.is_action_pressed(&"fire") and switched_on:
		sound("bowling_music_mic_tap", HEAD, -6.0)
		_nudge()
	elif event.is_action_pressed(&"extra"):
		_switch(not switched_on)


func _speak(line: int) -> void:
	if Time.get_ticks_msec() < _busy_until:
		return
	_busy_until = Time.get_ticks_msec() + 2600
	Captions.say(self, LINES[line], 1.3)
	sound("bowling_music_mic_speak", HEAD + Vector3(0, 0, 0.6), -14.0)
	var answer := line == QUESTION and not _answered
	_answered = _answered or answer
	get_tree().create_timer(2.6 if answer else 1.1).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		if answer:
			sound("bowling_music_mic_answer", HEAD + Vector3(0, 0.6, 4.0), -4.0)
			Captions.say(self, "\"It's always on, honey.\"", 2.6)
		elif _station.in_use():
			Captions.say(self, ECHOES[line], 1.8))


func _switch(on: bool) -> void:
	switched_on = on
	sound("click", HEAD, -12.0)
	if on:
		sound("bowling_music_mic_on", HEAD, -12.0)
	_nudge()
	_show()


func _show() -> void:
	_light.mesh.surface_set_material(0, Blocks.material("#ff4a30 g3" if switched_on else "#3a1410 r0.3"))
	if switched_on:
		FloorManager.when_complete(_hum.play)
	else:
		_hum.stop()


func _nudge() -> void:
	var tween := create_tween()
	tween.tween_property(_head, ^"rotation:x", 0.24, 0.05)
	tween.tween_property(_head, ^"rotation:x", 0.2, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A slotted chrome shell round a dark grille, like the ones crooners held.
func _make_head() -> void:
	_head = pivot(HEAD)
	_head.rotation.x = 0.2
	part(Shapes.sphere(Vector3(0.052, 0.088, 0.054), Blocks.material("#1c1a1a r0.9")), Vector3.ZERO, _head)
	for i: int in 9:
		var x := (i - 4) * 0.0068
		var wide := sqrt(1.0 - pow(x / 0.034, 2.0))
		var rib: Array[Vector3] = []
		for k: int in 17:
			var angle := TAU * k / 16.0
			rib.append(Vector3(x, sin(angle) * 0.05 * lerpf(0.72, 1.0, wide), cos(angle) * 0.032 * wide))
		tube(rib, 0.0017, "chrome", _head)
	for y: float in [-0.004, 0.004]:
		var band: Array[Vector3] = []
		for k: int in 25:
			var angle := TAU * k / 24.0
			band.append(Vector3(cos(angle) * 0.0325, y, sin(angle) * 0.0325))
		tube(band, 0.0032, "chrome", _head)
	rounded(Vector3(0.026, 0.05, 0.03), 0.008, Vector3(0, -0.058, 0), "chrome", _head)
	cylinder(0.012, 0.03, Vector3(0, -0.075, 0), "chrome", _head)
	_light = ball(0.004, Vector3(0, -0.05, -0.016), "#3a1410 r0.3", _head)
	box(Vector3(0.005, 0.012, 0.005), Vector3(0, -0.066, -0.0165), "#23211f r0.4", _head)
	# The cord goes down the stand and off into the boards.
	var cord: Array[Vector3] = [Vector3(0, 1.39, 0.014), Vector3(0.02, 1.2, 0.03), Vector3(0.018, 0.7, 0.03), Vector3(0.02, 0.2, 0.04), Vector3(0.06, 0.05, 0.12),
			Vector3(0.14, 0.008, 0.2), Vector3(0.3, 0.006, 0.17), Vector3(0.42, 0.006, 0.04), Vector3(0.36, 0.006, -0.12), Vector3(0.42, 0.006, -0.34)]
	var smooth: Array[Vector3] = []
	for i: int in cord.size() - 1:
		for step: int in 5:
			smooth.append(cord[i].cubic_interpolate(cord[i + 1], cord[maxi(i - 1, 0)], cord[mini(i + 2, cord.size() - 1)], step / 5.0))
	tube(smooth, 0.0045, "#1a1818 r0.6")
