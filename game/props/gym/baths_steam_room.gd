extends Prop
## The steam room: a valve, a hissing pipe, and as much steam as it lets in.

const NAMES: Array[String] = ["shut", "open", "wide open"]
const LEVELS: Array[float] = [0.28, 0.72, 1.0]
const WHEEL := Vector3(1.66, 1.18, 1.05)
const PIPE := Vector3(1.55, 0.34, 0.2)

@export var valve := 1

var _cloud: MultiMeshInstance3D
var _jet: MultiMeshInstance3D
var _wheel: Node3D
var _hiss: AudioStreamPlayer3D
var _amount := 0.72
var _tween: Tween


func _ready() -> void:
	remember()
	_amount = LEVELS[valve]
	_cloud = GymBaths.steam(self, Vector3(0, 0.05, 0), Vector3(3.3, 3.3, 3.3), 30, {"strength": 0.34, "card": 2.1, "speed": 0.05, "tint": Color(0.78, 0.88, 0.85)})
	GymBaths.set_steam(_cloud, _amount)
	_jet = GymBaths.steam(self, PIPE + Vector3(-0.35, -0.2, 0), Vector3(0.7, 1.3, 0.6), 9, {"strength": 0.5, "card": 0.8, "speed": 0.5, "tint": Color(0.86, 0.93, 0.9)})
	_wheel = pivot(WHEEL)
	_wheel.rotation.z = PI / 2.0
	var made := BowlingAssembly.new()
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 0.1)
	made.tube(ring, 0.012, "#e4572e r0.4", 8)
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		made.tube([Vector3.ZERO, way * 0.1], 0.008, "#e4572e r0.4", 6)
	made.cylinder(0.022, 0.03, Vector3.ZERO, "chrome")
	part(made.build(), Vector3.ZERO, _wheel)
	_hiss = loop("loop_gym_baths_steam", PIPE, -10.0, 9.0)
	handle("Turn the steam valve", Vector3(0.18, 0.28, 0.28), WHEEL, func(_player: Player) -> void: set_valve((valve + 1) % 3))
	_show(true)


func capture() -> Variant:
	return valve


func restore(state: Variant) -> void:
	valve = int(state)
	_show(true)


func set_valve(now: int) -> void:
	valve = now
	sound("gym_baths_valve", WHEEL, -8.0, 0.94 + 0.05 * now)
	create_tween().tween_property(_wheel, "rotation:x", _wheel.rotation.x + (TAU * 0.7 if valve > 0 else -TAU * 1.4), 0.9).set_trans(Tween.TRANS_SINE)
	Captions.say(self, String((GymBaths.data().says.valve as Array)[valve]))
	_show(false)


func _show(instant: bool) -> void:
	if _tween != null:
		_tween.kill()
	GymBaths.set_steam(_jet, [0.0, 0.6, 1.0][valve])
	_hiss.volume_db = -16.0 if valve == 1 else -8.0
	if valve > 0:
		FloorManager.when_complete(_hiss.play)
	else:
		_hiss.stop()
	if instant:
		_amount = LEVELS[valve]
		GymBaths.set_steam(_cloud, _amount)
		return
	_tween = create_tween()
	_tween.tween_method(func(value: float) -> void:
		_amount = value
		GymBaths.set_steam(_cloud, value), _amount, LEVELS[valve], 9.0)
