extends Prop
## One carved figure, with a stone to sit on if it needs one.

@export var figure := "b10_alone"
@export var color := "#d3d8cb"
@export var seat := 0.0 ## How high the seat is, or 0.


func _ready() -> void:
	var stone := FinaleFigures.stone(Color(color), 0.65, 0.0, 0.3)
	stone.set_shader_parameter(&"rim", 0.08)
	add_child(FinaleFigures.one(figure, stone))
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 1.4
	solid.shape = shape
	solid.position.y = 0.7
	add_child(solid)
	if seat > 0.0:
		var block := part(Blocks.rounded_mesh(Vector3(0.95, seat, 0.75), 0.05, "stone"), Vector3(0, seat / 2.0, -0.12))
		block.material_override = stone
