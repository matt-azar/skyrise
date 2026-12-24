extends Prop
## A desk fan that turns its head from side to side.

var on := false

var _head: Node3D
var _blades: Node3D
var _hum: AudioStreamPlayer3D
var _handle: Interactable
var _speed := 0.0
var _time := 0.0


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, 0.26, 0))
	var cage: Array = [[Blocks.cylinder_mesh(Vector3(0.09, 0.1, 0.09), "#54584f r0.45"), LabFrontKit.at(0, 0, -0.06, Vector3(PI / 2.0, 0, 0))]]
	for ring: int in 3:
		var path := PackedVector3Array()
		for i: int in 21:
			path.append(Vector3(cos(TAU * i / 20), sin(TAU * i / 20), 0) * (0.05 + ring * 0.045))
		cage.append([Shapes.tube(path, 0.0022, Blocks.material("#b9bcbd r0.35 m0.85"), 5), LabFrontKit.at(0, 0, 0.075 - ring * 0.012)])
	for i: int in 12:
		var way := Vector3(cos(TAU * i / 12), sin(TAU * i / 12), 0)
		cage.append([Shapes.tube(PackedVector3Array([way * 0.02 + Vector3(0, 0, 0.078), way * 0.1 + Vector3(0, 0, 0.066), way * 0.143 + Vector3(0, 0, 0.03), way * 0.14 + Vector3(0, 0, -0.01), way * 0.04 + Vector3(0, 0, -0.03)]), 0.0015, Blocks.material("#b9bcbd r0.35 m0.85"), 4), Transform3D.IDENTITY])
	part(LabFrontKit.join(cage), Vector3.ZERO, _head)
	_blades = pivot(Vector3(0, 0, 0.02), _head)
	var made: Array = [[Blocks.cylinder_mesh(Vector3(0.04, 0.03, 0.04), "#54584f r0.45"), LabFrontKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))]]
	for i: int in 4:
		var turn := Basis(Vector3.BACK, TAU * i / 4)
		made.append([Blocks.rounded_mesh(Vector3(0.105, 0.075, 0.002), 0.0009, "#8d8b74 r0.4 m0.4"), Transform3D(turn * Basis(Vector3.RIGHT, 0.45), turn * Vector3(0.07, 0, 0))])
	part(LabFrontKit.join(made), Vector3.ZERO, _blades)
	_hum = loop("loop_office80_fan", Vector3(0, 0.26, 0), -18.0, 8.0)
	_handle = handle("", Vector3(0.3, 0.42, 0.24), Vector3(0, 0.21, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.05, 0.05), -8.0)
		_set_on(not on))
	_set_on(false)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_set_on(bool(state))


func _set_on(now: bool) -> void:
	on = now
	_handle.prompt = "Turn off the fan" if on else "Turn on the fan"
	_hum.playing = on
	if on:
		set_process(true)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 26.0 if on else 0.0, delta * 14.0)
	_blades.rotation.z += _speed * delta
	_time += delta * _speed / 26.0
	_head.rotation.y = 0.55 * sin(_time * 0.6)
	if not on and _speed == 0.0:
		set_process(false)
