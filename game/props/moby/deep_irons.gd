class_name MobyDeepIrons
extends Prop
## Harpoons standing in the sand. Some have been in him and came out twisted.

const TAKE := [Vector3(0, 0, 0), Vector3(0.62, 0, 0.35)]
const LEANS := [Vector3(7, 0, -9), Vector3(-11, 40, 6)]

var left := 2

var _straight: Array[Node3D] = []


func _ready() -> void:
	for i: int in 2:
		_straight.append(MobyDeep.add(self, "iron", MobyDeep.thing(0.5), TAKE[i] - Vector3.UP * 0.32, LEANS[i]))
	MobyDeep.add(self, "bent_iron", MobyDeep.thing(0.2), Vector3(-0.55, -0.2, 0.3), Vector3(16, 0, 12))
	MobyDeep.add(self, "bent_iron", MobyDeep.thing(0.2), Vector3(0.2, 0.09, -0.75), Vector3(0, 65, 86))
	handle("Take up a harpoon", Vector3(1.1, 1.3, 0.8), Vector3(0.25, 1.05, 0.15), _use)
	remember()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"moby_deep_iron":
		hands.discard()
		left += 1
		sound("moby_deep_plant", TAKE[0])
	elif left > 0:
		left -= 1
		hands.take(_iron())
		sound("moby_deep_draw", TAKE[0])
	else:
		Captions.say(self, "The rest are no use to anyone.", 3.0)
	_show()


func _iron() -> Held:
	var held := Held.new(&"moby_deep_iron", "Harpoon", Vector3(0.08, 0.08, 2.2))
	held.pose = Transform3D(Basis.from_euler(Vector3(-1.35, 0.12, 0)), Vector3(0.3, -0.34, 0.35))
	held.mass = 3.0
	for paint: Array in [[0.0, 1.2, 0.021, "#5f503d r0.8"], [1.2, 2.08, 0.0085, "#4a4d4e r0.5 m0.7"], [1.18, 1.36, 0.026, "#8f7a55 r0.95"]]:
		var node := MeshInstance3D.new()
		node.mesh = Shapes.tube(PackedVector3Array([Vector3(0, paint[0], 0), Vector3(0, paint[1], 0)]), paint[2], Blocks.material(paint[3]))
		held.add_child(node)
	var head := MeshInstance3D.new()
	head.mesh = Shapes.prism(PackedVector2Array([Vector2(0, 0.2), Vector2(-0.03, 0.06), Vector2(-0.055, 0), Vector2(0, 0.02), Vector2(0.012, 0.07), Vector2(0.05, 0.03), Vector2(0.075, 0.03)]), 0.012, Blocks.material("#8a8d8c r0.4 m0.8"))
	head.position.y = 2.02
	held.add_child(head)
	return held


func _show() -> void:
	for i: int in 2:
		_straight[i].visible = i < left


func capture() -> Dictionary:
	return {"left": left}


func restore(state: Dictionary) -> void:
	left = clampi(int(state.get("left", 2)), 0, 2)
	_show()
