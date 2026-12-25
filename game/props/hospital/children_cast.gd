class_name HospitalChildrenCast
extends Node3D
## A plaster cast round a neck or an arm: a sleeve along +Y that grows as it is
## wound, sets, and can be written on. Marks go round and along it from 0 to 1.

const DOTS := Vector2i(640, 256)
const PENS: Array[Color] = [Color("22459c"), Color("8c2f22"), Color("2a2320"), Color("4f7a3a")]
const MOST := 160 # Strokes.
const SIDES := 28

var length := 0.2
var radius_from := 0.05
var radius_to := 0.04
var deep := 1.0 # Of its thickness across Z, against X.
var wrapped := 0.0
## Every stroke: the pen, then its points, around and along.
var strokes: Array = []

var _paint: ShaderMaterial
var _image: Image
var _ink: ImageTexture


func _ready() -> void:
	_image = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8)
	_ink = ImageTexture.create_from_image(_image)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/hospital/children_cast.gdshader") as Shader
	_paint.set_shader_parameter(&"ink", _ink)
	_paint.set_shader_parameter(&"winds", length / 0.03)
	_paint.set_shader_parameter(&"size", Vector2(TAU * radius_from, length))
	var sleeve := MeshInstance3D.new()
	sleeve.mesh = _sleeve()
	sleeve.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(sleeve)
	show_wrapped(wrapped)


## From 0, nothing yet, to 1, wound to the top.
func show_wrapped(amount: float) -> void:
	wrapped = clampf(amount, 0.0, 1.0)
	visible = wrapped > 0.0
	if _paint != null:
		_paint.set_shader_parameter(&"wound", wrapped)


## The end of the bandage now, for the roll in the hand.
func edge() -> Vector3:
	var turns := wrapped * (length / 0.03 + 1.0)
	return _place(Vector2(fmod(turns, 1.0), clampf(wrapped, 0.03, 0.97)), 0.012)


## Where a ray from this node's parent meets the sleeve, around and along, or a negative x.
func spot(from: Vector3, way: Vector3) -> Vector2:
	var into := transform.affine_inverse()
	var a := into * from
	var d := (into.basis * way).normalized()
	var r := (radius_from + radius_to) / 2.0
	var flat := Vector3(1, 0, 1.0 / deep)
	var o := Vector2(a.x, a.z * flat.z)
	var v := Vector2(d.x, d.z * flat.z)
	var half := o.dot(v)
	var under := half * half - v.length_squared() * (o.length_squared() - r * r)
	if under < 0.0:
		return Vector2(-1, 0)
	var hit := a + d * ((-half - sqrt(under)) / v.length_squared())
	if hit.y < 0.0 or hit.y > length:
		return Vector2(-1, 0)
	return Vector2(fposmod(atan2(hit.x, hit.z / deep) / TAU, 1.0), hit.y / length)


## Starts or goes on with a line.
func draw(at: Vector2, pen: int, starts := false) -> void:
	if at.x < 0.0:
		return
	var known := not strokes.is_empty()
	var last := Vector2(strokes[-1][1][-2], strokes[-1][1][-1]) if known else at
	if starts or not known or absf(last.x - at.x) > 0.3 or last.distance_to(at) > 0.45:
		strokes.append([pen, [snappedf(at.x, 0.001), snappedf(at.y, 0.001)]])
		if strokes.size() > MOST:
			strokes.pop_front()
		last = at
	elif last.distance_to(at) < 0.004:
		return
	else:
		(strokes[-1][1] as Array).append_array([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
	_line(last, at, int(strokes[-1][0]))
	_ink.update(_image)


func restore_strokes(saved: Array) -> void:
	strokes = saved.duplicate(true)
	_image.fill(Color(0, 0, 0, 0))
	for stroke: Array in strokes:
		var points: Array = stroke[1]
		for i: int in range(0, points.size(), 2):
			var from := maxi(i - 2, 0)
			_line(Vector2(points[from], points[from + 1]), Vector2(points[i], points[i + 1]), int(stroke[0]))
	_ink.update(_image)


func _line(from: Vector2, to: Vector2, pen: int) -> void:
	var a := from * Vector2(DOTS)
	var b := to * Vector2(DOTS)
	var steps := ceili(a.distance_to(b)) + 1
	for i: int in steps:
		var at := a.lerp(b, float(i) / steps)
		for x: int in range(int(at.x) - 3, int(at.x) + 5):
			for y: int in range(int(at.y) - 3, int(at.y) + 5):
				var far := Vector2(x, y).distance_to(at)
				if y < 0 or y >= DOTS.y or far > 3.2:
					continue
				var here := posmod(x, DOTS.x)
				var strong := maxf(_image.get_pixel(here, y).a, clampf(3.2 - far, 0.0, 1.0) * 0.92)
				_image.set_pixel(here, y, Color(PENS[pen % PENS.size()], strong))


func _place(at: Vector2, out := 0.0) -> Vector3:
	var angle := at.x * TAU
	var r := lerpf(radius_from, radius_to, at.y) + out
	return Vector3(sin(angle) * r, at.y * length, cos(angle) * r * deep)


## Round lips at both ends, so that it looks thick.
func _sleeve() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var marks := PackedVector2Array()
	var indices := PackedInt32Array()
	var rows: Array[Vector2] = [Vector2(0.0, -0.007), Vector2(0.0, -0.002), Vector2(0.02, 0.0)]
	for i: int in 9:
		rows.append(Vector2(lerpf(0.08, 0.92, i / 8.0), 0.0))
	rows.append_array([Vector2(0.98, 0.0), Vector2(1.0, -0.002), Vector2(1.0, -0.007)])
	for row: int in rows.size():
		for side: int in SIDES + 1:
			var u := float(side) / SIDES
			points.append(_place(Vector2(u, rows[row].x), rows[row].y))
			var out := Vector3(sin(u * TAU), 0, cos(u * TAU) / deep).normalized()
			if row <= 1:
				out = (out + Vector3.DOWN).normalized()
			elif row >= rows.size() - 2:
				out = (out + Vector3.UP).normalized()
			normals.append(out)
			marks.append(Vector2(u, rows[row].x))
			if row > 0 and side > 0:
				var b := points.size() - 1
				indices.append_array(PackedInt32Array([b - SIDES - 2, b - 1, b, b - SIDES - 2, b, b - SIDES - 1]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = marks
	surface[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	made.surface_set_material(0, _paint)
	return made
