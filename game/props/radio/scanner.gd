extends Prop
## A desk scanner. One knob picks a channel and the other sets the squelch: too
## low and it hisses, too high and the faint channels are cut off.

const NEWSROOM := 5
const NOISE := 0.3
const FACE := 0.125
const HINT := "[A] [D]  Channel      [W] [S]  Squelch      [Space]  On and off"

var on := false
var channel := 0
var squelch := 0.42

var _station: PropStation
var _voice: Voice
var _static: AudioStreamPlayer3D
var _knob: Node3D
var _gate: Node3D
var _needle: Node3D
var _name: Label3D
var _lamps: Array[MeshInstance3D] = []
var _next: Array[int] = [0, 0, 0, 0, 0, 0]
var _told: Array[String] = []
var _wait := 1.0


func _ready() -> void:
	remember()
	_station = station("Use the scanner", HINT, Vector3(0.56, 0.26, 0.3), Vector3(0, 0.14, 0),
			Vector3(0, 0.23, 0.52), Vector3(0, 0.12, 0.08))
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, Vector3(-0.17, 0.12, 0.13), -3.0)
	_voice.earshot = 4.0
	_static = loop("loop_radio_scanner", Vector3(-0.17, 0.12, 0.13), -60.0, 9.0)
	_static.unit_size = 1.6
	for i: int in 6:
		var x := -0.035 + i * 0.045
		_lamps.append(box(Vector3(0.026, 0.012, 0.004), Vector3(x, 0.198, FACE + 0.002), "#3a2408 r0.3"))
		words(str(i + 1), 0.013, Vector3(x, 0.182, FACE + 0.004), Color("2a2420"), "sign")
	_name = words("", 0.021, Vector3(0.06, 0.152, FACE + 0.004), Color("ffb04a"), "terminal")
	_knob = _dial(Vector3(0.0, 0.096, FACE), 0.027)
	_gate = _dial(Vector3(0.11, 0.096, FACE), 0.021)
	words("CHANNEL", 0.011, Vector3(0.0, 0.052, FACE + 0.003), Color("2a2420"), "sign")
	words("SQUELCH", 0.011, Vector3(0.11, 0.052, FACE + 0.003), Color("2a2420"), "sign")
	words("SIGNAL", 0.009, Vector3(0.218, 0.115, FACE + 0.004), Color("2a2420"), "sign")
	_needle = pivot(Vector3(0.216, 0.124, FACE + 0.005))
	box(Vector3(0.002, 0.04, 0.001), Vector3(0, 0.02, 0), "#a03018 r0.4", _needle)
	_refresh()
	set_process(false)


func capture() -> Variant:
	return {"on": on, "channel": channel, "squelch": squelch}


func restore(state: Variant) -> void:
	channel = clampi(int(state.channel), 0, 5)
	squelch = float(state.squelch)
	_switch(bool(state.on))


## True if the channel comes through the squelch.
func is_heard() -> bool:
	return on and squelch < strength()


func strength() -> float:
	return float(RadioNews.data().channels[channel].strength)


func tune(step: int) -> void:
	channel = posmod(channel + step, 6)
	sound("click", Vector3(0, 0.1, FACE), -8.0, 0.8)
	_voice.quiet()
	_wait = 0.9
	_refresh()


func set_squelch(amount: float) -> void:
	var was := on and squelch < NOISE
	squelch = clampf(amount, 0.0, 1.0)
	if on and was != (squelch < NOISE):
		sound("radio_squelch", _voice.position, -16.0)
	if _voice.is_speaking() and not is_heard():
		_voice.quiet()
	_refresh()


## The voice line the channel would say next.
func next_line() -> String:
	if channel == NEWSROOM:
		return "radio_news/room_" + _look_around()
	var lines: Array = RadioNews.data().channels[channel].lines
	return String(lines[_next[channel] % lines.size()])


func _switch(now: bool) -> void:
	on = now
	_voice.quiet()
	_wait = 1.0
	if on:
		_static.play()
	else:
		_static.stop()
	set_process(on)
	_refresh()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		sound("radio_tape_button", Vector3(0, 0.1, FACE), -10.0, 1.3)
		_switch(not on)
	elif event.is_action_pressed(&"right"):
		tune(1)
	elif event.is_action_pressed(&"left"):
		tune(-1)


func _process(delta: float) -> void:
	var turn := _station.stick().y
	if turn != 0.0:
		set_squelch(squelch - turn * delta * 0.45)
	var talking := _voice.is_speaking()
	var hiss := -21.0 if squelch < NOISE and not talking else -29.0 if squelch < NOISE else -60.0
	_static.volume_db = move_toward(_static.volume_db, hiss, delta * 160.0)
	var goal := (strength() if talking else 0.06) + 0.05 * sin(Time.get_ticks_msec() * 0.02)
	_needle.rotation.z = lerpf(_needle.rotation.z, lerpf(0.8, -0.8, goal * 1.5), 1.0 - exp(-9.0 * delta))
	if talking:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(2.0, 4.0)
	if is_heard():
		sound("radio_squelch", _voice.position, -22.0, 1.2)
		var line := next_line()
		_next[channel] += 1
		_voice.volume_db = lerpf(-12.0, -2.0, clampf(strength() * 1.8, 0.0, 1.0))
		_voice.speak(line)
	else: # Something is there. The needle knows.
		_needle.rotation.z = lerpf(0.8, -0.8, strength() * 1.5)


## What there is to say about this room: anything new first, then the last remark.
func _look_around() -> String:
	var seen: Array[String] = ["alone"]
	if Hands.carried(self) != null:
		seen.append("carry")
	for thing: Node in get_tree().get_nodes_in_group(RadioNews.WATCHED):
		var key: String = thing.call(&"room_says")
		if not key.is_empty() and key not in seen:
			seen.append(key)
	if "blinds" not in seen:
		seen.append("bright")
	for key: String in seen:
		if key not in _told:
			_told.append(key)
			return key
	_told.clear()
	return "end"


func _refresh() -> void:
	_name.text = String(RadioNews.data().channels[channel].name) if on else ""
	_knob.rotation.z = lerpf(2.1, -2.1, channel / 5.0)
	_gate.rotation.z = lerpf(2.4, -2.4, squelch)
	for i: int in 6:
		_lamps[i].mesh.surface_set_material(0, Blocks.material("#ffb04a g2.5" if on and i == channel else "#3a2408 r0.3"))


func _dial(at: Vector3, radius: float) -> Node3D:
	var knob := pivot(at)
	cylinder(radius, 0.02, Vector3(0, 0, 0.01), "plastic_black", knob).rotation.x = PI / 2.0
	cylinder(radius * 0.7, 0.008, Vector3(0, 0, 0.022), "steel", knob).rotation.x = PI / 2.0
	box(Vector3(0.003, radius * 0.6, 0.002), Vector3(0, radius * 0.6, 0.0265), "#e8dcc0 r0.5", knob)
	return knob
