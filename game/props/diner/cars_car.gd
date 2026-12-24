class_name DinerCar
extends GarageCar
## A car on the drive-in's lot. Everybody left theirs with the key in and the radio
## warm. Any of them can be sat in, in front and in the back, and the convertible in
## space 3 drives around the lot at a crawl.
##
## The driver's side is the west side, since every car faces the screen. A tray or a
## speaker hangs at `window()`. The models come from tools/diner/cars.py.

const CARS := &"diner_cars"
const PICTURES := "res://art/textures/diner_cars/"
const COLUMNS := 5
const ACROSS := 3.2 # Metres between two spaces, and between the rows.
const BACK := 9.1
const RISE := 0.10 # The hump under the front wheels.
const CHROME := "#cfd2d6 r0.16 m1"
## What the dial finds this evening. The news and the satellite are told by `_listen`.
const EVENING: Array[Array] = [
	["loop_diner_cars_slow", "KCMT 1240. Slow songs."],
	["loop_diner_cars_fast", "KROL 970. Requests until midnight."],
	["loop_diner_cars_static", ""],
	["loop_diner_yard_beep", "20.005 megacycles."],
	["loop_diner_cars_static", "The weather, too faint to follow."],
]
const NEWS := 2
const BULLETINS := 6

## The number painted on the ground, 1 to 5 in front and 6 to 10 behind.
@export var space := 0
## Whose car it is, which decides what lies in it. See DinerCarThings.
@export var owner_of := ""

var top: DinerCarTop

var _window: Marker3D
var _wipers: Array[Node3D] = []
var _glove_lid: Node3D
var _steam: MeshInstance3D
var _homing: Timer
var _waited := 0.0
var _asked := false # The player turned the key from outside to send it home.
var _switching := false
var _voice: Voice
var _bulletin := 0
var _call_home: Interactable
var _knob: Interactable


func _ready() -> void:
	plate_paint = "#1f4a45 r0.5"
	plate_ink = Color("f0e6cc")
	cluster = PICTURES + "cluster.webp"
	radio_face = PICTURES + "radio.webp"
	stations = EVENING
	spec = specs()[model]
	_climb_hump()
	super()
	add_to_group(CARS)
	motion.top_speed = 4.4
	_build_wipers()
	if spec.get("open", false):
		_build_top()
	_build_glove_lid()
	if model.ends_with("57"):
		_sign_dash()
	DinerCarThings.furnish(self, owner_of)
	if drives:
		_call_home = handle("Leave it where it is", Vector3(0.12, 0.3, 0.7), Vector3(-float(spec.half) - 0.03, 0.8, 1.35), _send_home)
		_call_home.enabled = false
		_call_home.collision_layer = 0
		_call_home.prompt = "Send it back to its space"
		_homing = Timer.new()
		_homing.name = "Homing"
		_homing.wait_time = 0.5
		_homing.timeout.connect(_look_for_home)
		add_child(_homing)
	var restless_timer := Timer.new()
	restless_timer.name = "Alive"
	restless_timer.wait_time = 24.0 + 5.0 * (space % 5)
	restless_timer.autostart = true
	restless_timer.timeout.connect(_stir)
	add_child(restless_timer)


## The front wheels stand on the hump, so that everybody looks up at the screen.
func _climb_hump() -> void:
	var back: float = spec.wheels[0][1]
	var lean := asin(RISE / (float(spec.wheels[1][1]) - back))
	rotate_object_local(Vector3.RIGHT, -lean)
	position.y += -back * sin(lean)


## Where a tray or a speaker hangs: the middle of the driver's window sill. Its +X
## points out of the car and its +Z at the hood. It moves with the car.
func window() -> Marker3D:
	if _window == null:
		if spec.is_empty():
			spec = specs()[model]
		_window = Marker3D.new()
		_window.name = "Window"
		_window.position = _at(spec.window)
		(_shell if _shell != null else self as Node3D).add_child(_window)
	return _window


# Seats -------------------------------------------------------------------------------------


func _build_cabin() -> void:
	super()
	if not spec.has("rear"):
		return
	var eye := _at(spec.rear)
	for side: float in [1.0, -1.0]:
		var seat := Seat.new()
		seat.name = "Seat%d" % (_seats.size() + 1)
		seat.position = Vector3(eye.x * side, eye.y, eye.z) - Seat.EYE
		seat.size = Vector3(0.1, 0.1, 0.1)
		seat.collision_layer = 0
		_shell.add_child(seat)
		var door := handle("Get in the back", Vector3(0.12, 0.95, 0.62), Vector3(side * (float(spec.half) + 0.03), 0.85, eye.z + 0.02), _get_in.bind(_seats.size()))
		door.name = "RearDoor%d" % (_seats.size() - 1)
		_doors.append(door)
		_seats.append(seat)


func _build_reach() -> void:
	super()
	for i: int in 2: # The doors end behind the windows' front half, where a speaker and a tray hang.
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.12, 0.95, 0.85)
		(_doors[i].find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape = shape
		_doors[i].position.z = _at(spec.eye).z - 0.07
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var other := _reach("Slide over", Vector3(0.42, 0.12, 0.4), Vector3(side * float(spec.eye[0]), float(spec.cushion), float(spec.seat) + 0.04), _slide.bind(i))
		other.name = "SlideOver%d" % (i + 1)


func _slide(player: Player, seat: int) -> void:
	if driven() or _seats[seat].sitter != null:
		return
	_seats[seat].use(player)
	sound("garage_click", _seats[seat].position, -18.0, 0.6)


## Everybody gets a seat first. Driving starts with the key.
func _get_in(player: Player, seat: int) -> void:
	if occupied():
		return
	sound("garage_door", Vector3(0, 0.8, 0), -4.0)
	_dome = 6.0
	_seats[seat].use(player)
	_enter(player)
	player.hint_changed.emit("Turn the key to drive. Walk to get out." if seat == 0 and drives else "Walk to get out")


func _enter(player: Player) -> void:
	super(player)
	if _call_home != null:
		_call_home.enabled = false
		_call_home.collision_layer = 0
	_listen()


func _left() -> void:
	super()
	_shut_glove()
	if _switching:
		return
	if _voice != null and _voice.is_speaking():
		_voice.quiet()
	_show_lamps()
	if drives and not is_well_parked():
		_waited = 0.0
		_asked = false
		_homing.start()
		_call_home.enabled = true
		_call_home.collision_layer = Interactable.LAYER


func _slam() -> void:
	if not occupied():
		super()


func _turn_key(player: Player) -> void:
	if not drives:
		sound("garage_crank", Vector3(0, 0.6, spec.engine), 0.0)
		Captions.say(self, "The engine starts and stops again.")
		return
	if driven():
		if engine_on and absf(motion.speed) < 0.6:
			_settle_back(player)
		elif not engine_on:
			start_engine()
		return
	if _seats[0].sitter != player:
		Captions.say(self, "Sit at the wheel to drive.")
		return
	if top != null and top.is_moving():
		return
	super(player)
	if driven():
		start_engine()


## The engine is off, and whoever drove stays in the seat to watch the movie.
func _settle_back(player: Player) -> void:
	_switching = true
	driver.leave()
	_switching = false
	_seats[0].use(player)
	_enter(player)
	player.hint_changed.emit("Turn the key to drive. Walk to get out.")


# Things that work ---------------------------------------------------------------------------


func honk(player: Player = null) -> void:
	super(player)
	_tell(&"horn", {"space": space})


func toggle_lights(player: Player = null) -> void:
	super(player)
	_tell(&"lights", {"space": space, "on": lights_on})


func _tell(what: StringName, about: Dictionary) -> void:
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(what, about)


## The lamps glow on any car, but only the one somebody sits in throws light.
func _show_lamps() -> void:
	var wanted := lights_on
	if not occupied() and _beam == null:
		lights_on = false # Glowing is enough. No need for a beam nobody follows.
	super()
	lights_on = wanted
	if wanted and not occupied():
		for node: MeshInstance3D in _painted:
			if node.material_override == _paint_material:
				node.set_instance_shader_parameter(&"lamps", Color(0.55, 0.8, 0.0, clampf(_dome, 0.0, 1.0)))
	if _beam != null:
		_beam.visible = wanted and occupied()
		_beam.shadow_enabled = false
		_beam.light_energy = 5.0
		_beam.spot_range = 20.0


func _show_dials(mph: float, rpm: float) -> void:
	super(mph, rpm)
	if _needles.size() > 1: # The big dial on the right is a clock. It stopped with all the others.
		_needles[1].rotation.z = deg_to_rad(-26.0 * 6.0)


func radio_player() -> GarageRadio:
	var fresh := _radio == null
	super()
	if fresh:
		_radio.changed.connect(_listen)
	return _radio


## Reads the news to whoever sits in the car, a piece at a time, over the static.
func _listen() -> void:
	var wanted := _radio != null and _radio.on and _radio.station == NEWS and occupied()
	if not wanted:
		if _voice != null and _voice.is_speaking():
			_voice.quiet()
		return
	if _voice == null:
		_voice = Voice.add_to(_shell, _at(spec.radio), -2.0)
		_voice.said.connect(func(_id: String) -> void:
			_bulletin = (_bulletin + 1) % BULLETINS
			_listen())
	if not _voice.is_speaking():
		_voice.speak("diner_cars/news_%d" % (_bulletin + 1))


## The model's name in bright script, between the radio and the glove box.
func _sign_dash() -> void:
	var at := _at(spec.radio).lerp(_at(spec.glove), 0.40)
	var name_plate := words("Celeste", 0.036, at + Vector3(0, 0, -0.004), Color("e4e8ea"), "script", _shell)
	name_plate.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -float(spec.lean))
	name_plate.shaded = true
	name_plate.visibility_range_end = 5.0


func _build_glove_lid() -> void:
	var lean := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -float(spec.lean))
	var hole := pivot(_at(spec.glove), _shell)
	hole.basis = lean
	var dark := box(Vector3(0.355, 0.112, 0.002), Vector3(0, 0, 0.001), "#0b0b0c r0.9", hole)
	dark.visibility_range_end = 5.0
	DinerCarThings.fill_glove(self, hole, owner_of)
	_glove_lid = pivot(Vector3(0, -0.058, 0.006), hole)
	var lid := box(Vector3(0.362, 0.118, 0.007), Vector3(0, 0.059, 0), "#%s r0.3 m0.1" % paint, _glove_lid)
	lid.visibility_range_end = 9.0
	cylinder(0.012, 0.012, Vector3(0, 0.103, 0.008), CHROME, _glove_lid).rotation.x = PI / 2.0


func _open_glove(player: Player) -> void:
	var open := _glove_lid.rotation.x > 0.5
	var swing := create_tween()
	swing.tween_property(_glove_lid, ^"rotation:x", 0.0 if open else 1.65, 0.3).set_ease(Tween.EASE_OUT)
	if open:
		sound("garage_glove", _at(spec.glove), -6.0, 1.1)
	else:
		super(player)


func _shut_glove() -> void:
	if _glove_lid != null:
		_glove_lid.rotation.x = 0.0


# The folding top ----------------------------------------------------------------------------


func _build_top() -> void:
	top = DinerCarTop.new()
	top.name = "Top"
	_shell.add_child(top)
	top.setup(second)
	var at := _at(spec.light) + Vector3(0.0, -0.072, -0.004)
	var stem := cylinder(0.007, 0.024, at + Vector3(0, 0, -0.010), CHROME, _shell)
	stem.rotation.x = PI / 2.0
	var cap := cylinder(0.013, 0.008, at + Vector3(0, 0, -0.024), "#f0e6d0 r0.3", _shell)
	cap.rotation.x = PI / 2.0
	_knob = _reach("Raise the top", Vector3(0.06, 0.05, 0.06), at + Vector3(0, 0, -0.012), _move_top)


func _move_top(_player: Player) -> void:
	if top.is_moving():
		return
	if absf(motion.speed) > 0.3:
		Captions.say(self, "Stop the car first.")
		return
	top.move(not top.raised)
	sound("diner_cars_top", Vector3(0, 1.0, -1.1), -2.0)
	_knob.prompt = "Lower the top" if top.raised else "Raise the top"


# Going home ---------------------------------------------------------------------------------


## The lot helps a driver in. Rolling slowly into a free space, the car straightens and
## finds the middle of it, a little with every meter. Driving out is left alone.
func _physics_process(delta: float) -> void:
	super(delta)
	if not drives or not driven() or not engine_on:
		return
	# A corner caught on a post gives way too, as long as the driver keeps a foot on the gas.
	var going := motion.speed if absf(motion.speed) > 0.6 else motion.throttle * 0.6
	if absf(going) > 0.05:
		_ease_into_space(absf(going) * delta, signf(going))


func _ease_into_space(rolled: float, way: float) -> void:
	var middle := _nearest_space()
	var away := middle - global_position
	var facing := Vector3(global_basis.z.x, 0, global_basis.z.z).normalized()
	if absf(away.x) > 1.4 or absf(away.z) > 3.6 or absf(facing.z) < 0.7 or away.z * facing.z * way <= 0.0:
		return
	for other: Node in get_tree().get_nodes_in_group(&"diner_cars"):
		if other != self and (other as Node3D).global_position.distance_to(middle) < 2.0:
			return
	var straight := Vector3.BACK * signf(facing.z)
	var turn := clampf(facing.signed_angle_to(straight, Vector3.UP), -0.6 * rolled, 0.6 * rolled)
	var aside := Vector3(clampf(away.x, -0.5 * rolled, 0.5 * rolled), 0, 0)
	var to := Transform3D(Basis(Vector3.UP, turn) * global_basis, global_position)
	if not test_move(to.translated(Vector3.UP * 0.03), aside):
		to.origin += aside
	global_transform = to


func _nearest_space() -> Vector3:
	var first := home.origin - Vector3(ACROSS * ((space - 1) % COLUMNS), 0, BACK * float((space - 1) / COLUMNS))
	var at := global_position - first
	var column := clampi(roundi(at.x / ACROSS), 0, COLUMNS - 1)
	return first + Vector3(column * ACROSS, 0, clampi(roundi(at.z / BACK), 0, 1) * BACK)


## True in any of the ten spaces, facing either way.
func is_well_parked() -> bool:
	var away := _nearest_space() - global_position
	return absf(away.x) < 0.75 and absf(away.z) < 1.3 and absf(global_basis.z.normalized().z) > 0.95


func _send_home(_player: Player) -> void:
	_asked = true
	Captions.say(self, "It will be in its space when you come back.")


## A car left across a lane, or in front of the snack bar, is in space 3 again as soon
## as nobody sees either place.
func _look_for_home() -> void:
	if occupied():
		_homing.stop()
		return
	_waited += _homing.wait_time
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or (_waited < 8.0 and not _asked):
		return
	var there := home.origin + Vector3.UP * 0.8
	if player.global_position.distance_to(home.origin) < 4.0:
		return
	var diner := Diner.of(self)
	if diner != null and (_can_be_seen(diner, global_transform) or diner.is_watched(there)):
		return
	go_home()


func _can_be_seen(diner: Diner, at: Transform3D) -> bool:
	for z: float in [-2.2, 0.0, 2.2]:
		if diner.is_watched(at * Vector3(0, 1.0, z)):
			return true
	return false


func go_home() -> void:
	park(home)
	_homing.stop()
	_asked = false
	_call_home.enabled = false
	_call_home.collision_layer = 0
	sound("garage_stop", Vector3(0, 0.6, spec.engine), -10.0)


# While nobody looks -------------------------------------------------------------------------


func _build_wipers() -> void:
	for at: Array in spec.wipers.at:
		var foot := pivot(_at(at), _shell)
		foot.rotation = Vector3(-float(spec.wipers.lean), 0, 0)
		var arm := pivot(Vector3.ZERO, foot)
		arm.rotation.z = 1.42
		var long: float = spec.wipers.long
		box(Vector3(0.007, long, 0.005), Vector3(0, long / 2.0, 0.010), "#1a1b1d r0.5", arm)
		box(Vector3(0.012, 0.05, 0.014), Vector3(0, 0.0, 0.004), CHROME, arm)
		_wipers.append(arm)


## Now and then something about an empty car has changed since somebody looked.
func _stir() -> void:
	if occupied() or lifted:
		return
	var diner := Diner.of(self)
	if diner == null or _can_be_seen(diner, global_transform):
		return
	match randi() % 4:
		0:
			move_wipers()
		1:
			if not drives:
				steam_up(_steam == null or not _steam.visible)
		2:
			if not drives: # Somebody left the inside light on.
				_dome = 0.0
				_show_lamps()
				for node: MeshInstance3D in _painted:
					if node.material_override == _paint_material:
						node.set_instance_shader_parameter(&"lamps", Color(0, 0, 0, 0.8))
		3:
			if not drives:
				radio_player().station = randi() % stations.size()
				radio_player().switch(not radio_player().on)


func move_wipers() -> void:
	var to := 0.35 if _wipers[0].rotation.z > 1.0 else 1.42
	for arm: Node3D in _wipers:
		arm.rotation.z = to


## Fogs the driver's window, with a comet drawn in it by a finger.
func steam_up(on: bool) -> void:
	if not spec.has("glass"):
		return
	if _steam == null and on:
		var glass: Array = spec.glass
		var low := Vector3(float(glass[0]) + 0.012, float(glass[1]) + 0.03, 0)
		var high := Vector3(float(glass[2]) + 0.012, float(glass[3]) - 0.03, 0)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.52, low.distance_to(high))
		var film := StandardMaterial3D.new()
		film.albedo_texture = load(PICTURES + "steam.webp")
		film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		film.cull_mode = BaseMaterial3D.CULL_DISABLED
		film.roughness = 0.9
		quad.material = film
		_steam = part(quad, (low + high) / 2.0 + Vector3(0.018, 0, float(spec.window[2]) + 0.24), _shell)
		var up := (high - low).normalized()
		_steam.basis = Basis(Vector3(0, 0, -1), up, Vector3(0, 0, -1).cross(up))
		_steam.visibility_range_end = 22.0
	if _steam != null:
		_steam.visible = on


# Memory -------------------------------------------------------------------------------------


## It is always back in its space when the player returns to the floor.
func capture() -> Variant:
	var state: Dictionary = super()
	for id: String in ["at", "yaw", "pitch", "roll", "ticket"]:
		state.erase(id)
	if top != null:
		state["top"] = top.raised
	return state


func restore(state: Variant) -> void:
	super(state)
	miles = (state as Dictionary).get("miles", miles)
	if top != null and (state as Dictionary).get("top", false) != top.raised:
		top.set_raised(not top.raised)
		_knob.prompt = "Lower the top" if top.raised else "Raise the top"
