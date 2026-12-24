class_name HauntedFinery
## Clothes from the attic trunks. Mirrors show them on the player, and nobody
## in them.

const NAMES: Dictionary[String, String] = {"undertaker": "undertaker's coat and hat", "bride": "wedding dress", "widow": "widow's weeds"}
const WORN := ^"HauntedFinery"
const GROUP := &"haunted_finery" ## Told `finery_changed` when the player changes.


static func worn(from: Node) -> String:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	var clothes := player.get_node_or_null(WORN) if player != null else null
	return String(clothes.get_meta(&"kind")) if clothes != null and not clothes.is_queued_for_deletion() else ""


static func wear(player: Player, kind: String) -> void:
	var old := player.get_node_or_null(WORN)
	if old != null:
		player.remove_child(old)
		old.queue_free()
	if not kind.is_empty():
		var clothes := Outfit.new()
		clothes.name = String(WORN)
		clothes.set_meta(&"kind", kind)
		clothes.player = player
		player.add_child(clothes)
		build(kind, clothes)
		for mesh: Node in clothes.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
	player.get_tree().call_group(GROUP, &"finery_changed")


## Turns with the player, whose body does not turn by itself.
class Outfit extends Node3D:
	var player: Player

	func _process(_delta: float) -> void:
		rotation.y = player.yaw + PI


## Clothes standing by themselves on the ground, facing +Z.
static func build(kind: String, parent: Node3D) -> void:
	match kind:
		"undertaker":
			_lathe([Vector2(0.27, 0.42), Vector2(0.24, 0.8), Vector2(0.17, 1.06), Vector2(0.21, 1.3), Vector2(0.19, 1.41), Vector2(0.07, 1.47)], "#15141a r0.8", parent, Vector2(1, 0.72))
			for side: float in [-1.0, 1.0]:
				_mesh(HauntedShapes.tube(PackedVector3Array([Vector3(side * 0.2, 1.38, 0), Vector3(side * 0.27, 1.12, 0.02), Vector3(side * 0.25, 0.86, 0.08)]), 0.055, Blocks.material("#15141a r0.8")), parent)
				_mesh(HauntedShapes.tube(PackedVector3Array([Vector3(side * 0.1, 0.82, 0), Vector3(side * 0.1, 0.04, 0.01)]), 0.075, Blocks.material("#1c1b20 r0.8")), parent)
				_mesh(HauntedShapes.prism(PackedVector2Array([Vector2(side * 0.02, 1.08), Vector2(side * 0.1, 1.3), Vector2(side * 0.05, 1.44), Vector2(0, 1.12)]), 0.012, Blocks.material("haunted_velvet_black")), parent, Vector3(0, 0, 0.152))
			_mesh(HauntedShapes.prism(PackedVector2Array([Vector2(-0.05, 1.42), Vector2(0.05, 1.42), Vector2(0, 1.12)]), 0.01, Blocks.material("#e6dfd0 r0.8")), parent, Vector3(0, 0, 0.146))
			_lathe([Vector2(0.16, 1.755), Vector2(0.158, 1.745), Vector2(0.1, 1.74), Vector2(0.098, 1.84), Vector2(0.108, 1.93), Vector2(0.0001, 1.932)], "#101014 r0.3", parent, Vector2(0.92, 1.05))
			_lathe([Vector2(0.102, 1.75), Vector2(0.101, 1.79)], "haunted_velvet_black", parent, Vector2(0.94, 1.07))
		"bride", "widow":
			var cloth := "#d8cdb6 r0.85" if kind == "bride" else "#121015 r0.9"
			var lace := "#ece4d2 r0.9 a0.45" if kind == "bride" else "#08080a r0.9 a0.62"
			_folds(cloth, parent)
			_lathe([Vector2(0.13, 1.04), Vector2(0.19, 1.26), Vector2(0.17, 1.38), Vector2(0.075, 1.44), Vector2(0.066, 1.53)], cloth, parent, Vector2(1, 0.8))
			for side: float in [-1.0, 1.0]:
				_mesh(HauntedShapes.tube(PackedVector3Array([Vector3(side * 0.18, 1.36, 0), Vector3(side * 0.25, 1.14, 0.03), Vector3(side * 0.13, 0.98, 0.16)]), 0.042, Blocks.material(cloth)), parent)
				_mesh(HauntedShapes.sphere(Vector3(0.17, 0.17, 0.17), Blocks.material(cloth), 14), parent, Vector3(side * 0.19, 1.34, 0))
			for i: int in 6:
				_mesh(HauntedShapes.sphere(Vector3.ONE * 0.016, Blocks.material("haunted_bone" if kind == "bride" else "#26262c r0.2"), 8), parent, Vector3(0, 1.1 + i * 0.055, 0.135 + minf(i, 3) * 0.006))
			_lathe([Vector2(0.21, 1.2), Vector2(0.17, 1.5), Vector2(0.12, 1.72), Vector2(0.06, 1.78), Vector2(0.0001, 1.79)], lace, parent, Vector2(1, 0.95))
			if kind == "bride":
				for i: int in 9:
					var angle := PI * i / 8.0
					_mesh(HauntedShapes.sphere(Vector3.ONE * 0.034, Blocks.material("#e9dfc6 r0.9"), 8), parent, Vector3(cos(angle) * 0.1, 1.72 + sin(angle) * 0.02, 0.03 + sin(angle) * 0.09))
			else:
				_lathe([Vector2(0.12, 1.72), Vector2(0.115, 1.7), Vector2(0.1, 1.78), Vector2(0.05, 1.83), Vector2(0.0001, 1.84)], "haunted_velvet_black", parent)


## A skirt with real folds.
static func _folds(cloth: String, parent: Node3D) -> void:
	const AROUND := 64
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(cloth))
	var rings: Array[PackedVector3Array] = []
	for level: Vector3 in [Vector3(0.12, 1.06, 0), Vector3(0.17, 0.98, 0.004), Vector3(0.24, 0.7, 0.014), Vector3(0.31, 0.35, 0.02), Vector3(0.38, 0.01, 0.028)] as Array[Vector3]:
		var ring := PackedVector3Array()
		for i: int in AROUND:
			var angle := TAU * i / AROUND
			var out := level.x + level.z * (sin(angle * 11.0) + 0.5 * sin(angle * 17.0 + 1.0))
			ring.append(Vector3(sin(angle) * out, level.y, cos(angle) * out * 0.95))
		rings.append(ring)
	for r: int in rings.size() - 1:
		for i: int in AROUND:
			var next := (i + 1) % AROUND
			for point: Vector3 in [rings[r][i], rings[r][next], rings[r + 1][next], rings[r][i], rings[r + 1][next], rings[r + 1][i]] as Array[Vector3]:
				tool.add_vertex(point)
	tool.generate_normals()
	_mesh(tool.commit(), parent)


static func _lathe(outline: Array[Vector2], paint: String, parent: Node3D, stretch := Vector2.ONE) -> void:
	_mesh(HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(paint), 24, stretch), parent)


static func _mesh(mesh: Mesh, parent: Node3D, at := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
