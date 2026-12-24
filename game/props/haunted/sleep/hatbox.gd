extends HauntedSleep
## Two hatboxes, one on the other. The top one has a hat. The other has a reason
## for being underneath.

const KNOCKS: Array[String] = ["Something inside pats the lid back down.", "It pats the lid down again, a little more firmly.", "\"Occupied,\" says the lid. It has been written there, in chalk."]

var _top: Moving
var _tries := 0


func _ready() -> void:
	remember()
	_drum(0.2, 0.19, Vector3.ZERO, "#5a4560 r0.8")
	_drum(0.165, 0.16, Vector3(0.015, 0.235, 0.01), "#c0ac8a r0.85")
	var hat := pivot(Vector3(0.015, 0.27, 0.01))
	lathe([Vector2(0.075, 0), Vector2(0.142, 0.002), Vector2(0.144, 0.008), Vector2(0.078, 0.012), Vector2(0.08, 0.07), Vector2(0.072, 0.1), Vector2(0, 0.108)] as Array[Vector2], Vector3.ZERO, "haunted_velvet_black", hat)
	for i: int in 5:
		tube([Vector3(0.07, 0.05, 0), Vector3(0.1, 0.11, 0.012 * i - 0.024), Vector3(0.05, 0.15, 0.03 * i - 0.06)] as Array[Vector3], 0.004, "#1c161c r1", hat)
	fuse(hat)
	var low := _lid(0.208, Vector3(0, 0.19, 0), "#5a4560 r0.8")
	handle("Open the lower hatbox", Vector3(0.44, 0.2, 0.44), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(low, "rotation:z", 0.05, 0.3)
		tween.tween_interval(0.35)
		tween.tween_property(low, "rotation:z", 0.0, 0.08)
		tween.tween_callback(func() -> void:
			sound("hotel_knock", Vector3(0, 0.2, 0), -14.0, 1.5)
			say_next(KNOCKS, _tries)
			_tries += 1))
	_top = Moving.new()
	_top.node = _lid(0.172, Vector3(0.015, 0.395, 0.01), "#c0ac8a r0.85")
	_top.property = ^"rotation:z"
	_top.open_at = 1.9
	_top.title = "the hatbox"
	_top.open_sound = "lid"
	_top.shut_sound = "lid"
	_top.handle = handle("", Vector3(0.36, 0.1, 0.36), Vector3(0.17, 0.0, 0), func(_player: Player) -> void:
		move(_top, not _top.is_open)
		if _top.is_open:
			Captions.say(self, "A hat for funerals. It has been to more of them than most people."), _top.node)
	moving.append(_top)
	move(_top, false, true)


func _drum(radius: float, height: float, at: Vector3, paint: String) -> void:
	lathe([Vector2(0, 0.004), Vector2(radius, 0.0), Vector2(radius, height), Vector2(radius - 0.006, height), Vector2(radius - 0.006, 0.01), Vector2(0, 0.01)] as Array[Vector2], at, paint)


## A lid hinged on its left edge.
func _lid(radius: float, at: Vector3, paint: String) -> Node3D:
	var hinge := pivot(at - Vector3(radius, 0, 0))
	lathe([Vector2(radius, -0.035), Vector2(radius + 0.004, -0.035), Vector2(radius + 0.004, 0.004), Vector2(0, 0.008), Vector2(0, 0.0), Vector2(radius, 0.0)] as Array[Vector2], Vector3(radius, 0, 0), paint, hinge)
	lathe([Vector2(radius + 0.0045, -0.02), Vector2(radius + 0.006, -0.014), Vector2(radius + 0.0045, -0.008)] as Array[Vector2], Vector3(radius, 0, 0), "haunted_velvet_plum", hinge)
	fuse(hinge)
	return hinge
