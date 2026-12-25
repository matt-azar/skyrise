extends HospitalChildrenProp
## The nursery's rocking chair. It rocks while somebody sits in it, and a while after.

const RADIUS := 1.1 # Of the runners.

var _body: Node3D
var _seat: Seat
var _swing := 0.0
var _time := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	var chair := (load("res://art/models/Rockingchair_01/Rockingchair_01.gltf") as PackedScene).instantiate() as Node3D
	chair.position = Vector3(0, 0.0, 0)
	_body.add_child(chair)
	Blocks.light_from_probes(chair)
	rounded(Vector3(0.44, 0.05, 0.42), 0.022, Vector3(0, 0.405, 0.05), "#17307f r0.95", _body)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.prompt = "Sit and rock"
	_seat.size = Vector3(0.62, 1.1, 0.8)
	_seat.position = Vector3(0, 0.43, 0.04)
	_body.add_child(_seat)
	_seat.used.connect(func(_by: Player) -> void: set_process(true))
	handle("Set it rocking", Vector3(0.5, 0.3, 0.12), Vector3(0, 1.0, -0.26), func(_by: Player) -> void:
		_swing = maxf(_swing, 0.7)
		set_process(true), _body)
	set_process(false)


func _process(delta: float) -> void:
	_swing = move_toward(_swing, 1.0, delta * 0.35) if _seat.sitter != null else move_toward(_swing, 0.0, delta * 0.12)
	var before := sin(_time)
	_time += delta * 2.3
	var tilt := sin(_time) * 0.085 * _swing
	_body.rotation.x = tilt
	_body.position.z = tilt * RADIUS * 0.5
	if signf(before) != signf(sin(_time)) and _swing > 0.08:
		sound(P + "creak", Vector3(0, 0.1, 0), linear_to_db(_swing) - 16.0, 1.0 + 0.06 * signf(before))
	if _swing <= 0.0 and _seat.sitter == null:
		set_process(false)
