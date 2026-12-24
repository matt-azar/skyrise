class_name PhotoBoothStation
extends ActivityStation
## The stool in the photo booth. The mouse turns the sitter's head.

var booth: PhotoBooth
## Which way the head is turned, each from -1 to 1.
var pose := Vector2.ZERO
var lean := 0.0


func _init() -> void:
	super()
	prompt = "Sit for a picture"
	hint = "[E]  Take four pictures      Mouse  Turn your head      [A] [D]  Lean"


func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(1.0, 1.7, 0.34), Vector3.ZERO)
	view = Marker3D.new()
	add_child(view)
	view.global_transform = booth.global_transform * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.36, 1.2, 0))


func _begin() -> void:
	pose = Vector2.ZERO
	booth.occupied(true)


func _finish() -> void:
	booth.occupied(false)


func _station_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		pose = (pose + Vector2(motion.relative.x, -motion.relative.y) * 0.004).clamp(-Vector2.ONE, Vector2.ONE)
	elif event.is_action_pressed(&"interact"):
		booth.shoot()


func _process(delta: float) -> void:
	if player != null:
		lean = move_toward(lean, Input.get_axis(&"left", &"right"), delta * 3.0)
