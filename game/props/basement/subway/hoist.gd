extends Prop
## A chain hoist with a pair of wheels on its hook. The two ropes raise and lower it.

const TOP := 1.7

var up := false

var _load: Node3D
var _chain: MeshInstance3D
var _rattle: AudioStreamPlayer3D
var _goal := 0.0


func _ready() -> void:
	remember()
	_load = pivot(Vector3.ZERO)
	cylinder(0.055, 1.6, Vector3(0, 0.41, 0), "#57514b r0.4 m0.8", _load).rotation.x = PI / 2.0
	for z: float in [-0.72, 0.72]:
		cylinder(0.41, 0.1, Vector3(0, 0.41, z), "#57514b r0.4 m0.8", _load).rotation.x = PI / 2.0
		cylinder(0.27, 0.112, Vector3(0, 0.41, z), "#2a211c r0.8", _load).rotation.x = PI / 2.0
	tube([Vector3(0, 0.45, -0.5), Vector3(0, 1.0, 0), Vector3(0, 0.45, 0.5)], 0.016, "#33191a r0.5 m0.2", _load)
	_chain = box(Vector3(0.03, 1.0, 0.03), Vector3.ZERO, "#57514b r0.4 m0.8")
	_rattle = loop("loop_subway_chain", Vector3(0, 4.0, 0), -6.0, 24.0)
	tube([Vector3(0.9, 5.2, 0.55), Vector3(0.9, 1.0, 0.55)], 0.012, "#57514b r0.4 m0.8")
	tube([Vector3(0.9, 5.2, 0.75), Vector3(0.9, 1.0, 0.75)], 0.012, "#57514b r0.4 m0.8")
	handle("Haul the chain", Vector3(0.3, 1.3, 0.5), Vector3(0.9, 1.4, 0.65), func(_player: Player) -> void:
		up = not up
		_goal = TOP if up else 0.0
		_rattle.play()
		set_process(true)
		fact("subway_hoist"))
	set_process(false)
	_show()


func capture() -> Variant:
	return up


func restore(state: Variant) -> void:
	up = bool(state)
	_goal = TOP if up else 0.0
	_load.position.y = _goal
	_show()


func _process(delta: float) -> void:
	_load.position.y = move_toward(_load.position.y, _goal, delta * 0.55)
	_load.rotation.y = sin(Time.get_ticks_msec() / 700.0) * 0.06 * (_load.position.y / TOP)
	_show()
	if _load.position.y == _goal:
		_rattle.stop()
		if not up:
			sound("subway_points", Vector3(0, 0.3, 0), -6.0)
		set_process(false)


func _show() -> void:
	var from := _load.position.y + 1.0
	_chain.position = Vector3(0, (from + 5.3) / 2.0, 0)
	_chain.scale.y = 5.3 - from
