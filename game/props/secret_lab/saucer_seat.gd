class_name LabSaucerSeat
extends PierSeat
## The seat in the craft. Looking around steers, so the flight decides where the eyes go.

signal turned(by: Vector2)


static func make(craft: Prop, space: Vector3, at: Vector3, mount: Node3D, eye: Vector3) -> LabSaucerSeat:
	var made := LabSaucerSeat.new()
	made.name = "Station"
	made.prompt = "Sit down"
	made.position = at
	made.process_priority = -1
	craft.add_child(made, true)
	Blocks.add_shape(made, "Shape", space, Vector3.ZERO)
	made.view = Marker3D.new()
	made.view.position = eye
	mount.add_child(made.view)
	return made


func _turn(by: Vector2) -> void:
	if player != null and not by.is_zero_approx():
		turned.emit(by)
