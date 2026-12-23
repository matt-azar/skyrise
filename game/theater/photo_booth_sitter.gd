class_name PhotoSitter
extends Node3D
## Whoever is on the stool, as the booth's camera sees them. Only film sees it:
## it is on a render layer that the player's own eyes leave out.
##
## The origin is on top of the stool, facing +Z.

const HEAD := Vector3(0, 0.62, 0.0)

var head: Node3D
var body: Node3D


## The stranger has no face and wears a hat.
func _init(stranger: bool) -> void:
	var coat := "#15110f r0.95" if stranger else "#2d2623 r0.95"
	var skin := "#8d8780 r1" if stranger else "#c9a893 r0.75"
	body = Node3D.new()
	add_child(body)
	_lathe([Vector2(0.17, 0), Vector2(0.175, 0.2), Vector2(0.19, 0.34), Vector2(0.185, 0.41), Vector2(0.12, 0.465),
			Vector2(0.06, 0.49), Vector2(0.05, 0.5)], Vector2(1.12, 0.62), Vector3.ZERO, coat, body)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(0.13, 0.15, 0.14), Vector3(side * 0.185, 0.37, 0), coat, body)
		var arm := _lathe([Vector2(0.046, -0.32), Vector2(0.056, -0.1), Vector2(0.06, 0.0)], Vector2.ONE,
				Vector3(side * 0.205, 0.37, 0.0), coat, body)
		arm.rotation = Vector3(deg_to_rad(-22), 0, side * deg_to_rad(5))
	if not stranger: # A pale shirt between dark lapels, and a tie.
		var shirt := _mesh(Blocks.box_mesh(Vector3(0.085, 0.2, 0.012), "#cfcac0 r0.9"), Vector3(0, 0.385, 0.107), body)
		shirt.rotation.x = deg_to_rad(-14)
		var tie := _mesh(Blocks.box_mesh(Vector3(0.026, 0.19, 0.008), "#4a1015 r0.8"), Vector3(0, 0.375, 0.119), body)
		tie.rotation.x = deg_to_rad(-14)
		for side: float in [-1.0, 1.0]:
			var lapel := _mesh(Blocks.box_mesh(Vector3(0.045, 0.24, 0.014), "#1d1917 r0.95"), Vector3(side * 0.055, 0.375, 0.113), body)
			lapel.rotation = Vector3(deg_to_rad(-14), 0, side * deg_to_rad(-15))
			_ball(Vector3(0.05, 0.022, 0.05), Vector3(side * 0.028, 0.478, 0.062), "#cfcac0 r0.9", body)
	_lathe([Vector2(0.05, 0), Vector2(0.046, 0.1)], Vector2.ONE, Vector3(0, 0.46, 0.002), skin, body)
	head = Node3D.new()
	head.position = HEAD
	add_child(head)
	_lathe([Vector2(0, -0.118), Vector2(0.028, -0.113), Vector2(0.05, -0.088), Vector2(0.064, -0.045), Vector2(0.072, 0.0),
			Vector2(0.074, 0.045), Vector2(0.066, 0.085), Vector2(0.042, 0.115), Vector2(0, 0.126)], Vector2(1, 1.22),
			Vector3.ZERO, skin, head)
	if stranger:
		_lathe([Vector2(0.155, 0.055), Vector2(0.16, 0.06), Vector2(0.09, 0.068), Vector2(0.086, 0.075), Vector2(0.08, 0.16),
				Vector2(0.05, 0.172), Vector2(0, 0.165)], Vector2(1, 1.12), Vector3.ZERO, "#100d0c r0.95", head)
	else:
		_face(skin)
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var shape := node as MeshInstance3D
		shape.layers = 1 << (Theater.ONLY_ON_FILM - 1)
		shape.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _face(skin: String) -> void:
	const DARK := "#1c1412 r0.9"
	# Hair, swept over from one side.
	var hair := _ball(Vector3(0.162, 0.14, 0.186), Vector3(0, 0.063, -0.014), DARK, head)
	hair.rotation = Vector3(deg_to_rad(-16), 0, deg_to_rad(-6))
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(0.018, 0.05, 0.03), Vector3(side * 0.073, -0.002, -0.004), skin, head)
		_ball(Vector3(0.034, 0.02, 0.014), Vector3(side * 0.029, 0.012, 0.0795), "#7e5f50 r1", head)
		_ball(Vector3(0.024, 0.011, 0.012), Vector3(side * 0.029, 0.009, 0.083), "#e8e2d8 r0.5", head)
		_ball(Vector3(0.011, 0.012, 0.008), Vector3(side * 0.029, 0.009, 0.087), "#120c0a r0.2", head)
		var brow := _ball(Vector3(0.036, 0.008, 0.014), Vector3(side * 0.03, 0.029, 0.082), DARK, head)
		brow.rotation.z = side * deg_to_rad(-7)
	var nose := _ball(Vector3(0.02, 0.05, 0.028), Vector3(0, -0.012, 0.086), skin, head)
	nose.rotation.x = deg_to_rad(-10)
	_ball(Vector3(0.028, 0.016, 0.022), Vector3(0, -0.03, 0.088), skin, head)
	_ball(Vector3(0.042, 0.009, 0.014), Vector3(0, -0.058, 0.074), "#7a4238 r0.7", head)


func _ball(size: Vector3, at: Vector3, material: String, parent: Node3D) -> MeshInstance3D:
	return _mesh(Shapes.sphere(size, Blocks.material(material)), at, parent)


func _lathe(outline: Array[Vector2], stretch: Vector2, at: Vector3, material: String, parent: Node3D) -> MeshInstance3D:
	return _mesh(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 28, stretch), at, parent)


func _mesh(mesh: Mesh, at: Vector3, parent: Node3D) -> MeshInstance3D:
	return Blocks.add_mesh(parent, "Part", mesh, at)
