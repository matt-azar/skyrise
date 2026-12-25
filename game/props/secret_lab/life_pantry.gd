class_name LabLifePantry
extends LabLife
## Shelves of food for Specimen 9, three of each. A taken one is replaced from the
## back of the shelf once nobody looks.

const COLUMNS := 4
const FIRST := Vector3(-0.52, 1.46, 0.1)
const STEP := Vector2(0.347, 0.4)

var _fronts: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	words("SPECIMEN 9: FOOD", 0.038, Vector3(0, 1.94, 0.1745), INK, "sign")
	words("Enter every trial on the board.", 0.02, Vector3(0, 1.893, 0.1745), INK, "typed")
	var ids := LabLifeFood.FOODS.keys()
	for i: int in ids.size():
		var id: String = ids[i]
		var at := FIRST + Vector3(i % COLUMNS * STEP.x, -floori(float(i) / COLUMNS) * STEP.y, 0)
		var mesh := package(id)
		for behind: int in 3:
			var node := part(mesh, at + Vector3((behind - 1) * 0.012 if behind > 0 else 0.0, 0, -behind * 0.125))
			node.rotation.y = 0.07 * sin(i * 2.3 + behind * 1.9)
			node.visibility_range_end = 18.0
			if behind == 0:
				_fronts[id] = node
		_handles[id] = handle("Take the " + LabLifeFood.title(id).to_lower(), Vector3(0.17, 0.27, 0.2), at + Vector3(0, 0.12, 0), func(player: Player) -> void: _use(player, id))


## A can, jar or box with its label, standing on its origin. Shared by its copies.
static func package(id: String) -> ArrayMesh:
	var key := "lab life " + id
	if Ironwork.has(key):
		return Ironwork.kept(key)
	var label := paper("labels.webp")
	var cell := LabLifeFood.cell(id)
	var pieces: Array[Array] = []
	match id:
		"saltines", "bran_flakes", "custard", "marshmallows", "chalk":
			var size := Vector3(0.15, 0.225, 0.07) if id in ["saltines", "bran_flakes"] else Vector3(0.14, 0.125, 0.09)
			pieces = [[Ironwork.box(size, 0.0, "#%s r0.8" % LabLifeFood.FOODS[id][1] if id != "chalk" else "#dfe3e0 r0.8"), Vector3(0, size.y / 2.0, 0)]]
			var face := card(Vector2(size.x - 0.006, size.y - 0.008), cell, label)
			pieces.append([face, Vector3(0, size.y / 2.0, size.z / 2.0 + 0.0008)])
			pieces.append([Ironwork.box(Vector3(size.x * 0.5, 0.002, size.z * 0.6), 0.0, "#c9bfa4 r0.9"), Vector3(0, size.y, 0)])
		"mustard", "pickles", "walnuts":
			var fill := "#%s r0.2" % LabLifeFood.FOODS[id][1]
			pieces = [[Ironwork.spun([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.006), Vector2(0.05, 0.118), Vector2(0.038, 0.132), Vector2(0.037, 0.14)], fill, 14), Vector3.ZERO],
					[Ironwork.spun([Vector2(0.041, 0.138), Vector2(0.042, 0.142), Vector2(0.042, 0.158), Vector2(0.04, 0.16), Vector2(0, 0.161)], "#c8b273 r0.35 m0.7", 14), Vector3.ZERO],
					[wrapped(0.0508, 0.08, 0.62, cell, label), Vector3(0, 0.022, 0)]]
		_:
			pieces = [[Ironwork.spun([Vector2(0, 0.003), Vector2(0.046, 0.003), Vector2(0.046, 0), Vector2(0.0495, 0), Vector2(0.0495, 0.004), Vector2(0.048, 0.006), Vector2(0.048, 0.122), Vector2(0.0495, 0.124), Vector2(0.0495, 0.128), Vector2(0.046, 0.128), Vector2(0.046, 0.125), Vector2(0, 0.125)], "#b9bcbd r0.3 m0.85", 14), Vector3.ZERO],
					[wrapped(0.0486, 0.108, 1.0, cell.grow_side(SIDE_LEFT, 0.0), label), Vector3(0, 0.01, 0)]]
	return _joined(pieces, key)


## Ironwork.join leaves out where pictures go, so labels are added as they are.
static func _joined(pieces: Array[Array], key: String) -> ArrayMesh:
	var plain: Array[Array] = []
	var pictures: Array[Array] = []
	for piece: Array in pieces:
		var arrays := Shapes.arrays_of(piece[0] as Mesh)
		(pictures if (piece[0] as Mesh).surface_get_material(0) is StandardMaterial3D and arrays[Mesh.ARRAY_TEX_UV] != null and ((piece[0] as Mesh).surface_get_material(0) as StandardMaterial3D).albedo_texture != null else plain).append(piece)
	var made := Ironwork.join(plain, key)
	for piece: Array in pictures:
		var arrays := Shapes.arrays_of(piece[0] as Mesh)
		var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		for i: int in points.size():
			points[i] += piece[1] as Vector3
		arrays[Mesh.ARRAY_VERTEX] = points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, (piece[0] as Mesh).surface_get_material(0))
	return made


func _use(player: Player, id: String) -> void:
	var held := Hands.carried(self)
	if held != null and String(held.id) == "food:" + id:
		Hands.of(player).discard()
		_fronts[id].show()
		noise("lab_life_can", _handles[id].position, -12.0, 0.9)
		return
	if held != null and String(held.id).begins_with("food:"): # Swap one for another.
		var old := String(held.id).trim_prefix("food:")
		Hands.of(player).discard()
		_fronts[old].show()
	Hands.of(player).take(carry(id))
	_fronts[id].hide()
	noise("lab_life_can", _handles[id].position, -10.0, randf_range(0.95, 1.1))
	after(6.0, func() -> void: _restock(id))


static func carry(id: String) -> Held:
	var made := Held.new("food:" + id, LabLifeFood.title(id), Vector3(0.11, 0.2, 0.11))
	made.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.25, 0.05)), Vector3(0.2, -0.36, -0.52))
	var mesh := MeshInstance3D.new()
	mesh.mesh = package(id)
	made.add_child(mesh)
	return made


func _restock(id: String) -> void:
	if _fronts[id].visible:
		return
	if is_seen(_handles[id].position):
		after(3.0, func() -> void: _restock(id))
		return
	_fronts[id].show()
