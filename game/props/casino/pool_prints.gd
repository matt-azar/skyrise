class_name CasinoPoolPrints
extends Prop
## Wet footprints that come out of the pool and stop. They never dry and never go back. When
## nobody can see any of them, they turn out to lead somewhere else. The origin is the elevator.

const STEP := 0.34
const PATIENCE := 40.0 # Seconds between one walk and the next.
## Where each walk goes, from the water's edge, in x and z.
const WALKS: Array[Array] = [
	[Vector2(12.2, 7.4), Vector2(11.2, 7.1), Vector2(10.75, 7.0)], # The lounger that is always warm
	[Vector2(12.3, 2.2), Vector2(11.4, 3.2), Vector2(9.0, 3.4), Vector2(5.9, 5.8), Vector2(3.3, 7.3)], # The telescope
	[Vector2(12.2, 8.6), Vector2(9.4, 9.0), Vector2(3.0, 9.2), Vector2(-2.2, 8.2), Vector2(-3.6, 7.0)], # The fire
	[Vector2(12.4, 4.0), Vector2(9.2, 3.3), Vector2(5.2, 3.0), Vector2(4.2, 2.6)], # The music box
	[Vector2(12.3, 6.0), Vector2(8.4, 3.6), Vector2(2.0, 3.2), Vector2(0.1, 1.9)], # The elevator
]

var walk := 0

var _marks: MultiMeshInstance3D
var _places := PackedVector3Array()
var _since := 0.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.24)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/casino/pool_print.gdshader") as Shader
	quad.material = look
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = MultiMesh.new()
	_marks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_marks.multimesh.use_custom_data = true
	_marks.multimesh.mesh = quad
	_marks.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_marks)
	_lay()
	remember()
	var check := Timer.new()
	check.wait_time = 2.0
	check.autostart = true
	check.timeout.connect(_look_round)
	add_child(check)


func _lay() -> void:
	_places.clear()
	var turns: Array[Basis] = []
	var path := WALKS[walk]
	var left := 0.0
	for i: int in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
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
		_marks.multimesh.set_instance_custom_data(i, Color(1.0 if i % 2 == 0 else -1.0, 0, 0))


## True if any print of this walk could be seen.
func is_seen() -> bool:
	var casino := Casino.of(self)
	if casino == null:
		return true
	for i: int in range(0, _places.size(), 2):
		if casino.is_watched(to_global(_places[i])):
			return true
	return false


func _look_round() -> void:
	_since += 2.0
	if _since >= PATIENCE:
		move_on()


## Takes the next walk, unless somebody could see the old one or the new one.
func move_on() -> bool:
	if is_seen():
		return false
	var before := walk
	walk = (walk + 1) % WALKS.size()
	_lay()
	if is_seen():
		walk = before
		_lay()
		return false
	_since = 0.0
	return true


func capture() -> Dictionary:
	return {"walk": walk}


func restore(state: Dictionary) -> void:
	walk = clampi(int(state.get("walk", walk)), 0, WALKS.size() - 1)
	_lay()
