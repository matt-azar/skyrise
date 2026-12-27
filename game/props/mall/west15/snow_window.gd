extends Prop
## The winter window. A button inside the shop makes it snow for a while.

const SECONDS := 26.0
const FLAKES := 70
const ROOM := Vector3(1.1, 1.9, 2.9)

var _left := 0.0
var _tree: Node3D
var _flakes: MultiMesh
var _places: PackedVector3Array = []
var _music: AudioStreamPlayer3D
var _star: OmniLight3D


func _ready() -> void:
	_tree = pivot(Vector3(0.0, 0.32, 0.75))
	for i: int in 4:
		var wide := 0.44 - i * 0.09
		lathe([Vector2(0, 0), Vector2(wide, 0.0), Vector2(wide * 0.94, 0.03), Vector2(0.05, 0.46), Vector2(0, 0.48)], Vector3(0, 0.16 + i * 0.32, 0), "#e8ecf4 r0.7", _tree)
		for j: int in 22: # Boughs droop past each tier's edge, long and short in turn.
			var b := j * TAU / 22.0 + i * 0.9
			var long := 0.13 if j % 2 == 0 else 0.09
			var bough := lathe([Vector2(0, 0), Vector2(0.032, 0.015), Vector2(0.018, long * 0.55), Vector2(0, long)], Vector3(cos(b) * (wide - 0.06), 0.2 + i * 0.32 + 0.012 * (j % 3), sin(b) * (wide - 0.06)), "#f4f7ff r0.8", _tree)
			bough.rotation = Vector3(0, -b, -1.85)
		for j: int in 6:
			var a := j * TAU / 6.0 + i * 0.6
			ball(0.034, Vector3(cos(a) * wide * 0.9, 0.17 + i * 0.32, sin(a) * wide * 0.9), ["#d86c9c r0.15 m0.4", "#f0b040 r0.15 m0.6", "#1f8a86 r0.15 m0.4"][(i + j) % 3], _tree)
	cylinder(0.05, 0.18, Vector3(0, 0.09, 0), "#4a2246 r0.5", _tree)
	ball(0.06, Vector3(0, 1.62, 0), "#ffd890 g1.6", _tree)
	_star = lamp(Vector3(0.1, 1.9, 0.75), Color("bcd0ff"), 0.35, 2.6)
	_flakes = MultiMesh.new()
	_flakes.transform_format = MultiMesh.TRANSFORM_3D
	_flakes.mesh = Shapes.sphere(Vector3.ONE * 0.022, Blocks.material("#f4f6ff r0.8 g0.35"), 6)
	_flakes.instance_count = FLAKES
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = _flakes
	batch.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	batch.custom_aabb = AABB(Vector3(-ROOM.x / 2.0, 0.3, -ROOM.z / 2.0), ROOM + Vector3.UP * 0.4)
	add_child(batch)
	for i: int in FLAKES: # They lie on the ground until somebody asks.
		_places.append(Vector3(randf_range(-0.5, 0.5) * ROOM.x, 0.325, randf_range(-0.5, 0.5) * ROOM.z))
		_flakes.set_instance_transform(i, Transform3D(Basis.IDENTITY, _places[i]))
	_music = loop("loop_mall_w15_snow", Vector3(-0.6, 1.2, 0), -10.0, 18.0)
	set_process(false)


## The button sits on the back of the window bed, inside the shop.
func start() -> void:
	if _left <= 0.0:
		_music.play()
	_left = SECONDS
	set_process(true)


func is_snowing() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_left -= delta
	_tree.rotation.y += delta * 0.5 * clampf(_left, 0.0, 1.0)
	_star.light_energy = 0.35 + 0.35 * clampf(_left, 0.0, 1.0)
	var settled := true
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in FLAKES:
		var at := _places[i]
		at.y -= delta * (0.22 + 0.16 * (i % 5) / 4.0)
		if at.y < 0.325:
			if _left > 3.0:
				at = Vector3(randf_range(-0.5, 0.5) * ROOM.x, 0.4 + ROOM.y * (1.0 if _left < SECONDS - 5.0 else randf()), randf_range(-0.5, 0.5) * ROOM.z)
			else:
				at.y = 0.325
		else:
			settled = false
			at.x = clampf(at.x + sin(now * 1.3 + i) * delta * 0.07, -ROOM.x / 2.0, ROOM.x / 2.0)
		_places[i] = at
		_flakes.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	if _left <= 0.0:
		_music.stop()
		if settled:
			set_process(false)
