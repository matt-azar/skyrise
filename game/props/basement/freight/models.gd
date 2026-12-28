class_name FreightModels
extends Resource
## The shapes of everything in the lost and found, as loose triangles.
## tools/assets/freight_finds.py writes them.

## How many surfaces cloths.webp has.
@export var layers := 1
## By kind: how many points, its runs of points as [count, color, metal, rough,
## layer, brightness], and all points, normals, texture places and shade, packed. The color
## "t" is the thing's own tint, and "t0.7" a darker shade of it.
@export var things: Dictionary[String, Array] = {}


var _shapes: Dictionary[String, FreightMesh] = {} # Each kind once, without its paint.
var _runs: Dictionary[String, PackedInt32Array] = {} # How many points each run has once equal ones are joined.
var _lock := Mutex.new() # Shelves are drawn on several threads.


func build(kind: String, tint: Color) -> FreightMesh:
	var made := FreightMesh.new()
	if not things.has(kind):
		push_error("No such thing: " + kind)
		return made.box(Vector3.ONE * 0.1, Vector3.ZERO, tint.to_html())
	_lock.lock()
	if not _shapes.has(kind):
		_read(kind)
	var shape := _shapes[kind]
	var runs := _runs[kind]
	_lock.unlock()
	made.append(shape)
	for i: int in runs.size():
		var run: Array = things[kind][1][i]
		var name := String(run[1])
		var paint := Color(name) if name.begins_with("#") else tint
		paint = paint.srgb_to_linear()
		if name.length() > 1 and name.begins_with("t"):
			paint *= float(name.substr(1))
		paint *= float(run[5])
		made.fill(runs[i], paint, Vector2(float(run[2]) + 2.0 * float(run[4]), run[3]))
	return made


## Joins the points that are equal, which leaves fewer than half of them.
func _read(kind: String) -> void:
	var count: int = things[kind][0]
	var bytes := (things[kind][2] as PackedByteArray).decompress(count * 36, FileAccess.COMPRESSION_DEFLATE)
	var points := bytes.slice(0, count * 12).to_vector3_array()
	var normals := bytes.slice(count * 12, count * 24).to_vector3_array()
	var wraps := bytes.slice(count * 24, count * 32).to_vector2_array()
	var shades := bytes.slice(count * 32).to_float32_array()
	var made := FreightMesh.new()
	var runs := PackedInt32Array()
	var numbers := PackedInt32Array()
	numbers.resize(count)
	var first := 0
	for run: Array in things[kind][1]:
		var known := {}
		var before := made.points.size()
		for i: int in range(first, first + int(run[0])):
			var id := Projection(Vector4(points[i].x, points[i].y, points[i].z, shades[i]), Vector4(normals[i].x, normals[i].y, normals[i].z, wraps[i].x), Vector4(wraps[i].y, 0, 0, 0), Vector4.ZERO)
			var number: int = known.get(id, -1)
			if number < 0:
				number = made.points.size()
				known[id] = number
				made.points.append(points[i])
				made.normals.append(normals[i])
				made.wraps.append(wraps[i])
				made.shades.append(shades[i])
			numbers[i] = number
		runs.append(made.points.size() - before)
		first += int(run[0])
	for i: int in range(0, count, 3):
		made.corners.append(Vector3(numbers[i], numbers[i + 1], numbers[i + 2]))
	_shapes[kind] = made
	_runs[kind] = runs
