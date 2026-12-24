class_name PoolTide
extends Prop
## The tide table: midtown in a long tank. A lever pushes waves along it, a wheel
## raises and lowers the water, and a boat goes wherever it is dropped.
##
## The waves are a real wave equation along the tank's length, 64 cells of it.

const TIDE := preload("res://game/props/aquarium/pool_tide.gdshader")
const SURFACE := preload("res://game/props/aquarium/pool_tide_surface.gdshader")
const PANE := preload("res://game/props/aquarium/pane.gdshader")
const DRY := preload("res://game/props/aquarium/pool_dry.gdshader")

const CELLS := 64
const HALF := Vector2(1.8, 0.66) # The water's half length and width.
const PLATE := Vector2(1.71, 0.63)
const BED := 0.752
const STREET := 0.785 # The model's ground.
const LOW := BED + 0.006
const HIGH := STREET + 0.478
const RIM := 1.44
const START := STREET + 0.004
const STEP := 1.0 / 60.0
const MOST_BOATS := 8
const AWAKE_WITHIN := 10.0
const FLOOR_HIGH := 0.0106 # One storey of the model.
## What the marks on the glass say, and how high each is above the street.
const MARKS: Array[Array] = [["1962", -0.013], ["2012", 0.013], ["2055", 0.045], ["2100", 0.095], ["2200", 0.19], ["last night", 0.462]]

var level := START
var wanted := START
var boats: Array[Dictionary] = []
## Which floor of the tower has its light on.
var lit_floor := 5

var _station: PropStation
var _height := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _push := 0.0
var _lever_at := 0.0
var _left_over := 0.0
var _materials: Array[ShaderMaterial] = []
var _lever: Node3D
var _paddle: Node3D
var _wheel: Node3D
var _window: MeshInstance3D
var _pouring: AudioStreamPlayer3D
var _roofs := PackedByteArray()
var _columns := 0
var _rows := 0
var _cell := 0.01
var _look := Vector2.ZERO
var _idle := 3.0
var _climb := 0.0
var _seen := true
var _loudest := 0.0


func _ready() -> void:
	remember()
	_height.resize(CELLS)
	_speed.resize(CELLS)
	var town := Building.read_json("res://data/aquarium/pool_city.json")
	_roofs = Marshalls.base64_to_raw(town.roofs)
	_columns = int(town.columns)
	_rows = int(town.rows)
	_cell = float(town.cell)
	_build_town()
	_build_water()
	_build_marks()
	_build_works()
	_add_boat("tug", Vector2(-1.35, 0.645), 1.5, false)
	_add_boat("ferry", Vector2(0.6, -0.645), -1.5, false)
	_station = station("Work the tide table", "", Vector3(3.6, 0.74, 0.12), Vector3(0, 1.08, 0.76), Vector3(0, 1.9, 0.98), Vector3(0, 0.9, 0.05))
	_station.field_of_view = 72.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_look = Vector2.ZERO
		_station.say_hint("[A] [D]  Paddle    [W] [S]  Water    [Space]  Drop a boat")
		fact("tide_table"))
	_station.finished.connect(func() -> void: _pouring.stop())
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-2.0, 0, -0.9), Vector3(4.0, 1.7, 1.8))
	seen.screen_entered.connect(func() -> void: _seen = true)
	seen.screen_exited.connect(func() -> void: _seen = false)
	add_child(seen)
	_send()


# --- The water ---

## How high the model stands at a point in the table's own plan, from the ground.
func ground(at: Vector2) -> float:
	if absf(at.x) > PLATE.x or absf(at.y) > PLATE.y:
		return BED
	var c := clampi(int((at.x + PLATE.x) / _cell), 0, _columns - 1)
	var r := clampi(int((at.y + PLATE.y) / _cell), 0, _rows - 1)
	return STREET + _roofs[r * _columns + c] / 255.0 * 0.5


func surface(x: float) -> float:
	var along := clampf((x + HALF.x) / (HALF.x * 2.0), 0.0, 0.9999) * (CELLS - 1)
	var i := int(along)
	return level + lerpf(_height[i], _height[mini(i + 1, CELLS - 1)], along - i)


## Pushes the paddle. 1 is a firm push toward the town.
func push(much: float) -> void:
	_push = clampf(_push + much, -1.2, 1.2)


## One step of the wave equation, with a beach at the far end.
func _step_waves(moved: float) -> void:
	var deep := maxf(level - BED, 0.004)
	var pace := clampf(sqrt(9.8 * deep) * 0.42, 0.12, 0.95)
	var wide := HALF.x * 2.0 / (CELLS - 1)
	var pull := pow(pace * STEP / wide, 2.0)
	var kept := 0.9965 if deep > 0.05 else 0.975
	_height[0] = clampf(_height[0] * 0.8 + moved * 0.55, -0.05, 0.05)
	for i: int in range(1, CELLS):
		var after := _height[i + 1] if i < CELLS - 1 else _height[i]
		_speed[i] = (_speed[i] + pull * (_height[i - 1] + after - 2.0 * _height[i])) * kept
	var limit := minf(deep * 0.6, 0.04)
	_loudest = 0.0
	for i: int in range(1, CELLS):
		var beach := 1.0 - 0.05 * maxf(i - (CELLS - 14), 0.0) / 14.0
		_height[i] = clampf((_height[i] + _speed[i]) * beach, -limit, limit)
		_loudest = maxf(_loudest, absf(_height[i]))


# --- Building ---

func _tide(values := {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = TIDE
	var from := global_transform * Vector3(-HALF.x, BED, -HALF.y)
	var to := global_transform * Vector3(HALF.x, RIM, HALF.y)
	var all := {
		"box_min": from.min(to), "box_max": from.max(to), "hollow_min": Vector3.UP * 9000.0, "hollow_max": Vector3.UP * 9000.0,
		"water_color": Color("15605f"), "murk": 1.25, "light_color": Color("e8fbf6"), "light_power": 0.8, "caustics": 0.75,
	}.merged(values, true)
	for key: String in all:
		made.set_shader_parameter(key, all[key])
	return _follow_waves(made)


func _follow_waves(made: ShaderMaterial) -> ShaderMaterial:
	made.set_shader_parameter(&"tide_long", HALF.x * 2.0)
	var along := global_basis.x.normalized()
	made.set_shader_parameter(&"tide_along", Vector2(along.x, along.z))
	_materials.append(made)
	return made


func _build_town() -> void:
	var plate := BoxMesh.new()
	plate.size = Vector3(PLATE.x * 2.0, STREET - BED, PLATE.y * 2.0)
	_still(part(plate, Vector3(0, (STREET + BED) / 2.0, 0)), _tide({"color": Color("c9c7bf"), "encoded": 0.0}))
	var river := PlaneMesh.new()
	river.size = HALF * 2.0
	_still(part(river, Vector3(0, BED, 0)), _tide({"color": Color("24535a"), "encoded": 0.0}))
	PoolModels.add(self, "streets", _tide(), Vector3(0, STREET, 0))
	PoolModels.add(self, "city", _tide({"windows": 0.5}), Vector3(0, STREET, 0))
	var pane := QuadMesh.new()
	pane.size = Vector2(0.0085, 0.0075)
	_window = part(pane, Vector3.ZERO)
	_still(_window, _tide({"color": Color.BLACK, "encoded": 0.0, "shine_color": Color("ffc860") * 2.2}))
	_light_floor()


func _still(node: MeshInstance3D, material: ShaderMaterial) -> void:
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The tower steps back as it rises, and its window with it.
func _light_floor() -> void:
	var y := (lit_floor - 0.5) * FLOOR_HIGH
	var z := 0.0555
	for step: Array in [[0.075, 0.0468], [0.3, 0.036], [0.43, 0.027], [0.51, 0.018]]:
		if y > step[0]:
			z = step[1]
	_window.position = Vector3(0.0128, STREET + y, z + 0.0006)


## The top, and a skirt down each side.
func _build_water() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LONG := 100
	const WIDE := 8
	for i: int in LONG + 1:
		for j: int in WIDE + 1:
			tool.set_color(Color(1, 0, 0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(lerpf(-HALF.x, HALF.x, float(i) / LONG), 1.0, lerpf(-HALF.y, HALF.y, float(j) / WIDE)))
	for i: int in LONG:
		for j: int in WIDE:
			var a := i * (WIDE + 1) + j
			for k: int in [a, a + WIDE + 1, a + 1, a + 1, a + WIDE + 1, a + WIDE + 2]:
				tool.add_index(k)
	var count := (LONG + 1) * (WIDE + 1)
	for side: float in [-1.0, 1.0]:
		for i: int in LONG + 1:
			for top: float in [0.0, 1.0]:
				tool.set_color(Color(top, 1, 0))
				tool.set_normal(Vector3(0, 0, side))
				tool.add_vertex(Vector3(lerpf(-HALF.x, HALF.x, float(i) / LONG), lerpf(BED, 1.0, top), side * HALF.y))
		for i: int in LONG:
			var a := count + i * 2
			for k: int in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
				tool.add_index(k)
		count += (LONG + 1) * 2
	var water := ShaderMaterial.new()
	water.shader = SURFACE
	var node := part(tool.commit(), Vector3.ZERO)
	node.custom_aabb = AABB(Vector3(-HALF.x, BED, -HALF.y), Vector3(HALF.x * 2.0, RIM - BED, HALF.y * 2.0))
	_still(node, _follow_waves(water))
	node.sorting_offset = -0.5
	# Four panes as one mesh.
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear := ShaderMaterial.new()
	clear.shader = PANE
	for wall: Array in [[Vector3(0, 0, 1), HALF.x, HALF.y], [Vector3(0, 0, -1), HALF.x, HALF.y], [Vector3(1, 0, 0), HALF.y, HALF.x], [Vector3(-1, 0, 0), HALF.y, HALF.x]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(float(wall[1]) * 2.0 + 0.02, RIM - BED)
		glass.append_from(Shapes.loose(quad), 0, Transform3D(Basis.looking_at(-(wall[0] as Vector3)), (wall[0] as Vector3) * (float(wall[2]) + 0.012) + Vector3(0, (RIM + BED) / 2.0, 0)))
	var panes := part(glass.commit(), Vector3.ZERO)
	_still(panes, clear)
	panes.sorting_offset = 0.5


func _build_marks() -> void:
	for mark: Array in MARKS:
		var y := STREET + float(mark[1])
		var ours: bool = mark[0] != "last night"
		var z := HALF.y + 0.0135
		if ours:
			box(Vector3(0.07, 0.0022, 0.001), Vector3(1.735, y, z), "aq_brass")
			words(mark[0], 0.027, Vector3(1.655, y, z), Color("e2b56a"), "sign").no_depth_test = false
		else: # In wax pencil, by someone in a hurry.
			var line := box(Vector3(0.16, 0.0026, 0.0008), Vector3(1.69, y - 0.004, z), "#e8e6de r0.9")
			line.rotation.z = 0.03
			words(mark[0], 0.04, Vector3(1.68, y + 0.02, z), Color("e8e6de"), "hand").rotation.z = 0.05


func _build_works() -> void:
	# The lever, on the front at the west end.
	_lever = pivot(Vector3(-1.62, 0.66, 0.79))
	tube([Vector3.ZERO, Vector3(0, 0.36, 0.02)], 0.011, "aq_brass", _lever)
	ball(0.026, Vector3(0, 0.38, 0.021), "#15171a r0.25", _lever)
	cylinder(0.035, 0.03, Vector3.ZERO, "aq_brass", _lever).rotation.x = PI / 2.0
	# The paddle it moves, a board across the tank.
	_paddle = pivot(Vector3(-HALF.x + 0.03, 0, 0))
	box(Vector3(0.012, 0.56, HALF.y * 2.0 - 0.03), Vector3(0, 1.1, 0), "aq_brass", _paddle)
	box(Vector3(0.03, 0.03, HALF.y * 2.0 + 0.06), Vector3(0, 1.385, 0), "#15171a r0.4", _paddle)
	# The wheel that lets the water in and out.
	var shaft := pivot(Vector3(1.32, 0.5, 0.79))
	cylinder(0.016, 0.1, Vector3(0, 0, -0.03), "aq_brass", shaft).rotation.x = PI / 2.0
	_wheel = pivot(Vector3(0, 0, 0.03), shaft)
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(sin(TAU * i / 32.0), cos(TAU * i / 32.0), 0) * 0.125)
	tube(rim, 0.012, "#8c2a20 r0.35", _wheel)
	for i: int in 5:
		var a := TAU * i / 5.0
		tube([Vector3.ZERO, Vector3(sin(a), cos(a), 0) * 0.122], 0.008, "#8c2a20 r0.35", _wheel)
	ball(0.022, Vector3.ZERO, "aq_brass", _wheel)
	_pouring = loop("loop_water_tap", Vector3(1.4, 0.8, 0), -13.0, 10.0)


# --- Boats ---

func _add_boat(kind: String, at: Vector2, yaw: float, dropped: bool) -> void:
	if dropped and boats.size() >= MOST_BOATS:
		for i: int in boats.size(): # The oldest toy is taken away.
			if boats[i].kind == "toy":
				(boats[i].node as Node3D).queue_free()
				boats.remove_at(i)
				break
	var node := PoolModels.add(self, kind, _boat_paint(kind))
	node.position = Vector3(at.x, surface(at.x), at.y)
	boats.append({"kind": kind, "node": node, "at": at, "way": Vector2.ZERO, "yaw": yaw, "turn": 0.0, "fall": 0.55 if dropped else 0.0, "drop": 0.0, "lean": randf_range(-0.12, 0.12)})


var _paints: Dictionary[String, ShaderMaterial] = {}

func _boat_paint(kind: String) -> ShaderMaterial:
	if not _paints.has(kind):
		_paints[kind] = _tide()
	return _paints[kind]


## Lets a toy boat fall where the player is looking.
func drop_boat(at: Vector2) -> void:
	at = at.clamp(Vector2(-HALF.x + 0.12, -HALF.y + 0.03), Vector2(HALF.x - 0.06, HALF.y - 0.03))
	_add_boat("toy", at, randf() * TAU, true)
	fact("tide_boat")


func _sail(delta: float) -> void:
	for boat: Dictionary in boats:
		var at: Vector2 = boat.at
		var way: Vector2 = boat.way
		var water := surface(at.x)
		var under := ground(at)
		var node := boat.node as Node3D
		var floor_y := maxf(water, under + 0.005)
		if float(boat.fall) > 0.0:
			boat.drop = float(boat.drop) + 3.2 * delta
			boat.fall = maxf(float(boat.fall) - float(boat.drop) * delta, 0.0)
			node.position = Vector3(at.x, floor_y + float(boat.fall), at.y)
			node.rotation.y = boat.yaw
			if float(boat.fall) <= 0.0:
				sound("aquarium_dip" if water > under else "button", node.position, -14.0, 1.5)
				_splash(at.x, -0.012 if water > under else 0.0)
			continue
		var afloat := water > under + 0.004
		var slope := (surface(at.x + 0.03) - surface(at.x - 0.03)) / 0.06
		if afloat:
			way.x += -slope * 1.6 * delta
			way += Vector2(sin(at.y * 9.0 + boat.yaw), cos(at.x * 5.0 + float(boat.lean) * 40.0)) * 0.006 * delta
			way *= 1.0 - 0.35 * delta
			var next := at + way * delta
			for axis: int in 2: # Off walls, banks and the glass.
				var probe := at
				probe[axis] = next[axis] + signf(way[axis]) * 0.022
				if ground(probe) > water - 0.003 or absf(probe[axis]) > HALF[axis] - 0.012:
					way[axis] *= -0.4
					boat.turn = float(boat.turn) + way[1 - axis] * 6.0 + randf_range(-0.2, 0.2)
				else:
					at[axis] = next[axis]
			boat.turn = float(boat.turn) * (1.0 - 0.8 * delta)
			boat.yaw = float(boat.yaw) + float(boat.turn) * delta
			node.rotation = Vector3(0, boat.yaw, 0)
			node.rotate(Vector3.BACK, atan(slope) * 1.2)
		else: # Left where the water put it, on a street or on a roof.
			way = Vector2.ZERO
			node.rotation = Vector3(0, boat.yaw, float(boat.lean) * 2.0)
		node.position = Vector3(at.x, lerpf(node.position.y, floor_y, 1.0 - exp(-14.0 * delta)), at.y)
		boat.at = at
		boat.way = way


func _splash(x: float, much: float) -> void:
	var i := clampi(int((x + HALF.x) / (HALF.x * 2.0) * CELLS), 1, CELLS - 2)
	for k: int in [-1, 0, 1]:
		_height[clampi(i + k, 1, CELLS - 1)] += much * (1.0 if k == 0 else 0.5)


# --- Using it ---

func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look = (_look - (event as InputEventMouseMotion).screen_relative * 0.0014 * Settings.mouse_sensitivity).clamp(Vector2(-1.0, -0.4), Vector2(1.0, 0.6))
	elif event.is_action_pressed(&"fire") and _station.is_held():
		var from := _station.view.position + _station.position
		var way := _station.view.basis * Vector3.FORWARD
		var far := (surface(0.0) - from.y) / minf(way.y, -0.1)
		var at := from + way * far
		drop_boat(Vector2(at.x, at.z))


func _process(delta: float) -> void:
	var using := _station.in_use()
	var camera := get_viewport().get_camera_3d()
	if not using and (not _seen or camera == null or camera.global_position.distance_to(global_position) > AWAKE_WITHIN):
		return
	delta = minf(delta, 0.05)
	var stick := _station.stick()
	var before := _lever_at
	if using:
		wanted = clampf(wanted - stick.y * delta * 0.075, LOW, HIGH)
		_lever_at = move_toward(_lever_at, stick.x, delta * 4.2)
		var eye := Vector3(-_look.x * 0.95, 1.9, 0.98)
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.82 + _look.y, _look.x * 0.55, 0)), eye))
		if absf(stick.x) > 0.5 and absf(_lever_at - before) > 0.0 and absf(before) < 0.05:
			sound("aquarium_pool_ratchet", _lever.position, -16.0, 0.6)
	else:
		_push = lerpf(_push, 0.0, 1.0 - exp(-5.0 * delta))
		_idle -= delta
		if _idle <= 0.0: # It keeps the habit when nobody is there.
			_idle = 6.5
			push(0.85)
		_lever_at = move_toward(_lever_at, _push, delta * 2.4)
	var flow := absf(wanted - level)
	level = move_toward(level, wanted, delta * 0.075)
	if flow > 0.001 and using:
		_wheel.rotation.z -= signf(wanted - level) * delta * 2.6
		_pouring.pitch_scale = 0.62 + (level - LOW) * 0.5
		if not _pouring.playing:
			_pouring.play()
	elif _pouring.playing:
		_pouring.stop()
	_lever.rotation.z = -_lever_at * 0.5
	_paddle.position.x = -HALF.x + 0.075 + _lever_at * 0.045
	_left_over += delta
	var moved := (_lever_at - before) / maxf(delta, 0.001) * 0.016
	while _left_over >= STEP:
		_left_over -= STEP
		_step_waves(moved)
	_sail(delta)
	_climb_stairs(delta)
	_send()


## The light is always on the first dry floor. It takes the stairs.
func _climb_stairs(delta: float) -> void:
	var dry := maxi(5, ceili((level + 0.012 - STREET) / FLOOR_HIGH) + 1)
	if level < STREET:
		dry = 5
	elif dry < lit_floor:
		dry = lit_floor # It does not come down until the streets are clear.
	if dry == lit_floor:
		return
	_climb -= delta
	if _climb <= 0.0:
		_climb = 0.38
		lit_floor += signi(dry - lit_floor)
		_light_floor()
	_window.visible = _climb < 0.24


func _send() -> void:
	var from := global_transform * Vector3(-HALF.x, level, 0)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"waves", _height)
		material.set_shader_parameter(&"tide_from", from)


func capture() -> Variant:
	var toys: Array = []
	for boat: Dictionary in boats:
		if boat.kind == "toy":
			toys.append([(boat.at as Vector2).x, (boat.at as Vector2).y, boat.yaw])
	return {"level": wanted, "toys": toys, "lit": lit_floor}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	wanted = clampf(float(saved.get("level", START)), LOW, HIGH)
	level = wanted
	lit_floor = int(saved.get("lit", 5))
	_light_floor()
	for i: int in range(boats.size() - 1, -1, -1):
		if boats[i].kind == "toy":
			(boats[i].node as Node3D).queue_free()
			boats.remove_at(i)
	for toy: Array in saved.get("toys", []):
		_add_boat("toy", Vector2(toy[0], toy[1]), float(toy[2]), false)
	_send()
