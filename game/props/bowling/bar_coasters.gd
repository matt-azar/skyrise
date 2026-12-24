extends Prop
## A short stack of coasters.

const MOST := 6

var _stack: Array[Node3D] = []


func _ready() -> void:
	for i: int in MOST:
		var one := coaster()
		one.position = Vector3(0.0015 * sin(i * 2.0), i * 0.0036, 0.0015 * cos(i * 2.6))
		one.rotation.y = i * 0.4
		add_child(one)
		_stack.append(one)
	handle("Take a coaster", Vector3(0.11, 0.05, 0.11), Vector3(0, 0.02, 0), func(player: Player) -> void:
		var left := _stack.filter(func(one: Node3D) -> bool: return one.visible)
		if left.size() <= 1:
			Captions.say(self, "The last one is stuck to the table.")
			return
		(left.back() as Node3D).hide()
		sound("click", Vector3.ZERO, -22.0, 0.7)
		var item := Held.new(&"coaster", "Coaster", Vector3(0.092, 0.006, 0.092))
		item.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.13, -0.17, -0.34))
		item.add_child(coaster())
		Hands.of(player).take(item))


static func coaster() -> Node3D:
	var root := Node3D.new()
	BarMesh.once("coaster", root, func() -> void: _print(root))
	return root


static func _print(root: Node3D) -> void:
	for layer: Array in [[0.046, 0.0034, 0.0, "#efe2c6 r0.85"], [0.0425, 0.0003, 0.0034, "#1d6b6e r0.8"], [0.040, 0.0003, 0.0036, "#efe2c6 r0.85"]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.cylinder_mesh(Vector3(float(layer[0]) * 2.0, layer[1], float(layer[0]) * 2.0), layer[3])
		node.position.y = float(layer[2]) + float(layer[1]) / 2.0
		root.add_child(node)
	var pin := MeshInstance3D.new()
	pin.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.016), Vector2(0.006, -0.016), Vector2(0.0085, -0.006), Vector2(0.003, 0.007), Vector2(0.0045, 0.013), Vector2(0.002, 0.0165), Vector2(-0.002, 0.0165), Vector2(-0.0045, 0.013), Vector2(-0.003, 0.007), Vector2(-0.0085, -0.006)]), 0.0004, Blocks.material("#d4622a r0.8"))
	pin.position.y = 0.0041
	pin.rotation.x = -PI / 2.0
	root.add_child(pin)
