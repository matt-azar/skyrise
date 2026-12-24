extends TvDeskPanel
## The sound desk. Eight faders bring up what the station can hear, two meters
## show it, and the cart keys play effects. Line 7 has no label for its other end.
##
## The origin is on the desk top, facing the operator.

## Name, loop to play or "", and how lively its meter is.
const CHANNELS: Array[Array] = [
	["STUDIO A", "loop_tv_air", 0.35], ["STUDIO B", "", 0.12], ["STUDIO C", "", 0.1], ["TAPE", "", 0.3],
	["MUSIC", "loop_tv_bed", 0.8], ["TONE", "loop_tv_tone", 0.75], ["LINE 7", "loop_tv_hum", 0.45], ["MASTER", "", 0.0],
]
const CARTS: Array[Array] = [
	["STING", "tv_theme", 0.0], ["GONG", "tv_gong", -4.0], ["APPLAUSE", "tv_applause", -6.0], ["DOOR", "door_close", 0.0], ["RAIN", "tv_thunder", -4.0],
]
const MASTER := 7
const START: Array[float] = [0.6, 0.0, 0.0, 0.0, 0.42, 0.0, 0.0, 0.7]

var _loops: Array[AudioStreamPlayer3D] = []
var _needles: Array[Node3D] = []
var _swing: Array[float] = [0.0, 0.0]
var _kick := 0.0
var _dimmed := false


func _ready() -> void:
	remember()
	lay_face(Vector3(0, 0.1, 0.03), 16.0)
	open_desk("Work the sound desk", "Drag the faders     [1]-[5]  Effects     [Esc]  Step back", Vector3(1.0, 0.36, 0.52), Vector3(0, 0.16, 0.0),
			Vector3(0, 0.78, 0.66), Vector3(0, 0.12, -0.06))
	desk.name = "SoundDesk"
	desk.field_of_view = 62.0
	for i: int in CHANNELS.size():
		var x := -0.42 + i * 0.075
		add_fader(StringName("ch_%d" % i), Vector2(x, -0.03), 0.2, String(CHANNELS[i][0]).capitalize(),
				"#c9652a r0.4" if i == MASTER else "#d9cfb8 r0.4")
		engrave(CHANNELS[i][0], Vector2(x, -0.155), 0.0115)
		for step: int in 6:
			box(Vector3(0.012, 0.0012, 0.001), Vector3(x + 0.024, -0.13 + step * 0.04, 0.0006), "#d9cfb8 r0.5", face)
		slide(StringName("ch_%d" % i), START[i])
		_loops.append(loop(CHANNELS[i][1], Vector3(0.1, 0.5, -1.4), -80.0, 9.0) if not String(CHANNELS[i][1]).is_empty() else null)
	engrave("CARTS", Vector2(0.33, 0.11), 0.014)
	for i: int in CARTS.size():
		add_key(StringName("cart_%d" % i), Vector2(0.33, 0.077 - i * 0.044), Vector2(0.13, 0.036), CARTS[i][0], String(CARTS[i][0]).capitalize(), 0.014)
		light(StringName("cart_%d" % i), [&"orange", &"amber", &"teal", &"dark", &"dark"][i])
	add_key(&"dim", Vector2(0.445, 0.055), Vector2(0.055, 0.08), "DIM", "Quiet the speakers", 0.015)
	# The meter bridge stands at the back.
	for i: int in 2:
		var dial := pivot(Vector3(-0.13 + i * 0.26, 0.245, -0.2005))
		dial.rotation.x = deg_to_rad(-12)
		box(Vector3(0.2, 0.11, 0.002), Vector3.ZERO, "#f6e2b0 g0.75", dial)
		for step: int in 11:
			var mark := pivot(Vector3(0, -0.055, 0.0014), dial)
			mark.rotation.z = lerpf(0.85, -0.85, step / 10.0)
			box(Vector3(0.0022, 0.011, 0.001), Vector3(0, 0.088, 0), "#b02a18 r0.6" if step > 7 else "#1a1712 r0.6", mark)
		words("VU", 0.018, Vector3(0, -0.022, 0.002), INK, "sign", dial)
		var needle := pivot(Vector3(0, -0.055, 0.004), dial)
		box(Vector3(0.0018, 0.088, 0.001), Vector3(0, 0.046, 0), "#1a1712 r0.6", needle)
		box(Vector3(0.2, 0.014, 0.005), Vector3(0, -0.05, 0.004), "#121316 r0.5", dial)
		_needles.append(needle)
	_mix()


func capture() -> Variant:
	var levels: Array[float] = []
	for i: int in CHANNELS.size():
		levels.append(level(i))
	return {"levels": levels, "dim": _dimmed}


func restore(state: Variant) -> void:
	for i: int in mini((state.levels as Array).size(), CHANNELS.size()):
		slide(StringName("ch_%d" % i), state.levels[i])
	_dimmed = state.dim
	_mix()


func level(channel: int) -> float:
	return keys[StringName("ch_%d" % channel)].value


## Whether a channel can be heard in the room.
func is_heard(channel: int) -> bool:
	return _loops[channel] != null and _loops[channel].playing


func _key_pressed(id: StringName) -> void:
	if id == &"dim":
		_dimmed = not _dimmed
		_mix()
		return
	var cart: Array = CARTS[int(String(id).get_slice("_", 1))]
	_kick = 1.0
	sound(cart[1], Vector3(0.1, 0.5, -1.4), cart[2])


func _shortcut(event: InputEvent) -> bool:
	var which := Captions.picked(event)
	if which >= 0 and which < CARTS.size():
		press(StringName("cart_%d" % which))
		return true
	return false


func _fader_moved(_id: StringName, _value: float) -> void:
	_mix()


func _mix() -> void:
	light(&"dim", &"red" if _dimmed else &"off")
	for i: int in _loops.size():
		if _loops[i] == null:
			continue
		var loud := level(i) * level(MASTER)
		_loops[i].volume_db = linear_to_db(maxf(loud * loud, 0.0001)) - (26.0 if _dimmed else 8.0)
		if loud > 0.02 and not _loops[i].playing:
			_loops[i].play.call_deferred()
		elif loud <= 0.02:
			_loops[i].stop()


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_kick = move_toward(_kick, 0.0, delta * 0.5)
	for side: int in 2:
		var goal := _kick * 0.9
		for i: int in MASTER:
			var lively: float = CHANNELS[i][2]
			var wave := 0.75 if CHANNELS[i][0] == "TONE" else 0.45 + 0.35 * sin(now * (5.1 + i) + side) * sin(now * (2.3 + 0.7 * i)) + 0.2 * sin(now * 11.0 + i * 2 + side)
			goal += level(i) * lively * wave
		goal = clampf(goal * level(MASTER) * 1.35, 0.0, 1.05)
		_swing[side] = lerpf(_swing[side], goal, 1.0 - exp(-delta * (12.0 if goal > _swing[side] else 4.0)))
		_needles[side].rotation.z = lerpf(0.85, -0.85, _swing[side])
