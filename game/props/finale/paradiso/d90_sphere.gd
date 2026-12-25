class_name D90Sphere
extends Prop
## An armillary sphere on a foot. It turns with the clock, and also by hand.

const TILT := deg_to_rad(24.0)

var _rings: MeshInstance3D
var _push := 0.0


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("sphere_foot", paint, Vector3.ZERO, self)
	var axis := pivot(Vector3(0, 3.72, 0))
	axis.rotation.z = TILT
	_rings = hall.put("sphere", paint, Vector3.ZERO, axis)
	_rings.rotation.y = position.x
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.95
	shape.height = 2.6
	solid.shape = shape
	solid.position.y = 1.3
	add_child(solid)
	handle("Turn the sphere", Vector3(2.2, 2.6, 2.2), Vector3(0, 2.2, 0), func(_player: Player) -> void:
		_push = 1.6
		sound("d90_ratchet", Vector3(0, 2.4, 0), -8.0))


func _process(delta: float) -> void:
	_push = maxf(_push - delta * 0.35, 0.0)
	_rings.rotation.y += (_push + D90Hall.of(self).going * 0.10) * delta
