extends Prop
## A table of jewel beetles under glass, with a magnifying glass on a rail.

const TOP := 0.86 # Height of the velvet.
const HALF := Vector2(1.02, 0.36) # How far the lens can go.
const LENS := 0.125
const PAIRS: Array[Array] = [
	["18e070", "e0b020"], ["20c0a0", "2040ff"], ["2a60ff", "a020e0"], ["8a30f0", "ff3080"],
	["e03060", "ffa020"], ["f08a18", "40e040"], ["e8d030", "20d070"],
]

var _lens: Node3D
var _arm: Node3D
var _station: PropStation
var _speed := Vector2.ZERO


func _ready() -> void:
	remember()
	_lay_out()
	_arm = pivot(Vector3(0.5, 0, 0))
	tube([Vector3(0, TOP + 0.13, -0.5), Vector3(0, TOP + 0.4, -0.5), Vector3(0, TOP + 0.45, -0.44)], 0.011, "museum_brass", _arm)
	box(Vector3(0.09, 0.05, 0.05), Vector3(0, TOP + 0.13, -0.5), "museum_brass", _arm)
	_lens = pivot(Vector3(0, TOP + 0.27, 0.1), _arm)
	tube([Vector3(0, 0, -LENS), Vector3(0, 0.0, -LENS - 0.05), Vector3(0, 0.18, -LENS - 0.1)], 0.008, "museum_brass", _lens)
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * LENS)
	tube(rim, 0.009, "museum_brass", _lens)
	var glass := PlaneMesh.new()
	glass.size = Vector2.ONE * LENS * 2.0
	var bend := ShaderMaterial.new()
	bend.shader = load("res://game/props/museum/small/lens.gdshader") as Shader
	bend.render_priority = 2
	glass.material = bend
	part(glass, Vector3.ZERO, _lens)
	_station = station("Use the magnifying glass", "[WASD]  Slide the glass", Vector3(2.3, 0.3, 0.9), Vector3(0, TOP + 0.1, 0),
			Vector3(0, TOP + 0.72, 0.36), Vector3(0, TOP, 0.0))
	_station.began.connect(_follow)
	_station.finished.connect(set_process.bind(false))
	_station.began.connect(set_process.bind(true))
	set_process(false)


func _process(delta: float) -> void:
	_speed = _speed.lerp(_station.stick() * 0.34, 1.0 - exp(-8.0 * delta))
	slide(_speed * delta)


func slide(by: Vector2) -> void:
	_arm.position.x = clampf(_arm.position.x + by.x, -HALF.x, HALF.x)
	_lens.position.z = clampf(_lens.position.z + by.y, -HALF.y + 0.08, HALF.y)
	_follow()


func capture() -> Array:
	return [_arm.position.x, _lens.position.z]


func restore(state: Array) -> void:
	_arm.position.x = state[0]
	_lens.position.z = state[1]


func _follow() -> void:
	if _station == null:
		return
	var eye := Vector3(_arm.position.x, TOP + 0.66, _lens.position.z + 0.12)
	var focus := Vector3(_arm.position.x, TOP + 0.27, _lens.position.z)
	_station.view.transform = Transform3D(Basis.looking_at(focus - eye, Vector3.FORWARD), eye - _station.position)


## Rings of beetles by color in the middle, and rows by size at each side.
func _lay_out() -> void:
	var places: Array[Transform3D] = []
	var near: Array[Color] = []
	var far: Array[Color] = []
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var add := func(at: Vector2, turn: float, long: float, hue: float) -> void:
		var pair: Array = PAIRS[posmod(int(hue), PAIRS.size())]
		var next: Array = PAIRS[posmod(int(hue) + 1, PAIRS.size())]
		places.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * long), Vector3(at.x, TOP + 0.004, at.y)))
		near.append(Color(String(pair[0])).lerp(Color(String(next[0])), fposmod(hue, 1.0)).srgb_to_linear())
		far.append(Color(String(pair[1])).lerp(Color(String(next[1])), fposmod(hue, 1.0)).srgb_to_linear())
	add.call(Vector2.ZERO, 0.0, 0.09, 5.0)
	for ring: int in range(1, 6):
		var count := ring * 7 + 1
		for i: int in count:
			var angle := TAU * i / count
			add.call(Vector2(sin(angle), -cos(angle)) * (0.03 + ring * 0.064), -angle, 0.056 + ring * 0.0035, ring * 0.9 + 0.35 * sin(angle * 3.0) + 4.0)
	for side: float in [-1.0, 1.0]:
		for column: int in 6:
			for row: int in 6 - column / 2:
				var long := 0.128 - column * 0.012
				var at := Vector2(side * (0.98 - column * 0.098), (row - (5 - column / 2) / 2.0) * (0.125 - column * 0.004))
				add.call(at, random.randf_range(-0.06, 0.06), long, column * 0.55 + row * 0.8 + (3.0 if side > 0.0 else 0.0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = MuseumInsects.beetle_mesh()
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, near[i])
		many.set_instance_custom_data(i, far[i])
	var shown := MultiMeshInstance3D.new()
	shown.name = "Beetles"
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
