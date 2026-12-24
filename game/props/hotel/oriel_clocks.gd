class_name HotelOrielClocks
extends HotelStory
## Mr. Oriel's forty clocks. From the corridor they can be heard ticking. They
## stop when the player comes in, all at the same time, and go on when one of
## them is wound. The origin is the middle of the room, on the floor.

const MATERIALS: Array[String] = ["hotel_walnut", "hotel_brass", "marble_black", "#2c4a3c r0.4", "#5a2a22 r0.4"]

## Half the room's width and where the walls run, from the origin.
@export var half_width := 2.89
@export var north := -2.2
@export var south := 2.0

var running := true

var _spots: Array[Transform3D] = []
var _sizes: Array[float] = []
var _hours: MultiMesh
var _minutes: MultiMesh
var _bobs: MultiMesh
var _swingers: Array[int] = []
var _offsets: Array[float] = []
var _ticking: AudioStreamPlayer3D
var _clock := 0.0
var _hand_clock := 0.0


func _ready() -> void:
	_lay_out()
	await FloorManager.breathe(self)
	await _build_faces()
	await FloorManager.breathe(self)
	_hours = _hands(Vector3(0.09, 0.5, 0.012), 0.42, "#1a1614 r0.5")
	await FloorManager.breathe(self)
	_minutes = _hands(Vector3(0.055, 0.78, 0.012), 0.42, "#1a1614 r0.5")
	await FloorManager.breathe(self)
	_bobs = _hands(Vector3(0.05, 1.0, 0.02), 0.0, "hotel_gold", _swingers.size())
	await FloorManager.breathe(self)
	_ticking = loop("loop_hotel_clocks", Vector3(0, 1.6, 0), -5.0, 13.0)
	begin_story()
	_show_time(7.4)
	_swing_bobs(0.0)
	set_process(false)
	FloorManager.when_complete(_ticking.play)


## Seventeen over the bed and twenty-three along the other wall, all sizes,
## clear of the picture, the bell pull, the mirror and the safe.
func _lay_out() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for side: float in [-1.0, 1.0]:
		var used: Array[Vector3] = []
		var keep_off: Array[Rect2] = [Rect2(-0.5, 1.6, 1.0, 0.8), Rect2(1.35, 1.9, 0.5, 0.9)]
		if side > 0:
			keep_off = [Rect2(0.62, 1.3, 0.96, 0.52), Rect2(1.9, 1.1, 0.5, 0.52)]
		var wanted := 17 if side < 0 else 23
		var end := south if side < 0 else south + 2.6
		for i: int in 3000:
			if used.size() >= wanted:
				break
			var radius := random.randf_range(0.18, 0.25) if used.size() < 5 else random.randf_range(0.07, 0.16)
			var at := Vector2(random.randf_range(north + 0.25, end - 0.2), random.randf_range(1.45, 2.65))
			if at.y + radius > 2.76 or at.y - radius < 1.33:
				continue
			if keep_off.any(func(area: Rect2) -> bool: return area.grow(radius + 0.02).has_point(at)) \
					or used.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < other.z + radius + 0.04):
				continue
			used.append(Vector3(at.x, at.y, radius))
			_spots.append(Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * half_width, at.y, at.x)))
			_sizes.append(radius)
			_offsets.append(random.randf_range(-0.12, 0.12))
			if i % 3 == 0 and at.y - radius > 1.75 and not used.slice(0, -1).any(func(other: Vector3) -> bool: return absf(other.x - at.x) < other.z + 0.04 and other.y < at.y and other.y > at.y - radius * 3.2):
				_swingers.append(_spots.size() - 1)


func size_of_collection() -> int:
	return _spots.size()


func _build_faces() -> void:
	var tools: Dictionary[String, SurfaceTool] = {}
	for i: int in _spots.size():
		var radius := _sizes[i]
		var body := MATERIALS[i % MATERIALS.size()]
		var flat := _spots[i] * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		var rim := PackedVector2Array([Vector2(radius, 0), Vector2(radius, 0.03), Vector2(radius * 0.94, 0.045), Vector2(radius * 0.88, 0.04), Vector2(radius * 0.86, 0.026)])
		if i % 5 == 2: # Eight sides, stepped.
			_add(tools, body, Shapes.lathe(PackedVector2Array([Vector2(radius * 1.12, 0), Vector2(radius * 1.12, 0.018), Vector2(radius, 0.02)]), null, 8), flat)
		_add(tools, body, Shapes.lathe(rim, null, 28), flat)
		_add(tools, "hotel_china", Shapes.lathe(PackedVector2Array([Vector2(radius * 0.87, 0.028), Vector2(0, 0.028)]), null, 28), flat)
		for mark: int in 12:
			var long := mark % 3 == 0
			var stroke := BoxMesh.new()
			stroke.size = Vector3(radius * (0.05 if long else 0.025), radius * (0.17 if long else 0.1), 0.002)
			_add(tools, "marble_black", stroke, _spots[i] * Transform3D(Basis(Vector3.BACK, -TAU * mark / 12.0), Vector3(sin(TAU * mark / 12.0), cos(TAU * mark / 12.0), 0) * radius * 0.74 + Vector3(0, 0, 0.0285)))
		await FloorManager.breathe(self)
	var mesh := ArrayMesh.new()
	for id: String in tools:
		tools[id].commit(mesh)
	part(mesh, Vector3.ZERO)


func _add(tools: Dictionary[String, SurfaceTool], id: String, shape: Mesh, at: Transform3D) -> void:
	if not tools.has(id):
		tools[id] = SurfaceTool.new()
		tools[id].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[id].set_material(Blocks.material(id))
	var arrays := Shapes.arrays_of(shape)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	var plain := LooseMesh.of(arrays)
	tools[id].append_from(plain, 0, at)


## One hand for every clock. Its shape is measured in the clock's radius.
func _hands(size: Vector3, lift: float, material: String, how_many := -1) -> MultiMesh:
	var bar := Blocks.box_mesh(size, material)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bar
	many.instance_count = _spots.size() if how_many < 0 else how_many
	many.custom_aabb = AABB(Vector3(-half_width, 0.5, north), Vector3(half_width * 2, 2.5, south - north + 2.6))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta(&"lift", lift)
	add_child(node)
	return many


## Turns every hand to an hour of the day, with each clock's own error if they run.
func _show_time(hours: float) -> void:
	for i: int in _spots.size():
		var own := hours + (_offsets[i] if running else 0.0)
		_turn(_hours, i, own / 12.0, 0.2, 0.031)
		_turn(_minutes, i, own, 0.32, 0.034)


func _turn(many: MultiMesh, i: int, turns: float, out: float, deep: float) -> void:
	var radius := _sizes[i]
	var basis_ := Basis(Vector3.BACK, -TAU * fposmod(turns, 1.0))
	many.set_instance_transform(i, _spots[i] * Transform3D(basis_.scaled_local(Vector3(radius, radius, 0.2)), basis_ * Vector3(0, radius * out, 0) + Vector3(0, 0, deep)))


func _swing_bobs(amount: float) -> void:
	for i: int in _swingers.size():
		var which := _swingers[i]
		var radius := _sizes[which]
		var tilt := Basis(Vector3.BACK, 0.28 * amount * sin(_clock * (4.0 + i * 0.4) + i))
		_bobs.set_instance_transform(i, _spots[which] * Transform3D(tilt.scaled_local(Vector3(radius * 0.6, radius * 0.9, 0.3)), tilt * Vector3(0, -radius * 1.3, 0) + Vector3(0, 0, 0.012)))


static func now() -> float:
	var time := Time.get_time_dict_from_system()
	return float(time.hour) + float(time.minute) / 60.0


## Every one of them stops, at the minute the player came in.
func _entered(_visit: bool) -> void:
	running = false
	_ticking.stop()
	set_process(false)
	_show_time(now())
	if tally("stops") == 1:
		Captions.say(self, "They were all going a moment ago.", 3.0)


func _left() -> void:
	if not running:
		running = true
		_ticking.play()
	set_process(false)


## Called by the clock on the table.
func wind() -> void:
	if running:
		return
	running = true
	_ticking.play()
	_show_time(now())
	Facts.put("hotel.clocks")
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	_swing_bobs(1.0)
	_hand_clock += delta
	if _hand_clock > 5.0:
		_hand_clock = 0.0
		_show_time(now())
