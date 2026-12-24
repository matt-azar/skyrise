class_name MobyMastheadHung
extends Prop
## A sail hung up in the loft: slung under the rafters in long bights, or let down to dry
## like a curtain. Touch the curtain and it stirs.

@export_enum("slung", "curtain") var way := "slung"
@export var width := 4.0
@export var length := 5.0
@export var up := 4.2 ## How high it hangs.

var _cloth: MeshInstance3D
var _stir := 0.0
var _time := 0.0


func _ready() -> void:
	var trim := BowlingAssembly.new()
	var hemp := "#8f7a55 r0.95"
	if way == "slung": # Along Z, held by four battens; the origin is at the top.
		var bights := 3
		var shape := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * width
			var t := v * bights
			var sag := pow(absf(sin(t * PI)), 0.8) * (0.62 + 0.22 * sin(t * 1.7 + 0.6))
			var droop := 0.16 * pow(absf(u - 0.5) * 2.0, 3.0) * (0.4 + absf(sin(t * PI)))
			return Vector3(x * (1.0 - 0.06 * sag), -0.07 - sag - droop + 0.02 * sin(u * 19.0 + v * 5.0) * sag, (v - 0.5) * length)
		_cloth = part(MobyMastheadKit.cloth(22, 48, shape, Blocks.material(MobyMastheadKit.CLOTH)), Vector3(0, up, 0))
		for i: int in bights + 1:
			var z := (float(i) / bights - 0.5) * length
			trim.box(Vector3(width + 0.3, 0.07, 0.07), Vector3(0, -0.035, z), "#5a4230 r0.8")
			for x: float in [-0.5, 0.0, 0.5]:
				trim.tube([Vector3(x * width, 0.5, z), Vector3(x * width, -0.03, z)], 0.008, hemp, 5)
		for side: float in [-1.0, 1.0]:
			var edge: Array[Vector3] = []
			for k: int in 49:
				edge.append(shape.call(0.5 + side * 0.5, k / 48.0))
			trim.tube(edge, 0.01, hemp, 5)
	else: # Across X, from a batten at the origin. It ends short of the floor.
		var seams := 6
		var shape := func(u: float, v: float) -> Vector3:
			var fold := sin(u * 26.0 + sin(v * 3.0)) * 0.06 + sin(u * 9.0 + 1.0) * 0.1
			return Vector3((u - 0.5) * width * (1.0 - 0.04 * v), -0.04 - v * length - 0.12 * sin(u * PI * 4.0) * v * (1.0 - v), fold * (0.25 + 0.75 * v))
		_cloth = part(MobyMastheadKit.cloth(64, 14, shape, Blocks.material(MobyMastheadKit.CLOTH)), Vector3(0, up, 0))
		trim.box(Vector3(width + 0.4, 0.09, 0.09), Vector3(0, 0, 0), "#5a4230 r0.8")
		for x: float in [-0.5, 0.0, 0.5]:
			trim.tube([Vector3(x * width, 0.55, 0), Vector3(x * width, 0.04, 0)], 0.01, hemp, 5)
		for i: int in seams + 1:
			var line: Array[Vector3] = []
			for k: int in 15:
				line.append((shape.call(clampf(float(i) / seams, 0.001, 0.999), k / 14.0) as Vector3) + Vector3(0, 0, 0.004))
			_seam(line)
		handle("Push the sail aside", Vector3(width * 0.9, 1.3, 0.3), Vector3(0, 1.4, 0), func(_player: Player) -> void:
			_stir = 1.0
			_time = 0.0
			sound("moby_masthead_cloth", Vector3(0, 1.4, 0), -5.0, 0.85)
			set_process(true))
	part(trim.build(), Vector3(0, up, 0))
	set_process(false)


func _seam(line: Array[Vector3]) -> void:
	var thread := part(Shapes.tube(PackedVector3Array(line), 0.0035, Blocks.material("#8d7d5c r0.95"), 4), Vector3.ZERO, _cloth)
	thread.visibility_range_end = 10.0


func _process(delta: float) -> void:
	_time += delta
	_stir = move_toward(_stir, 0.0, delta / 5.0)
	_cloth.rotation.x = 0.09 * _stir * sin(_time * 2.6)
	if _stir <= 0.0:
		set_process(false)
