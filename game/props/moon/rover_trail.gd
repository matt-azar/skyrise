class_name MoonRoverTrail
extends Prop
## What is left in the dust: the rover's tracks, the visitor's boot prints, and the grains
## that fly from both. Each kind is one MultiMesh, drawn in one go. The oldest marks go first.

const STEPS := 1700 ## Pieces of track, each under both wheels: about a kilometer.
const STEP := 0.6
const KEPT := 900 ## How many of them are saved.
const HALF_TRACK := 0.92
const HALF_WIDE := 0.15
const PRINTS := 400
const GRAINS := 1600
const BOOT := Vector2(0.066, 0.33)
const FAST := 0.9 # Coming down slower than this raises nothing.

## Every piece of track in order: x, z, the way it runs, and 1 if it joins the one before.
var path: Array[Vector4] = []

var _tracks: MultiMesh
var _prints: MultiMesh
var _dust: MultiMesh
var _dust_look: ShaderMaterial
var _laid := 0
var _printed := 0
var _grain := 0
var _now := 1.0
var _busy_until := 0.0
var _run := 0.0
var _left_foot := false
var _base: MoonBase
var _player: Player
var _land: ShaderMaterial
var _looks: Array[ShaderMaterial] = []


func _ready() -> void:
	remember()
	_dust_look = ShaderMaterial.new()
	_dust_look.shader = load("res://game/props/moon/rover_dust.gdshader")
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	_dust = _many("Dust", puff, _dust_look, GRAINS)
	_dust.visible_instance_count = GRAINS
	set_process(false)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_inside_tree():
		return
	_base = MoonBase.of(self)
	var ground := get_parent().get_node_or_null(^"Ground") as MoonGround
	if _base == null or ground == null:
		return
	var land := (ground.get_node(^"Land").get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	_land = land
	_looks = [_look(land, false), _look(land, true)]
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.timeout.connect(_follow_light)
	add_child(clock)
	clock.start()
	for look: ShaderMaterial in _looks:
		var is_boots: bool = look.get_shader_parameter(&"boots")
		var made := _many("Prints" if is_boots else "Tracks", _strip(), look, PRINTS if is_boots else STEPS * 2)
		if is_boots:
			_prints = made
		else:
			_tracks = made
	_dust_look.set_shader_parameter(&"near_map", land.get_shader_parameter(&"near_map"))
	_dust_look.set_shader_parameter(&"middle", MoonBase.middle)
	MoonBase.outdoors(self, false)
	var kept := path.duplicate()
	path.clear()
	for piece: Vector4 in kept:
		_lay(piece)
	_player = _base.player()
	if _player != null:
		_player.stepped.connect(_on_step)
		_player.landed.connect(_on_landed)
		_player.hopped.connect(_on_hopped)


## Marks of another kind that lie on the ground and in its light, `count` of them at most. Null before the
## floor is complete. Lay each with `press`.
func marks(id: String, shader: String, count: int) -> MultiMesh:
	if _land == null:
		return null
	var look := ShaderMaterial.new()
	look.shader = load(shader)
	for value: StringName in [&"heights", &"near_map", &"detail"]:
		look.set_shader_parameter(value, _land.get_shader_parameter(value))
	look.set_shader_parameter(&"middle", MoonBase.middle)
	look.render_priority = -1 # Tracks go over them.
	_looks.append(look)
	var made := _many(id, _strip(), look, count)
	MoonBase.outdoors(self, false)
	return made


func _look(land: ShaderMaterial, boots: bool) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/moon/rover_tracks.gdshader")
	made.set_shader_parameter(&"heights", land.get_shader_parameter(&"heights"))
	made.set_shader_parameter(&"near_map", land.get_shader_parameter(&"near_map"))
	made.set_shader_parameter(&"detail", land.get_shader_parameter(&"detail"))
	made.set_shader_parameter(&"middle", MoonBase.middle)
	made.set_shader_parameter(&"boots", boots)
	made.render_priority = 1 if boots else 0
	return made


func _many(id: String, mesh: Mesh, look: Material, count: int) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	made.mesh = mesh
	made.instance_count = count
	made.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.name = id
	shown.multimesh = made
	shown.material_override = look
	shown.top_level = true # Its matrices say more than a place.
	shown.custom_aabb = AABB(Vector3(-310, -60, -310) + MoonBase.middle, Vector3(620, 160, 620))
	add_child(shown)
	shown.global_transform = Transform3D.IDENTITY
	return made


## Two pieces long, so that it bends with the ground.
static func _strip() -> Mesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for z: float in [0.0, 0.5, 1.0]:
		for x: float in [-1.0, 1.0]:
			points.append(Vector3(x, 0, z))
			normals.append(Vector3.UP)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4])
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return made


## The Earthrise changes the light on the land, and the marks lie in it.
func _follow_light() -> void:
	for id: StringName in [&"dusk", &"earthlit", &"glimmer"]:
		var now: Variant = _land.get_shader_parameter(id)
		if now != null and now != _looks[0].get_shader_parameter(id):
			for look: ShaderMaterial in _looks:
				look.set_shader_parameter(id, now)


# Tracks


## Called while the back wheels roll. `way` is the rover's heading, `firm` whether they press.
func roll(at: Vector3, way: Vector3, firm: bool) -> void:
	var here := at - MoonBase.middle
	var last := path[-1] if not path.is_empty() else Vector4(INF, INF, 0, 0)
	var away := Vector2(here.x - last.x, here.z - last.y).length()
	if not firm:
		_run = -1.0
		return
	if away < STEP and _run >= 0.0:
		return
	_lay(Vector4(here.x, here.z, atan2(way.x, way.z), 1.0 if _run >= 0.0 and away < STEP * 3.0 else 0.0))
	_run = maxf(_run, 0.0)


func _lay(piece: Vector4) -> void:
	path.append(piece)
	if path.size() > STEPS:
		path.remove_at(0)
	if piece.w < 0.5 or path.size() < 2 or _tracks == null:
		return
	var last := path[-2]
	var side := Vector2(cos(piece.z), -sin(piece.z))
	var side_last := Vector2(cos(last.z), -sin(last.z))
	var here := Vector2(piece.x, piece.y)
	var there := Vector2(last.x, last.y)
	_run += here.distance_to(there)
	for hand: float in [-HALF_TRACK, HALF_TRACK]:
		_press(_tracks, _laid % (STEPS * 2), there + side_last * hand, here + side * hand, side_last * HALF_WIDE, side * HALF_WIDE, 0.92, fmod(_run, 63.0))
		_laid += 1
	_tracks.visible_instance_count = mini(_laid, STEPS * 2)


func _press(into: MultiMesh, which: int, a: Vector2, b: Vector2, side_a: Vector2, side_b: Vector2, deep: float, along: float) -> void:
	press(into, which, a, b, side_a, side_b, Color(deep, along, 0, 0))


## One mark from `a` to `b`, reaching `side_a` and `side_b` to either hand there.
static func press(into: MultiMesh, which: int, a: Vector2, b: Vector2, side_a: Vector2, side_b: Vector2, about: Color) -> void:
	into.set_instance_transform(which, Transform3D(Vector3(a.x, a.y, b.x), Vector3(b.y, side_a.x, side_a.y), Vector3(side_b.x, side_b.y, 0), Vector3.ZERO))
	into.set_instance_custom_data(which, about)


func tracks_laid() -> int:
	return _laid


# Boots


func prints_made() -> int:
	return _printed


func _on_foot() -> bool:
	return _prints != null and _player.station == null and _player.seat == null and _base.is_outside() \
			and absf(_player.global_position.y - MoonGround.height(_player.global_position)) < 0.25


func _on_step(fast: float) -> void:
	if not _on_foot():
		return
	_left_foot = not _left_foot
	_print(1.0 if _left_foot else -1.0)
	if fast > 3.0: # Running kicks it forward.
		puff(_player.global_position, _player.velocity * 0.45 + Vector3.UP * 0.5, 0.45, 12, 0.05)


func _on_hopped() -> void:
	if _on_foot():
		puff(_player.global_position, Vector3.UP * 0.35, 0.7, 20, 0.05)


func _on_landed(fast: float) -> void:
	if fast < FAST or not _on_foot():
		return
	_print(1.0)
	_print(-1.0)
	puff(_player.global_position, _player.velocity * 0.3 + Vector3.UP * fast * 0.16, 0.35 + fast * 0.3, 36, 0.06)


func _print(hand: float) -> void:
	var moving := Vector3(_player.velocity.x, 0, _player.velocity.z)
	var yaw := atan2(moving.x, moving.z) if moving.length() > 0.6 else _player.yaw + PI
	var here := _player.global_position - MoonBase.middle
	print_at(Vector2(here.x, here.z), yaw, hand)


## One boot beside a point: 1 is the left, -1 the right.
func print_at(at: Vector2, yaw: float, hand: float) -> void:
	var way := Vector2(sin(yaw), cos(yaw)).rotated(-0.12 * hand)
	var side := Vector2(way.y, -way.x)
	var middle := at + side * hand * 0.11
	_press(_prints, _printed % PRINTS, middle - way * BOOT.y / 2.0, middle + way * BOOT.y / 2.0, side * BOOT.x, side * BOOT.x, 0.95, 0.0)
	_printed += 1
	_prints.visible_instance_count = mini(_printed, PRINTS)


# Dust


## Throws some grains up. `wild` is how far their speeds differ, in m/s.
func puff(at: Vector3, speed: Vector3, wild: float, count: int, size := 0.14) -> void:
	for i: int in count:
		var way := speed + Vector3(randfn(0.0, 0.5), absf(randfn(0.0, 0.4)), randfn(0.0, 0.5)) * wild
		_throw(at + Vector3(randf_range(-0.12, 0.12), 0.02, randf_range(-0.12, 0.12)), way, size * randf_range(0.6, 1.5))


func _throw(at: Vector3, speed: Vector3, size: float) -> void:
	# It flies until it is back on the ground where it comes down, more or less.
	var life := (speed.y + sqrt(speed.y * speed.y + 0.1)) / MoonBase.GRAVITY
	var end := at + speed * life
	var drop := clampf(at.y - MoonGround.height(end), -1.0, 3.0)
	life = (speed.y + sqrt(maxf(speed.y * speed.y + 2.0 * MoonBase.GRAVITY * drop, 0.0))) / MoonBase.GRAVITY
	life = clampf(life, 0.15, 5.0)
	_dust.set_instance_transform(_grain, Transform3D(speed, Vector3(size, life, 0), Vector3.ZERO, at))
	_dust.set_instance_custom_data(_grain, Color(_now + randf() * 0.016, 0, 0, 0))
	_grain = (_grain + 1) % GRAINS
	_busy_until = maxf(_busy_until, _now + life + 0.1)
	set_process(true)


func _process(delta: float) -> void:
	_now += delta
	_dust_look.set_shader_parameter(&"now", _now)
	if _base != null:
		_dust_look.set_shader_parameter(&"daylight", _base.daylight)
	if _now > _busy_until:
		set_process(false)


# Memory


func capture() -> Variant:
	var kept: Array[int] = []
	for piece: Vector4 in path.slice(-KEPT):
		kept.append_array([roundi(piece.x * 50.0), roundi(piece.y * 50.0), roundi(piece.z * 200.0), int(piece.w)])
	return {"path": kept}


func restore(state: Variant) -> void:
	var kept: Array = state.get("path", [])
	path.clear()
	for i: int in range(0, kept.size() - 3, 4):
		path.append(Vector4(float(kept[i]) / 50.0, float(kept[i + 1]) / 50.0, float(kept[i + 2]) / 200.0, float(kept[i + 3])))
	if _tracks != null: # Restored after the floor was complete.
		_laid = 0
		_run = 0.0
		var again := path.duplicate()
		path.clear()
		for piece: Vector4 in again:
			_lay(piece)
