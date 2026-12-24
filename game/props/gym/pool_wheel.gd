class_name GymPoolWheel
extends Node3D
## A hand wheel on a valve. It faces +Z and turns when told.


static func add_to(owner_prop: Prop, at: Vector3, radius: float, color: String) -> GymPoolWheel:
	var made := GymPoolWheel.new()
	made.position = at
	owner_prop.add_child(made)
	var rim: Array[Vector3] = []
	for i: int in 21:
		rim.append(Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0) * radius)
	owner_prop.tube(rim, radius * 0.11, color, made)
	for i: int in 3:
		var spoke := owner_prop.box(Vector3(radius * 0.12, radius * 2.0, radius * 0.1), Vector3.ZERO, color, made)
		spoke.rotation.z = PI * i / 3.0
	owner_prop.cylinder(radius * 0.2, radius * 0.3, Vector3.ZERO, "chrome", made).rotation.x = PI / 2.0
	return made


func turn(way: float) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, ^"rotation:z", rotation.z + way * TAU * 0.8, 1.3)
