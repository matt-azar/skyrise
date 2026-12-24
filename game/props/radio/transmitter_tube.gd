class_name RadioTube
extends Held
## A transmitting tube. `health` is good, weak, odd or dead.

const TALL := 0.17


func _init(health := "good") -> void:
	super(StringName("tube:" + health), "Transmitter tube", Vector3(0.08, TALL, 0.08))
	data = {"health": health}
	mass = 0.2
	pose = Transform3D(Basis.from_euler(Vector3(0, 0, -0.25)), Vector3(0.2, -0.28, -0.46))
	add_child(shell(health))


func health() -> String:
	return data.health


## The tube without its glow, standing on its pins.
static func shell(health: String, scale_by := 1.0) -> Node3D:
	var node := Node3D.new()
	var glass := "#30343a r0.1 a0.5" if health == "dead" else "#dfe9ea r0.05 a0.09"
	_add(node, Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(0.026, 0.012), Vector2(0.026, 0.04), Vector2(0, 0.04)]), Blocks.material("#4a2a1c r0.35")))
	_add(node, Shapes.lathe(PackedVector2Array([Vector2(0.024, 0.04), Vector2(0.034, 0.055), Vector2(0.036, 0.09), Vector2(0.034, 0.12), Vector2(0.024, 0.143), Vector2(0.01, 0.155), Vector2(0, 0.156)]), Blocks.material(glass)))
	_add(node, Shapes.lathe(PackedVector2Array([Vector2(0.018, 0.06), Vector2(0.018, 0.115), Vector2(0.021, 0.117), Vector2(0.021, 0.058), Vector2(0.018, 0.06)]), Blocks.material("#55585c r0.5 m0.7")))
	_add(node, Shapes.lathe(PackedVector2Array([Vector2(0, 0.154), Vector2(0.008, 0.154), Vector2(0.008, TALL), Vector2(0, TALL)]), Blocks.material("#b9b4a6 r0.3 m0.9")))
	for i: int in 4:
		var pin := _add(node, Blocks.cylinder_mesh(Vector3(0.005, 0.014, 0.005), "#c9a55a r0.3 m1"))
		pin.position = Vector3(cos(TAU * i / 4.0) * 0.015, 0.007, sin(TAU * i / 4.0) * 0.015)
	node.scale = Vector3.ONE * scale_by
	return node


static func _add(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
