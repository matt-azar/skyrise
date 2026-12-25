class_name MobyDeepDress
extends Node3D
## The diving dress while it is worn: the front port of the helmet around the
## player's sight, their breath, and the bubbles it leaves.

const NEAR := 0.1 ## How far before the eyes the port is.
const EXHALE := 2.35 ## Seconds into the breathing sound.
const BUBBLES := 18
const RISES := 3.0 ## Seconds a bubble lasts.

## Put on in a dry room, ahead of the water.
var chosen := false
var on := false

var _port: MeshInstance3D
var _shape := Vector2.ZERO
var _breath: AudioStreamPlayer
var _bubbles: MultiMeshInstance3D
var _from: Array[Vector3] = []
var _age := RISES
var _said := false
var _before := 0.0


func _ready() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("8a6231")
	metal.metallic = 0.55
	metal.roughness = 0.42
	metal.emission_enabled = true
	metal.emission = Color("120c05")
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.disable_fog = true
	_port = MeshInstance3D.new()
	_port.material_override = metal
	_port.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_port.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_port.hide()
	add_child(_port)
	Sounds.set_up()
	_breath = AudioStreamPlayer.new()
	_breath.stream = Sounds.stream("loop_moby_deep_dress")
	_breath.volume_db = -15.0
	add_child(_breath)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3.ONE, Blocks.material("#a9d6d8 r0.1 a0.35"), 10)
	many.instance_count = BUBBLES
	many.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_bubbles = MultiMeshInstance3D.new()
	_bubbles.multimesh = many
	_bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubbles.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_bubbles.top_level = true
	_bubbles.hide()
	add_child(_bubbles)
	_from.resize(BUBBLES)
	set_process(false)


func wear(now: bool) -> void:
	if now == on:
		return
	on = now
	_breath.playing = on
	Sounds.play(self, "moby_deep_dress", Vector3.ZERO, -8.0)
	get_tree().call_group(MobyDeepRack.GROUP, &"show_dresses", on)
	if on:
		_port.position.y = 0.32
		_port.show()
		set_process(true)
	else:
		chosen = false


## Says once how to move, the first time there is water to move in.
func explain(player: Player) -> void:
	if _said or player.station != null or player.seat != null:
		return
	_said = true
	player.hint_changed.emit("Hold [Space]  Rise")
	await get_tree().create_timer(7.0).timeout
	if is_inside_tree() and is_instance_valid(player) and player.station == null and player.seat == null:
		player.hint_changed.emit("")


func _process(delta: float) -> void:
	var player := MobyDeep.player_near(self)
	if player == null:
		return
	var camera := player.camera
	global_transform = camera.global_transform
	_port.position.y = move_toward(_port.position.y, 0.0 if on else 0.32, delta * 0.7)
	_port.visible = player.station == null and (on or _port.position.y < 0.32)
	if not on and _port.position.y >= 0.32 and _age >= RISES:
		set_process(false)
		_bubbles.hide()
		return
	var room := get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(camera.fov) / 2.0) * NEAR
	var shape := Vector2(high * room.x / maxf(room.y, 1.0), high)
	if shape.distance_to(_shape) > 0.0005 and player.station == null:
		_shape = shape
		_port.mesh = _make_port(shape)
	_breathe(delta, player, camera)


## A plate with a wide opening, and the short brass tube that the glass sits in.
static func _make_port(half: Vector2) -> ArrayMesh:
	const AROUND := 72
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Array] = []
	for ring: Array in [[3.0, -0.004, 2.4], [1.13, 0.0, 3.6], [1.10, -0.0015, 3.6], [1.06, -0.0015, 3.6], [1.045, -0.004, 3.6], [1.05, -0.012, 3.6]]:
		var points: Array[Vector3] = []
		for i: int in AROUND + 1:
			var a := TAU * i / AROUND
			var power: float = ring[2]
			var out := pow(pow(absf(cos(a)), power) + pow(absf(sin(a)), power), -1.0 / power) * (ring[0] as float)
			points.append(Vector3(cos(a) * out * half.x, sin(a) * out * half.y, -NEAR + (ring[1] as float)))
		rings.append(points)
	for r: int in rings.size() - 1:
		for i: int in AROUND:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				tool.set_smooth_group(r)
				tool.add_vertex(rings[r + corner.x][i + corner.y])
	tool.generate_normals()
	return tool.commit()


func _breathe(delta: float, player: Player, camera: Camera3D) -> void:
	var now := _breath.get_playback_position() if _breath.playing else 0.0
	if player.diving and _before < EXHALE and now >= EXHALE:
		_age = 0.0
		for i: int in BUBBLES:
			_from[i] = Vector3(randf_range(-0.12, 0.12) + (0.42 if i % 2 == 0 else -0.42), randf_range(-0.35, -0.1), randf_range(-0.75, -0.3))
		_bubbles.global_transform = Transform3D(Basis(Vector3.UP, player.yaw), camera.global_position)
		_bubbles.show()
	_before = now
	if _age >= RISES:
		_bubbles.hide()
		return
	_age += delta
	for i: int in BUBBLES:
		var own := _age - i * 0.09
		var size := 0.0 if own <= 0.0 else (0.008 + 0.014 * fmod(i * 0.37, 1.0)) * minf(own * 5.0, 1.0) * clampf((RISES - _age) * 2.0, 0.0, 1.0)
		var at := _from[i] + Vector3(0.05 * sin(own * 7.0 + i), own * (0.75 + 0.02 * i), 0.05 * cos(own * 6.0 + i * 2.0))
		_bubbles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, size * 0.8, size)), at))
