extends Prop
## The winding key on its hook, and an empty hook once it is gone.

var _key: Node3D
var _handle: Interactable


func _ready() -> void:
	_key = pivot(Vector3(0, -0.02, 0.03))
	_shape(_key)
	_handle = handle("Take the winding key", Vector3(0.14, 0.2, 0.1), Vector3(0, -0.03, 0.04), _use)


func _use(player: Player) -> void:
	if not _key.visible:
		if Hands.has(self, "clock_key"):
			Hands.of(player).discard()
			_show(true)
		else:
			Captions.say(self, "The key's hook. The key is with someone. It might be you.")
		return
	var held := Held.new(&"clock_key", "Winding key", Vector3(0.05, 0.02, 0.12))
	var inner := Node3D.new()
	inner.rotation = Vector3(-PI / 2, 0, 0)
	inner.position = Vector3(0, 0.008, 0)
	held.add_child(inner)
	_shape(inner)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.3, 0)), Vector3(0.18, -0.2, -0.42))
	Hands.of(player).take(held)
	_show(false)


func _show(there: bool) -> void:
	_key.visible = there
	_handle.prompt = "Take the winding key" if there else "Hang up the key"
	sound("mall_jingle", Vector3.ZERO, -14.0, 0.8)


func _shape(parent: Node3D) -> void:
	var whole := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("brass"))
	for side: float in [-1.0, 1.0]:
		var ring := PackedVector3Array()
		for i: int in 13:
			ring.append(Vector3(side * 0.021 + cos(TAU * i / 12.0) * 0.016, 0.02 + sin(TAU * i / 12.0) * 0.018, 0))
		tool.append_from(Shapes.tube(ring, 0.004, null, 6), 0, Transform3D.IDENTITY)
	tool.append_from(Shapes.tube(PackedVector3Array([Vector3(0, 0.02, 0), Vector3(0, -0.06, 0)]), 0.006, null, 8), 0, Transform3D.IDENTITY)
	tool.commit(whole)
	part(whole, Vector3.ZERO, parent)
