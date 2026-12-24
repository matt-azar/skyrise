extends Prop
## A rocking chair that rocks while somebody sits in it, and for a little after.

const MODEL := "res://art/models/Rockingchair_01/Rockingchair_01.gltf"

var _rocker: Node3D
var _seat: Seat
var _swing := 0.0
var _time := 0.0


func _ready() -> void:
	_rocker = pivot(Vector3.ZERO)
	var chair := (load(MODEL) as PackedScene).instantiate() as Node3D
	chair.position.y = -0.1
	_rocker.add_child(chair)
	Blocks.light_from_probes(chair)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.position = Vector3(0, 0.42, 0.02)
	_seat.size = Vector3(0.7, 1.05, 0.8)
	_rocker.add_child(_seat)


func _process(delta: float) -> void:
	var sat := _seat.sitter != null
	_swing = move_toward(_swing, 1.0 if sat else 0.0, delta * (0.6 if sat else 0.09))
	if _swing <= 0.0:
		return
	var before := sin(_time * 2.1)
	_time += delta
	_rocker.rotation.x = sin(_time * 2.1) * 0.075 * _swing
	_rocker.position.z = sin(_time * 2.1) * 0.03 * _swing
	if before < 0.0 and sin(_time * 2.1) >= 0.0 and _swing > 0.25:
		sound("tv_attic_creak", Vector3(0, 0.1, 0), -20.0 + 8.0 * _swing, randf_range(0.9, 1.1))
