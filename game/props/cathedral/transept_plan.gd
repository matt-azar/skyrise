class_name CathedralTranseptPlan
extends Prop
## A framed drawing of how the cathedral was moved. Step up to it to read the pencil notes.

const SIZE := Vector2(0.62, 0.8)

@export var number := 1
@export var title := ""


func _ready() -> void:
	part(CathedralTransept.sheet(SIZE, CathedralTransept.picture("plan_%d" % number, 0.1, 0.8)), Vector3(0, 0, 0.022))
	var look := station("Look at the drawing: " + title, "[W] [S]  Look up and down      [Esc]  Step away", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 0.72), Vector3.ZERO)
	look.field_of_view = 68.0
	var eye := [Vector3(0, 0, 0.72)]
	look.began.connect(func() -> void:
		eye[0] = Vector3(0, 0, 0.72))
	look.pressed.connect(func(event: InputEvent) -> void:
		var move := Vector2.ZERO
		if event is InputEventMouseMotion:
			move = (event as InputEventMouseMotion).screen_relative * Vector2(0.0007, -0.0007)
		elif event.is_action_pressed(&"forward", true):
			move.y = 0.06
		elif event.is_action_pressed(&"back", true):
			move.y = -0.06
		elif event.is_action_pressed(&"fire"):
			eye[0].z = 0.36 if eye[0].z > 0.5 else 0.72
		eye[0] = Vector3(clampf(eye[0].x + move.x, -0.2, 0.2), clampf(eye[0].y + move.y, -0.3, 0.3), eye[0].z)
		look.aim(global_transform * Transform3D(Basis.IDENTITY, eye[0])))
