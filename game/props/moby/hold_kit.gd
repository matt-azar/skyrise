class_name MobyHoldKit
extends RefCounted
## Gathers the parts of a thing into one mesh for hold_things.gdshader, so a sea chest
## full of belongings is a single draw. Sizes are in meters, and `at` is a part's middle.
##
##   var kit := MobyHoldKit.new()
##   kit.box(Vector3(0.8, 0.4, 0.4), Vector3(0, 0.2, 0), "oak")
##   add_child(kit.node())

## Color, roughness, metal, grain and glow.
const LOOKS: Dictionary[String, Array] = {
	"oak": ["6b4c33", 0.75, 0.0, 1.0, 0.0],
	"dark_oak": ["46331f", 0.7, 0.0, 1.0, 0.0],
	"stave": ["7a5a3c", 0.7, 0.0, 1.0, 0.0],
	"head": ["8a6a48", 0.75, 0.0, 1.0, 0.0],
	"pine": ["a08258", 0.85, 0.0, 1.0, 0.0],
	"war_wood": ["3d291e", 0.5, 0.0, 0.9, 0.0], # The coffin's dark island planks.
	"new_wood": ["b79a6c", 0.8, 0.0, 0.8, 0.0],
	"tar": ["1b1712", 0.5, 0.0, 0.5, 0.0],
	"pitch": ["0b0908", 0.18, 0.0, 0.0, 0.0],
	"iron": ["2e2f30", 0.62, 0.55, 0.0, 0.0],
	"rust": ["4a2f22", 0.85, 0.3, 0.0, 0.0],
	"steel": ["8d9092", 0.32, 0.9, 0.0, 0.0],
	"brass": ["a5813f", 0.38, 0.85, 0.0, 0.0],
	"gold": ["c79a3c", 0.28, 0.95, 0.0, 0.0],
	"tin": ["8f9290", 0.45, 0.75, 0.0, 0.0],
	"pewter": ["7d7f80", 0.45, 0.8, 0.0, 0.0],
	"copper": ["8c5535", 0.4, 0.85, 0.0, 0.0],
	"rope": ["8f7a55", 0.95, 0.0, 0.0, 0.0],
	"oakum": ["a08a5c", 1.0, 0.0, 0.0, 0.0],
	"tarred": ["2b241b", 0.8, 0.0, 0.0, 0.0],
	"bone": ["ddd2b8", 0.45, 0.0, 0.0, 0.0],
	"wax": ["e2d8bc", 0.4, 0.0, 0.0, 0.0],
	"canvas": ["a39a82", 0.95, 0.0, 0.0, 0.0],
	"blanket": ["5c5f5c", 1.0, 0.0, 0.0, 0.0],
	"straw": ["9c8450", 1.0, 0.0, 0.0, 0.0],
	"red": ["6e2a22", 0.85, 0.0, 0.0, 0.0],
	"blue": ["2f4358", 0.85, 0.0, 0.0, 0.0],
	"green": ["41513a", 0.85, 0.0, 0.0, 0.0],
	"mustard": ["8a6a2c", 0.85, 0.0, 0.0, 0.0],
	"wool": ["8b8478", 1.0, 0.0, 0.0, 0.0],
	"linen": ["bcb199", 0.95, 0.0, 0.0, 0.0],
	"leather": ["4f3324", 0.6, 0.0, 0.0, 0.0],
	"boot": ["1f1a16", 0.45, 0.0, 0.0, 0.0],
	"oilskin": ["6f5a26", 0.4, 0.0, 0.0, 0.0],
	"clay": ["b9ad97", 0.8, 0.0, 0.0, 0.0],
	"clay_red": ["8a4630", 0.9, 0.0, 0.0, 0.0],
	"paper": ["cbbd97", 0.95, 0.0, 0.0, 0.0],
	"ink": ["16130f", 0.4, 0.0, 0.0, 0.0],
	"glass": ["3c4f3c", 0.12, 0.0, 0.0, 0.0],
	"oil": ["a8853f", 0.1, 0.0, 0.0, 0.0],
	"bread": ["a88653", 0.95, 0.0, 0.0, 0.0],
	"earth": ["33271b", 1.0, 0.0, 0.0, 0.0],
	"leaf": ["4d6a35", 0.8, 0.0, 0.0, 0.0],
	"lemon": ["b89a33", 0.6, 0.0, 0.0, 0.0],
	"flame": ["ffb45e", 1.0, 0.0, 0.0, 3.2],
	"ember": ["d8481c", 1.0, 0.0, 0.0, 1.6],
	"milk": ["d9d6cc", 0.3, 0.0, 0.0, 0.0],
	"dark": ["0c0a08", 1.0, 0.0, 0.0, 0.0],
}

static var _paint: ShaderMaterial
static var _shared: Dictionary[String, ArrayMesh] = {}

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _surface := PackedVector2Array()
var _other := PackedVector2Array()
var _place := Transform3D.IDENTITY


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://game/props/moby/hold_things.gdshader")
		_paint.set_shader_parameter(&"planks", load("res://art/textures/moby_timber/color.jpg"))
	return _paint


## A mesh built once under this name. `build` gets an empty kit to fill.
static func shared(id: String, build: Callable) -> ArrayMesh:
	if not _shared.has(id):
		var kit := MobyHoldKit.new()
		build.call(kit)
		_shared[id] = kit.mesh()
	return _shared[id]


## Where parts added from now on are measured from.
func from(place: Transform3D) -> MobyHoldKit:
	_place = place
	return self


func add(mesh_to_add: Mesh, look: String, at := Transform3D.IDENTITY, grain := 0) -> void:
	var arrays := Shapes.arrays_of(mesh_to_add)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] != null:
		var flat := PackedVector3Array()
		var flat_normals := PackedVector3Array()
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			flat.append(points[i])
			flat_normals.append(normals[i])
		points = flat
		normals = flat_normals
	var place := _place * at
	# Any other color can be written out, such as "#7a2c22", and comes out like cloth.
	var tint: Array = LOOKS[look] if not look.begins_with("#") else [look, 0.9, 0.0, 0.0, 0.0]
	var color := Color(String(tint[0])).srgb_to_linear()
	color.a = float(tint[3])
	_points.append_array(place * points)
	var turn := Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
	for normal: Vector3 in turn * normals:
		_normals.append(normal.normalized())
		_colors.append(color)
		_surface.append(Vector2(float(tint[1]), float(tint[2])))
		_other.append(Vector2(float(tint[4]), grain))


## A model from art/models, or one part of it. A look tints it, and "" keeps its own colors, as cloth.
func model(id: String, part := "", at := Transform3D.IDENTITY, look := "") -> void:
	var whole := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate()
	var shape := (whole if part.is_empty() else whole.get_node(part)) as MeshInstance3D
	var first := _colors.size()
	add(shape.mesh, look if look != "" else "#ffffff", at)
	var arrays := Shapes.arrays_of(shape.mesh)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i: int in order.size():
		_colors[first + i] *= Color(colors[order[i]], 1.0)
	whole.free()


## `turn` is in degrees.
func box(size: Vector3, at: Vector3, look: String, radius := 0.0, turn := Vector3.ZERO) -> void:
	var made: Mesh
	if radius > 0.0:
		made = _soft_box(size, minf(radius, size[size.min_axis_index()] * 0.499))
	else:
		made = BoxMesh.new()
		(made as BoxMesh).size = size
	add(made, look, Transform3D(Basis.from_euler(turn * PI / 180.0), at), size.max_axis_index())


## A box with soft edges, with a third of the triangles of Blocks.rounded_mesh.
static func _soft_box(size: Vector3, radius: float) -> ArrayMesh:
	var half := size / 2.0
	var inner := half - Vector3.ONE * radius
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for face: int in 6:
		var axis := face / 2
		var side := 1.0 if face % 2 == 0 else -1.0
		var a := (axis + 1) % 3
		var b := (axis + 2) % 3
		var first := points.size()
		for i: int in 4:
			for j: int in 4:
				var on := Vector3.ZERO
				on[axis] = side * half[axis]
				on[a] = [-half[a], -inner[a], inner[a], half[a]][i]
				on[b] = [-half[b], -inner[b], inner[b], half[b]][j]
				var core := on.clamp(-inner, inner)
				var way := (on - core).normalized()
				points.append(core + way * radius)
				normals.append(way)
		for i: int in 3:
			for j: int in 3:
				var at := first + i * 4 + j
				if side > 0.0:
					indices.append_array(PackedInt32Array([at, at + 5, at + 4, at, at + 1, at + 5]))
				else:
					indices.append_array(PackedInt32Array([at, at + 4, at + 5, at, at + 5, at + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func ball(size: Vector3, at: Vector3, look: String, sides := 14) -> void:
	add(Shapes.sphere(size, null, sides), look, Transform3D(Basis.IDENTITY, at))


## A turned shape standing on `at`. `axis` is where its top points.
func turned(outline: Array[Vector2], at: Vector3, look: String, axis := Vector3.UP, sides := 16) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, sides), look, Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())), at), axis.abs().max_axis_index())


func rod(path: Array[Vector3], radius: float, look: String, sides := 8) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), look, Transform3D.IDENTITY, 0)


## A flat outline, `deep` along z before it is turned (in degrees).
func plate(outline: Array[Vector2], deep: float, at: Vector3, look: String, turn := Vector3.ZERO) -> void:
	add(Shapes.prism(PackedVector2Array(outline), deep, null), look, Transform3D(Basis.from_euler(turn * PI / 180.0), at), 0)


## A flat coil of rope, `turns` wide and `layers` high.
func coil(at: Vector3, inner: float, turns: int, layers: int, thick: float, look := "rope") -> void:
	for layer: int in layers:
		var path: Array[Vector3] = []
		for i: int in turns * 14 + 1:
			var angle := TAU * i / 14.0
			var out := inner + thick * 1.9 * i / 14.0
			path.append(at + Vector3(cos(angle) * out, thick + layer * thick * 1.8, sin(angle) * out))
		rod(path, thick, look, 5)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _surface
	arrays[Mesh.ARRAY_TEX_UV2] = _other
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint())
	return made


## A node that draws a mesh, lit by the floor's probes. Small things vanish far away.
static func show(made: Mesh, reach := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = made
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = reach
	return node


func node(reach := 0.0) -> MeshInstance3D:
	return show(mesh(), reach)


## Lets the player point at a handle, or straight through it.
static func allow(handle: Interactable, now: bool) -> void:
	handle.enabled = now
	handle.collision_layer = Interactable.LAYER if now else 0
