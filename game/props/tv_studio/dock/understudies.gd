extends Prop
## Spare puppets on the top shelf, which can only be seen from the ladder.

const ORDER: Array[StringName] = [&"pigeon", &"moon", &"owl", &"moth", &"moon"]


func _ready() -> void:
	for i: int in ORDER.size():
		var puppet := AtticPuppet.make(ORDER[i])
		puppet.scale = Vector3.ONE * 0.95
		puppet.position = Vector3(-0.86 + i * 0.43, 0.0, 0)
		puppet.rotation.y = sin(i * 2.7) * 0.5
		puppet.look = Vector2(sin(i * 4.1) * 0.5, 0.35)
		puppet.settle(1.0)
		add_child(puppet)
	rounded(Vector3(0.62, 0.11, 0.012), 0.004, Vector3(0, -0.075, 0.23), "#d9cfb8 r0.8")
	words("SPARE PUPPETS", 0.036, Vector3(0, -0.075, 0.238), Color("14213d"), "bold")
