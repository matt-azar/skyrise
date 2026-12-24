class_name SubwayTrain
extends Prop
## The one car that still runs, on track 1 between Larkspur Place and Harbor End.
##
## Three ways to start it: the bell cord inside, a call button on a platform, and
## the motorman's cab at either end. It moves the player along with it, keeps clear
## of anyone on the track, and its doors open onto the platform or the walkway
## wherever it stops.

signal stopped(stop: StringName)
signal departed
signal sign_changed(shown: String)

enum Mode { PARKED, CLOSING, RUNNING, DRIVEN }

const FLOOR := 1.1
const HALF := 7.8 ## Of its length.
const TOP_SPEED := 8.6
const BEND_SPEED := 6.8
const NOTCHES: Array[float] = [0.0, 2.2, 5.0, 8.6]
const PULL := 0.95
const BRAKING := 1.15
const HARD := 3.2
const JOINT := 12.0
const DOORS: Array[Vector2] = [Vector2(-6.3, 1.0), Vector2(0.0, 1.2), Vector2(6.3, 1.0)]
const DOOR_SECONDS := 1.1
const SIGNS: Array[String] = ["LARKSPUR PLACE", "TALLOW STREET", "HARBOR END", "NOT IN SERVICE", "SPECIAL"]
## It is on the roll between the last and the first. The roll never stops there.
const UNLISTED := "IVY LANE"
const DEAD_RAIL: Array[Vector2] = [Vector2(101, 104), Vector2(118, 120.5), Vector2(252, 254.5), Vector2(281, 283)]
const BULB := "#ffdca0 r0.4 g3.6"
const BULB_OFF := "#97907e r0.35"

static var current: SubwayTrain

var mode := Mode.PARKED
var s := SubwayLine.STOPS[SubwayLine.HOME]
var speed := 0.0 ## Along the track: more than 0 is toward Harbor End.
var way := 1.0
var target: StringName = &""
var doors_open := true
var shown := 2 ## Which of SIGNS.
var notch := 0
var brake := 0.0
var held_by := "" ## Why it waits: "", "person" or "signal".

var _door := 1.0 # 0 is shut.
var _leaves: Array[Node3D] = []
var _door_shapes: Array[CollisionShape3D] = []
var _door_handles: Array[Interactable] = []
var _sway: Node3D
var _cabs: Array[PropStation] = []
var _levers: Array[Node3D] = []
var _brakes: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _bulbs: MeshInstance3D
var _lights: Array[OmniLight3D] = []
var _head: Array[MeshInstance3D] = []
var _beam: SpotLight3D
var _sweep: OmniLight3D
var _lamps: PackedVector3Array = []
var _straps: MultiMeshInstance3D
var _signs: Array[Label3D] = []
var _signs_next: Array[Label3D] = []
var _rolling := false
var _motor: AudioStreamPlayer3D
var _roll: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _shriek: AudioStreamPlayer3D
var _pump: AudioStreamPlayer3D
var _clock := 0.0
var _wait := 0.0
var _swing := 0.0
var _swing_speed := 0.0
var _lean := 0.0
var _last_speed := 0.0
var _dark := 0.0
var _basement: Basement
var _aboard: Player
var _driver: PropStation


func _ready() -> void:
	current = self
	remember()
	_basement = Basement.of(self)
	_sway = pivot(Vector3.ZERO)
	var shell := (load("res://game/props/generated/subway_car_shell.tscn") as PackedScene).instantiate() as Node3D
	shell.name = "Shell"
	add_child(shell)
	var model := shell.get_node(^"Model") as Node3D
	model.reparent(_sway, false)
	_build_glass()
	_build_doors()
	_build_straps()
	_build_lights()
	for end: float in [1.0, -1.0]:
		_build_cab(end)
		_build_sign(end)
	_build_cord()
	_motor = loop("loop_subway_motor", Vector3(0, 0.5, 0), -8.0, 60.0)
	_roll = loop("loop_subway_roll", Vector3(0, 0.4, 0), -6.0, 60.0)
	_squeal = loop("loop_subway_squeal", Vector3(5, 0.4, 0), -14.0, 55.0)
	_shriek = loop("loop_subway_shriek", Vector3(-5, 0.4, 0), -12.0, 55.0)
	_pump = loop("loop_subway_pump", Vector3(-1.6, 0.6, 0.7), -14.0, 20.0)
	Blocks.light_from_probes(self)
	_place(false)
	_show_doors()
	_show_sign()
	_basement.power_changed.connect(func(_on: bool) -> void: _show_lights())
	_show_lights()


func _exit_tree() -> void:
	if current == self:
		current = null
	if _aboard != null and is_instance_valid(_aboard):
		_aboard.rumble = 0.0


func capture() -> Variant:
	return {"s": s, "doors": doors_open, "sign": shown, "way": way}


## It is always found standing still. Its doors open wherever it is.
func restore(state: Variant) -> void:
	s = clampf(float(state.s), SubwayLine.LOW, SubwayLine.HIGH)
	doors_open = true
	shown = clampi(int(state.sign), 0, SIGNS.size() - 1)
	way = float(state.way)
	_door = 1.0
	_place(false)
	_show_doors()
	_show_sign()


func is_moving() -> bool:
	return absf(speed) > 0.01


func stop_here() -> StringName:
	return SubwayLine.stop_at(s) if not is_moving() else &""


## True if someone standing at a place is inside the car.
func holds(at: Vector3) -> bool:
	var here := to_local(at)
	return absf(here.x) < HALF and absf(here.z) < 1.33 and here.y > 0.7 and here.y < 3.2


## Sends the car to a stop by itself.
func send(to: StringName) -> void:
	if _driver != null or not _basement.power():
		return
	target = to
	way = signf(SubwayLine.STOPS[to] - s) if absf(SubwayLine.STOPS[to] - s) > 0.1 else way
	if not is_moving():
		_wait = 0.0
		mode = Mode.CLOSING


## For the buttons on the platforms. False if it is there already.
func call_to(to: StringName) -> bool:
	if stop_here() == to:
		_open_doors(true)
		return false
	send(to)
	return true


## Where the bell cord would send it.
func next_stop() -> StringName:
	var here := SubwayLine.stop_at(s)
	var by_sign: Array[StringName] = [SubwayLine.HOME, SubwayLine.GHOST, SubwayLine.FAR]
	if shown < 3 and by_sign[shown] != here:
		return by_sign[shown]
	return SubwayLine.HOME if here == SubwayLine.FAR or (here == &"" and way < 0.0) else SubwayLine.FAR


func pull_cord() -> void:
	sound("subway_cord", Vector3(0, 3.0, 0), -4.0)
	if _driver != null:
		return
	if mode == Mode.RUNNING: # Stops where it is.
		target = &""
	elif mode == Mode.CLOSING:
		mode = Mode.PARKED
		_open_doors(true)
	elif not _basement.power():
		Captions.say(self, "Nothing. There is no current in the rail.")
	else:
		var to := next_stop()
		if shown >= 3 or SIGNS[shown] != SubwayLine.NAMES[to].to_upper():
			_roll_to(SIGNS.find(SubwayLine.NAMES[to].to_upper()))
		send(to)


func toggle_doors() -> void:
	if is_moving():
		return
	if not doors_open:
		mode = Mode.DRIVEN if _driver != null else Mode.PARKED
	_open_doors(not doors_open)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_clock += delta
	_move_doors(delta, player)
	match mode:
		Mode.CLOSING:
			_wait += delta
			if doors_open and _wait > 0.5:
				_open_doors(false)
			if not doors_open and _door <= 0.0 and _wait > 2.0:
				sound("subway_air", Vector3(0, 0.5, 0.7), -8.0)
				mode = Mode.RUNNING
				held_by = ""
				departed.emit()
		Mode.RUNNING:
			_run(delta, player)
		Mode.DRIVEN:
			_drive(delta, player)
	if is_moving() or mode != Mode.PARKED or _door > 0.0 and _door < 1.0 or absf(_swing) > 0.001:
		_advance(delta, player)
	var riding := player != null and holds(player.global_position)
	if riding != (_aboard != null):
		if _aboard != null:
			_aboard.rumble = 0.0
		_aboard = player if riding else null
	if _aboard != null:
		_aboard.rumble = 0.0035 * clampf(absf(speed) / TOP_SPEED, 0.0, 1.0)
	_listen()
	_light(delta)
	if not is_moving() and player != null and not riding and mode == Mode.PARKED and _driver == null and global_position.distance_squared_to(player.global_position) > 120.0 * 120.0:
		for speaker: AudioStreamPlayer3D in [_pump]:
			speaker.stop()


## By itself: up to speed, and down again in time for the stop.
func _run(delta: float, player: Player) -> void:
	if not _basement.power(): # It coasts to a stop and opens.
		target = &""
	var left := INF
	if target != &"":
		left = (SubwayLine.STOPS[target] - s) * way
	var pace := absf(speed)
	var wanted := BEND_SPEED if SubwayLine.is_bent(s + way * (HALF + pace)) else TOP_SPEED
	if target == &"":
		wanted = 0.0
	else:
		wanted = minf(wanted, sqrt(maxf(0.0, 2.0 * BRAKING * (left - 0.01))))
	var clear := _clear_ahead(player)
	var before := held_by
	held_by = ""
	if clear < 60.0:
		held_by = "person"
		wanted = minf(wanted, sqrt(maxf(0.0, 2.0 * 2.0 * (clear - 3.0))))
	var red := SubwaySignals.stops(s + way * HALF, way)
	if red < 60.0:
		wanted = minf(wanted, sqrt(maxf(0.0, 2.0 * BRAKING * (red - 1.0))))
		if red < 5.0:
			held_by = "signal"
			SubwaySignals.waiting(delta, s + way * HALF, way)
	if held_by == "person" and before != "person" and pace > 0.5:
		sound("subway_whistle", Vector3(way * 7.0, 3.4, 0), 0.0)
	if pace < wanted:
		pace = minf(wanted, pace + PULL * (1.0 - 0.55 * pace / TOP_SPEED) * delta)
	else:
		pace = maxf(wanted, pace - (HARD if held_by == "person" else 1.6) * delta)
	speed = pace * way
	if target == &"" and pace <= 0.01:
		_halt()
	elif target != &"" and left < 0.03:
		s = SubwayLine.STOPS[target]
		_halt()


func _halt() -> void:
	speed = 0.0
	mode = Mode.PARKED
	target = &""
	sound("subway_air", Vector3(0, 0.5, 0.7), -6.0)
	_open_doors(true)
	stopped.emit(SubwayLine.stop_at(s))


## From the cab: the controller pulls, the valve brakes.
func _drive(delta: float, player: Player) -> void:
	var pressing := _driver != null and _driver.is_held()
	var tripped := SubwaySignals.tripped(s + way * HALF, way, absf(speed))
	brake = move_toward(brake, 1.0 if pressing or _driver == null or tripped or held_by == "person" else 0.0, delta * 2.2)
	var pace := absf(speed)
	if tripped and pace > 0.5 and notch > 0:
		notch = 0
		sound("subway_trip", Vector3(way * 6.0, 0.5, 0), -2.0)
		Captions.say(self, "The signal was red. The brakes came on by themselves.")
	var to_end := (SubwayLine.HIGH - s) if way > 0.0 else (s - SubwayLine.LOW)
	var allowed := sqrt(maxf(0.0, 2.0 * 1.5 * to_end))
	var clear := _clear_ahead(player)
	held_by = "person" if clear < 40.0 and pace > sqrt(maxf(0.0, 4.0 * (clear - 3.0))) else ""
	if notch > 0 and brake < 0.1 and _door <= 0.0 and _basement.power() and not _is_dead_rail():
		if pace < NOTCHES[notch]:
			pace = minf(NOTCHES[notch], pace + PULL * (0.7 + 0.15 * notch) * (1.0 - 0.6 * pace / NOTCHES[notch]) * delta)
	pace = maxf(0.0, pace - (0.045 + brake * 1.9 + (HARD if held_by == "person" else 0.0)) * delta)
	if pace > allowed:
		pace = maxf(allowed, pace - 2.4 * delta)
	speed = pace * way
	if pace < 0.005:
		speed = 0.0
		if _driver == null:
			mode = Mode.PARKED
			_open_doors(true)
			stopped.emit(SubwayLine.stop_at(s))


## Moves the car, and everything loose in it, along the track.
func _advance(delta: float, player: Player) -> void:
	var before := global_transform
	var old := s
	s = clampf(s + speed * delta, SubwayLine.LOW, SubwayLine.HIGH)
	_place(true)
	var change := global_transform * before.affine_inverse()
	if player != null and not change.is_equal_approx(Transform3D.IDENTITY):
		var here := before.affine_inverse() * player.global_position
		if absf(here.x) < HALF and absf(here.z) < 1.33 and here.y > 0.7 and here.y < 3.2:
			player.yaw = wrapf(player.yaw + change.basis.get_euler().y, -PI, PI)
			player.carry(change * player.global_position - player.global_position)
		for node: Node in FloorManager.containing(self).floor_root.get_children():
			if node is Hands.Dropped and _holds_before(before, (node as Node3D).global_position):
				(node as Node3D).global_transform = change * (node as Node3D).global_transform
	# The wheels cross a joint, first the front truck and then the back one.
	for truck: float in [5.0, -5.0]:
		if floori((old + truck) / JOINT) != floori((s + truck) / JOINT):
			sound("subway_joint", Vector3(truck, 0.3, 0), -14.0 + 11.0 * clampf(absf(speed) / TOP_SPEED, 0.0, 1.0), randf_range(0.94, 1.05))
			_swing_speed += randf_range(0.05, 0.16) * (1.0 if randf() < 0.5 else -1.0) * absf(speed) / TOP_SPEED
	# The body rocks on its springs.
	var pull := (absf(speed) - _last_speed) / maxf(delta, 0.001)
	_last_speed = absf(speed)
	var bend := change.basis.get_euler().y / maxf(delta, 0.001)
	_lean = lerpf(_lean, clampf(bend * speed * 0.02, -0.03, 0.03), 1.0 - exp(-3.0 * delta))
	_swing_speed += (-_swing * 38.0 - _swing_speed * 1.6) * delta
	_swing += _swing_speed * delta
	var pace := absf(speed) / TOP_SPEED
	var rock := sin(_clock * 5.1) * 0.0035 + sin(_clock * 3.3 + 1.0) * 0.003
	_sway.transform = Transform3D(Basis.from_euler(Vector3(_lean + _swing * 0.09 + rock * pace, 0, clampf(pull * way * 0.0025, -0.005, 0.005))), Vector3(0, sin(_clock * 8.7) * 0.0016 * pace, (_swing * 0.06 + sin(_clock * 4.2) * 0.004 * pace)))
	_move_straps(clampf(pull * way, -2.0, 2.0) * 0.09, _lean * 3.0 + _swing * 0.9 + rock * 9.0 * pace)


func _holds_before(before: Transform3D, at: Vector3) -> bool:
	var here := before.affine_inverse() * at
	return absf(here.x) < HALF and absf(here.z) < 1.35 and here.y > 0.7 and here.y < 3.2


func _place(_moving: bool) -> void:
	var floors := FloorManager.containing(self)
	var up := Building.elevation(floors.base) if floors != null else 0.0
	global_transform = SubwayLine.car(s).translated(Vector3.UP * up)


## Meters of free track in front, up to where the player stands on it.
func _clear_ahead(player: Player) -> float:
	if player == null or _aboard != null:
		return INF
	var at := player.global_position - global_position
	if at.y > FLOOR - 0.35 or at.y < -2.5: # On a platform or the walkway.
		return INF
	var here := global_transform.affine_inverse() * player.global_position
	if absf(here.x) < HALF + 1.0 and absf(here.z) < 1.8:
		return 0.0
	var up := global_position.y - SubwayLine.BED
	for step: int in 30:
		var ahead := SubwayLine.point(s + way * (HALF + step * 2.0))
		if Vector2(ahead.x - player.global_position.x, ahead.z - player.global_position.z).length() < 2.0:
			return step * 2.0
	return INF if up > -INF else 0.0


# Doors

func _open_doors(open: bool) -> void:
	if doors_open == open:
		return
	doors_open = open
	sound("subway_door_slide", Vector3(0, 2.0, -1.3), -5.0, 1.0 if open else 0.94)


func _move_doors(delta: float, player: Player) -> void:
	var goal := 1.0 if doors_open else 0.0
	if _door == goal:
		return
	if goal == 0.0 and player != null: # Never onto anyone.
		var here := to_local(player.global_position)
		for spot: Vector2 in DOORS:
			if absf(here.x - spot.x) < spot.y / 2.0 + 0.32 and absf(here.z + 1.35) < 0.5 and here.y > 0.4 and here.y < 3.0:
				goal = 1.0
	_door = move_toward(_door, goal, delta / DOOR_SECONDS)
	if _door == goal and goal == (1.0 if doors_open else 0.0):
		sound("subway_door_shut", Vector3(0, 2.0, -1.3), -6.0, 1.0 if goal == 0.0 else 1.15)
	_show_doors()


func _show_doors() -> void:
	for i: int in _leaves.size():
		var away := -1.0 if i == 2 else 1.0
		_leaves[i].position.x = DOORS[i].x + away * smoothstep(0.0, 1.0, _door) * (DOORS[i].y - 0.06)
		_door_shapes[i].set_deferred(&"disabled", _door > 0.35)
		_door_handles[i].prompt = "Close the doors" if doors_open else "Open the doors"


func _build_doors() -> void:
	for spot: Vector2 in DOORS:
		var id := "subway_car_door_wide" if spot.y > 1.1 else "subway_car_door"
		var made := (load("res://game/props/generated/%s.tscn" % id) as PackedScene).instantiate() as Node3D
		made.position = Vector3(spot.x, FLOOR, -1.24)
		_sway.add_child(made)
		_leaves.append(made)
		var pane := _pane(Vector2(spot.y - 0.22, 0.78), Vector3(0, 1.33, 0), made)
		pane.name = "Pane"
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		solid.size = Vector3(spot.y, 2.0, 0.08)
		shape.shape = solid
		shape.position = Vector3(spot.x, FLOOR + 1.0, -1.27)
		add_child(shape)
		_door_shapes.append(shape)
		_door_handles.append(handle("Close the doors", Vector3(spot.y - 0.1, 1.2, 0.14), Vector3(0, 1.0, 0.03), func(_player: Player) -> void: toggle_doors(), made))


# What is in the car

func _build_glass() -> void:
	for z: float in [-1.325, 1.325]:
		for side: float in [-1.0, 1.0]:
			for i: int in 5:
				_pane(Vector2(0.82, 0.94), Vector3(side * (1.22 + i * 0.996), 2.45, z), _sway)
	for spot: Vector2 in DOORS:
		_pane(Vector2(spot.y - 0.22, 0.78), Vector3(spot.x, FLOOR + 1.33, 1.305), _sway)
	for end: float in [-1.0, 1.0]:
		for z: Vector2 in [Vector2(-0.85, 0.7), Vector2(0.0, 0.72), Vector2(0.85, 0.7)]:
			var pane := _pane(Vector2(z.y, 0.94), Vector3(end * 7.78, 2.45, z.x), _sway)
			pane.rotation.y = PI / 2.0


static var _glass: StandardMaterial3D


## Old glass: a little green, and shiny enough to catch the lamps going by.
func _pane(size: Vector2, at: Vector3, parent: Node3D) -> MeshInstance3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.55, 0.62, 0.52, 0.1)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.06
		_glass.metallic_specular = 0.8
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = _glass
	var made := part(mesh, at, parent)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 45.0
	return made


func _build_straps() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Blocks.box_mesh(Vector3(0.028, 0.2, 0.006), "#4a2a18 r0.7"), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)))
	tool.set_material(Blocks.material("#4a2a18 r0.7"))
	var mesh := tool.commit()
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := PackedVector3Array()
	for i: int in 13:
		path.append(Vector3(sin(TAU * i / 12.0) * 0.075, cos(TAU * i / 12.0) * 0.06, 0))
	ring.append_from(Shapes.tube(path, 0.011, null, 6), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.255, 0)))
	ring.set_material(Blocks.material("#ece6d6 r0.18"))
	ring.commit(mesh)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = 32
	_straps = MultiMeshInstance3D.new()
	_straps.multimesh = many
	_straps.visibility_range_end = 40.0
	_sway.add_child(_straps)
	_move_straps(0.0, 0.0)


func _move_straps(along: float, across: float) -> void:
	for i: int in 32:
		var late := sin(_clock * 6.0 + i * 1.7) * 0.02 * clampf(absf(speed) / 3.0, 0.0, 1.0)
		var turn := Basis.from_euler(Vector3(across * 1.6 + late, 0, along + late * 0.6))
		var x := (0.95 + (i % 8) * 0.6) * (1.0 if i < 16 else -1.0)
		@warning_ignore("integer_division")
		var z := 0.74 if (i / 8) % 2 == 0 else -0.74
		_straps.multimesh.set_instance_transform(i, Transform3D(turn, Vector3(x, 3.02, z)))


func _build_lights() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulb := Shapes.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.024, -0.075), Vector2(0.033, -0.048), Vector2(0.014, 0.01), Vector2(0, 0.01)]), null, 10)
	var cups := SurfaceTool.new()
	cups.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 12:
		for z: float in [-0.68, 0.68]:
			var at := Vector3(-6.6 + 1.2 * i, 3.375, z)
			tool.append_from(bulb, 0, Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.03))
			cups.append_from(Blocks.cylinder_mesh(Vector3(0.07, 0.05, 0.07), "brass"), 0, Transform3D(Basis.IDENTITY, at))
	cups.set_material(Blocks.material("brass"))
	part(cups.commit(), Vector3.ZERO, _sway)
	_bulbs = part(tool.commit(), Vector3.ZERO, _sway)
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-4.2, 4.2]:
		var light := lamp(Vector3(x, 2.95, 0), Color("ffc988"), 1.15, 6.5, _sway)
		light.omni_attenuation = 0.9
		light.distance_fade_begin = 60.0
		light.distance_fade_length = 15.0
		_lights.append(light)
	for end: float in [-1.0, 1.0]:
		for z: float in [-1.02, 1.02]:
			var lens := cylinder(0.082, 0.01, Vector3(end * 7.915, 3.26 + 0.0, z), "#fff0c8 r0.2 g3", _sway)
			lens.rotation.z = PI / 2.0
			lens.visibility_range_end = 0.0
			_head.append(lens)
	_beam = SpotLight3D.new()
	_beam.light_color = Color("ffdda4")
	_beam.light_energy = 3.0
	_beam.spot_range = 34.0
	_beam.spot_angle = 30.0
	_beam.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_beam)
	_sweep = OmniLight3D.new()
	_sweep.light_color = Color("ffcf8f")
	_sweep.omni_range = 9.0
	_sweep.omni_attenuation = 0.7
	_sweep.light_specular = 1.5
	_sweep.light_size = 0.05
	_sweep.shadow_enabled = true
	_sweep.shadow_bias = 0.04
	_sweep.light_bake_mode = Light3D.BAKE_DISABLED
	_sweep.visible = false
	_sweep.top_level = true
	add_child(_sweep)


func _is_dead_rail() -> bool:
	return DEAD_RAIL.any(func(gap: Vector2) -> bool: return s > gap.x and s < gap.y)


func _show_lights() -> void:
	var on := _basement.power() and _dark <= 0.0
	_bulbs.material_override = Blocks.material(BULB if on else BULB_OFF)
	for light: OmniLight3D in _lights:
		light.visible = on
	var ready := on and (mode != Mode.PARKED or is_moving() or _driver != null)
	for i: int in 4:
		var front := (i >= 2) == (way > 0.0)
		_head[i].material_override = Blocks.material("#8a8472 r0.2" if not on else "#fff0c8 r0.2 g4" if front else "#ff3a26 r0.2 g2.4")
	_beam.visible = ready
	_beam.position = Vector3(way * 7.95, 3.0, 0)
	_beam.rotation = Vector3(-0.1, -PI / 2.0 * way, 0)


## Lamps outside throw their light through the windows as they go by, and the
## car's own go out where the third rail has a gap.
func _light(delta: float) -> void:
	var was := _dark
	if is_moving() and _is_dead_rail() and _basement.power():
		if _dark <= 0.0:
			sound("subway_spark", Vector3(-way * 5.0, 0.3, 1.2), -8.0)
		_dark = 0.16
	_dark = maxf(0.0, _dark - delta)
	var state := hash([_dark > 0.0, mode, way, is_moving(), _driver != null])
	if (was > 0.0) != (_dark > 0.0) or state != _shown_state:
		_shown_state = state
		_show_lights()
	var show := _aboard != null and _basement.power()
	if show:
		if _lamps.is_empty():
			for node: Node in get_tree().get_nodes_in_group(&"subway_lamps"):
				_lamps.append((node as Node3D).global_position)
		var best := INF
		var nearest := Vector3.ZERO
		for at: Vector3 in _lamps:
			var away := at.distance_squared_to(global_position)
			if away < best:
				best = away
				nearest = at
		var left := 1.0 - sqrt(best) / 9.0
		show = left > 0.0
		if show:
			_sweep.global_position = nearest
			_sweep.light_energy = 2.4 * smoothstep(0.0, 0.5, left)
	_sweep.visible = show


var _shown_state := 0


func _listen() -> void:
	var pace := absf(speed) / TOP_SPEED
	_drone(_roll, -30.0 + 27.0 * sqrt(pace), 0.55 + 0.6 * pace, pace > 0.01)
	var pulling := is_moving() and (mode == Mode.RUNNING or notch > 0) and _dark <= 0.0
	_drone(_motor, -16.0 + 9.0 * pace if pulling else -40.0 + 14.0 * pace, 0.4 + 1.25 * pace, pace > 0.01)
	_drone(_squeal, -16.0 + 9.0 * pace, 0.93 + 0.14 * pace, pace > 0.3 and SubwayLine.is_bent(s))
	var slowing := brake > 0.3 or (mode == Mode.RUNNING and target != &"" and (SubwayLine.STOPS[target] - s) * way < 9.0)
	_drone(_shriek, -20.0 + 6.0 * pace, 0.8 + 0.3 * pace, slowing and pace > 0.02 and pace < 0.55)
	_drone(_pump, -13.0, 1.0, fmod(_clock, 34.0) < 9.0 and _basement.power())


func _drone(speaker: AudioStreamPlayer3D, volume: float, pitch: float, on: bool) -> void:
	if on != speaker.playing:
		speaker.playing = on
	if on:
		speaker.volume_db = volume
		speaker.pitch_scale = pitch


# The bell cord and the roll signs

func _build_cord() -> void:
	tube([Vector3(-5.6, 3.24, 0.5), Vector3(-2.8, 3.21, 0.5), Vector3(0, 3.24, 0.5), Vector3(2.8, 3.21, 0.5), Vector3(5.6, 3.24, 0.5)], 0.007, "#b7a16c r0.8", _sway)
	for x: float in [-3.0, 3.0]:
		tube([Vector3(x, 3.21, 0.5), Vector3(x, 2.72, 0.5)], 0.007, "#b7a16c r0.8", _sway)
		cylinder(0.02, 0.09, Vector3(x, 2.7, 0.5), "brass", _sway)
		handle("Pull the bell cord", Vector3(0.16, 0.42, 0.16), Vector3(x, 2.78, 0.5), func(_player: Player) -> void: pull_cord(), _sway)


func _build_sign(end: float) -> void:
	var at := Vector3(end * 6.86, 2.98, -end * 0.55)
	box(Vector3(0.1, 0.22, 0.98), at, "subway_varnish", _sway)
	for face: float in [-end, end]:
		var cloth := pivot(at + Vector3(face * 0.052, 0, 0), _sway)
		cloth.rotation.y = PI / 2.0 * face
		if face == end:
			continue
		box(Vector3(0.84, 0.15, 0.002), Vector3.ZERO, "#15130f r0.9", cloth)
		_signs.append(words("", 0.085, Vector3(0, 0, 0.003), Color("efe4c4"), "bold", cloth))
		_signs_next.append(words("", 0.085, Vector3(0, -0.15, 0.003), Color("efe4c4"), "bold", cloth))
	# Outside, over the end door.
	var front := pivot(Vector3(end * 7.835, 3.06, 0), _sway)
	front.rotation.y = PI / 2.0 * end
	box(Vector3(0.95, 0.16, 0.01), Vector3.ZERO, "#15130f r0.9", front)
	_signs.append(words("", 0.09, Vector3(0, 0, 0.007), Color("f2e2b4"), "bold", front))
	_signs_next.append(words("", 0.09, Vector3(0, -0.15, 0.007), Color("f2e2b4"), "bold", front))
	var crank := pivot(at + Vector3(-end * 0.07, -0.16, 0.36 * end), _sway)
	var knob := cylinder(0.035, 0.03, Vector3.ZERO, "brass", crank)
	knob.rotation.z = PI / 2.0
	box(Vector3(0.012, 0.09, 0.016), Vector3(-end * 0.02, -0.04, 0), "brass", crank)
	handle("Turn the destination roll", Vector3(0.2, 0.3, 0.9), at + Vector3(-end * 0.06, -0.03, 0), func(_player: Player) -> void: roll_on(), _sway)


func roll_on() -> void:
	_roll_to((shown + 1) % SIGNS.size())


func _show_sign() -> void:
	for label: Label3D in _signs:
		label.text = SIGNS[shown]
		label.position.y = 0.0
		label.modulate.a = 1.0
	for label: Label3D in _signs_next:
		label.visible = false


## Winds the cloth to another name. The last name on it goes by without stopping.
func _roll_to(index: int) -> void:
	if _rolling or index == shown:
		return
	_rolling = true
	var names: Array[String] = []
	if index < shown or (shown == SIGNS.size() - 1):
		names.append(UNLISTED)
	names.append(SIGNS[index])
	shown = index
	sound("subway_roll_sign", Vector3(0, 3.0, 0), -8.0)
	for i: int in names.size():
		var last := i == names.size() - 1
		for label: Label3D in _signs_next:
			label.text = names[i]
			label.visible = true
		var tween := create_tween()
		tween.tween_method(_slide, 0.0, 1.0, 0.5 if last else 0.42)
		await tween.finished
		for label: Label3D in _signs:
			label.text = names[i]
		if not last:
			sign_changed.emit(names[i])
	_show_sign()
	_rolling = false
	sign_changed.emit(SIGNS[shown])


func _slide(amount: float) -> void:
	for label: Label3D in _signs:
		label.position.y = amount * 0.13
		label.modulate.a = 1.0 - amount
	for label: Label3D in _signs_next:
		label.position.y = (amount - 1.0) * 0.13
		label.modulate.a = amount


# The cabs

func _build_cab(end: float) -> void:
	var side := end
	var spot := Vector3(end * 7.45, FLOOR + 1.0, side * 0.6)
	var made := station("Drive the train", "", Vector3(0.6, 0.7, 0.8), spot, Vector3(end * 7.12, FLOOR + 1.6, side * 0.68), Vector3(end * 12.0, FLOOR + 1.28, side * 0.55))
	made.name = "CabEast" if end > 0.0 else "CabWest"
	made.reparent(_sway, false)
	# It is used from inside the car, so its front faces that way.
	var eye := Transform3D(Basis.IDENTITY, spot) * made.view.transform
	made.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 * end), spot)
	made.view.transform = made.transform.affine_inverse() * eye
	made.began.connect(_take_over.bind(made, end))
	made.finished.connect(_let_go)
	made.pressed.connect(_on_key)
	_cabs.append(made)
	var lever := pivot(Vector3(end * 7.55, FLOOR + 0.98, side * 0.42), _sway)
	rounded(Vector3(0.24, 0.025, 0.035), 0.01, Vector3(-end * 0.07, 0.01, 0), "brass", lever)
	cylinder(0.02, 0.09, Vector3(-end * 0.17, 0.05, 0), "#1a1512 r0.4", lever)
	_levers.append(lever)
	var valve := pivot(Vector3(end * 7.6, FLOOR + 1.05, side * 0.98), _sway)
	rounded(Vector3(0.2, 0.025, 0.03), 0.01, Vector3(-end * 0.08, 0.01, 0), "brass", valve)
	ball(0.022, Vector3(-end * 0.18, 0.015, 0), "#1a1512 r0.4", valve)
	_brakes.append(valve)
	var dial := pivot(Vector3(end * 7.67, FLOOR + 1.225, side * 0.7), _sway)
	dial.rotation.y = -PI / 2.0 * end
	var face := cylinder(0.078, 0.004, Vector3.ZERO, "#efe6cf r0.5", dial)
	face.rotation.x = PI / 2.0
	for i: int in 9:
		var a := deg_to_rad(130.0 - i * 32.5)
		words(str(i * 10) if i % 2 == 0 else "·", 0.022, Vector3(-sin(a), cos(a), 0) * 0.058 + Vector3(0, 0, 0.004), Color("22201c"), "bold", dial)
	var needle := pivot(Vector3(0, 0, 0.006), dial)
	box(Vector3(0.004, 0.06, 0.002), Vector3(0, 0.024, 0), "#8f2018 r0.4", needle)
	_needles.append(needle)
	handle("Sound the whistle", Vector3(0.12, 0.3, 0.12), Vector3(end * 7.5, FLOOR + 1.85, side * 0.9), func(_player: Player) -> void: whistle(), _sway)
	tube([Vector3(end * 7.5, 3.2, side * 0.9), Vector3(end * 7.5, 2.85, side * 0.9)], 0.006, "#b7a16c r0.8", _sway)
	cylinder(0.022, 0.07, Vector3(end * 7.5, 2.83, side * 0.9), "#8f2018 r0.4", _sway)


func whistle() -> void:
	sound("subway_whistle", Vector3(way * 7.0, 3.4, 0), 0.0)
	_wake_far()


func gong() -> void:
	sound("subway_gong", Vector3(way * 7.0, 0.8, 0), -3.0)


## Whistle in the open tunnel, and something may answer.
func _wake_far() -> void:
	if SubwayLine.is_bent(s) or randf() > 0.5:
		return
	await get_tree().create_timer(3.4).timeout
	if is_inside_tree() and not is_moving():
		Sounds.play(self, "subway_far_whistle", Vector3(60.0 * way, 2, 0), -6.0)


func _take_over(cab: PropStation, end: float) -> void:
	_driver = cab
	target = &""
	if not is_moving():
		way = end
	Hands.of(cab.player) # So that its key exists.
	mode = Mode.DRIVEN
	notch = 0
	cab.say_hint("[W] [S]  Controller     [Space]  Brake     [Q]  Whistle     [F]  Gong     [A]  Doors     [Esc]  Leave")
	if signf(end) != way:
		cab.say_hint("Wait until it stops. This is the other end.")


func _let_go() -> void:
	_driver = null
	notch = 0


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward"):
		if doors_open and _basement.power():
			_open_doors(false)
		_set_notch(notch + 1)
	elif event.is_action_pressed(&"back"):
		_set_notch(notch - 1)
	elif event.is_action_pressed(&"extra"):
		whistle()
	elif event.is_action_pressed(Hands.USE):
		gong()
	elif event.is_action_pressed(&"left"):
		toggle_doors()


func _set_notch(new_notch: int) -> void:
	new_notch = clampi(new_notch, 0, NOTCHES.size() - 1)
	if new_notch == notch:
		return
	if not _basement.power() and new_notch > 0:
		Captions.say(self, "Nothing. There is no current in the rail.")
	notch = new_notch
	sound("subway_notch", Vector3(way * 7.5, 2.0, way * 0.42), -8.0, 0.92 + notch * 0.05)


func _physics_process(_delta: float) -> void:
	for i: int in 2:
		var end := 1.0 if i == 0 else -1.0
		var mine := _driver == _cabs[i]
		_levers[i].rotation.y = lerp_angle(_levers[i].rotation.y, -0.9 + 0.6 * notch if mine else -0.9, 0.3)
		_brakes[i].rotation.y = lerp_angle(_brakes[i].rotation.y, (0.7 - 1.5 * brake) * end if mine else 0.7 * end, 0.3)
		_needles[i].rotation.z = deg_to_rad(lerpf(-90.0, -20.0, brake)) + sin(_clock * 1.3) * 0.02
