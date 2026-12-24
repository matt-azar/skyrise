class_name GymPoolGauge
extends Node3D
## A round pressure gauge. Its needle swings to `value`, from 0 to 1.

var value := 0.5:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		if is_inside_tree():
			if _tween != null:
				_tween.kill()
			_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.tween_property(_needle, ^"rotation:z", _angle(), 1.4)

var _needle: Node3D
var _tween: Tween


## Adds one facing +Z.
static func add_to(owner_prop: Prop, at: Vector3, radius: float, title: String, start: float) -> GymPoolGauge:
	var made := GymPoolGauge.new()
	made.position = at
	owner_prop.add_child(made)
	owner_prop.cylinder(radius, 0.035, Vector3.ZERO, "chrome", made).rotation.x = PI / 2.0
	owner_prop.cylinder(radius * 0.9, 0.002, Vector3(0, 0, 0.018), "#f4f0e4 r0.4", made).rotation.x = PI / 2.0
	for i: int in 9:
		var angle := lerpf(2.2, -2.2, i / 8.0)
		var tick := owner_prop.box(Vector3(radius * 0.045, radius * 0.16, 0.001), Vector3(-sin(angle), cos(angle), 0) * radius * 0.74 + Vector3(0, 0, 0.0195), GymClub.INK if i < 7 else GymClub.ORANGE, made)
		tick.rotation.z = angle
	owner_prop.words(title, radius * 0.24, Vector3(0, -radius * 0.42, 0.0196), Color("1c2b4a"), "bold", made)
	made._needle = owner_prop.pivot(Vector3(0, 0, 0.021), made)
	owner_prop.box(Vector3(radius * 0.05, radius * 0.72, 0.001), Vector3(0, radius * 0.24, 0), "#c02a1c r0.4", made._needle)
	made.value = start
	made._needle.rotation.z = made._angle()
	return made


func _angle() -> float:
	return lerpf(2.2, -2.2, value)
