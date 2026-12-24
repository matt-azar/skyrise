class_name HotelChipStack
extends MultiMeshInstance3D
## Stacks of chips on a table, and the chips the player owns. The house never
## lets anybody run out for good.

const START := 100
const LEAST := 5
const WORTH: Array[int] = [100, 25, 5, 1]
const COLORS: Array[Color] = [Color("1a1a20"), Color("1d6b45"), Color("a8242c"), Color("e6dcc0")]
const HIGH := 0.0045
const RADIUS := 0.021

static var _spare: Dictionary = {} # Where there is no hotel, such as in a test.
static var _mesh: ArrayMesh

var amount := 0


static func book(from: Node) -> Dictionary:
	var hotel := Hotel.of(from)
	var memory: Dictionary = hotel.memory if hotel != null else _spare
	return memory.get_or_add("cards", {"chips": START, "best": START, "hands": 0, "won": 0, "spins": 0, "stakes": 0})


static func owned(from: Node) -> int:
	return int(book(from).chips)


static func add(from: Node, change: int) -> void:
	var notes := book(from)
	notes.chips = maxi(int(notes.chips) + change, 0)
	notes.best = maxi(int(notes.best), int(notes.chips))
	from.get_tree().call_group(&"hotel_chips", &"count_again")


## Tops the player up if they cannot make the smallest bet. True if it did.
static func stake(from: Node) -> bool:
	if owned(from) >= LEAST:
		return false
	var notes := book(from)
	notes.stakes = int(notes.stakes) + 1
	add(from, START - int(notes.chips))
	Captions.say(from, "A fresh stack slides across the felt. Nobody asks you to sign for it.", 5.0)
	return true


func _init() -> void:
	if _mesh == null:
		_mesh = _build()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _mesh
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Lays out `total` in chips, one stack for each kind, side by side.
func show_amount(total: int) -> void:
	amount = total
	var places: Array[Transform3D] = []
	var paints: Array[Color] = []
	var left := total
	var stack := 0
	for kind: int in WORTH.size():
		var count := left / WORTH[kind]
		if kind == 0:
			count = mini(count, 60)
		left -= count * WORTH[kind]
		if kind == 0:
			left = left % 100
		for i: int in count:
			if i > 0 and i % 15 == 0:
				stack += 1
			var wobble := Vector2(sin(i * 5.1 + kind), cos(i * 3.7 + kind)) * 0.0009
			places.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3((stack % 5) * 0.047 + wobble.x, (i % 15) * HIGH, (stack / 5) * 0.047 + wobble.y)))
			paints.append(COLORS[kind])
		if count > 0:
			stack += 1
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i])
		multimesh.set_instance_color(i, paints[i])


static func _build() -> ArrayMesh:
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 0.4
	var mesh := Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0), Vector2(RADIUS, 0), Vector2(RADIUS, HIGH * 0.94), Vector2(0.0001, HIGH * 0.94)]), cloth, 16)
	var tool := SurfaceTool.new() # Pale blocks round the edge.
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 6:
		var block := BoxMesh.new()
		block.size = Vector3(0.008, HIGH * 0.96, 0.004)
		tool.append_from(Shapes.loose(block), 0, Transform3D(Basis(Vector3.UP, TAU * i / 6), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, HIGH * 0.48, RADIUS - 0.0014)))
	tool.set_material(Blocks.material("#efe6cf r0.4"))
	return tool.commit(mesh)
