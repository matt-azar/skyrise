class_name CathedralCryptSprigs
extends Prop
## A jar of rosemary by the founders. A bunch from it is enough for all six.

const ID := &"cathedral_crypt_sprigs"

static var _green: Mesh
static var _blue: Mesh


func _ready() -> void:
	for i: int in 9:
		var stem := make_sprig()
		stem.position = Vector3(0, 0.09, 0)
		stem.rotation = Vector3(0.32 * sin(i * 2.4), i * 1.1, 0.32 * cos(i * 2.4))
		add_child(stem)
	handle("Take some rosemary", Vector3(0.22, 0.36, 0.22), Vector3(0, 0.2, 0), func(player: Player) -> void:
		if Hands.has(self, ID):
			Captions.say(self, "You have enough for all six tombs.")
			return
		var bunch := Held.new(ID, "Rosemary", Vector3(0.1, 0.22, 0.1))
		for i: int in 5:
			var stem := make_sprig()
			stem.rotation = Vector3(0.16 * sin(i * 2.4), i * 1.3, 0.16 * cos(i * 2.4))
			bunch.add_child(stem)
		bunch.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0, -0.25)), Vector3(0.2, -0.3, -0.45))
		Hands.of(player).take(bunch)
		sound("cathedral_crypt_sprig", Vector3(0, 0.2, 0), -4.0))


## One sprig, standing on its cut end. With flowers once the founders have been called on.
static func make_sprig(flowers := false) -> Node3D:
	if _green == null:
		_green = _leaves()
		_blue = _petals()
	var node := Node3D.new()
	for mesh: Mesh in [_green, _blue] if flowers else [_green]:
		var made := MeshInstance3D.new()
		made.mesh = mesh
		made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		made.visibility_range_end = 14.0
		node.add_child(made)
	return node


static func _leaves() -> Mesh:
	var paint := Blocks.material("#4c5d3c r0.8")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.004, 0.1, 0), Vector3(0, 0.2, 0.003)]), 0.002, paint, 5)), 0, Transform3D.IDENTITY)
	var leaf := Shapes.loose(Shapes.sphere(Vector3(0.007, 0.034, 0.004), paint, 5))
	for i: int in 22:
		var turn := Basis(Vector3.UP, i * 2.39) * Basis(Vector3.RIGHT, 0.75)
		tool.append_from(leaf, 0, Transform3D(turn, Vector3(0, 0.045 + i * 0.0072, 0) + turn * Vector3(0, 0.014, 0)))
	return tool.commit()


static func _petals() -> Mesh:
	var paint := Blocks.material("#5b74c9 r0.6 g0.15")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var petal := Shapes.loose(Shapes.sphere(Vector3(0.011, 0.008, 0.011), paint, 5))
	for i: int in 11:
		tool.append_from(petal, 0, Transform3D(Basis.IDENTITY, Vector3(0.016 * cos(i * 2.4), 0.085 + i * 0.011, 0.016 * sin(i * 2.4))))
	return tool.commit()
