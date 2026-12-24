extends Prop
## A picture from the makers' papers, lying or standing, to look at closely.
## The origin is its middle and it faces +Z.

const LIES := -PI / 2.0 + 0.2

@export var picture := "plan_bed"
@export var size := Vector2(0.92, 0.647)
@export var what := "the plan"
@export var lying := false


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = WhiteRoomKit.picture(picture)
	var made := station("Look at " + what, "[Esc]  Step back", Vector3(size.x, size.y, 0.03), Vector3.ZERO,
			Vector3(0, 0, maxf(size.y * 0.62, size.x * 0.36) / tan(deg_to_rad(25.0))), Vector3.ZERO)
	made.field_of_view = 50.0
	part(quad, Vector3(0, 0, 0.002))
	if lying: # The station has to face whoever stands in front of the table.
		var from := made.view.transform
		rotation.x = LIES
		made.rotation.x = -LIES
		(made.get_child(0) as Node3D).rotation.x = LIES
		made.view.transform = Transform3D(Basis(Vector3.RIGHT, LIES), Vector3.ZERO) * from
