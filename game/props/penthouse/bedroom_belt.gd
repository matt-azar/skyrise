extends PenthouseRoom
## A reducing machine: a motor on a post that shakes a wide belt. It was thought
## to do some good.

var running := false

var _belt: Node3D
var _lever: Node3D
var _hum: AudioStreamPlayer3D
var _switch: Interactable
var _time := 0.0
var _shaking := false


func _ready() -> void:
	_belt = pivot(Vector3(0, 1.02, -0.1))
	var path: Array[Vector3] = []
	for i: int in 13:
		var angle := PI * i / 12.0
		path.append(Vector3(cos(angle) * 0.17, 0, 0.12 + sin(angle) * 0.42))
	for row: int in 5:
		var lifted: Array[Vector3] = []
		for point: Vector3 in path:
			lifted.append(point + Vector3(0, (row - 2) * 0.014, 0))
		tube(lifted, 0.008, "leather", _belt)
	merge_parts(_belt)
	_lever = pivot(Vector3(0.09, 1.2, -0.12))
	cylinder(0.006, 0.09, Vector3(0, 0.04, 0), "pent_brass", _lever)
	ball(0.014, Vector3(0, 0.09, 0), "pent_rust", _lever)
	_lever.rotation.x = -0.4
	_hum = loop("loop_" + S + "belt", Vector3(0, 1.05, -0.15), -10.0, 11.0)
	_switch = handle("Start the machine", Vector3(0.26, 0.24, 0.2), Vector3(0, 1.2, -0.1), func(_player: Player) -> void:
		running = not running
		_lever.rotation.x = 0.4 if running else -0.4
		_switch.prompt = "Stop the machine" if running else "Start the machine"
		sound(S + "lamp_click", _lever.position, -6.0, 0.8)
		set_process(true)
		if running:
			_hum.play()
			Captions.say(self, "Lean into the belt.")
		else:
			_hum.stop())
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_belt.position.x = sin(_time * 62.0) * 0.012 if running else 0.0
	_belt.rotation.y = sin(_time * 62.0) * 0.05 if running else 0.0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var from := to_local(player.global_position)
	var leaning := running and Vector2(from.x, from.z - 0.62).length() < 0.42
	if leaning != _shaking:
		_shaking = leaning
		player.rumble = 0.009 if leaning else 0.0
		if leaning:
			Captions.say(self, "It takes you by the waist, like a slow dance with a tractor.")
	if not running:
		set_process(false)


func _exit_tree() -> void:
	if _shaking:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			player.rumble = 0.0
