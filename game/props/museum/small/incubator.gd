extends Prop
## A warm case of cocoons. One twitches. Keep its lamp on long enough and a
## moth comes out, spreads its wings and stays.

const HATCH_SECONDS := 100.0
const LOW := 0.95
const KIND := 9 # The emperor moth.
const RAIL := 1.42

var warmed := 0.0
var lamp_on := false

var _bulb: MeshInstance3D
var _light: OmniLight3D
var _lively: Node3D
var _moth: Node3D
var _wings: Array[Node3D] = []
var _next := 2.0
var _switch: Interactable
var _stirred := false


func _ready() -> void:
	remember()
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i: int in 9:
		var cocoon := pivot(Vector3((i - 3.4) * 0.092, RAIL, 0.02 * (i % 2)))
		_make_cocoon(cocoon, i, random)
		if i == 5:
			_lively = cocoon
	_bulb = ball(0.022, Vector3(-0.44, RAIL - 0.03, -0.12), "#6a4a30 r0.3")
	cylinder(0.014, 0.03, Vector3(-0.44, RAIL, -0.12), "museum_brass")
	_light = lamp(Vector3(-0.36, RAIL - 0.06, 0.0), Color("ff9a48"), 0.0, 1.4)
	lamp(Vector3(0.1, RAIL + 0.02, 0.17), Color("fff0d8"), 0.35, 1.1)
	_make_moth()
	_switch = handle("", Vector3(0.95, 0.55, 0.42), Vector3(0, LOW + 0.27, 0), _toggle)
	_show()


func _process(delta: float) -> void:
	if lamp_on and not is_hatched():
		warmed += delta
		if is_hatched():
			_hatch()
	_next -= delta
	if _next <= 0.0:
		if is_hatched():
			_next = randf_range(5.0, 11.0)
			_flutter()
		else:
			_next = randf_range(1.2, 3.0) if lamp_on else randf_range(6.0, 14.0)
			_twitch()


func is_hatched() -> bool:
	return warmed >= HATCH_SECONDS


func capture() -> Dictionary:
	return {"warmed": warmed, "lamp": lamp_on}


func restore(state: Dictionary) -> void:
	warmed = float(state.warmed)
	lamp_on = bool(state.lamp)
	_show()


func _toggle(_player: Player) -> void:
	lamp_on = not lamp_on
	sound("click", Vector3(0, LOW + 0.2, 0.2), -6.0)
	_show()
	if is_hatched():
		Captions.say(self, "It has opened its wings. It seems in no hurry.")
	elif lamp_on:
		Captions.say(self, "The case begins to warm. The sixth one moves.")


func _show() -> void:
	_bulb.material_override = Blocks.paint("#ffb060 r0.3 g3") if lamp_on else null
	_light.light_energy = 0.9 if lamp_on else 0.0
	_switch.prompt = "Turn heat lamp off" if lamp_on else "Turn heat lamp on"
	_moth.visible = is_hatched()
	for wing: Node3D in _wings:
		wing.scale = Vector3.ONE


func _twitch() -> void:
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_lively, "rotation:z", randf_range(-0.3, 0.3) * (1.0 - i * 0.18), 0.07)
	tween.tween_property(_lively, "rotation:z", 0.0, 0.2)
	sound("museum_small_rustle", _lively.position, -20.0, randf_range(0.9, 1.2))


func _hatch() -> void:
	_moth.show()
	for wing: Node3D in _wings: # Soft and crumpled at first.
		wing.scale = Vector3(0.18, 0.3, 1.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(wing, "scale", Vector3.ONE, 14.0)
	sound("museum_small_rustle", _lively.position, -12.0, 0.8)
	Facts.announce(&"device_used", "museum/moth_hatched")
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) < 5.0:
		Captions.say(self, "Something is climbing out of the sixth cocoon.")


func _flutter() -> void:
	var tween := create_tween()
	for i: int in 3:
		for angle: float in [0.85, 0.15]:
			tween.tween_method(_raise, 0.15 if angle > 0.5 else 0.85, angle, 0.16)


func _raise(angle: float) -> void:
	_wings[0].rotation.y = -angle
	_wings[1].rotation.y = angle


func _make_moth() -> void:
	_moth = pivot(Vector3(1.6 * 0.092, RAIL - 0.2, 0.06))
	var body := MuseumInsects.pen(MuseumInsects.body_material())
	MuseumInsects.add_blob(body, Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0.004)), Vector3(0.012, 0.03, 0.012), Color("8a7a6e"))
	MuseumInsects.add_blob(body, Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.002)), Vector3(0.012, 0.032, 0.012), Color("6a5a50"))
	for side: float in [-1.0, 1.0]:
		MuseumInsects.add_line(body, Vector3(0, 0.018, 0.005), Vector3(side * 0.012, 0.038, 0.006), 0.0012, Color("4a3a2c"))
	part(body.commit(), Vector3.ZERO, _moth)
	for side: float in [1.0, -1.0]:
		var wing := pivot(Vector3.ZERO, _moth)
		var tool := MuseumInsects.pen(MuseumInsects.wing_material())
		MuseumInsects.add_wing(tool, KIND, Transform3D.IDENTITY, 0.062, 0.05, 1.0, side)
		part(tool.commit(), Vector3.ZERO, wing)
		_wings.append(wing)
	_raise(0.15)


func _make_cocoon(at: Node3D, number: int, random: RandomNumberGenerator) -> void:
	var tool := MuseumInsects.pen(MuseumInsects.body_material())
	MuseumInsects.add_line(tool, Vector3.ZERO, Vector3(0, -0.035, 0), 0.0012, Color("d8cdb0"))
	var ink: Color = [Color("a8916a"), Color("6f7c46"), Color("5a4430")][number % 3]
	var long := random.randf_range(0.05, 0.075)
	var middle := Vector3(0, -0.035 - long / 2.0, 0)
	if number % 3 == 0 or number == 5: # Silk wrapped round and round.
		MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, middle), Vector3(0.028, long, 0.028), ink, 10, 8)
		for i: int in 30:
			var a := random.randf_range(0, TAU)
			var b := a + random.randf_range(0.8, 2.0)
			var low := random.randf_range(-0.36, 0.36) * long
			var high := clampf(low + random.randf_range(-0.2, 0.2) * long, -0.4 * long, 0.4 * long)
			MuseumInsects.add_line(tool, middle + Vector3(cos(a) * _girth(low, long), low, sin(a) * _girth(low, long)),
					middle + Vector3(cos(b) * _girth(high, long), high, sin(b) * _girth(high, long)), 0.0007, ink.lightened(0.35))
	else: # A smooth chrysalis in rings.
		for ring: int in 9:
			var t := ring / 8.0
			var wide := 0.026 * sin(PI * (0.18 + 0.75 * t))
			MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, -0.035 - t * long, 0)), Vector3(wide, long * 0.2, wide), ink.darkened(0.12 * (ring % 2)), 9, 5)
	part(tool.commit(), Vector3.ZERO, at)


func _girth(height: float, long: float) -> float:
	return 0.0146 * sqrt(maxf(0.0, 1.0 - pow(height / (long * 0.5), 2.0)))
