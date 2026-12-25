class_name CathedralRoofRadio
extends Prop
## Tolliver's radio: a dial with three stations and much weather between them.

const PLACES: Array[float] = [-0.75, -0.1, 0.62]
const LINES: Array[String] = ["cathedral_roof/sund_1", "cathedral_roof/sund_2", "cathedral_roof/sund_3", "cathedral_roof/sund_4"]

@export var high := 0.0

var dial := -0.45
var on := false

var _needle: MeshInstance3D
var _glow: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _far: AudioStreamPlayer3D
var _voice: Voice
var _station: PropStation
var _line := 0
var _wait := 0.0


func _ready() -> void:
	remember()
	var at := Vector3(0, high, 0)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.42, 0.26, 0.19), 0.03, at + Vector3(0, 0.135, 0), "#4a2c1e r0.45")
	made.box(Vector3(0.17, 0.17, 0.006), at + Vector3(-0.1, 0.14, 0.096), "#8d7a55 r0.95")
	for i: int in 6:
		made.box(Vector3(0.17, 0.006, 0.008), at + Vector3(-0.1, 0.07 + 0.028 * i, 0.1), "#4a2c1e r0.45")
	for x: float in [0.05, 0.15]:
		made.cylinder(0.02, 0.022, at + Vector3(x, 0.07, 0.1), "#dccfae r0.5", Vector3(90, 0, 0), 14)
	for i: int in 9:
		made.box(Vector3(0.002, 0.012 if i % 2 else 0.02, 0.002), at + Vector3(0.03 + 0.0175 * i, 0.185, 0.1), "#33231a r0.7")
	made.tube([at + Vector3(0.17, 0.26, -0.05), at + Vector3(0.2, 0.62, -0.09)], 0.003, "chrome", 6)
	part(made.build(), Vector3.ZERO)
	_glow = box(Vector3(0.17, 0.05, 0.004), at + Vector3(0.1, 0.18, 0.0955), "#e8d9a8 r0.6")
	_needle = box(Vector3(0.003, 0.048, 0.003), at + Vector3(0.1, 0.18, 0.101), "#7d1d2a r0.5")
	_hiss = loop("loop_cathedral_roof_static", at, -16.0, 9.0)
	_music = loop("loop_cathedral_roof_waltz", at, -10.0, 11.0)
	_far = loop("loop_cathedral_roof_tolling", at, -10.0, 11.0)
	_voice = Voice.add_to(self, at + Vector3(0, 0.15, 0.1), -6.0)
	_station = station("Tune the radio", "[A] [D]  Tune      [Space]  On and off      [Esc]  Leave it", Vector3(0.46, 0.3, 0.24), at + Vector3(0, 0.15, 0.02), at + Vector3(0.08, 0.42, 0.62), at + Vector3(0.06, 0.13, 0))
	_station.field_of_view = 46.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_switch(not on))
	_station.began.connect(func() -> void:
		if not on:
			_switch(true))
	_switch(false)


func capture() -> Dictionary:
	return {"dial": dial}


func restore(state: Dictionary) -> void:
	dial = clampf(float(state.get("dial", dial)), -1.0, 1.0)
	_show()


## How clearly a station comes in, from 0 to 1.
func hears(which: int) -> float:
	return clampf(1.0 - absf(dial - PLACES[which]) / 0.12, 0.0, 1.0)


func _switch(now: bool) -> void:
	on = now
	sound("cathedral_roof_tool", Vector3(0, high, 0), -14.0, 1.8)
	for speaker: AudioStreamPlayer3D in [_hiss, _music, _far]:
		if on:
			speaker.play()
		else:
			speaker.stop()
	if not on:
		_voice.stop()
	_glow.mesh = Blocks.box_mesh(Vector3(0.17, 0.05, 0.004), "#ffd98a g1.2" if on else "#b8a980 r0.6")
	set_process(on)
	_show()


func _show() -> void:
	_needle.position.x = 0.1 + dial * 0.075
	var best := maxf(hears(0), maxf(hears(1), hears(2)))
	_hiss.volume_db = linear_to_db(lerpf(0.16, 0.015, best))
	_music.volume_db = linear_to_db(maxf(hears(1), 0.0001)) - 9.0
	_far.volume_db = linear_to_db(maxf(hears(2), 0.0001)) - 9.0


func _process(delta: float) -> void:
	if _station.in_use() and absf(_station.stick().x) > 0.0:
		dial = clampf(dial + _station.stick().x * delta * 0.35, -1.0, 1.0)
		_show()
	_wait -= delta
	if hears(0) > 0.6:
		if _wait <= 0.0 and not _voice.playing:
			_voice.speak(LINES[_line % LINES.size()])
			_line += 1
			_wait = 10.0
	elif _voice.playing:
		_voice.stop()
		_wait = 0.0
	if not CathedralRoof.near(self, 16.0): # He never leaves it on.
		_switch(false)
