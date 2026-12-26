class_name DeepWaters
extends Prop
## All the water of the waterworks, and what everything there shares: how high it
## stands, where a boat can go, ripples, wading, and what the player has done.
## `DeepWaters.of(node)` finds it. The plan is data/basement/deep_waters.json, which
## tools/floors/basement_deep.py writes. Points here are Vector2(x, z) on the plan.

signal changed(what: StringName)
## Anything that makes a ring on the water, and where.
signal rippled(at: Vector2, strength: float)
## Something the player dropped or threw went under.
signal fell_in(thing: RigidBody3D)

const DATA := "res://data/basement/deep_waters.json"
const GROUP := &"deep_waters"
const MAIN := -0.35
const LOW := -2.35
const SWIM := 1.25 # How deep a wader's feet go in deep water.
const RIPPLES := 16
const LAMPS := 16
const FLAME := Color("ffcb94")
const CLIMB := 0.45 # Seconds to get out.

static var _data: Dictionary = {}

var lock_level := MAIN
## Which gates let a boat through.
var gates: Dictionary[String, bool] = {}
## What the player has seen and done here, kept in the save.
var seen: Dictionary = {}
var done: Dictionary = {}
var engine_running := false

var _clock := 0.0
var _areas: Array[Dictionary] = []
var _banks: Array[PackedVector2Array] = []
var _near: Array[PackedVector2Array] = []
var _near_at := Vector2.INF
var _ripples := PackedVector4Array()
var _next := 0
var _extra: Dictionary[String, Vector4] = {}
var _boat := Vector4.ZERO
var _boat_shown := false
var _lock_floor: StaticBody3D
var _wet := false
var _climbing := false
var _pushing := 0.0
var _stride := 0.0
var _look := 0.0
var _under := {}


static func of(node: Node) -> DeepWaters:
	return node.get_tree().get_first_node_in_group(GROUP) as DeepWaters


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for id: String in data().gates:
		gates[id] = false
	gates["lock_top"] = true
	for i: int in RIPPLES:
		_ripples.append(Vector4(0, 0, -100, 0))
	for bank: Array in data().banks:
		_banks.append(PackedVector2Array([Vector2(bank[0], bank[1]), Vector2(bank[2], bank[3])]))
	for area: Dictionary in data().waters:
		_add_water(area)
	_swim_floors()
	_light_waters()
	_sounds()
	var floors := FloorManager.containing(self)
	floors.changed.connect(_keep_burning)
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _keep_burning())
	FloorManager.when_complete(_come_back)


## Oil lamps don't mind a power cut. Basement puts out all baked light, so this
## lights it again.
func _keep_burning() -> void:
	if not is_inside_tree(): # This floor is the one that left.
		return
	await get_tree().process_frame
	if not is_inside_tree() or Basement.of(self).power():
		return
	var root := FloorManager.containing(self).floor_root
	var lightmap := root.get_node_or_null(^"../Lightmap") as LightmapGI
	if lightmap != null and lightmap.has_meta(&"light"):
		lightmap.light_data = lightmap.get_meta(&"light")
	for light: Node in root.get_node(^"Generated/Lights").get_children():
		if light.has_meta(&"energy"):
			(light as Light3D).light_energy = light.get_meta(&"energy")


func _add_water(area: Dictionary) -> void:
	var rect := Rect2(area.rect[0], area.rect[1], area.rect[2] - area.rect[0], area.rect[3] - area.rect[1])
	var made := {"id": area.id, "rect": rect, "level": area.level, "depth": float(area.depth)}
	var mesh := PlaneMesh.new()
	mesh.size = rect.size
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/basement/deep/water.gdshader") as Shader
	paint.set_shader_parameter(&"stones", load("res://art/textures/deep_brick/color.jpg"))
	paint.set_shader_parameter(&"murk", area.clear)
	var box: Array = area.box
	paint.set_shader_parameter(&"box_min", to_global(Vector3(box[0], -3.0, box[1])))
	paint.set_shader_parameter(&"box_max", to_global(Vector3(box[2], box[4], box[3])))
	made["box"] = Rect2(box[0], box[1], box[2] - box[0], box[3] - box[1]).grow(0.3)
	if area.has("columns"):
		var grid: Array = area.columns
		paint.set_shader_parameter(&"columns", Vector4(grid[0], grid[1], grid[2], grid[3]))
		paint.set_shader_parameter(&"column_radius", grid[4])
		paint.set_shader_parameter(&"murk_color", Color(0.006, 0.014, 0.013))
	mesh.material = paint
	var plane := MeshInstance3D.new()
	plane.name = String(area.id).to_pascal_case()
	plane.mesh = mesh
	plane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle := rect.get_center()
	plane.position = Vector3(middle.x, area.y, middle.y)
	add_child(plane)
	made["paint"] = paint
	made["plane"] = plane
	_areas.append(made)


## Which lamps each water shows: the strongest in its own space.
func _light_waters() -> void:
	for area: Dictionary in _areas:
		_light_water(area)


func _light_water(area: Dictionary) -> void:
	var found: Array[Vector4] = []
	if not area.has("fixed"):
		for lamp_data: Array in data().lamps:
			var at := Vector2(lamp_data[0], lamp_data[2])
			if (area.box as Rect2).has_point(at) and lamp_data[1] > -3.0:
				var place := to_global(Vector3(lamp_data[0], lamp_data[1], lamp_data[2]))
				found.append(Vector4(place.x, place.y, place.z, lamp_data[3]))
		area["fixed"] = found
	found = (area.fixed as Array[Vector4]).duplicate()
	for extra: Vector4 in _extra.values():
		if (area.box as Rect2).has_point(Vector2(extra.x, extra.z)):
			found.push_front(extra)
	var list := PackedVector4Array(found.slice(0, LAMPS))
	area.paint.set_shader_parameter(&"lamp_count", list.size())
	list.resize(LAMPS)
	area.paint.set_shader_parameter(&"lamps", list)


## A lamp that scripts light, so the water shows it. Strength 0 takes it away.
func show_lamp(id: String, at: Vector3, strength: float) -> void:
	if strength <= 0.0:
		_extra.erase(id)
	else:
		_extra[id] = Vector4(at.x, at.y, at.z, strength)
	_light_waters()


## The same for a lamp that moves on one water, which costs less.
func move_lamp(water: String, id: String, at: Vector3, strength: float) -> void:
	if strength <= 0.0 and not _extra.has(id):
		return
	if strength <= 0.0:
		_extra.erase(id)
	else:
		_extra[id] = Vector4(at.x, at.y, at.z, strength)
	_light_water(area_named(water))


## Deep water holds waders up. The lock's bottom rises and falls with it.
func _swim_floors() -> void:
	for id: String in ["cistern", "lock"]:
		var rect: Rect2 = area_named(id).rect
		var body := StaticBody3D.new()
		body.name = "Swim" + id.to_pascal_case()
		Blocks.add_shape(body, "Shape", Vector3(rect.size.x, 0.2, rect.size.y), Vector3(0, -0.1, 0))
		body.position = Vector3(rect.get_center().x, MAIN - SWIM, rect.get_center().y)
		add_child(body)
		if id == "lock":
			_lock_floor = body


func set_lock_level(level: float) -> void:
	lock_level = level
	(area_named("lock").plane as Node3D).position.y = level
	_lock_floor.position.y = maxf(level - SWIM, -2.95)


func _sounds() -> void:
	for at: Vector3 in [Vector3(0, 0, 12), Vector3(-30, 0, 12), Vector3(-18, 0, -8), Vector3(26, 0, 12), Vector3(-45, 0, -8), Vector3(0, 0, -22), Vector3(28, 0, -6), Vector3(45, 0, -14), Vector3(33, -2, 28), Vector3(-32, 0, 24)]:
		loop("loop_deep_water", at, -13.0, 16.0).play(randf() * 8.0)
	loop("loop_deep_cistern", Vector3(36.5, 2, -10.8), -10.0, 30.0).play()


# ---- What a boat asks

func area_named(id: String) -> Dictionary:
	for area: Dictionary in _areas:
		if area.id == id:
			return area
	return {}


func area_at(at: Vector2) -> Dictionary:
	for area: Dictionary in _areas:
		if (area.rect as Rect2).has_point(at):
			return area
	return {}


## Height of the water there above this storey's floor, or NAN where it is dry.
func level_at(at: Vector2) -> float:
	var area := area_at(at)
	return NAN if area.is_empty() else level_of(area)


func level_of(area: Dictionary) -> float:
	return lock_level if area.level == "lock" else (LOW if area.level == "low" else MAIN)


## How far to move a round thing so it no longer overlaps a bank, column or gate.
func push(at: Vector2, radius: float) -> Vector2:
	if at.distance_squared_to(_near_at) > 1.0:
		_near_at = at
		_near = _banks.filter(func(bank: PackedVector2Array) -> bool:
			return Geometry2D.get_closest_point_to_segment(at, bank[0], bank[1]).distance_squared_to(at) < 20.0)
	var moved := at
	for bank: PackedVector2Array in _near:
		moved += _away(moved, Geometry2D.get_closest_point_to_segment(moved, bank[0], bank[1]), radius)
	for id: String in gates:
		if not gates[id]:
			var gate: Array = data().gates[id]
			moved += _away(moved, Geometry2D.get_closest_point_to_segment(moved, Vector2(gate[0], gate[1]), Vector2(gate[2], gate[3])), radius)
	for column: Array in data().columns:
		moved += _away(moved, Vector2(column[0], column[1]), radius + column[2])
	return moved - at


static func _away(at: Vector2, from: Vector2, radius: float) -> Vector2:
	var off := at - from
	var far := off.length()
	return off / far * (radius - far) if far < radius and far > 0.0001 else Vector2.ZERO


func ripple(at: Vector2, strength: float) -> void:
	_ripples[_next] = Vector4(at.x, at.y, _clock, strength)
	_next = (_next + 1) % RIPPLES
	rippled.emit(at, strength)
	for area: Dictionary in _areas:
		area.paint.set_shader_parameter(&"ripples", _ripples)


func show_boat(at: Vector2, heading: Vector2) -> void:
	_boat = Vector4(at.x, at.y, heading.x, heading.y)
	for area: Dictionary in _areas:
		var near := (area.rect as Rect2).grow(2.5).has_point(at)
		area.paint.set_shader_parameter(&"boat_there", 1.0 if near else 0.0)
		if near:
			area.paint.set_shader_parameter(&"boat", _boat)


## Where the boat is and which way it points, as x, z and x, z.
func boat_place() -> Vector4:
	return _boat


func landing(id: String) -> Dictionary:
	for one: Dictionary in data().landings:
		if one.id == id:
			return one
	return {}


# ---- Things done here

func note(what: String, value: Variant = true) -> void:
	done[what] = value
	changed.emit(StringName(what))


func count(prefix: String) -> int:
	return done.keys().filter(func(key: String) -> bool: return key.begins_with(prefix)).size()


# ---- The player in the water

func _process(delta: float) -> void:
	_clock += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	for area: Dictionary in _areas:
		var near := (area.rect as Rect2).grow(45.0).has_point(eye)
		if near:
			area.paint.set_shader_parameter(&"now", _clock)


## What the player drops in the water splashes, slows down and sinks.
func _catch_loose() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"loose_things"):
		var thing := node as RigidBody3D
		if thing == null or thing.has_meta(&"sunk") or thing.sleeping:
			continue
		var local := to_local(thing.global_position)
		var at := Vector2(local.x, local.z)
		var level := level_at(at)
		if is_nan(level) or local.y > level or local.y < level - 1.0:
			continue
		var speed := thing.linear_velocity.length()
		thing.set_meta(&"sunk", true)
		thing.linear_velocity *= 0.3
		thing.linear_damp = 5.0
		thing.angular_damp = 5.0
		sound("deep_plop", Vector3(local.x, level, local.z), clampf(-16.0 + speed * 1.6, -16.0, -3.0), randf_range(0.85, 1.05))
		ripple(at, clampf(0.4 + speed * 0.14, 0.5, 1.6))
		fell_in.emit(thing)


func _physics_process(delta: float) -> void:
	_catch_loose()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_notice_room(player)
	if player.station != null or player.frozen or _climbing:
		_wet = false
		return
	var local := to_local(player.global_position)
	var at := Vector2(local.x, local.z)
	var level := level_at(at)
	var deep := level - local.y if not is_nan(level) else -1.0
	var wet := deep > 0.12 and deep < 3.4
	if wet and not _wet and player.velocity.y < -0.5:
		sound("deep_splash", local, -4.0, randf_range(0.92, 1.05))
		ripple(at, 1.6)
		Captions.say(self, "Walk at the bank to climb out.", 3.0)
	_wet = wet
	if not wet:
		_pushing = 0.0
		return
	# Water holds back.
	var hold := 1.0 - clampf(deep, 0.0, 1.0) * 5.0 * delta
	player.velocity.x *= hold
	player.velocity.z *= hold
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_stride += speed * delta
	if _stride > 0.8:
		_stride = 0.0
		sound("deep_wade", local, -12.0, randf_range(0.85, 1.15))
		ripple(at, 0.7)
	var input := Input.get_vector(&"left", &"right", &"forward", &"back")
	if input.length() > 0.5 and speed < 1.0:
		_pushing += delta
	else:
		_pushing = maxf(_pushing - delta, 0.0)
	if _pushing > 0.18:
		_climb(player, Vector3(input.x, 0, input.y).rotated(Vector3.UP, player.yaw).normalized(), level)


## Lifts the player onto a bank they walk against.
func _climb(player: Player, way: Vector3, level: float) -> void:
	var space := get_world_3d().direct_space_state
	var top := global_position.y + level + (2.6 if level < MAIN - 0.05 else 0.7)
	for ahead: float in [0.55, 0.8]:
		var spot := player.global_position + way * ahead
		var query := PhysicsRayQueryParameters3D.create(Vector3(spot.x, top, spot.z), Vector3(spot.x, global_position.y + level - 0.1, spot.z), 1, [player.get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.7 or not stands(hit.position):
			continue
		_climbing = true
		_pushing = 0.0
		player.frozen = true
		sound("deep_climb", to_local(player.global_position), -8.0)
		ripple(Vector2(player.global_position.x, player.global_position.z), 1.0)
		var from := player.global_position
		var to: Vector3 = hit.position + Vector3.UP * 0.03
		var middle := Vector3(from.x, to.y, from.z)
		var tween := create_tween()
		tween.tween_method(func(part: float) -> void:
			player.place(from.lerp(middle, minf(part * 1.6, 1.0)).lerp(middle.lerp(to, maxf(part * 1.6 - 0.6, 0.0)), part)), 0.0, 1.0, CLIMB * (1.0 + (to.y - from.y) * 0.3))
		tween.finished.connect(func() -> void:
			player.place(to)
			player.frozen = false
			_climbing = false)
		return


func _exit_tree() -> void:
	if _climbing: # Swapped away in the middle of it.
		_climbing = false
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			player.frozen = false


## True if a person can stand there without touching anything.
func stands(at: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = Player.RADIUS - 0.02
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform.origin = at + Vector3.UP * 0.92
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _notice_room(player: Player) -> void:
	var local := to_local(player.global_position)
	var storey := 1 if local.y > -3.4 else 0
	if storey == 0 and local.y < -6.0:
		_see("chamber")
		return
	for room: Dictionary in data().rooms:
		if int(room.storey) == storey and local.x >= room.rect[0] and local.x <= room.rect[2] and local.z >= room.rect[1] and local.z <= room.rect[3]:
			_see(room.id)
			return
	if not area_at(Vector2(local.x, local.z)).is_empty():
		_see("cistern")


func _see(id: String) -> void:
	if not seen.has(id):
		seen[id] = true
		changed.emit(&"seen")


# ---- Saving

func capture() -> Dictionary:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var under := {}
	# Game puts nobody below the lowest storey, so the chamber has to do it.
	if player != null and FloorManager.containing(self).floor_root != null and to_local(player.global_position).y < -4.3:
		under = {"at": [player.global_position.x, player.global_position.y, player.global_position.z]}
	return {"seen": seen.keys(), "done": done.duplicate(), "sluice": gates.sluice, "under": under}


func restore(state: Dictionary) -> void:
	for id: String in state.get("seen", []):
		seen[id] = true
	done = (state.get("done", {}) as Dictionary).duplicate()
	gates.sluice = bool(state.get("sluice", false))
	_under = state.get("under", {})


func _come_back() -> void:
	if _under.is_empty():
		return
	var game := FloorManager.containing(self).get_parent() as Game
	while is_inside_tree() and not game.playing:
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := Vector3(_under.at[0], _under.at[1], _under.at[2])
	_under = {}
	if player != null and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.6:
		player.place(at + Vector3.UP * 0.02)
