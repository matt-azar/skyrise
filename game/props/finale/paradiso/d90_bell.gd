class_name D90Bell
extends Prop
## A bell in a gold frame. It swings when struck, and a ring of light runs from it through the hall.

var swing := 0.0

var _bell: Node3D
var _time := 0.0


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("bell_frame", paint, Vector3.ZERO, self)
	_bell = pivot(Vector3(0, 3.08, 0))
	var bell := hall.put("bell", paint, Vector3(0, -0.08, 0), _bell)
	bell.scale = Vector3.ONE * 1.35
	for side: float in [-0.85, 0.85]:
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.18
		shape.height = 2.6
		solid.shape = shape
		solid.position = Vector3(side, 1.3, 0)
		add_child(solid)
	handle("Strike the bell", Vector3(1.2, 1.4, 1.2), Vector3(0, 2.2, 0), func(_player: Player) -> void: strike())


func strike() -> void:
	swing = 0.22
	_time = 0.0
	sound("d90_bell", Vector3(0, 2.5, 0), -2.0)
	(FinaleAct.here(self) as D90Sharing).ripple(to_global(Vector3(0, 2.4, 0)))


func _process(delta: float) -> void:
	if swing <= 0.0:
		return
	_time += delta
	swing = maxf(swing - delta * 0.028, 0.0)
	_bell.rotation.x = sin(_time * 3.6) * swing
