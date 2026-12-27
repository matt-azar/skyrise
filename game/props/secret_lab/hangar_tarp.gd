class_name LabHangarTarp
extends Prop
## The crew's mock-up of the craft, kept under a tarpaulin. It floats with everything
## else when the lifting field is on.

const N := 27

var is_bare := false

var _cloth: ShaderMaterial
var _hull: Node3D
var _lamp: MeshInstance3D
var _tarp_handle: Interactable
var _cord: Interactable
var _console: LabHangarConsole
var _heap := 0.0
var _lift := 0.0
var _clock := 0.0
var _turn := 0.0
var _rattle := 0.0


func _ready() -> void:
	remember()
	_hull = pivot(Vector3(0, 0.2, 0))
	part(_build_hull(), Vector3.ZERO, _hull)
	_lamp = ball(0.05, Vector3(0, 0.74, 0), "#8a5a1c r0.25", _hull)
	await FloorManager.breathe(self)
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://game/props/secret_lab/hangar_tarp.gdshader") as Shader
	var cloth := part(_build_cloth(), Vector3.ZERO)
	cloth.custom_aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3.6, 2.9, 3.6))
	_tarp_handle = handle("", Vector3(1.9, 0.9, 1.9), Vector3(0, 0.45, 0), func(_player: Player) -> void: uncover(not is_bare))
	_cord = handle("Pull the cord", Vector3(0.24, 0.2, 0.24), Vector3(0.52, 0.48, 0.66), func(_player: Player) -> void: pull())
	_label()
	FloorManager.when_complete(func() -> void: _console = LabHangarConsole.on(self))


func capture() -> Variant:
	return is_bare


func restore(state: Variant) -> void:
	is_bare = bool(state)
	_heap = 1.0 if is_bare else 0.0
	_cloth.set_shader_parameter(&"heap", _heap)
	_label()


func uncover(now: bool) -> void:
	is_bare = now
	sound("lab_hangar_cloth", Vector3(0, 0.7, 0), -4.0)
	create_tween().tween_method(func(value: float) -> void:
		_heap = value
		_cloth.set_shader_parameter(&"heap", value), _heap, 1.0 if now else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	_label()


## The cord shakes it and flickers its lamp.
func pull() -> void:
	_rattle = 1.4
	sound("lab_hangar_chain", Vector3(0, 0.5, 0), -8.0, 0.8)
	sound("subway_pump_stroke", Vector3(0, 0.5, 0), -8.0, 1.6)
	_turn += 1.4 if _lift > 0.2 else 0.0


func _label() -> void:
	_tarp_handle.prompt = "Put back the tarp" if is_bare else "Pull off the tarp"
	# With the tarp off, the handle is the heap beside it.
	_tarp_handle.position = Vector3(1.35, 0.2, 0.1) if is_bare else Vector3(0, 0.45, 0)
	(_tarp_handle.get_child(0) as CollisionShape3D).shape.size = Vector3(0.9, 0.4, 1.0) if is_bare else Vector3(1.9, 0.9, 1.9)
	_cord.collision_layer = Interactable.LAYER if is_bare else 0


func _process(delta: float) -> void:
	var goal := smoothstep(0.35, 0.8, _console.power) if _console != null else 0.0
	if goal == 0.0 and _lift <= 0.0 and _rattle <= 0.0:
		return
	if not LabHangarKit.is_near(self, 28.0):
		return
	_clock += delta
	_lift = move_toward(_lift, goal, delta * 0.35)
	_rattle = maxf(_rattle - delta, 0.0)
	_turn = maxf(_turn - delta * 0.25, 0.0)
	_cloth.set_shader_parameter(&"lift", smoothstep(0.0, 1.0, _lift))
	_cloth.set_shader_parameter(&"clock", _clock)
	var up := smoothstep(0.3, 1.0, _lift)
	_hull.position.y = 0.2 + up * (0.42 + sin(_clock * 0.9) * 0.07)
	_hull.rotation = Vector3(sin(_clock * 0.7) * 0.06 * up, _hull.rotation.y + _turn * delta * 2.0, sin(_clock * 0.53) * 0.07 * up)
	if _rattle > 0.0:
		_hull.position.x = sin(_clock * 90.0) * 0.006 * _rattle
		_hull.rotation.z += sin(_clock * 77.0) * 0.01 * _rattle
	_lamp.material_override = Blocks.material("#ffb347 g2") if up > 0.5 or fmod(_rattle, 0.3) > 0.15 else null


func _build_hull() -> ArrayMesh:
	var tin := "#a3a7a8 r0.45 m0.7"
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.62, 0.1), Vector2(0.88, 0.25), Vector2(0.9, 0.27), Vector2(0.88, 0.29), Vector2(0.6, 0.4), Vector2(0.3, 0.46), Vector2(0, 0.46)], Vector3.ZERO, tin, Vector3.ZERO, 32)
	made.lathe([Vector2(0.29, 0.45), Vector2(0.29, 0.48), Vector2(0.26, 0.6), Vector2(0.17, 0.69), Vector2(0, 0.72)], Vector3.ZERO, "#5f6a5e r0.35", Vector3.ZERO, 26)
	for i: int in 24:
		var way := TAU * i / 24.0
		made.cylinder(0.014, 0.012, Vector3(sin(way) * 0.82, 0.318, cos(way) * 0.82), LabHangarKit.STEEL, Vector3(20 * cos(way), 0, -20 * sin(way)), 6)
	for i: int in 3:
		var way := TAU * i / 3.0
		made.tube([Vector3(sin(way) * 0.45, 0.08, cos(way) * 0.45), Vector3(sin(way) * 0.62, -0.17, cos(way) * 0.62)], 0.018, LabHangarKit.STEEL, 8)
		made.cylinder(0.05, 0.02, Vector3(sin(way) * 0.62, -0.185, cos(way) * 0.62), LabHangarKit.RUBBER, Vector3.ZERO, 14)
	for i: int in 4:
		var way := TAU * (i + 0.4) / 4.0
		made.cylinder(0.07, 0.012, Vector3(sin(way) * 0.62, 0.392, cos(way) * 0.62), "#2f3a40 r0.2", Vector3(16 * cos(way), 0, -16 * sin(way)), 18)
	for i: int in 7: # Letter by letter, so that they follow the hull
		var way := (i - 3) * 0.088
		made.text("MOCK-UP"[i], 0.012 if i == 4 else 0.075, Vector3(sin(way) * 0.71, 0.3585, cos(way) * 0.71), "#6b2a1f r0.8", "sign", Vector3(-68.6, rad_to_deg(way), 0))
	made.tube([Vector3(0.45, 0.36, 0.48), Vector3(0.52, 0.32, 0.68), Vector3(0.52, 0.2, 0.74)], 0.004, "#b39a63 r0.9", 5)
	made.cylinder(0.014, 0.09, Vector3(0.52, 0.18, 0.74), LabHangarKit.WOOD, Vector3(0, 0, 90), 10)
	return made.build()


## The cloth as a grid, with its folds worked out for both states.
func _build_cloth() -> ArrayMesh:
	var over := PackedVector3Array()
	var down := PackedVector3Array()
	for j: int in N:
		for i: int in N:
			var p := (Vector2(i, j) / (N - 1.0) - Vector2(0.5, 0.5)) * 2.6
			var r := p.length()
			var way := p.angle()
			var out := r * 0.96
			var y := 1.03 - 0.19 * r * r
			if r < 0.34:
				y = 1.02
			if r > 0.92:
				var past := r - 0.92
				out = 0.92 + past * (0.2 + 0.24 * sin(way * 9.0 + 0.6))
				y = 0.87 - past * 0.93
			if y < 0.012:
				out += (0.012 - y) * 0.8
				y = 0.012 + 0.01 * sin(way * 9.0)
			over.append(Vector3(cos(way) * out, y, sin(way) * out))
			var q := p * 0.34
			var heap_y := 0.03 + 0.3 * exp(-q.length_squared() * 9.0) * (0.75 + 0.25 * sin(p.x * 7.0 + p.y * 3.0) + 0.2 * cos(p.y * 9.0 - p.x * 2.0))
			down.append(Vector3(1.35 + q.x + 0.05 * sin(p.y * 6.0), maxf(heap_y, 0.012), 0.1 + q.y + 0.05 * sin(p.x * 5.0)))
	var normals: Array[PackedVector3Array] = [_normals(over), _normals(down)]
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var spots := PackedVector2Array()
	var heap_points := PackedFloat32Array()
	var heap_ways := PackedFloat32Array()
	var order := PackedInt32Array()
	for j: int in N:
		for i: int in N:
			var k := j * N + i
			points.append(over[k])
			ways.append(normals[0][k])
			spots.append(Vector2(i, j) / (N - 1.0))
			heap_points.append_array([down[k].x, down[k].y, down[k].z])
			heap_ways.append_array([normals[1][k].x, normals[1][k].y, normals[1][k].z])
			if i < N - 1 and j < N - 1:
				order.append_array([k, k + 1, k + N + 1, k, k + N + 1, k + N])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_CUSTOM0] = heap_points
	arrays[Mesh.ARRAY_CUSTOM1] = heap_ways
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	made.surface_set_material(0, _cloth)
	return made


func _normals(of: PackedVector3Array) -> PackedVector3Array:
	var made := PackedVector3Array()
	for j: int in N:
		for i: int in N:
			var across := of[j * N + mini(i + 1, N - 1)] - of[j * N + maxi(i - 1, 0)]
			var along := of[mini(j + 1, N - 1) * N + i] - of[maxi(j - 1, 0) * N + i]
			made.append(along.cross(across).normalized())
	return made
