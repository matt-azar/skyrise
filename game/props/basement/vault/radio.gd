class_name VaultRadio
extends Prop
## O. Zabel's receiver. Five places on the dial have something on them. At 1480
## there is nothing, until you press the key and talk.

const LOW := 540
const HIGH := 1600
const WIDTH := 22.0 # How far off a station can still be heard.
const STATIONS: Dictionary[int, Array] = {
	550: ["loop_vault_band", ["band_1"], 30.0],
	640: ["", ["cd_1", "cd_2", "cd_3", "cd_4"], 3.0],
	890: ["loop_vault_pips", ["numbers_1", "numbers_2", "numbers_3"], 7.0],
	1240: ["", ["cd_5", "cd_6"], 4.0],
	1480: ["loop_vault_carrier", [], 0.0],
}

var frequency := 760.0
var is_on := false
var answers := 0

var _station: PropStation
var _static: AudioStreamPlayer3D
var _under: AudioStreamPlayer3D
var _voice: Voice
var _needle: Node3D
var _knob: Node3D
var _key: Node3D
var _light: OmniLight3D
var _face: MeshInstance3D
var _now := 0
var _next := 0
var _wait := 0.0
var _asked := 0.0
var _held := 0.0


func _ready() -> void:
	remember()
	rounded(Vector3(0.9, 0.46, 0.36), 0.015, Vector3(0, 0.24, 0), "#5b665b r0.45 m0.2")
	box(Vector3(0.84, 0.4, 0.01), Vector3(0, 0.24, 0.181), "#3c443c r0.5 m0.2")
	for i: int in 9:
		box(Vector3(0.2, 0.008, 0.004), Vector3(-0.28, 0.12 + i * 0.022, 0.188), "#0e100e r0.9")
	for i: int in 5:
		cylinder(0.018, 0.02, Vector3(0.12 + i * 0.06, 0.09, 0.195), "#16171a r0.4").rotation.x = PI / 2.0
	for i: int in 3:
		cylinder(0.008, 0.012, Vector3(-0.36 + i * 0.05, 0.39, 0.19), ["#7dff8a r0.3 g0.6", "#e2b834 r0.3", "#c23a2c r0.3"][i]).rotation.x = PI / 2.0
	BarMesh.merge(self)
	Blocks.add_shape(self, "Solid", Vector3(0.9, 0.46, 0.36), Vector3(0, 0.24, 0))
	_face = box(Vector3(0.48, 0.11, 0.004), Vector3(0.13, 0.32, 0.187), "#ffcf78 r0.3 g1.1")
	for i: int in 11:
		var x := -0.21 + i * 0.042
		box(Vector3(0.0015, 0.016 if i % 2 else 0.026, 0.001), Vector3(0.13 + x, 0.345, 0.19), "#2a1a0c r0.5")
	for value: int in STATIONS:
		words(str(value), 0.018, Vector3(_place(value), 0.296, 0.191), Color("2a1a0c"), "sign")
	_needle = pivot(Vector3(0, 0.32, 0.192))
	box(Vector3(0.0025, 0.095, 0.002), Vector3.ZERO, "#c23a2c r0.4 g0.6", _needle)
	_knob = pivot(Vector3(0.13, 0.19, 0.2))
	cylinder(0.04, 0.035, Vector3.ZERO, "#16171a r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.005, 0.03, 0.003), Vector3(0, 0.02, 0.018), "#f0ead2 r0.4", _knob)
	# The microphone and its key.
	var stand := pivot(Vector3(0.62, 0, 0.12))
	cylinder(0.06, 0.02, Vector3(0, 0.01, 0), "#16171a r0.4", stand)
	cylinder(0.008, 0.2, Vector3(0, 0.11, 0), "chrome", stand)
	rounded(Vector3(0.06, 0.09, 0.05), 0.02, Vector3(0, 0.25, 0), "chrome", stand)
	BarMesh.merge(stand)
	_key = box(Vector3(0.05, 0.014, 0.06), Vector3(0.62, 0.028, 0.07), "#c23a2c r0.4")
	_station = station("Tune the radio", "[A] [D]  Tune      [Space]  Press and talk      [Esc]  Step back", Vector3(0.92, 0.5, 0.4), Vector3(0, 0.25, 0.02), Vector3(0.16, 0.5, 0.92), Vector3(0.12, 0.25, 0.1))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			talk())
	_station.began.connect(func() -> void: switch(true))
	_static = loop("loop_vault_static", Vector3(-0.28, 0.24, 0.2), -10.0, 14.0)
	_under = loop("loop_vault_band", Vector3(-0.28, 0.24, 0.2), -40.0, 16.0)
	_voice = Voice.add_to(self, Vector3(-0.28, 0.24, 0.2), 2.0)
	_light = lamp(Vector3(0.13, 0.34, 0.42), Color("ffcf78"), 0.5, 1.8)
	handle("Switch it off", Vector3(0.24, 0.12, 0.1), Vector3(-0.3, 0.42, 0.17), func(_player: Player) -> void:
		switch(not is_on)
		sound("switch", Vector3(-0.3, 0.4, 0.2), -10.0)).name = "Switch"
	Basement.of(self).power_changed.connect(func(on: bool) -> void:
		if not on:
			switch(false))
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return {"frequency": frequency, "on": is_on, "answers": answers}


func restore(state: Variant) -> void:
	var data := state as Dictionary
	frequency = float(data.get("frequency", 760.0))
	answers = int(data.get("answers", 0))
	switch(bool(data.get("on", false)))


func switch(now: bool) -> void:
	is_on = now and Basement.of(self).power()
	if now and not is_on:
		Captions.say(self, "Dead. It wants the building's current.")
	if is_on:
		_static.play()
	else:
		_static.stop()
		_under.stop()
		_voice.quiet()
	_now = 0
	_show()


## The station that can be heard, or 0.
func heard() -> int:
	for value: int in STATIONS:
		if absf(frequency - value) < WIDTH:
			return value
	return 0


func talk() -> void:
	if not is_on:
		return
	sound("clink", _key.position, -14.0, 0.6)
	var tween := create_tween()
	tween.tween_property(_key, "position:y", 0.022, 0.06)
	tween.tween_property(_key, "position:y", 0.028, 0.2)
	if heard() == 1480:
		if _asked <= 0.0 and not _voice.is_speaking():
			_asked = 2.2
			Captions.say(self, "\"Hello? This is the shelter.\"", 2.0)
	else:
		Captions.say(self, "You talk over it. It does not mind.", 1.8)


func _process(delta: float) -> void:
	if not is_on or not VaultKit.near(self, 22.0):
		return
	var way := _station.stick().x
	if way != 0.0:
		_held += delta
		frequency = clampf(frequency + way * delta * lerpf(30.0, 190.0, clampf(_held - 0.3, 0.0, 1.0)), LOW, HIGH)
		_show()
	else:
		_held = 0.0
	var found := heard()
	var near := 1.0 - absf(frequency - found) / WIDTH if found > 0 else 0.0
	_static.volume_db = linear_to_db(lerpf(0.5, 0.05, near))
	_under.volume_db = linear_to_db(maxf(near * 0.8, 0.001))
	if found != _now:
		_now = found
		_wait = 1.0
		_next = 0
		_voice.quiet()
		_under.stop()
		if found > 0 and not String(STATIONS[found][0]).is_empty():
			_under.stream = Sounds.stream(String(STATIONS[found][0]))
			_under.play()
	if _asked > 0.0:
		_asked -= delta
		if _asked <= 0.0 and found == 1480:
			_voice.speak("basement_vault/answer_%d" % (answers % 7 + 1))
			answers += 1
			fact("vault_radio_answered")
		return
	if found > 0 and near > 0.35 and not _voice.is_speaking():
		_wait -= delta
		var lines: Array = STATIONS[found][1]
		if _wait <= 0.0 and not lines.is_empty():
			_voice.speak("basement_vault/" + String(lines[_next % lines.size()]))
			_next += 1
			_wait = float(STATIONS[found][2])


func _place(value: float) -> float:
	return 0.13 + lerpf(-0.21, 0.21, (value - LOW) / (HIGH - LOW))


func _show() -> void:
	_needle.position.x = _place(frequency)
	_knob.rotation.z = -frequency / 60.0
	_light.visible = is_on
	_face.material_override = null if is_on else Blocks.material("#8a7a56 r0.4")
	(get_node(^"Switch") as Interactable).prompt = "Switch it off" if is_on else "Switch it on"
