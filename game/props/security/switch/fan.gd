extends Prop
## The big ventilation fan and its switch: off, slow, fast. Strips of paper on
## the grille say which way the air goes.

const HUB := Vector3(0, 1.95, 0.12)
const NAMES: Array[String] = ["Off", "Slow", "Fast"]
const RATES: Array[float] = [0.0, 5.0, 16.0]

var speed := 1
var has_power := true

var _rate := 0.0
var _blades: Node3D
var _lever: Node3D
var _switch: Interactable
var _roar: AudioStreamPlayer3D
var _strips: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	add_to_group(&"security_switch_power")
	remember()
	_blades = pivot(HUB)
	cylinder(0.11, 0.1, Vector3.ZERO, "#33433e r0.4", _blades).rotation.x = PI / 2.0
	for i: int in 5:
		var arm := pivot(Vector3.ZERO, _blades)
		arm.rotation.z = TAU * i / 5.0
		var blade := rounded(Vector3(0.24, 0.48, 0.012), 0.005, Vector3(0, 0.34, 0), "#5a7268 r0.4 m0.3", arm)
		blade.rotation.y = 0.5
	for i: int in 5:
		var strip := pivot(Vector3(-0.4 + i * 0.2, 1.95 - sqrt(0.36 - pow(-0.4 + i * 0.2, 2)) * 0.4, 0.225))
		box(Vector3(0.022, 0.26, 0.001), Vector3(0, -0.13, 0), "#e8dfc0 r0.8" if i != 2 else "#e0a040 r0.7", strip)
		_strips.append(strip)
	_lever = pivot(Vector3(1.06, 1.43, 0.1))
	rounded(Vector3(0.024, 0.09, 0.024), 0.008, Vector3(0, 0.035, 0.01), "#a03020 r0.35", _lever)
	words("FAN", 0.03, Vector3(1.06, 1.525, 0.097), Color("d9d0b6"), "sign")
	for i: int in 3:
		var turn := (i - 1) * 0.8
		words(["0", "1", "2"][i], 0.022, Vector3(1.06 + sin(turn) * 0.062, 1.42 - 0.075, 0.097) + Vector3(0, 0.0, 0), Color("d9d0b6"), "sign")
	_switch = handle("", Vector3(0.2, 0.3, 0.14), Vector3(1.06, 1.43, 0.1), func(_player: Player) -> void:
		sound("security_switch_lever", _switch.position, -4.0)
		if not has_power:
			Captions.say(self, "The fan has no power. Its fuse is out.")
		_set_speed((speed + 1) % 3))
	_switch.name = "Switch"
	_roar = loop("loop_security_switch_fan", HUB, -12.0, 12.0)
	_set_speed(speed)


func set_power(id: String, on: bool) -> void:
	if id == "FAN":
		has_power = on
		set_process(true)


func _set_speed(now: int) -> void:
	speed = now
	_lever.rotation.z = -(now - 1) * 0.6
	_switch.prompt = "Fan: %s" % NAMES[(now + 1) % 3]
	set_process(true)


func turning() -> float:
	return _rate


func _process(delta: float) -> void:
	var wanted := RATES[speed] if has_power else 0.0
	_rate = move_toward(_rate, wanted, delta * 4.0)
	_blades.rotation.z -= _rate * delta
	_time += delta * (4.0 + _rate)
	var blown := _rate / RATES[2]
	for i: int in _strips.size():
		_strips[i].rotation.x = -blown * 1.05 - blown * sin(_time * 1.7 + i * 2.1) * 0.22
	if _rate > 0.2:
		if not _roar.playing:
			_roar.play()
		_roar.pitch_scale = 0.5 + blown * 0.5
		_roar.volume_db = lerpf(-26.0, -11.0, blown)
	else:
		_roar.stop()
		if wanted == 0.0 and _rate == 0.0:
			set_process(false)


func capture() -> Dictionary:
	return {"speed": speed}


func restore(state: Dictionary) -> void:
	_set_speed(clampi(int(state.get("speed", 1)), 0, 2))
	_rate = RATES[speed]
