class_name LabPrintsClock
extends Prop
## A government wall clock. Every one on the floor runs with the others and tells the
## real time. While the lifting field is on, they all stop at the same second.
## The origin is the middle of the dial, on the wall.

const NEAR := 16.0
const RADIUS := 0.165

## One that stopped for good, as [hour, minute]. Empty for one that runs.
@export var stopped_at: Array = []

## Seconds since midnight when the field stopped them, or -1 while they run.
static var held := -1.0

var _hour: Node3D
var _minute: Node3D
var _second: Node3D


func _ready() -> void:
	held = -1.0
	var case := lathe([Vector2(0.0, 0.0), Vector2(RADIUS + 0.014, 0.0), Vector2(RADIUS + 0.02, 0.012), Vector2(RADIUS + 0.02, 0.036), Vector2(RADIUS + 0.014, 0.046),
			Vector2(RADIUS + 0.003, 0.048), Vector2(RADIUS, 0.03)], Vector3.ZERO, "#45443f r0.4 m0.3")
	case.rotation.x = PI / 2.0
	part(LabPrintsMade.disc("clock", RADIUS + 0.002), Vector3(0, 0, 0.031))
	_hour = _hand(0.088, 0.013, 0.036)
	_minute = _hand(0.135, 0.009, 0.039)
	_second = _hand(0.145, 0.0022, 0.042)
	cylinder(0.008, 0.006, Vector3(0, 0, 0.043), "#1b1a18 r0.4").rotation.x = PI / 2.0
	handle("Check the time", Vector3(0.38, 0.38, 0.08), Vector3(0, 0, 0.03), func(_by: Player) -> void:
		sound("lab_prints_tick", Vector3(0, 0, 0.05), -4.0)
		Captions.say(self, reading())
		fact("lab_clock"))
	var ticker := Timer.new()
	ticker.wait_time = 1.0
	ticker.autostart = true
	ticker.timeout.connect(_tick)
	add_child(ticker)
	FloorManager.when_complete(_listen)
	_show(time())


func _exit_tree() -> void:
	held = -1.0


## Seconds since midnight that it shows.
func time() -> float:
	if not stopped_at.is_empty():
		return float(stopped_at[0]) * 3600.0 + float(stopped_at[1]) * 60.0
	return held if held >= 0.0 else _now()


func reading() -> String:
	var at := int(time())
	var said := "%d:%02d" % [posmod(at / 3600 - 1, 12) + 1, at / 60 % 60]
	if not stopped_at.is_empty():
		return said + ". It has said so since 1947."
	return said + ". They have all stopped together." if held >= 0.0 else said + ". It is right."


static func _now() -> float:
	var now := Time.get_time_dict_from_system()
	return now.hour * 3600.0 + now.minute * 60.0 + now.second


func _listen() -> void:
	var lab := SecretLab.of(self)
	if lab != null:
		lab.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"field":
				held = (held if held >= 0.0 else _now()) if bool(about.get("on", false)) else -1.0
				_show(time()))


func _tick() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or held >= 0.0 or not stopped_at.is_empty() or camera.global_position.distance_to(global_position) > NEAR:
		return
	_show(time())
	if camera.global_position.distance_to(global_position) < 3.0:
		sound("lab_prints_tick", Vector3(0, 0, 0.05), -20.0)


func _show(seconds: float) -> void:
	_hour.rotation.z = -TAU * seconds / 43200.0
	_minute.rotation.z = -TAU * floorf(seconds / 60.0) / 60.0 # Slave clocks step once a minute.
	_second.rotation.z = -TAU * fmod(seconds, 60.0) / 60.0


func _hand(long: float, wide: float, out: float) -> Node3D:
	var hand := pivot(Vector3(0, 0, out))
	box(Vector3(wide, long * 1.2, 0.0016), Vector3(0, long * 0.4, 0), "#1b1a18 r0.5", hand).visibility_range_end = 30.0
	return hand
