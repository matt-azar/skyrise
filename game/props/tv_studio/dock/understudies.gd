extends Prop
## Spare puppets on the top shelf, which can only be seen from the ladder. They
## change the way they face, but not while anybody is watching.

const GROUP := &"tv_understudies"
const ORDER: Array[StringName] = [&"pigeon", &"moon", &"owl", &"moth", &"moon"]

var _puppets: Array[AtticPuppet] = []
var _visits := 0
var _wait := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in ORDER.size():
		var puppet := AtticPuppet.make(ORDER[i])
		puppet.scale = Vector3.ONE * 0.95
		puppet.position = Vector3(-0.86 + i * 0.43, 0.0, 0)
		puppet.rotation.y = sin(i * 2.7) * 0.5
		puppet.look = Vector2(sin(i * 4.1) * 0.5, 0.35)
		puppet.settle(1.0)
		add_child(puppet)
		_puppets.append(puppet)
	rounded(Vector3(0.62, 0.11, 0.012), 0.004, Vector3(0, -0.075, 0.23), "#d9cfb8 r0.8")
	words("UNDERSTUDIES   Do not wake", 0.036, Vector3(0, -0.075, 0.238), Color("14213d"), "bold")


func looked_at() -> void:
	_visits += 1


func _process(delta: float) -> void:
	if _visits == 0:
		return
	_wait += delta
	if _wait < 1.0 or AtticKit.is_seen(self, global_position):
		return
	_wait = 0.0
	var eye := get_viewport().get_camera_3d()
	for puppet: AtticPuppet in _puppets: # All of them, toward the ladder.
		var way := puppet.to_local(global_transform * Vector3(0, 0.4, 1.3) if eye == null else eye.global_position)
		puppet.look = Vector2(clampf(atan2(way.x, way.z), -0.9, 0.9), -0.05)
		puppet.settle(1.0)
