extends RadioFoley
## The works of a telephone screwed to a walnut box. It rings for the play and
## for nobody else.

const RING_SECONDS := 3.0

var _clapper: Node3D
var _button: Node3D
var _left := 0.0


func effects() -> PackedStringArray:
	return ["phone:ring"]


func _ready() -> void:
	_clapper = pivot(Vector3(0, 0.1, 0.095))
	cylinder(0.004, 0.1, Vector3(0, 0.05, 0), "steel", _clapper)
	ball(0.013, Vector3(0, 0.103, 0), "#b08a42 r0.3 m0.9", _clapper)
	_button = pivot(Vector3(0, 0.262, 0.0))
	var knob: Array[Vector2] = [Vector2(0.024, 0), Vector2(0.024, 0.01), Vector2(0.018, 0.017), Vector2(0, 0.019)]
	lathe(knob, Vector3.ZERO, "#b03018 r0.3", _button)
	handle("Ring the telephone", Vector3(0.34, 0.34, 0.24), Vector3(0, 0.15, 0), func(_player: Player) -> void:
		try_out("phone:ring"))
	add_card(Vector3(0, 0.0, 0.17))
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	_left = RING_SECONDS
	sound("radio_phone_bell", Vector3(0, 0.2, 0.1), 0.0)
	var press := create_tween()
	press.tween_property(_button, "position:y", 0.254, 0.05)
	press.tween_property(_button, "position:y", 0.262, 0.2)
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	var since := RING_SECONDS - _left
	var ringing := since < 0.88 or (since > 1.35 and since < 2.2)
	_clapper.rotation.z = sin(since * 73.0) * 0.24 if ringing else 0.0
	if _left <= 0.0:
		_clapper.rotation.z = 0.0
		set_process(false)
