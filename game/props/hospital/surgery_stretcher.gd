class_name HospitalSurgeryStretcher
extends Prop
## A wheeled stretcher. A push sends it rolling along the partition and the next one
## brings it back, with or without somebody on it. It rolls along its own x.


@export var run := 1.45

var away := false

var _home := Vector3.ZERO
var _wheels: Array[Node3D] = []
var _handle: Interactable
var _rolling := false


func _ready() -> void:
	_home = position
	for spot: Vector3 in [Vector3(-0.78, 0, -0.24), Vector3(-0.78, 0, 0.24), Vector3(0.78, 0, -0.24), Vector3(0.78, 0, 0.24)]:
		var wheel := pivot(spot + Vector3(0, 0.1, 0))
		HospitalSurgery.add(wheel, Blocks.cylinder_mesh(Vector3(0.2, 0.03, 0.2), HospitalSurgery.RUBBER), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		HospitalSurgery.add(wheel, Blocks.cylinder_mesh(Vector3(0.15, 0.034, 0.15), HospitalSurgery.STEEL), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		for i: int in 4:
			HospitalSurgery.bar(wheel, [Vector3(0, 0, 0.018), Vector3(cos(TAU * i / 4.0), sin(TAU * i / 4.0), 0) * 0.075 + Vector3(0, 0, 0.018)], 0.005, HospitalSurgery.STEEL_DARK, 5)
		HospitalSurgery.weld(wheel)
		_wheels.append(wheel)
	_handle = handle("Push the stretcher", Vector3(0.14, 0.24, 0.6), Vector3(-1.0, 0.86, 0), func(player: Player) -> void: push(player))
	handle("Push the stretcher", Vector3(0.14, 0.24, 0.6), Vector3(1.0, 0.86, 0), func(player: Player) -> void: push(player))
	var seat := get_node(^"Seat1") as Seat
	seat.used.connect(func(player: Player) -> void: _set_off.call_deferred(player))
	remember()


func capture() -> Variant:
	return away


func restore(state: Variant) -> void:
	away = bool(state)
	position = _home + basis.x * (run if away else 0.0)


func push(player: Player) -> void:
	if _rolling:
		return
	var goal := _home + basis.x * (0.0 if away else run)
	if player.seat == null and _in_the_way(player, goal):
		Captions.say(self, "Somebody is standing in the way. It is you.")
		return
	_rolling = true
	away = not away
	sound("hospital_surgery_casters", Vector3(0, 0.1, 0), -8.0)
	var from := position
	var tween := create_tween()
	tween.tween_method(func(much: float) -> void:
		var last := position
		position = from.lerp(goal, much)
		for wheel: Node3D in _wheels:
			wheel.rotation.z -= (position - last).dot(basis.x) / 0.1, 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_rolling = false


## Sitting down on it is enough to set it off.
func _set_off(player: Player) -> void:
	await get_tree().create_timer(1.0, false).timeout
	if is_inside_tree() and is_instance_valid(player) and player.seat == get_node(^"Seat1"):
		push(player)


func _in_the_way(player: Player, goal: Vector3) -> bool:
	var at := (get_parent() as Node3D).to_local(player.global_position)
	var along := (at - goal).dot(basis.x)
	var beside := absf((at - goal).dot(basis.z))
	return beside < 0.72 and absf(along) < 1.45
