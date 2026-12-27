class_name DecorClock
extends Prop
## The clock over the lobby. It keeps the computer's time.

@export var height := 2.85
@export var size := 0.9

var _hour: Node3D
var _minute: Node3D
var _second: Node3D
var _shown := -1


func _ready() -> void:
	var r := size / 2.0
	var whole := pivot(Vector3(0, height, 0))
	var parts := pivot(Vector3.ZERO, whole)
	for step: int in 3: # Wings of stepped brass to each side.
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.16, r * (0.62 - step * 0.17), 0.03), 0.006, Vector3(side * (r * 1.06 + 0.05 + step * 0.12), 0, 0.02 - step * 0.002), "walnut" if step % 2 == 0 else "brass", parts)
	_turned([Vector2(0, 0.0), Vector2(r * 1.12, 0.0), Vector2(r * 1.12, 0.05), Vector2(r * 1.06, 0.075), Vector2(r * 0.99, 0.06), Vector2(r * 0.99, 0.045), Vector2(0, 0.045)],
			"walnut", parts)
	_turned([Vector2(r * 1.065, 0.07), Vector2(r * 1.05, 0.084), Vector2(r * 1.0, 0.08), Vector2(r * 0.975, 0.05)], "brass", parts)
	DecorParts.merge(parts)
	part(ManagerParts.disc(r, DecorParts.paper("clock", 0.55)), Vector3(0, 0, 0.049), whole)
	_hour = _hand(whole, r * 0.52, 0.034, 0.056, "#1c1210 r0.4")
	_minute = _hand(whole, r * 0.8, 0.024, 0.062, "#1c1210 r0.4")
	_second = _hand(whole, r * 0.84, 0.007, 0.067, "#8e1620 r0.4")
	cylinder(0.022, 0.02, Vector3(0, 0, 0.066), "brass", whole).rotation.x = PI / 2.0
	Blocks.light_from_probes(self)
	_tell()


## Turned on a lathe, and smooth enough to look at from below.
func _turned(outline: Array[Vector2], material: String, parts: Node3D) -> void:
	part(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 64), Vector3.ZERO, parts).rotation.x = PI / 2.0


func _hand(whole: Node3D, length: float, wide: float, out: float, material: String) -> Node3D:
	var hand := pivot(Vector3(0, 0, out), whole)
	var outline := PackedVector2Array([Vector2(-wide * 0.3, -length * 0.18), Vector2(-wide * 0.5, length * 0.62), Vector2(0, length), Vector2(wide * 0.5, length * 0.62), Vector2(wide * 0.3, -length * 0.18)])
	part(Shapes.prism(outline, 0.004, Blocks.material(material)), Vector3.ZERO, hand).visibility_range_end = 0.0
	return hand


func _process(_delta: float) -> void:
	_tell()


## Sets the hands, once a second.
func _tell() -> void:
	var now := Time.get_time_dict_from_system()
	if now.second == _shown:
		return
	_shown = now.second
	show_time(now.hour, now.minute, now.second)


func show_time(hour: int, minute: int, second: int) -> void:
	_second.rotation.z = -TAU * second / 60.0
	_minute.rotation.z = -TAU * (minute + second / 60.0) / 60.0
	_hour.rotation.z = -TAU * (hour % 12 + minute / 60.0) / 12.0
