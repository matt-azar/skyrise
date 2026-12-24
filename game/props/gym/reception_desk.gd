extends Prop
## The front desk's flap and drawer. Behind it is where Otis would be.

const INSIDE := Vector3(0.62, 0.86, 2.28) # The middle of the drawer's front.

var raised := true
var drawer_open := false
var gone: Array = []

var _flap: Node3D
var _flap_handle: Interactable
var _flap_body: StaticBody3D
var _drawer: Node3D
var _drawer_handle: Interactable
var _things: Array[Interactable] = []
var _shapes: Array[Node3D] = []


func _ready() -> void:
	remember()
	_flap = pivot(Vector3(-2.24, 1.015, 0.98))
	var top := BowlingAssembly.new()
	top.rounded(Vector3(0.62, 0.05, 0.93), 0.02, Vector3(0, 0, -0.465), "#f5f2ea r0.25")
	top.box(Vector3(0.632, 0.03, 0.9), Vector3(0, 0, -0.465), GymReception.CHROME)
	part(top.build(), Vector3.ZERO, _flap)
	_flap_handle = handle("", Vector3(0.64, 0.09, 0.95), Vector3(0, 0, -0.465), func(_player: Player) -> void: _swing(not raised), _flap)
	_flap_body = StaticBody3D.new()
	add_child(_flap_body)
	Blocks.add_shape(_flap_body, "Shape", Vector3(0.5, 0.03, 0.85), Vector3(-2.24, 1.015, 0.5))
	_build_drawer()
	_swing(true, true)
	_pull(false, true)


func capture() -> Variant:
	return [raised, drawer_open, gone]


func restore(state: Variant) -> void:
	gone = (state[2] as Array).map(func(i: Variant) -> int: return int(i))
	_swing(bool(state[0]), true)
	_pull(bool(state[1]), true)


func _swing(up: bool, instant := false) -> void:
	raised = up
	_flap_handle.prompt = "Lower the flap" if up else "Raise the flap"
	_flap_body.collision_layer = 0 if up else 1
	var turn := PI / 2.0 + 0.1 if up else 0.0
	if instant:
		_flap.rotation.x = turn
		return
	sound("bowling_wood", _flap.position, -8.0, 0.9)
	create_tween().tween_property(_flap, "rotation:x", turn, 0.5).set_trans(Tween.TRANS_SINE)


# --- The drawer


func _build_drawer() -> void:
	_drawer = pivot(INSIDE)
	_drawer.rotation.y = PI # Its front faces whoever is behind the desk.
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.57, 0.21, 0.02), 0.006, Vector3.ZERO, GymClub.YELLOW)
	made.rounded(Vector3(0.16, 0.018, 0.022), 0.007, Vector3(0, 0.04, 0.018), GymReception.CHROME)
	made.box(Vector3(0.54, 0.008, 0.36), Vector3(0, -0.085, -0.19), GymClub.WHITE)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.01, 0.1, 0.36), Vector3(side * 0.268, -0.04, -0.19), GymClub.WHITE)
	made.box(Vector3(0.54, 0.1, 0.01), Vector3(0, -0.04, -0.365), GymClub.WHITE)
	# Odds and ends
	for i: int in 7:
		var band: Array[Vector3] = []
		for step: int in 9:
			band.append(Vector3(0.2 + sin(i * 4.0) * 0.02, -0.079 + i * 0.001, -0.09 + cos(i * 5.0) * 0.02) + Vector3(cos(TAU * step / 8.0), 0, sin(TAU * step / 8.0)) * (0.012 + i * 0.001))
		made.tube(band, 0.0011, [GymClub.ORANGE, GymClub.COBALT, GymClub.GREEN][i % 3], 5)
	for i: int in 3:
		made.cylinder(0.0035, 0.14, Vector3(0.12 + i * 0.012, -0.077, -0.26 + i * 0.006), [GymClub.YELLOW, GymClub.ORANGE, GymClub.INK][i], Vector3(90, 8.0 * i, 0), 6)
	made.cylinder(0.032, 0.022, Vector3(-0.2, -0.069, -0.28), GymClub.ORANGE) # A roll of tickets
	made.cylinder(0.011, 0.0225, Vector3(-0.2, -0.0685, -0.28), GymClub.INK)
	part(made.build(), Vector3.ZERO, _drawer)
	_drawer_handle = handle("", Vector3(0.57, 0.21, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: _pull(not drawer_open), _drawer)
	_thing(0, "Take the whistle", Vector3(-0.19, -0.081, -0.1), _whistle_mesh(), _take_whistle)
	_thing(1, "Take the stopwatch", Vector3(-0.05, -0.081, -0.12), _stopwatch_mesh(), _take_stopwatch)
	_thing(2, "Take a mint", Vector3(0.05, -0.081, -0.26), _tin_mesh(), func(_player: Player) -> void:
		sound("crunch", _drawer.position, -14.0, 1.3)
		Captions.say(self, "Peppermint. Older than it looks."))
	_things.append(handle("Tear off a ticket", Vector3(0.08, 0.05, 0.08), Vector3(-0.2, -0.06, -0.28), func(player: Player) -> void:
		sound("greenhouse_snip", _drawer.position, -16.0, 1.3)
		Hands.of(player).take(GymReception.paper(&"gym_ticket", "Ticket", Vector2(0.06, 0.034), "#e4572e r0.9", [["ADMIT ONE", 0.0095, 0.0, 0.003, GymClub.WHITE, "bold"], ["No. 000063", 0.0062, 0.0, -0.01, GymClub.WHITE, "typed"]], "Admit one. To what, it does not say.")), _drawer))


func _thing(i: int, prompt: String, at: Vector3, mesh: Mesh, action: Callable) -> void:
	var node := part(mesh, at, _drawer)
	_shapes.append(node)
	_things.append(handle(prompt, Vector3(0.09, 0.05, 0.09), at + Vector3(0, 0.02, 0), action, _drawer))
	_things[i].set_meta(&"thing", i)


func _pull(out: bool, instant := false) -> void:
	drawer_open = out
	_drawer_handle.prompt = "Shut the drawer" if out else "Open the drawer"
	for i: int in _things.size():
		_things[i].enabled = out and i not in gone
	for i: int in _shapes.size():
		_shapes[i].visible = i not in gone
	var z := INSIDE.z - (0.3 if out else 0.0)
	if instant:
		_drawer.position.z = z
		return
	sound("drawer_open" if out else "drawer_close", INSIDE, -8.0)
	create_tween().tween_property(_drawer, "position:z", z, 0.35).set_trans(Tween.TRANS_SINE)


func _take(i: int) -> void:
	gone.append(i)
	_pull(true, true)


func _take_whistle(player: Player) -> void:
	_take(0)
	var held := Held.new(&"gym_whistle", "Whistle", Vector3(0.05, 0.03, 0.06))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.7, 0)), Vector3(0.12, -0.12, -0.3))
	part(_whistle_mesh(), Vector3.ZERO, held)
	held.verb = "Blow"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "gym_reception_whistle", Vector3(0, 1.6, 0), -6.0, randf_range(0.98, 1.02))
		GymClub.tell(by, &"whistle")
	Hands.of(player).take(held)


func _take_stopwatch(player: Player) -> void:
	_take(1)
	var held := Held.new(&"gym_stopwatch", "Stopwatch", Vector3(0.06, 0.02, 0.07))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.1, -0.11, -0.28))
	part(_stopwatch_mesh(), Vector3.ZERO, held)
	held.verb = "Start"
	held.data["from"] = -1
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "click", Vector3(0, 1.5, 0), -8.0, 1.4)
		if int(held.data["from"]) < 0:
			held.data["from"] = Time.get_ticks_msec()
			held.verb = "Stop"
		else:
			var seconds := (Time.get_ticks_msec() - int(held.data["from"])) / 1000.0
			Captions.say(by, "%d:%04.1f" % [floori(seconds / 60.0), fmod(seconds, 60.0)])
			held.data["from"] = -1
			held.verb = "Start"
		Hands.of(by).describe()
	Hands.of(player).take(held)


func _whistle_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.013, 0.018, Vector3(0, 0.013, 0), GymReception.CHROME, Vector3(0, 0, 90))
	made.rounded(Vector3(0.017, 0.011, 0.034), 0.003, Vector3(0, 0.02, 0.018), GymReception.CHROME)
	made.tube([Vector3(0, 0.013, -0.013), Vector3(0.01, 0.004, -0.03), Vector3(0.03, 0.002, -0.02), Vector3(0.035, 0.002, 0.01), Vector3(0.02, 0.002, 0.03)], 0.002, GymClub.ORANGE)
	return made.build()


func _stopwatch_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.026, 0.011, Vector3(0, 0.0065, 0), GymReception.CHROME)
	made.cylinder(0.023, 0.0006, Vector3(0, 0.0124, 0), GymClub.WHITE)
	for i: int in 12:
		var way := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0))
		made.box(Vector3(0.001, 0.0003, 0.0035), Vector3(0, 0.0129, 0) + way * 0.0195, GymClub.INK, Vector3(0, i * 30.0, 0))
	made.box(Vector3(0.0011, 0.0004, 0.018), Vector3(0, 0.0131, -0.009), GymClub.ORANGE)
	made.cylinder(0.004, 0.009, Vector3(0, 0.0065, -0.031), GymReception.CHROME, Vector3(90, 0, 0))
	return made.build()


func _tin_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.018), Vector2(0.028, 0.018), Vector2(0.028, 0.006), Vector2(0, 0.006)], Vector3.ZERO, GymClub.GREEN)
	for i: int in 9:
		made.cylinder(0.0065, 0.005, Vector3(cos(i * 2.4) * 0.016 * (0.4 + i % 3 * 0.3), 0.009 + i % 2 * 0.004, sin(i * 2.4) * 0.016 * (0.4 + i % 3 * 0.3)), GymClub.WHITE, Vector3.ZERO, 10)
	return made.build()
