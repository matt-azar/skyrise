extends Prop
## The brass plate by the elevator that runs the house: three scenes, a dimmer
## for the chandelier and a lever for the window shades.

const SCENES: Array[Dictionary] = [
	{"name": "Evening", "light": 0.55, "shades": 0.0},
	{"name": "Party", "light": 1.0, "shades": 0.0},
	{"name": "Nobody home", "light": 0.0, "shades": 1.0},
]
const LEVELS := 5 # The dimmer's clicks, counting off.

var scene := 0
var light := 0.55
var shades_down := false

var _buttons: Array[Node3D] = []
var _jewels: Array[StandardMaterial3D] = []
var _knob: Node3D
var _lever: Node3D
var _lever_handle: Interactable
var _knob_handle: Interactable
var _counter: Label3D
var _pending: Tween


func _ready() -> void:
	remember()
	words("THE HOUSE", 0.034, Vector3(0, 0.575, 0.031), Color("1c1408"), "deco")
	for i: int in 3:
		var y := 0.5 - i * 0.075
		var jewel := StandardMaterial3D.new()
		jewel.albedo_color = Color("6a3a14")
		jewel.emission = Color("ff9a3c")
		jewel.emission_energy_multiplier = 3.0
		jewel.roughness = 0.2
		_jewels.append(jewel)
		ball(0.009, Vector3(-0.165, y, 0.032), "pent_brass").material_override = jewel
		var button := pivot(Vector3(-0.115, y, 0.034))
		cylinder(0.02, 0.022, Vector3.ZERO, "#e8dcc0 r0.3", button).rotation.x = PI / 2.0
		cylinder(0.025, 0.008, Vector3(-0.115, y, 0.03), "#14100e r0.5").rotation.x = PI / 2.0
		_buttons.append(button)
		var label := words(SCENES[i].name, 0.03, Vector3(-0.07, y, 0.03), Color("1c1408"), "serif")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		handle(SCENES[i].name, Vector3(0.36, 0.07, 0.05), Vector3(-0.01, y, 0.045), func(_player: Player) -> void: _choose(i))
	# The dimmer.
	_knob = pivot(Vector3(-0.1, 0.23, 0.03))
	cylinder(0.05, 0.006, Vector3(0, 0, 0.001), "#14100e r0.5", _knob).rotation.x = PI / 2.0
	cylinder(0.036, 0.03, Vector3(0, 0, 0.016), "#14100e r0.25", _knob).rotation.x = PI / 2.0
	box(Vector3(0.005, 0.03, 0.004), Vector3(0, 0.018, 0.032), "pent_brass", _knob)
	for i: int in LEVELS:
		var angle := _angle(float(i) / (LEVELS - 1)) + PI / 2.0
		ball(0.004, Vector3(-0.1 + cos(angle) * 0.064, 0.23 + sin(angle) * 0.064, 0.029), "#14100e r0.5")
	words("CHANDELIER", 0.018, Vector3(-0.1, 0.145, 0.03), Color("1c1408"), "deco")
	_knob_handle = handle("", Vector3(0.14, 0.15, 0.06), Vector3(-0.1, 0.23, 0.05), _turn)
	# The shades.
	box(Vector3(0.02, 0.1, 0.004), Vector3(0.1, 0.23, 0.029), "#14100e r0.6")
	_lever = pivot(Vector3(0.1, 0.23, 0.024))
	cylinder(0.006, 0.06, Vector3(0, 0, 0.03), "pent_brass", _lever).rotation.x = PI / 2.0
	ball(0.014, Vector3(0, 0, 0.062), "#14100e r0.2", _lever)
	words("SHADES", 0.018, Vector3(0.1, 0.145, 0.03), Color("1c1408"), "deco")
	_lever_handle = handle("", Vector3(0.14, 0.15, 0.07), Vector3(0.1, 0.23, 0.055), func(_player: Player) -> void:
		shades_down = not shades_down
		sound("penthouse_switch", Vector3(0.1, 0.2, 0), -8.0)
		_apply())
	# How many the house thinks it holds.
	box(Vector3(0.05, 0.04, 0.004), Vector3(0.1, 0.085, 0.029), "#14100e r0.3")
	_counter = words("2", 0.034, Vector3(0.1, 0.085, 0.032), Color("efe6d0"), "typed")
	words("AT HOME", 0.02, Vector3(-0.03, 0.085, 0.03), Color("1c1408"), "deco")
	# The chandelier and the shades may not be ready yet.
	FloorManager.when_complete(_apply.bind(true))


func capture() -> Variant:
	return {"scene": scene, "light": light, "shades": shades_down}


func restore(state: Variant) -> void:
	scene = int(state.scene)
	light = float(state.light)
	shades_down = bool(state.shades)
	_apply(true)


func _angle(amount: float) -> float:
	return lerpf(2.2, -2.2, amount)


func _choose(i: int) -> void:
	scene = i
	light = SCENES[i].light
	shades_down = SCENES[i].shades > 0.0
	sound("penthouse_switch", Vector3(-0.1, 0.4, 0), -6.0)
	var push := create_tween()
	push.tween_property(_buttons[i], ^"position:z", 0.026, 0.06)
	push.tween_property(_buttons[i], ^"position:z", 0.034, 0.15)
	_apply()
	if _pending != null:
		_pending.kill()
	if SCENES[i].name == "Nobody home":
		# The house counts again, and is not so sure.
		_count("0")
		_pending = create_tween()
		_pending.tween_interval(11.0)
		_pending.tween_callback(func() -> void:
			sound("click", Vector3(0.1, 0.08, 0), -14.0, 0.8)
			_count("1"))
		_pending.tween_interval(14.0)
		_pending.tween_callback(func() -> void:
			if shades_down:
				get_tree().call_group(&"salon_shades", &"move_one", 0, 0.72))
	elif SCENES[i].name == "Party":
		_pending = create_tween()
		_pending.tween_interval(5.0)
		_pending.tween_callback(func() -> void: get_tree().call_group(&"salon_trolley", &"clink"))


func _count(text: String) -> void:
	_counter.text = text


func _turn(_player: Player) -> void:
	var click := roundi(light * (LEVELS - 1))
	light = float((click + 1) % LEVELS) / (LEVELS - 1)
	scene = -1
	sound("click", Vector3(-0.1, 0.2, 0), -10.0, 0.8)
	_apply()


func _apply(instant := false) -> void:
	if not is_inside_tree():
		return
	for i: int in 3:
		_jewels[i].emission_enabled = i == scene
	_knob_handle.prompt = "Dim the chandelier" if light >= 0.99 else "Turn up the chandelier"
	_lever_handle.prompt = "Raise the shades" if shades_down else "Lower the shades"
	if instant:
		_knob.rotation.z = _angle(light)
		_lever.rotation.x = 0.5 if shades_down else -0.5
		_count("1" if scene == 2 else "2")
	else:
		if scene != 2:
			_count("2")
		var tween := create_tween().set_parallel()
		tween.tween_property(_knob, ^"rotation:z", _angle(light), 0.25)
		tween.tween_property(_lever, ^"rotation:x", 0.5 if shades_down else -0.5, 0.15)
	get_tree().call_group(&"salon_chandelier", &"set_level", light, instant)
	get_tree().call_group(&"salon_shades", &"move_to", 1.0 if shades_down else 0.0, instant)
