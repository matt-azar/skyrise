class_name PierRollingReels
extends MultiMeshInstance3D
## A row of drums with figures on them, as on an old score counter. They face +Z.
## The first drum is the ones, at the right. `at` is on the board they show through.

signal clicked

static var _drum: ArrayMesh

var _shown := PackedFloat32Array() # Where each drum stands, in figures.
var _wanted := PackedInt32Array()


static func add(parent: Node3D, count: int, at: Vector3, tall: float) -> PierRollingReels:
	var made := PierRollingReels.new()
	made.position = at
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_custom_data = true
	made.multimesh.mesh = _make_drum()
	made.multimesh.instance_count = count
	made._shown.resize(count)
	made._wanted.resize(count)
	for i: int in count:
		made.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3((count - 1) / 2.0 - i, 0, 0) * tall * 0.86))
		made._place(i)
	parent.add_child(made)
	made.set_process(false)
	return made


func reads() -> int:
	var total := 0
	for i: int in _wanted.size():
		total += _wanted[i] * int(pow(10, i))
	return total


func turn_to(number: int, at_once := false) -> void:
	for i: int in _wanted.size():
		_wanted[i] = number / int(pow(10, i)) % 10
		if at_once:
			_shown[i] = _wanted[i]
			_place(i)
	set_process(not at_once)


func _process(delta: float) -> void:
	var busy := false
	for i: int in _wanted.size():
		var left := fposmod(_wanted[i] - _shown[i], 10.0)
		if left < 0.001:
			continue
		busy = true
		var before := floori(_shown[i])
		_shown[i] += minf(left, delta * 14.0)
		if floori(_shown[i]) != before:
			clicked.emit()
		_shown[i] = fposmod(_shown[i], 10.0)
		_place(i)
	set_process(busy)


func _place(i: int) -> void:
	# Each figure jumps the last bit of the way, as a ratchet makes it.
	var whole := floorf(_shown[i] + 0.0005)
	var part := _shown[i] - whole
	multimesh.set_instance_custom_data(i, Color(whole + part * part * (3.0 - 2.0 * part), 0, 0))


## The front of a drum whose figures are 1 high, bulging out of its window.
static func _make_drum() -> ArrayMesh:
	if _drum != null:
		return _drum
	const ROWS := 8
	const RADIUS := 10.0 / TAU
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/rolling_reels.gdshader")
	paint.set_shader_parameter(&"strip", load("res://art/textures/pier_rolling/reel.png"))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	for i: int in ROWS + 1:
		var up := lerpf(-0.66, 0.66, float(i) / ROWS)
		var angle := up / RADIUS
		for side: int in 2:
			tool.set_normal(Vector3(0, sin(angle), cos(angle)))
			tool.set_uv(Vector2(side, up))
			tool.add_vertex(Vector3(0.41 * (side * 2 - 1), RADIUS * sin(angle), RADIUS * (cos(angle) - 0.9)))
	for i: int in ROWS:
		for corner: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + corner)
	_drum = tool.commit()
	return _drum
