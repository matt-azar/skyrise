class_name TrickModel
extends RefCounted
## Gathers many small painted shapes into one mesh. Their colors are kept in
## its points, so a whole puppet limb or street draws in one go.

const MATTE := "matte"
const METAL := "metal"
const GLOW := "glow"

static var _paints: Dictionary[String, StandardMaterial3D] = {}
static var _shapes: Dictionary[String, Mesh] = {}
static var _arrays: Dictionary[Mesh, Array] = {} # Of the shapes used over and over.

var _heaps: Dictionary[String, Heap] = {}


## The points that share one finish.
class Heap:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()


static func finish(id: String) -> StandardMaterial3D:
	if _paints.is_empty():
		var matte := StandardMaterial3D.new()
		matte.roughness = 0.82
		var metal := StandardMaterial3D.new()
		metal.roughness = 0.36
		metal.metallic = 0.55
		var glow := StandardMaterial3D.new()
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.7, 0.36)
		glow.emission_energy_multiplier = 1.8
		_paints = {MATTE: matte, METAL: metal, GLOW: glow}
		for paint: StandardMaterial3D in _paints.values():
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
	return _paints[id]


func add(mesh: Mesh, place: Transform3D, color: String, look := MATTE) -> TrickModel:
	if not _heaps.has(look):
		_heaps[look] = Heap.new()
	var heap := _heaps[look]
	var from: Array = _arrays[mesh] if _arrays.has(mesh) else mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var first := heap.points.size()
	heap.points.append_array(place * points)
	heap.normals.append_array(Transform3D(place.basis.inverse().transposed()) * (from[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color(color))
	heap.colors.append_array(colors)
	# Turned shapes have no index of their own.
	var corners := PackedInt32Array(range(points.size())) if from[Mesh.ARRAY_INDEX] == null else (from[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for i: int in corners.size():
		corners[i] += first
	heap.corners.append_array(corners)
	return self


func box(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE) -> TrickModel:
	return add(_shape("box"), _place(size, at, turn), color, look)


## An egg that fits inside `size`.
func ball(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE) -> TrickModel:
	return add(_shape("ball" if size[size.max_axis_index()] < 0.18 else "big_ball"), _place(size, at, turn), color, look)


## An upright rod, or a flat disk.
func rod(wide: float, tall: float, at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE) -> TrickModel:
	return add(_shape("rod"), _place(Vector3(wide, tall, wide), at, turn), color, look)


## A round spike standing on `at`.
func cone(wide: float, tall: float, at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE) -> TrickModel:
	var place := _place(Vector3(wide, tall, wide), at, turn)
	place.origin += place.basis.y * 0.5
	return add(_shape("cone"), place, color, look)


## A bar between two points.
func bar(from: Vector3, to: Vector3, wide: float, color: String, look := MATTE) -> TrickModel:
	var along := to - from
	var basis := Basis(Quaternion(Vector3.UP, along.normalized())) if along.normalized().y > -0.999 else Basis.IDENTITY
	return add(_shape("rod"), Transform3D(basis * Basis.from_scale(Vector3(wide, along.length(), wide)), (from + to) / 2.0), color, look)


func lathe(outline: Array[Vector2], at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE, sides := 18) -> TrickModel:
	return add(Shapes.lathe(PackedVector2Array(outline), null, sides), _place(Vector3.ONE, at, turn), color, look)


func tube(path: Array[Vector3], radius: float, color: String, look := MATTE) -> TrickModel:
	return add(Shapes.tube(PackedVector3Array(path), radius, null, 7), Transform3D.IDENTITY, color, look)


func rounded(size: Vector3, radius: float, at: Vector3, color: String, turn := Vector3.ZERO, look := MATTE) -> TrickModel:
	return add(Blocks.rounded_mesh(size, radius, "metal"), _place(Vector3.ONE, at, turn), color, look)


func mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	for look: String in _heaps:
		var heap := _heaps[look]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = heap.points
		arrays[Mesh.ARRAY_NORMAL] = heap.normals
		arrays[Mesh.ARRAY_COLOR] = heap.colors
		arrays[Mesh.ARRAY_INDEX] = heap.corners
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, finish(look))
	return made


func put(parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var node := Blocks.add_mesh(parent, "Part", mesh(), at)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func _place(size: Vector3, at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at)


static func _shape(id: String) -> Mesh:
	if not _shapes.has(id):
		match id:
			"box":
				_shapes[id] = BoxMesh.new()
			"ball", "big_ball":
				var ball_mesh := SphereMesh.new()
				ball_mesh.radial_segments = 20 if id == "ball" else 40
				ball_mesh.rings = 10 if id == "ball" else 20
				_shapes[id] = ball_mesh
			_:
				var rod_mesh := CylinderMesh.new()
				rod_mesh.top_radius = 0.5 if id == "rod" else 0.06
				rod_mesh.bottom_radius = 0.5
				rod_mesh.height = 1.0
				rod_mesh.radial_segments = 14
				rod_mesh.rings = 0
				_shapes[id] = rod_mesh
		_arrays[_shapes[id]] = _shapes[id].surface_get_arrays(0)
	return _shapes[id]
