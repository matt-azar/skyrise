extends Prop
## A police and fire scanner. Turn the knob and voices come up out of the hiss.

const LOW := 150.0
const HIGH := 174.0
const LINES: Dictionary[float, String] = {
	151.4: "scan_traffic", 154.2: "scan_window", 157.6: "scan_harbor", 160.5: "scan_dog", 164.5: "scan_count", 168.3: "scan_quiet", 171.9: "scan_wave",
}
const WIDTH := 0.28 # Megahertz either side of a station.
const HINT := "[A] [D]  Tune      [Space]  On or off      [Esc]  Leave it"

var frequency := 153.0
var on := true

var _station: PropStation
var _knob: Node3D
var _digits: Label3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _lights: Array[MeshInstance3D] = []
var _heard := -1.0
var _again := 0.0
var _tick := 0.0


func _ready() -> void:
	remember()
	_digits = words("", 0.034, Vector3(-0.045, 0.107, 0.119), Color("ffae3c"), "terminal")
	_knob = pivot(Vector3(0.12, 0.07, 0.118))
	var dial := cylinder(0.026, 0.022, Vector3.ZERO, "#b08a45 r0.3 m1", _knob)
	dial.rotation.x = PI / 2.0
	box(Vector3(0.004, 0.018, 0.004), Vector3(0, 0.014, 0.012), "#14213d r0.5", _knob)
	for i: int in 8:
		_lights.append(box(Vector3(0.012, 0.007, 0.004), Vector3(-0.125 + i * 0.023, 0.062, 0.118), "#401810 r0.4"))
	_hiss = loop("loop_tv_static", Vector3(0, 0.1, 0.1), -24.0, 5.0)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), 0.0)
	_voice.earshot = 3.0
	_station = station("Tune the scanner", HINT, Vector3(0.36, 0.2, 0.24), Vector3(0, 0.09, 0.01), Vector3(0, 0.24, 0.52), Vector3(0, 0.09, 0.1))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.is_action_pressed(&"fire"):
			switch(not on))
	_show()


func switch(now: bool) -> void:
	on = now
	sound("switch", Vector3(0, 0.1, 0.1), -10.0, 1.4)
	if not on:
		_voice.quiet()
	_show()


func tune(to: float) -> void:
	frequency = clampf(to, LOW, HIGH)
	_show()


## The station being received, or -1.
func station_here() -> float:
	for place: float in LINES:
		if absf(place - frequency) < WIDTH:
			return place
	return -1.0


func capture() -> Variant:
	return {"at": frequency, "on": on}


func restore(state: Variant) -> void:
	on = bool(state.on)
	tune(float(state.at))


func _show() -> void:
	_digits.text = "%.1f" % frequency if on else ""
	_knob.rotation.z = -(frequency - LOW) * 1.3


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var is_near := on and eye != null and eye.global_position.distance_to(global_position) < 5.0
	if is_near != _hiss.playing:
		if is_near:
			_hiss.play()
		else:
			_hiss.stop()
	if _station.in_use() and on:
		var stick := _station.stick().x
		if stick != 0.0:
			tune(frequency + stick * 2.6 * delta)
			_tick -= absf(stick) * delta
			if _tick <= 0.0:
				_tick = 0.09
				sound("click", Vector3(0.1, 0.07, 0.1), -26.0, 1.8)
	var here := station_here()
	_again -= delta
	if here != _heard:
		_heard = here
		_again = 0.0
		if here < 0.0:
			_voice.quiet()
	if is_near:
		var clear := here > 0.0 and _voice.is_speaking()
		_hiss.volume_db = lerpf(_hiss.volume_db, (-34.0 if clear else -15.0) if _station.in_use() else -30.0, 1.0 - exp(-8.0 * delta))
		if here > 0.0 and _station.in_use() and not _voice.is_speaking() and _again <= 0.0:
			_voice.speak("tv_news/" + LINES[here])
			_again = 9.0
			fact("tv_scanner")
	var lit := int((frequency - LOW) / (HIGH - LOW) * 7.99) if here > 0.0 else int(Time.get_ticks_msec() / 110.0) % 8
	for i: int in _lights.size():
		_lights[i].mesh.surface_set_material(0, Blocks.material("#ff5a2a g3" if on and i == lit else "#401810 r0.4"))
