class_name RestLarderMold
## Joins many small shapes into one mesh with a color at each point, so that a crate of
## oysters or a lobster is drawn in one go.

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var spots := PackedVector2Array() ## The first UV set, free for a shader's use.
var order := PackedInt32Array()


## Adds a ready shape in one color.
func add(mesh: Mesh, place: Transform3D, color: Color, spot := Vector2.ZERO) -> void:
	var surface := Shapes.arrays_of(mesh)
	var from := points.size()
	var made: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	points.append_array(place * made)
	normals.append_array(Transform3D(place.basis.orthonormalized(), Vector3.ZERO) * (surface[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var one := PackedColorArray()
	one.resize(made.size())
	one.fill(color)
	colors.append_array(one)
	var here := PackedVector2Array()
	here.resize(made.size())
	here.fill(spot)
	spots.append_array(here)
	if surface[Mesh.ARRAY_INDEX] == null:
		for i: int in made.size():
			order.append(from + i)
	else:
		for i: int in surface[Mesh.ARRAY_INDEX] as PackedInt32Array:
			order.append(from + i)


## A smooth sheet. `at` and `color` get a row and a column. Its outside is on the side
## of (one row on) x (one column on).
func grid(rows: int, columns: int, place: Transform3D, at: Callable, color: Callable) -> void:
	var from := points.size()
	var made := PackedVector3Array()
	for i: int in rows:
		for j: int in columns:
			made.append(at.call(i, j))
			colors.append(color.call(i, j))
			spots.append(Vector2.ZERO)
	var facing := PackedVector3Array()
	facing.resize(made.size())
	for i: int in rows - 1:
		for j: int in columns - 1:
			var a := i * columns + j
			var way := (made[a + columns + 1] - made[a]).cross(made[a + 1] - made[a + columns])
			for k: int in [a, a + 1, a + columns, a + columns + 1]:
				facing[k] += way
			for k: int in [a, a + 1, a + columns, a + columns, a + 1, a + columns + 1]:
				order.append(from + k)
	for i: int in rows: # A sheet that closes on itself has no seam.
		var first := i * columns
		var last := first + columns - 1
		if made[first].is_equal_approx(made[last]):
			facing[first] += facing[last]
			facing[last] = facing[first]
	points.append_array(place * made)
	for way: Vector3 in facing:
		normals.append((place.basis * way).normalized() if way.length_squared() > 1e-18 else place.basis.y.normalized())


func is_empty() -> bool:
	return points.is_empty()


func mesh(material: Material) -> ArrayMesh:
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_COLOR] = colors
	surface[Mesh.ARRAY_TEX_UV] = spots
	surface[Mesh.ARRAY_INDEX] = order
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	result.surface_set_material(0, material)
	return result


## Paint that takes its color from the points.
static func paint(roughness := 0.5, metal := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.vertex_color_use_as_albedo = true
	result.vertex_color_is_srgb = true
	result.roughness = roughness
	result.metallic = metal
	return result
