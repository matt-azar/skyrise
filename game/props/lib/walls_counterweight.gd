class_name LibWallsCounterweight
extends Prop
## The elevator's counterweight, behind a grille in the shaft's wall. It goes the
## other way whenever the cab moves, and the plunger beside it sends the cab off.

const LOW := -1.9 ## With the cab upstairs.
const HIGH := 0.95 ## With the cab down here.

var _weight: Node3D
var _hum: AudioStreamPlayer3D
var _plunger: Node3D
var _elevator: Elevator
var _speed := 0.0


func _ready() -> void:
	_weight = pivot(Vector3(0, HIGH, 0.075))
	_weight.add_child((load("res://game/props/generated/lib_walls_weight.tscn") as PackedScene).instantiate())
	_hum = loop("loop_lib_walls_shaft", Vector3(0, 1.5, 0), -7.0, 11.0)
	_plunger = pivot(Vector3(0.76, 1.255, 0.05))
	cylinder(0.02, 0.03, Vector3(0, 0, 0.012), "#e6dfcb r0.3", _plunger).rotation.x = PI / 2.0
	var label := words("CAB", 0.026, Vector3(0.76, 1.355, 0.0355), Color("c9a95e"), "serif_bold")
	label.visibility_range_end = 6.0
	handle("Send the elevator to the other floor", Vector3(0.2, 0.3, 0.12), Vector3(0.76, 1.25, 0.06), _press)
	FloorManager.when_complete(func() -> void:
		var found := get_tree().root.find_children("*", "Elevator", true, false)
		if not found.is_empty():
			_elevator = found[0] as Elevator
			_weight.position.y = _wanted())
	var clock := Timer.new() # Only watches the cab while somebody could notice.
	clock.wait_time = 0.3
	clock.autostart = true
	clock.timeout.connect(func() -> void: set_process(_elevator != null and LibWallsKit.player_near(self, 12.0)))
	add_child(clock)
	set_process(false)


## Where the weight hangs for the cab's place.
func _wanted() -> float:
	var level := _elevator.level if _elevator.destination == 0 or not _elevator.is_shut() else _elevator.destination
	return HIGH if level <= 28 else LOW


func is_moving() -> bool:
	return absf(_speed) > 0.01


func _press(_player: Player) -> void:
	var push := create_tween()
	push.tween_property(_plunger, ^"position:z", 0.038, 0.08)
	push.tween_property(_plunger, ^"position:z", 0.05, 0.2)
	sound("lib_walls_plate", _plunger.position, -10.0, 1.3)
	if _elevator == null or _elevator.destination != 0 or is_moving():
		Captions.say(self, "Already moving.", 1.6)
		return
	_elevator.call_to(29 if _elevator.level == 28 else 28)


func _process(delta: float) -> void:
	var away := _wanted() - _weight.position.y
	var goal := clampf(away * 1.6, -0.85, 0.85) if absf(away) > 0.004 else 0.0
	_speed = move_toward(_speed, goal, delta * 0.7)
	_weight.position.y += _speed * delta
	if is_moving() and not _hum.playing:
		_hum.play()
	elif not is_moving() and _hum.playing:
		_hum.stop()
		sound("lib_walls_settle", _weight.position, -12.0)
	if _hum.playing:
		_hum.pitch_scale = 0.75 + absf(_speed) * 0.35
