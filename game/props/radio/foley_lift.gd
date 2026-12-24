extends RadioFoley
## An elevator in a box: a scissor gate, a motor that hums, and a dial with
## twelve floors on it and a little room to spare.

const BARS := 8
const BRASS := "#b08a42 r0.3 m0.9"
const GATE := Vector2(0.52, 0.6) # Its size when shut.
const LOW := 0.36 # The gate's lower edge.
const TOP_FLOOR := 12.0
const BEYOND := 13.0

var is_open := false
var is_running := false
var floor_now := 1.0

var _bars: Array[Node3D] = []
var _braces: MultiMesh
var _needle: Node3D
var _lever: Node3D
var _hum: AudioStreamPlayer3D
var _gate: Interactable
var _switch: Interactable
var _goal := 1.0
var _rate := 1.0
var _gate_now := 0.0


func effects() -> PackedStringArray:
	return ["lift:gate", "lift:motor"]


func _ready() -> void:
	for i: int in BARS:
		var bar := pivot(Vector3(0, LOW + GATE.y / 2.0, 0.235))
		rounded(Vector3(0.012, GATE.y, 0.01), 0.004, Vector3.ZERO, BRASS, bar)
		if i == BARS - 1:
			ball(0.017, Vector3(0, 0.0, 0.02), "radio_walnut", bar)
		fuse(bar)
		_bars.append(bar)
	_braces = MultiMesh.new()
	_braces.transform_format = MultiMesh.TRANSFORM_3D
	_braces.mesh = Blocks.box_mesh(Vector3(1, 0.008, 0.004), BRASS)
	_braces.instance_count = (BARS - 1) * 6
	var lattice := MultiMeshInstance3D.new()
	lattice.multimesh = _braces
	lattice.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(lattice)
	for number: int in range(1, int(BEYOND)): # Nothing is written past twelve.
		var angle := lerpf(1.32, -1.32, (number - 1.0) / (BEYOND - 1.0))
		words(str(number), 0.026, Vector3(-sin(angle) * 0.157, 1.1 + cos(angle) * 0.157, 0.2305), Color("2a241d"), "sign_light")
	_needle = pivot(Vector3(0, 1.1, 0.232))
	var hand := part(Shapes.prism(PackedVector2Array([Vector2(-0.008, -0.02), Vector2(0.008, -0.02), Vector2(0.002, 0.135), Vector2(-0.002, 0.135)]), 0.004, Blocks.material("#8e2a14 r0.4")), Vector3.ZERO, _needle)
	hand.position.z = 0.004
	cylinder(0.014, 0.014, Vector3(0, 0, 0.004), BRASS, _needle).rotation.x = PI / 2.0
	_lever = pivot(Vector3(0.41, 0.82, 0.05))
	cylinder(0.009, 0.2, Vector3(0.02, 0.1, 0), BRASS, _lever)
	ball(0.026, Vector3(0.02, 0.21, 0), "#1a1614 r0.3", _lever)
	fuse(_lever)
	_hum = loop("loop_radio_lift_motor", Vector3(0, 0.5, 0), -4.0, 18.0)
	_gate = handle("", Vector3(0.62, 0.7, 0.08), Vector3(0, LOW + 0.3, 0.26), func(_player: Player) -> void: try_out("lift:gate"))
	_switch = handle("", Vector3(0.16, 0.36, 0.2), Vector3(0.45, 0.92, 0.05), func(_player: Player) -> void:
		if is_running:
			_stop()
		else:
			try_out("lift:motor"))
	add_card(Vector3(0, 1.345, 0.12))
	_draw_gate(0.0)
	_point()
	_describe()
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	if effect == "lift:gate":
		is_open = not is_open
		sound("radio_lift_gate", Vector3(0, 0.7, 0.2), 0.0, 1.0 if is_open else 1.06)
		create_tween().tween_method(_draw_gate, _gate_now, 1.0 if is_open else 0.0, 0.8).set_trans(Tween.TRANS_SINE)
		_describe()
		return
	if floor_now > TOP_FLOOR - 3.0 and floor_now < BEYOND:
		floor_now = 8.0
	_goal = 1.0 if floor_now >= BEYOND else BEYOND
	_rate = 0.62 if _goal > floor_now else 2.4
	is_running = true
	_hum.volume_db = -4.0
	_hum.pitch_scale = 0.5
	_hum.play()
	_throw(-0.5)
	_describe()
	set_process(true)


func _process(delta: float) -> void:
	_hum.pitch_scale = move_toward(_hum.pitch_scale, 1.0, delta * 0.8)
	floor_now = move_toward(floor_now, _goal, delta * _rate)
	_point()
	if is_equal_approx(floor_now, _goal):
		_stop()
		if _goal > TOP_FLOOR and not Facts.has("radio_drama.past_twelve"):
			Facts.put("radio_drama.past_twelve")
			Captions.say(self, "It stops by itself, a little past the last number.")


func _stop() -> void:
	is_running = false
	set_process(false)
	_throw(0.5)
	_describe()
	var fade := create_tween().set_parallel()
	fade.tween_property(_hum, "pitch_scale", 0.35, 0.7)
	fade.tween_property(_hum, "volume_db", -36.0, 0.7)
	fade.chain().tween_callback(func() -> void:
		if not is_running:
			_hum.stop())


func _throw(angle: float) -> void:
	sound("radio_bolt", _lever.position, -10.0, 0.8)
	create_tween().tween_property(_lever, "rotation:x", -angle, 0.14)


func _point() -> void:
	# The numbers run from the left, over the top, to the right.
	_needle.rotation.z = lerpf(1.32, -1.32, (floor_now - 1.0) / (BEYOND - 1.0))


## Folds the gate to the left as it opens.
func _draw_gate(open: float) -> void:
	_gate_now = open
	var wide := lerpf(GATE.x, 0.11, open)
	var gap := wide / (BARS - 1)
	for i: int in BARS:
		_bars[i].position.x = -GATE.x / 2.0 + gap * i
	var rise := 0.17
	for i: int in _braces.instance_count:
		var column := i / 6
		var row := (i % 6) / 2
		var way := 1.0 if i % 2 == 0 else -1.0
		var at := Vector3(-GATE.x / 2.0 + gap * (column + 0.5), LOW + 0.11 + row * 0.19, 0.229 if way > 0.0 else 0.241)
		var tilt := atan2(rise * 0.5, gap)
		var brace := Basis(Vector3.BACK, tilt * way) * Basis.from_scale(Vector3(Vector2(gap, rise * 0.5).length(), 1, 1))
		_braces.set_instance_transform(i, Transform3D(brace, at))


func _describe() -> void:
	_gate.prompt = "Close the elevator gate" if is_open else "Open the elevator gate"
	_switch.prompt = "Stop the motor" if is_running else "Start the elevator motor"
