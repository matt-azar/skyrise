extends HospitalChildrenProp
## A rocking goose, big enough to ride. Her name is on the saddle.

const TILT := 0.14

var swing := 0.0

var _body: Node3D
var _seat: Seat
var _time := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	model("goose", _body)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.prompt = "Ride the goose"
	_seat.size = Vector3(0.5, 1.1, 0.7)
	_seat.position = Vector3(0, 0.8, -0.1)
	_body.add_child(_seat)
	_seat.used.connect(func(_by: Player) -> void: set_process(true))
	handle("Pat the goose", Vector3(0.22, 0.4, 0.4), Vector3(0, 1.08, 0.42), func(_by: Player) -> void:
		swing = maxf(swing, 0.4)
		set_process(true)
		sound(P + "honk", Vector3(0, 1.1, 0.4), -6.0, randf_range(0.95, 1.08))
		say(["Her name is Matron. The real one knows.", "She has carried four hundred children, and gone nowhere.", "Painted by hand. She has two different profiles."].pick_random()), _body)
	set_process(false)


func _process(delta: float) -> void:
	swing = move_toward(swing, 1.0, delta * 0.35) if _seat.sitter != null else move_toward(swing, 0.0, delta * 0.2)
	var before := sin(_time)
	_time += delta * 3.0
	var tilt := sin(_time) * TILT * swing
	_body.rotation.x = tilt
	_body.position.z = tilt * 0.4
	if signf(before) != signf(sin(_time)):
		sound(P + "creak", Vector3(0, 0.1, 0), linear_to_db(clampf(swing, 0.05, 1.0)) - 12.0, 0.8 + 0.06 * signf(before))
	if swing <= 0.0 and _seat.sitter == null:
		set_process(false)
