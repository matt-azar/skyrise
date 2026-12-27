class_name MobyDeepDress
extends Node3D
## The diving dress while it is worn: the front port of the helmet around the
## player's sight, their breath, and the bubbles it leaves.

const NEAR := 0.1 ## How far before the eyes the port is.
const SECONDS := 0.5 ## For the helmet to go over the head, or off it.
const OPENING := Vector2(0.985, 0.975) ## How much of the view the port leaves free.
const EXHALE := 2.35 ## Seconds into the breathing sound.
const BUBBLES := 18
const RISES := 3.0 ## Seconds a bubble lasts.

## Put on in a dry room, ahead of the water.
var chosen := false
var on := false

var _port: MeshInstance3D
var _metal: ShaderMaterial
var _lifted := 1.0 # 0 while the helmet is down, 1 once it is off
var _shape := Vector2.ZERO
var _breath: AudioStreamPlayer
var _bubbles: MultiMeshInstance3D
var _from: Array[Vector3] = []
var _age := RISES
var _said := false
var _before := 0.0


func _ready() -> void:
	_metal = ShaderMaterial.new()
	_metal.shader = preload("res://game/props/moby/deep_port.gdshader")
	_metal.set_shader_parameter(&"grain", load(MobyDeep.GRAIN))
	_port = MeshInstance3D.new()
	_port.material_override = _metal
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
	_lifted = move_toward(_lifted, 0.0 if on else 1.0, delta / SECONDS)
	_port.visible = player.station == null and _lifted < 1.0
	if not on and _lifted >= 1.0 and _age >= RISES:
		set_process(false)
		_bubbles.hide()
		return
	if _port.visible:
		_fit(camera)
	_breathe(delta, player, camera)


## Keeps the port as wide as the view, whatever the window and the field of view are, and lifts it
## by as much as takes all of it out of sight.
func _fit(camera: Camera3D) -> void:
	var room := get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(camera.fov) / 2.0) * NEAR
	var shape := Vector2(high * room.x / maxf(room.y, 1.0), high)
	if shape.distance_to(_shape) > 0.0005:
		_shape = shape
		_port.mesh = _make_port(shape)
	_port.position.y = smoothstep(0.0, 1.0, _lifted) * high * (OUTSIDE + 1.1)
	var sea := get_parent() as MobyDeepSea
	_metal.set_shader_parameter(&"wet", sea.wet if sea != null else 0.0)


## Whether any of the helmet is before the player's eyes.
func is_in_sight() -> bool:
	return _port.is_visible_in_tree()


const OUTSIDE := 2.6 ## How far out the plate goes, in half heights of the view.

## What the port looks like cut through: how far out from the opening, how far toward the eyes, both
## in half heights of the view, and which stretches are smooth together.
const CUT: Array[Vector3] = [
	Vector3(0.0, -0.11, 0), Vector3(0.0, -0.035, 1), Vector3(0.006, 0.0, 1), Vector3(0.022, 0.016, 1), Vector3(0.042, 0.016, 1), Vector3(0.058, 0.0, 1),
	Vector3(0.064, -0.028, 2), Vector3(0.215, -0.028, 3), Vector3(0.225, 0.01, 4), Vector3(0.40, 0.06, 4), Vector3(0.75, 0.12, 4), Vector3(OUTSIDE - 1.0, 0.14, 4),
]
const BOLTS := 20
const BOLT_AT := 0.142
const BOLT := 0.036


## From inside: the short brass tube the glass sits in, its rim, a flange with nuts, and the
## copper shell that curves back past the ears.
static func _make_port(half: Vector2) -> ArrayMesh:
	const AROUND := 96
	const POWER := 3.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge: Array[Vector2] = []
	var out: Array[Vector2] = []
	var free := half * OPENING
	for i: int in AROUND:
		# Even steps along the edge, more or less, so that the corners stay round
		var a := TAU * i / AROUND
		var way := Vector2(signf(cos(a)) * pow(absf(cos(a)), 2.0 / POWER), signf(sin(a)) * pow(absf(sin(a)), 2.0 / POWER))
		edge.append(way * free)
		var slope := Vector2(signf(way.x) * pow(absf(way.x), POWER - 1.0) / free.x, signf(way.y) * pow(absf(way.y), POWER - 1.0) / free.y)
		out.append(slope.normalized())
	var spot := func(i: int, k: int) -> Vector3:
		var at := edge[i % AROUND] + out[i % AROUND] * CUT[k].x * half.y
		return Vector3(at.x, at.y, -NEAR + CUT[k].y * half.y)
	for k: int in CUT.size() - 1:
		tool.set_smooth_group(int(CUT[k].z))
		for i: int in AROUND:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				# Across: 0 to 1 is the tube and rim, 1 to 2 the flange, 2 to 3 the shell
				tool.set_uv(Vector2(float(i + corner.x) / AROUND * 9.0, [0.0, 0.4, 0.5, 0.6, 0.75, 0.9, 1.0, 1.95, 2.0, 2.3, 2.6, 3.0][k + corner.y]))
				tool.add_vertex(spot.call(i + corner.x, k + corner.y))
	for n: int in BOLTS:
		var i := roundi((n + 0.5) * AROUND / BOLTS)
		var at := edge[i % AROUND] + out[i % AROUND] * BOLT_AT * half.y
		_add_nut(tool, Vector3(at.x, at.y, -NEAR - 0.028 * half.y), BOLT * half.y, n * 1.7)
	tool.generate_normals()
	return tool.commit()


## A six-sided nut with the end of its bolt.
static func _add_nut(tool: SurfaceTool, at: Vector3, size: float, turn: float) -> void:
	const LAYERS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(1.0, 0.7), Vector2(0.82, 0.95), Vector2(0.5, 0.95), Vector2(0.5, 1.35), Vector2(0.36, 1.5), Vector2(0.0, 1.5)]
	for k: int in LAYERS.size() - 1:
		for i: int in 6:
			tool.set_smooth_group(-1)
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var layer := LAYERS[k + corner.y]
				var a := turn + TAU * (i + corner.x) / 6.0
				tool.set_uv(Vector2(a, 0.7))
				tool.add_vertex(at + Vector3(cos(a) * layer.x, sin(a) * layer.x, layer.y) * size)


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
