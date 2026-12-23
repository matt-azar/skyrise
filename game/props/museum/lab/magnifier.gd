extends Prop
## A magnifier lamp on a jointed arm. It switches, swings and can be looked through.

const POSES: Array[Vector3] = [Vector3(-20, 62, -78), Vector3(35, 40, -62), Vector3(80, 74, -100)]

var on := true
var pose := 0

var _turn: Node3D
var _lower: Node3D
var _upper: Node3D
var _head: Node3D
var _light: OmniLight3D
var _ring: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	cylinder(0.035, 0.05, Vector3(0, 0.025, 0), "#e8e4d8 r0.4")
	_turn = pivot(Vector3(0, 0.05, 0))
	_lower = pivot(Vector3.ZERO, _turn)
	for side: float in [-0.013, 0.013]:
		tube([Vector3(side, 0, 0), Vector3(side, 0.4, 0)], 0.005, "#e8e4d8 r0.4", _lower)
	_upper = pivot(Vector3(0, 0.4, 0), _lower)
	ball(0.022, Vector3.ZERO, "#3a3a38 r0.4", _upper)
	for side: float in [-0.013, 0.013]:
		tube([Vector3(side, 0, 0), Vector3(side, 0.36, 0)], 0.005, "#e8e4d8 r0.4", _upper)
	_head = pivot(Vector3(0, 0.36, 0), _upper)
	lathe([Vector2(0.066, -0.018), Vector2(0.1, -0.018), Vector2(0.108, 0.0), Vector2(0.1, 0.022), Vector2(0.066, 0.022), Vector2(0.066, -0.018)],
			Vector3(0, 0, 0.1), "#e8e4d8 r0.4", _head)
	cylinder(0.066, 0.006, Vector3(0, 0, 0.1), "#cfe4e8 r0.02 a0.16", _head)
	_ring = lathe([Vector2(0.07, -0.021), Vector2(0.095, -0.021), Vector2(0.095, -0.019), Vector2(0.07, -0.019), Vector2(0.07, -0.021)],
			Vector3(0, 0, 0.1), "#fff6e0 g3", _head)
	_light = lamp(Vector3(0, -0.06, 0.1), Color("fff0d6"), 0.55, 1.6, _head)
	_switch = handle("", Vector3(0.24, 0.1, 0.24), Vector3(0, 0, 0.1), func(_player: Player) -> void:
		on = not on
		sound("click", Vector3(0, 0.4, 0), -12.0)
		_show(), _head)
	handle("Swing the arm", Vector3(0.09, 0.4, 0.09), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		pose = (pose + 1) % POSES.size()
		sound("museum_lab_arm", Vector3(0, 0.3, 0), -14.0)
		_swing(0.7), _lower)
	_swing(0.0)
	_show()


func capture() -> Dictionary:
	return {"on": on, "pose": pose}


func restore(state: Dictionary) -> void:
	on = state.get("on", true)
	pose = int(state.get("pose", 0)) % POSES.size()
	_swing(0.0)
	_show()


## Pose: the turn of the base, the lean of the lower arm and the bend of the elbow.
func _swing(seconds: float) -> void:
	var to := POSES[pose]
	var lean := to.y - 40.0
	var turns: Array[Array] = [[_turn, "rotation_degrees:y", to.x], [_lower, "rotation_degrees:x", lean], [_upper, "rotation_degrees:x", -to.z], [_head, "rotation_degrees:x", to.z - lean]]
	if seconds <= 0.0:
		for turn: Array in turns:
			(turn[0] as Node3D).set_indexed(NodePath(String(turn[1])), turn[2])
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for turn: Array in turns:
		tween.tween_property(turn[0], NodePath(String(turn[1])), turn[2], seconds)


func _show() -> void:
	_light.visible = on
	_ring.visible = on
	_switch.prompt = "Switch off the lamp" if on else "Switch on the lamp"
