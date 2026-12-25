class_name B17Lantern
extends Prop
## Bertran de Born, who holds his head by the hair "in fashion of a lantern". It gives a little light, and
## more when somebody comes near.

var _glow: OmniLight3D
var _skin: ShaderMaterial
var _near := 0.0


func _ready() -> void:
	_skin = B17Pit.of(self).stone(Color("#9a938a"), 0.0, Vector2(0.8, 0.3))
	var body := FinaleFigures.one("b17_lantern", _skin)
	add_child(body)
	_glow = lamp(Vector3(0.32, 1.05, 0.72), Color("#ffd9a0"), 0.5, 4.5)
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 1.6
	solid.shape = shape
	solid.position.y = 0.8
	add_child(solid)


func _process(delta: float) -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return
	_near = move_toward(_near, 1.0 if who.global_position.distance_to(global_position) < 4.5 else 0.0, delta * 0.6)
	_glow.light_energy = 0.5 + 1.5 * _near
