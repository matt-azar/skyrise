extends Prop
## The big clock of the generator hall. It runs on the power it watches over.

var _hour: Node3D
var _minute: Node3D
var _basement: Basement


func _ready() -> void:
	_basement = Basement.of(self)
	_hour = _hand(0.52, 0.075)
	_minute = _hand(0.8, 0.05)
	_minute.position.z = 0.225
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_show)
	add_child(timer)
	_show()


func _hand(long: float, wide: float) -> Node3D:
	var hand := pivot(Vector3(0, 0, 0.205))
	var made := BowlingAssembly.new()
	made.prism(PackedVector2Array([Vector2(-wide / 2.0, -0.12), Vector2(wide / 2.0, -0.12), Vector2(wide, long * 0.7), Vector2(0, long), Vector2(-wide, long * 0.7)]), 0.012, Vector3.ZERO, "#141614 r0.5")
	made.cylinder(wide, 0.02, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO, hand)
	return hand


func _show() -> void:
	if not _basement.power():
		return
	var now := Time.get_time_dict_from_system()
	_minute.rotation.z = -TAU * now.minute / 60.0
	_hour.rotation.z = -TAU * (now.hour % 12 + now.minute / 60.0) / 12.0
