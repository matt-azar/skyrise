extends HauntedProp
## The dinner gong. The chairs know what it means.

var _disc: Node3D
var _mallet: Node3D
var _swing := 0.0
var _time := 0.0


func _ready() -> void:
	_disc = pivot(Vector3(0, 1.09, 0))
	for side: float in [-1.0, 1.0]:
		HotelFood.bar(_disc, [Vector3(side * 0.12, 0.0, 0), Vector3(side * 0.12, -0.13, 0)], 0.003, "#5a1f34 r0.9")
	var bronze := lathe([Vector2(0.23, -0.03), Vector2(0.235, 0), Vector2(0.21, 0.012), Vector2(0.09, 0.014), Vector2(0.06, 0.03), Vector2(0, 0.034)], Vector3(0, -0.35, 0), "#6a4a22 r0.35 m0.9", _disc)
	bronze.rotation.x = PI / 2.0
	var back := cylinder(0.225, 0.004, Vector3(0, -0.35, -0.004), "#4a3418 r0.5 m0.8", _disc)
	back.rotation.x = PI / 2.0
	_mallet = pivot(Vector3(0.33, 0.62, 0.05))
	HotelFood.bar(_mallet, [Vector3(0, -0.14, 0), Vector3(0, 0.16, 0)], 0.007, "haunted_wood")
	HotelFood.ball(_mallet, Vector3(0.075, 0.09, 0.075), Vector3(0, 0.18, 0), "#d8ccb0 r1")
	handle("Strike the gong", Vector3(0.66, 0.8, 0.2), Vector3(0, 0.8, 0), func(_by: Player) -> void: strike())
	set_process(false)


func strike() -> void:
	var hit := create_tween()
	hit.tween_property(_mallet, ^"position", Vector3(0.05, 0.6, 0.12), 0.25).set_trans(Tween.TRANS_QUAD)
	hit.parallel().tween_property(_mallet, ^"rotation:x", -0.6, 0.25)
	hit.tween_callback(func() -> void:
		_swing = 0.3
		_time = 0.0
		set_process(true)
		sound("foley_gong", Vector3(0, 0.8, 0), -6.0, 0.9)
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 7.0, 1.8)
		HauntedSupper.tell(self, &"table_gong"))
	hit.tween_property(_mallet, ^"position", Vector3(0.33, 0.62, 0.05), 0.5).set_trans(Tween.TRANS_SINE)
	hit.parallel().tween_property(_mallet, ^"rotation:x", 0.0, 0.5)


func _process(delta: float) -> void:
	_time += delta
	_swing *= exp(-0.7 * delta)
	_disc.rotation.x = -sin(_time * 4.4) * _swing
	if _swing < 0.004:
		set_process(false)
