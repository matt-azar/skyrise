class_name D89Dance
extends Node3D
## The souls of Venus: "other lamps move in a circle, speeding more and less". Eighteen rings turn
## over the instrument. A note gives a ring its color and an answer, and calls it into the great
## rose. One shader places them all, so hundreds cost little.

const SOUL := preload("res://game/props/finale/paradiso/d89_soul.gdshader")
const TRAIL := preload("res://game/props/finale/paradiso/d89_trail.gdshader")
const GLASS := preload("res://game/props/finale/paradiso/d89_glass.gdshader")
const ROSE := preload("res://game/props/finale/paradiso/d89_rose.gdshader")
const PETALS := 12 ## Notes in the figure.
const RINGS := 18
const ROSE_AT := Vector3(0, 17.5, -19.0)
const SIZE := 1.12 ## Of the rose. Also in d89_dance.gdshaderinc and d89_floor.gdshader.
const HEART := Vector3(0, 14.5, 0)
const CALM := Color("#ff9c58")
## Radius, tilt about x and z in degrees, height, speed and souls of the wheels that stay. The first
## two become the frame and the heart of the rose.
const WHEELS: Array[Array] = [[12.6, 5.0, -4.0, 0.6, 0.16, 48], [2.6, 20.0, 10.0, 0.0, -0.7, 20], [14.6, -7.0, 6.0, 1.6, -0.12, 58], [17.6, 9.0, 5.0, 3.2, 0.10, 66], [20.5, -4.0, -6.0, 5.6, -0.075, 76], [10.6, 74.0, 24.0, 1.0, 0.2, 44]]
const EACH := 26 ## Souls in the ring of a note.
const COMING := 2.7 ## Seconds from the dance into the rose.

var place: Array[Vector4] = []
var tilt: Array[Vector4] = []
var state: Array[Vector4] = []
var color: Array[Vector4] = []
var goal: Array[Vector4] = []
var answer: Array[Vector4] = []

var _paints: Array[ShaderMaterial] = []
var _ground: ShaderMaterial
var _disc: MeshInstance3D # The great rose lies on it.
var _floor: ShaderMaterial
var _speeds: Array[float] = []
var _beat := 0.0
var _whole := 0.0
var _drawn := 0.0


static func linear(from: Color, much := 1.0) -> Vector4:
	var made := from.srgb_to_linear()
	return Vector4(made.r, made.g, made.b, much)


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var counts: Array[int] = []
	for i: int in RINGS:
		var wheel: Array = WHEELS[i - PETALS] if i >= PETALS else [6.6 + (i % 3) * 0.9, 34.0, i * 30.0, 0.0, (0.40 - (i % 3) * 0.09) * (1.0 if i % 2 == 0 else -1.0), EACH]
		place.append(Vector4(0, HEART.y + float(wheel[3]), 0, wheel[0]))
		var q := Quaternion.from_euler(Vector3(deg_to_rad(wheel[1]), 0, deg_to_rad(wheel[2])))
		if i < PETALS: # All lean alike, each toward another hour, and so make a rose of circles.
			q = Quaternion(Vector3.UP, deg_to_rad(wheel[2])) * Quaternion(Vector3.RIGHT, deg_to_rad(wheel[1]))
		tilt.append(Vector4(q.x, q.y, q.z, q.w))
		_speeds.append(wheel[4])
		state.append(Vector4(dice.randf() * TAU, 0, 0, wheel[4]))
		color.append(linear(CALM, 0.62 if i < PETALS else 0.5))
		goal.append(Vector4(0, i, 0.5, 2))
		answer.append(Vector4.ZERO)
		counts.append(int(wheel[5]))
	goal[PETALS] = Vector4(1, 9.72, 0, 0)
	goal[PETALS + 1] = Vector4(1, 2.12, 0, 0)
	_add_souls(counts, dice)
	_add_lines()
	_add_rose()
	_send()


func hear(floor_: ShaderMaterial) -> void:
	_floor = floor_
	_floor.set_shader_parameter(&"glass_at", ROSE_AT)


## The ring of a note answers at once. `kind` is how: 0 tightens, 1 lifts, 2 blooms, 3 reverses.
func stir(ring: int, tone: Color, kind: int, much := 1.0) -> void:
	color[ring] = linear(tone, color[ring].w).lerp(linear(tone, 1.05), 1.0)
	answer[ring] = Vector4(1.0 if kind == 0 else 0.0, 1.0 if kind == 1 else 0.0, 1.0 if kind == 2 else 0.0, 1.0 if kind == 3 else 0.0)
	if kind == 3:
		_speeds[ring] = -_speeds[ring]
	var tween := create_tween()
	tween.tween_method(func(x: float) -> void: state[ring].z = x, state[ring].z, much, 0.28).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(x: float) -> void: state[ring].z = x, much, 0.0, 1.9).set_trans(Tween.TRANS_SINE)


## Its color fades again, for the rings that stay in the dance.
func calm(ring: int, after: float) -> void:
	var from := color[ring]
	var tween := create_tween()
	tween.tween_interval(after)
	tween.tween_method(func(x: float) -> void: color[ring] = from.lerp(linear(CALM, 0.5), x), 0.0, 1.0, 2.5)


## Calls a ring into the rose. `pitch` is from 0 to 1.
func gather(ring: int, pitch: float, leaves: int, now := false) -> void:
	if ring < PETALS:
		goal[ring] = Vector4(0, ring, pitch, leaves)
	if now:
		state[ring].y = 1.0
		color[ring].w = 0.9
		return
	create_tween().tween_method(func(x: float) -> void: state[ring].y = x, 0.0, 1.0, COMING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The circles that wait for the notes.
func draw_circles(now := false) -> void:
	if now:
		_drawn = 1.0
	elif _drawn == 0.0:
		create_tween().tween_method(func(x: float) -> void: _drawn = x, 0.01, 1.0, 2.5)


func make_whole(now := false) -> void:
	if now:
		_whole = 1.0
	else:
		create_tween().tween_method(func(x: float) -> void: _whole = x, _whole, 1.0, 2.2).set_trans(Tween.TRANS_SINE)


func beat() -> void:
	create_tween().tween_method(func(x: float) -> void: _beat = x, 1.0, 0.0, 1.6)


func is_in_place(ring: int) -> bool:
	return state[ring].y >= 1.0


func _process(delta: float) -> void:
	for i: int in RINGS:
		state[i].w = move_toward(state[i].w, _speeds[i], delta * 1.2)
		state[i].x = fmod(state[i].x + state[i].w * delta * (1.0 + state[i].z * 2.0) * lerpf(1.0, 0.5, state[i].y), TAU * 1000.0)
	_send()


func _send() -> void:
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"ring_place", place)
		paint.set_shader_parameter(&"ring_tilt", tilt)
		paint.set_shader_parameter(&"ring_state", state)
		paint.set_shader_parameter(&"ring_color", color)
		paint.set_shader_parameter(&"ring_goal", goal)
		paint.set_shader_parameter(&"ring_answer", answer)
		paint.set_shader_parameter(&"rose_beat", _beat)
	var panes: Array[Vector4] = []
	for i: int in PETALS:
		var there := smoothstep(0.85, 1.0, state[i].y)
		panes.append(Vector4(color[i].x, color[i].y, color[i].z, there * (1.0 + state[i].z)))
	_ground.set_shader_parameter(&"panes", panes)
	_disc.visible = _drawn > 0.0 or _whole > 0.0
	_ground.set_shader_parameter(&"drawn", _drawn)
	_ground.set_shader_parameter(&"whole", _whole)
	_ground.set_shader_parameter(&"beat", _beat)
	if _floor != null:
		_floor.set_shader_parameter(&"glass", panes)


func _paint(shader: Shader, order: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = order
	material.set_shader_parameter(&"rose_at", ROSE_AT)
	_paints.append(material)
	return material


func _many(mesh: Mesh, custom: Array[Color], material: ShaderMaterial) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = custom.size()
	for i: int in custom.size():
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, custom[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 40, 60))
	add_child(node)


func _add_souls(counts: Array[int], dice: RandomNumberGenerator) -> void:
	var souls: Array[Color] = []
	var tails: Array[Color] = []
	for ring: int in RINGS:
		for i: int in counts[ring]:
			var one := Color(ring, i / float(counts[ring]), dice.randf(), dice.randf())
			souls.append(one)
			if i % 3 == 0:
				tails.append(one)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_many(quad, souls, _paint(SOUL, 3))
	var tail := _paint(TRAIL, 2)
	tail.set_shader_parameter(&"tails", 1.0)
	_many(_strip(12), tails, tail)


func _add_lines() -> void:
	var rings: Array[Color] = []
	for ring: int in RINGS:
		rings.append(Color(ring, 0, 0, 0))
	_many(_strip(120), rings, _paint(TRAIL, 2))


func _add_rose() -> void:
	var panes: Array[Color] = []
	for ring: int in PETALS:
		panes.append(Color(ring, 0, 0, 0))
	_many(_strip(80), panes, _paint(GLASS, 1))
	_ground = ShaderMaterial.new()
	_ground.shader = ROSE
	_ground.render_priority = 0
	var quad := QuadMesh.new()
	quad.size = Vector2(32, 32) * SIZE
	var disc := MeshInstance3D.new()
	disc.mesh = quad
	disc.material_override = _ground
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = ROSE_AT + Vector3(0, 0, -0.12)
	disc.rotation.x = atan(0.17 / 0.985)
	add_child(disc)
	_disc = disc


## A band of `steps` pieces. UV.x runs along it.
static func _strip(steps: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for i: int in steps + 1:
		for side: int in 2:
			points.append(Vector3(i / float(steps), side, 0))
			uvs.append(Vector2(i / float(steps), side))
		if i < steps:
			var a := i * 2
			order.append_array(PackedInt32Array([a, a + 1, a + 3, a, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
