class_name DinerYardLamp
extends Prop
## A gooseneck lamp on the wall and the moths that have found it. They knock on it.

const BULB := Vector3(0, -0.02, 0.42)

var _moths: Array[Node3D] = []
var _clock := 0.0
var _knock := 3.0


func _ready() -> void:
	for i: int in 4:
		var moth := pivot(BULB)
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3.ZERO, moth)
			var leaf := part(Shapes.prism(PackedVector2Array([Vector2(0, 0.012), Vector2(side * 0.03, 0.016), Vector2(side * 0.024, -0.012), Vector2(0, -0.01)]), 0.001, Blocks.material("#e8dcc0 r0.9 g0.35")), Vector3.ZERO, wing)
			leaf.rotation.x = PI / 2.0
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leaf.visibility_range_end = 16.0
		_moths.append(moth)
	var near := VisibleOnScreenNotifier3D.new() # They only fly while somebody can see them.
	near.aabb = AABB(BULB - Vector3.ONE * 0.7, Vector3.ONE * 1.4)
	near.screen_entered.connect(set_process.bind(true))
	near.screen_exited.connect(set_process.bind(false))
	add_child(near)
	loop("loop_diner_yard_neon", BULB, -30.0, 7.0).play()
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _moths.size():
		var t := _clock * (1.3 + i * 0.31) + i * 9.0
		var out := 0.2 + 0.14 * sin(t * 0.7) + 0.05 * i
		var at := BULB + Vector3(cos(t * 2.1) * out, -0.1 - 0.13 * absf(sin(t * 1.3)) - 0.03 * i, sin(t * 1.7 + sin(t)) * out)
		var moth := _moths[i]
		moth.rotation.y = atan2(at.x - moth.position.x, at.z - moth.position.z)
		moth.position = at
		var flap := sin(_clock * 61.0 + i * 2.0) * 0.95
		(moth.get_child(0) as Node3D).rotation.z = -flap
		(moth.get_child(1) as Node3D).rotation.z = flap
	_knock -= delta
	if _knock <= 0.0:
		_knock = randf_range(2.0, 8.0)
		sound("diner_yard_moth", BULB, -17.0, randf_range(0.85, 1.2))
