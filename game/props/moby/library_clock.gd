extends Prop
## A clock that stopped at the minute the eighty-fifth chapter was written. Wound,
## it goes for a little, and then thinks better of it.

const STOPPED := 1.0 + 15.25 / 60.0 ## In hours.
const SECONDS := 9.0

var _hour: Node3D
var _minute: Node3D
var _going := 0.0
var _clicks: Timer


func _ready() -> void:
	var brass := "#9a7a3e r0.4 m0.85"
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0, 0), Vector2(0.165, 0), Vector2(0.17, 0.02), Vector2(0.155, 0.055), Vector2(0.14, 0.06), Vector2(0.135, 0.045), Vector2(0, 0.045)] as Array[Vector2], brass, 32), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)],
		[Blocks.cylinder_mesh(Vector3(0.268, 0.003, 0.268), "#e6dabb r0.6"), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.047))],
	]
	for i: int in 12:
		var way := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0)
		pieces.append([Ironwork.box(Vector3(0.007 if i % 3 != 0 else 0.012, 0.026, 0.001), 0.0, "#1c1814 r0.7"), Transform3D(Basis(Vector3.BACK, -TAU * i / 12.0), way * 0.112 + Vector3(0, 0, 0.0492))])
	part(Ironwork.join(pieces, "moby_library_clock"), Vector3.ZERO)
	_hour = pivot(Vector3(0, 0, 0.0505))
	box(Vector3(0.011, 0.075, 0.0015), Vector3(0, 0.027, 0), "#1c1814 r0.7", _hour)
	_minute = pivot(Vector3(0, 0, 0.0525))
	box(Vector3(0.007, 0.108, 0.0015), Vector3(0, 0.044, 0), "#1c1814 r0.7", _minute)
	_set_hands(0.0)
	handle("Wind the clock", Vector3(0.36, 0.36, 0.1), Vector3(0, 0, 0.04), func(_player: Player) -> void: wind())
	_clicks = Timer.new()
	_clicks.wait_time = 0.5
	_clicks.timeout.connect(_tick)
	add_child(_clicks)


func is_going() -> bool:
	return not _clicks.is_stopped()


func wind() -> void:
	sound("moby_library_wind", Vector3.ZERO, -8.0)
	_going = SECONDS
	_clicks.start()


func _tick() -> void:
	_going -= _clicks.wait_time
	if _going <= 0.0:
		_clicks.stop()
		sound("moby_library_tick", Vector3.ZERO, -9.0, 0.6)
		create_tween().tween_method(_set_hands, 1.0, 0.0, 0.8).set_trans(Tween.TRANS_SINE)
		return
	sound("moby_library_tick", Vector3.ZERO, -13.0, 1.0 if int(_going * 2.0) % 2 == 0 else 1.12)
	_set_hands((SECONDS - _going) / SECONDS)


## How far on it has got, from 0 to 1, which is six minutes.
func _set_hands(gone: float) -> void:
	var hours := STOPPED + gone * 0.1
	_hour.rotation.z = -TAU * hours / 12.0
	_minute.rotation.z = -TAU * fposmod(hours, 1.0)
