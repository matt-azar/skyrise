class_name LabLife
extends GreenhouseLiving
## Base for the things in the lab's life sciences rooms. It adds pictures cut from
## the sheets in art/textures/lab_life/, and noises Specimen 9 can hear.

const SHEETS := "res://art/textures/lab_life/"
const MODELS := "res://art/models/lab_life/lab_life.glb" # From tools/secret_lab/life_models.py
const INK := Color("33404e")
const NINE := &"lab_life_nine"

static var _papers: Dictionary[String, StandardMaterial3D] = {}


## Specimen 9, or null in a test of one prop.
func nine() -> LabLifeNine:
	return get_tree().get_first_node_in_group(NINE) as LabLifeNine if is_inside_tree() else null


## A sound that Specimen 9 may look up at. `at` is from this prop's origin.
func noise(id: String, at := Vector3.ZERO, volume_db := 0.0, pitch := 1.0, interest := 0.5) -> void:
	sound(id, at, volume_db, pitch)
	var listener := nine()
	if listener != null:
		listener.hear(to_global(at), interest)


## A sculpted part, for what moves or is worked by the script.
func model(thing: String, at := Vector3.ZERO, parent: Node3D = self, turn := Vector3.ZERO) -> Node3D:
	return MadeModel.add(parent, MODELS, thing, at, turn)


## A sphere with only as many sides as its size needs.
func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Shapes.sphere(Vector3.ONE * radius * 2.0, Blocks.material(material), 8 if radius < 0.013 else (12 if radius < 0.03 else 18)), at, parent)


func cylinder(radius: float, height: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	var mesh := Blocks.cylinder_mesh(Vector3(radius * 2, height, radius * 2), material)
	mesh.radial_segments = 8 if radius < 0.013 else (14 if radius < 0.05 else 24)
	return part(mesh, at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	var wide := 0.0
	for point: Vector2 in outline:
		wide = maxf(wide, point.x)
	return part(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 10 if wide < 0.025 else (14 if wide < 0.05 else (18 if wide < 0.1 else 24))), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), 6 if radius < 0.006 else 8), Vector3.ZERO, parent)


## Tiny edges are left sharp: rounding a box takes 25 times the triangles.
func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return super(size, radius, at, material, parent) if radius > 0.013 else box(size, at, material, parent)


func say(text: String, seconds := 0.0) -> void:
	Captions.say(self, text, seconds)


## A material that shows one of the sheets.
static func paper(sheet: String, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f" % [sheet, glow]
	if not _papers.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS + sheet)
		made.roughness = 0.7
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_papers[key] = made
	return _papers[key]


## A flat card facing +Z with one cell of a sheet on it.
static func card(size: Vector2, cell: Rect2, material: Material, both := false) -> ArrayMesh:
	var half := size / 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3] + ([0, 2, 1, 0, 3, 2] if both else []))
	return _from(arrays, material)


## A label that goes `turns` of the way around a can, its middle toward +Z.
static func wrapped(radius: float, height: float, turns: float, cell: Rect2, material: Material) -> ArrayMesh:
	const STEPS := 18
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()
	for step: int in STEPS + 1:
		var part := float(step) / STEPS
		var angle := (part - 0.5) * TAU * turns
		var way := Vector3(sin(angle), 0, cos(angle))
		for up: float in [1.0, 0.0]:
			points.append(way * radius + Vector3(0, up * height, 0))
			normals.append(way)
			places.append(cell.position + cell.size * Vector2(part, 1.0 - up))
		if step < STEPS:
			var a := step * 2
			indices.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = indices
	return _from(arrays, material)


static func _from(arrays: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## True if the player could see a change at this point of the prop.
func is_seen(at: Vector3) -> bool:
	var annex := SecretLab.of(self)
	return annex != null and annex.is_watched(to_global(at))
