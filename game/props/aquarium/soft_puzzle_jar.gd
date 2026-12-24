class_name PuzzleJar
extends Node3D
## A jar with a shrimp in it and a tight lid. This is only what it looks like:
## Prospera knows where the jar is.

const LID_AT := 0.178
const TALL := 0.17
const WIDE := 0.064

var lid: Node3D


## In the hand or on a shelf.
static func new_dry() -> PuzzleJar:
	var made := PuzzleJar.new()
	made._build(Blocks.material("#a8c8c4 r0.05 a0.22"), Blocks.material("aq_brass"), Blocks.material("#e87a58 r0.4"), Blocks.material("#f2efe4 r0.8"))
	return made


## Under water.
static func new_in(tank: Tank) -> PuzzleJar:
	var made := PuzzleJar.new()
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.5, 0.72, 0.75, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made._build(glass, tank.paint(Color(0.8, 0.58, 0.28), {"shine_color": Color(0.08, 0.055, 0.02)}),
			tank.paint(Color(0.95, 0.42, 0.28)), tank.paint(Color(0.9, 0.88, 0.8)))
	return made


static func held_jar() -> Held:
	var made := Held.new(&"puzzle_jar", "Puzzle jar", Vector3(0.14, 0.21, 0.14))
	made.add_child(new_dry())
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.17, -0.27, -0.46))
	return made


static func held_lid() -> Held:
	var made := Held.new(&"jar_lid", "Jar lid, wet", Vector3(0.14, 0.03, 0.14))
	made.add_child(_lid_mesh(Blocks.material("aq_brass")))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.16, -0.2, -0.42))
	return made


func show_lid(is_on: bool) -> void:
	lid.visible = is_on
	lid.position.y = LID_AT
	for node: Node in find_children("Shrimp*", "", true, false):
		(node as Node3D).visible = is_on


func _build(glass: Material, brass: Material, pink: Material, paper: Material) -> void:
	name = "Jar"
	var outline := PackedVector2Array([Vector2(0, 0.002), Vector2(WIDE - 0.008, 0.002), Vector2(WIDE, 0.012), Vector2(WIDE, 0.135),
			Vector2(WIDE - 0.004, 0.148), Vector2(WIDE - 0.012, 0.155), Vector2(WIDE - 0.012, TALL)])
	_add(Shapes.lathe(outline, glass, 24), Vector3.ZERO)
	_add(Shapes.lathe(PackedVector2Array([Vector2(WIDE + 0.0008, 0.045), Vector2(WIDE + 0.0008, 0.095)]), paper, 24), Vector3.ZERO)
	for i: int in 2:
		var curl := PackedVector3Array()
		for j: int in 9:
			var turn := -0.6 + j * 0.5
			curl.append(Vector3(sin(turn) * 0.022, cos(turn) * 0.022, 0))
		var shrimp := _add(Shapes.tube(curl, 0.008, pink, 7), Vector3(-0.012 + 0.026 * i, 0.03 + 0.018 * i, 0.01 - 0.02 * i))
		shrimp.name = "Shrimp%d" % i
		shrimp.rotation = Vector3(0.6 * i, 1.2 * i, 0.4)
	lid = Node3D.new()
	lid.name = "Lid"
	lid.position.y = LID_AT
	lid.add_child(_lid_mesh(brass))
	add_child(lid)


static func _lid_mesh(brass: Material) -> MeshInstance3D:
	var outline := PackedVector2Array([Vector2(0.058, -0.018), Vector2(0.062, -0.018), Vector2(0.062, 0.002), Vector2(0.058, 0.007),
			Vector2(0.04, 0.007), Vector2(0.038, 0.005), Vector2(0, 0.005)])
	var made := MeshInstance3D.new()
	made.mesh = Shapes.lathe(outline, brass, 24)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	# Two lugs to push against.
	for side: float in [-1.0, 1.0]:
		var lug := MeshInstance3D.new()
		lug.mesh = Shapes.sphere(Vector3(0.022, 0.016, 0.014), brass, 10)
		lug.position = Vector3(side * 0.062, -0.006, 0)
		lug.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.add_child(lug)
	return made


func _add(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
