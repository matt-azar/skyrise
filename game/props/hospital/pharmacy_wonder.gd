class_name HospitalPharmacyWonder
extends Node
## For a while after the visitor's own medicine, their footsteps faintly ring. Nothing
## in the game mentions it.

const SECONDS := 45.0
const TUNE: Array[int] = [0, 4, 7, 9, 12, 9, 14, 7, 16, 12, 19, 14, 21, 16, 12, 7]

var _player: Player
var _left := SECONDS
var _steps := 0


func _init(player: Player) -> void:
	name = "Wonder"
	_player = player


func _ready() -> void:
	_player.stepped.connect(_on_step)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.stepped.is_connected(_on_step):
		_player.stepped.disconnect(_on_step)


func _on_step(_speed: float) -> void:
	var strong := smoothstep(0.0, 25.0, _left) * smoothstep(0.0, 6.0, SECONDS - _left)
	if strong > 0.02:
		Sounds.play(_player, "hospital_pharmacy_note", Vector3.ZERO, -20.0 + linear_to_db(strong), pow(2.0, (TUNE[_steps % TUNE.size()] - 12) / 12.0))
	_steps += 1


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
