extends Prop
## A table radio with two stations: slow music, and a forecast that never changes.

var station_on := 0 # 0 is off.

var _music: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _dial := StandardMaterial3D.new()
var _needle: Node3D
var _knob: Node3D
var _handle: Interactable
var _next := 0.0


func _ready() -> void:
	remember()
	rounded(Vector3(0.42, 0.24, 0.17), 0.035, Vector3(0, 0.13, 0), "wood")
	rounded(Vector3(0.2, 0.17, 0.01), 0.004, Vector3(-0.085, 0.13, 0.084), "#d9cfb8 r0.95")
	for i: int in 10:
		box(Vector3(0.19, 0.005, 0.006), Vector3(-0.085, 0.06 + i * 0.0155, 0.089), "#b08a45 r0.3 m1")
	_dial.albedo_color = Color("#e2d0a0")
	_dial.emission = Color("#ffc070")
	_dial.emission_energy_multiplier = 1.4
	var glass := BoxMesh.new()
	glass.size = Vector3(0.14, 0.07, 0.008)
	glass.material = _dial
	part(glass, Vector3(0.105, 0.175, 0.083))
	for i: int in 6:
		words(str(55 + i * 21), 0.012, Vector3(0.05 + i * 0.022, 0.193, 0.088), Color("#14213d"), "sign")
	_needle = pivot(Vector3(0.05, 0.168, 0.0885))
	box(Vector3(0.002, 0.045, 0.002), Vector3.ZERO, "#c9652a r0.4", _needle)
	_knob = pivot(Vector3(0.105, 0.085, 0.09))
	for piece: Array in [[0.028, 0.02, "#e2d8c2 r0.3"], [0.018, 0.026, "#b08a45 r0.3 m1"]]:
		cylinder(piece[0], piece[1], Vector3.ZERO, piece[2], _knob).rotation.x = PI / 2.0
	box(Vector3(0.003, 0.016, 0.002), Vector3(0, 0.009, 0.0135), "#14213d r0.3", _knob)
	for side: float in [-1.0, 1.0]:
		cylinder(0.012, 0.012, Vector3(side * 0.16, 0.006, 0), "#121316 r0.6")
	TvWeld.all(self)
	_music = loop("loop_tv_star_radio", Vector3(0, 0.13, 0.1), -16.0, 13.0)
	_hiss = loop("loop_tv_foley_rain", Vector3(0, 0.13, 0.1), -34.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 0.13, 0.1), -6.0)
	_handle = handle("", Vector3(0.44, 0.26, 0.2), Vector3(0, 0.13, 0.01), func(_player: Player) -> void:
		sound("tv_star_key", Vector3(0, 0.1, 0.1), -8.0, 1.2)
		_tune((station_on + 1) % 3))
	_tune(0)


func capture() -> Variant:
	return station_on


func restore(state: Variant) -> void:
	_tune(int(state))


func _tune(to: int) -> void:
	station_on = to
	_handle.prompt = ["Turn on the radio", "Turn the dial", "Turn off the radio"][to]
	_dial.emission_enabled = to > 0
	_music.stop()
	_hiss.stop()
	_voice.quiet()
	_next = 1.2
	if to == 1:
		_music.play()
	elif to == 2:
		_hiss.play()
	if is_inside_tree():
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_needle, "position:x", [0.05, 0.088, 0.142][to], 0.5)
		tween.tween_property(_knob, "rotation:z", [0.0, -1.2, -2.5][to], 0.4)


func _process(delta: float) -> void:
	if station_on != 2 or _voice.is_speaking():
		return
	_next -= delta
	if _next <= 0.0:
		_next = 14.0
		_voice.speak("tv_dressing/forecast")
