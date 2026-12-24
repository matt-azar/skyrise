class_name CasinoPoolPrints
extends Prop
## A few wet footprints that lead from the pool's ladder. They dry in a while. Much later, when
## nobody can see that part of the deck, they are wet again. The origin is the elevator.

const STEP := 0.34
const DRY := 150.0 ## Seconds until the last print has dried.
const AGAIN := 600.0 ## Seconds before there may be new ones.
const PATH: Array[Vector2] = [Vector2(17.62, 7.18), Vector2(18.35, 7.53), Vector2(18.5, 8.8)] # In x and z

var age := 0.0 ## Seconds since the prints were wet.

var _look: ShaderMaterial
var _marks: MultiMeshInstance3D
var _places := PackedVector3Array()


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.24)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/casino/pool_print.gdshader") as Shader
	quad.material = _look
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = MultiMesh.new()
	_marks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_marks.multimesh.use_custom_data = true
	_marks.multimesh.mesh = quad
	_marks.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_marks)
	_lay()
	_show()
	remember()
	var check := Timer.new()
	check.wait_time = 2.0
	check.autostart = true
	check.timeout.connect(func() -> void: pass_time(check.wait_time))
	add_child(check)


func _lay() -> void:
	var turns: Array[Basis] = []
	var left := 0.0
	for i: int in PATH.size() - 1:
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i + 1]
		var way := (b - a).normalized()
		while left < a.distance_to(b):
			var foot := 1.0 if _places.size() % 2 == 0 else -1.0
			var at := a + way * left + way.orthogonal() * foot * 0.085
			var ahead := Vector3(way.x, 0, way.y)
			_places.append(Vector3(at.x, 0.009, at.y))
			turns.append(Basis(ahead.cross(Vector3.UP), ahead, Vector3.UP))
			left += STEP
		left -= a.distance_to(b)
	_marks.multimesh.instance_count = _places.size()
	for i: int in _places.size():
		_marks.multimesh.set_instance_transform(i, Transform3D(turns[i], _places[i]))
		_marks.multimesh.set_instance_custom_data(i, Color(1.0 if i % 2 == 0 else -1.0, float(i) / _places.size(), 0))


## True if any place with a print could be seen.
func is_seen() -> bool:
	var casino := Casino.of(self)
	if casino == null:
		return true
	for i: int in range(0, _places.size(), 2):
		if casino.is_watched(to_global(_places[i])):
			return true
	return false


func pass_time(seconds: float) -> void:
	if age < AGAIN:
		age += seconds
	elif not is_seen():
		age = 0.0
	_show()


func _show() -> void:
	_marks.visible = age < DRY
	_look.set_shader_parameter(&"dried", clampf(age / DRY, 0.0, 1.0))


func capture() -> Dictionary:
	return {"age": age}


func restore(state: Dictionary) -> void:
	age = float(state.get("age", age))
	_show()
