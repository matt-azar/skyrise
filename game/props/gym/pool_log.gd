extends Prop
## The pool log on its stand. Once somebody has swum the sixty-fourth length, the
## next visit finds it written up.


func _ready() -> void:
	var pages := Document.new()
	pages.name = "Log"
	pages.text = "gym_pool/log_64" if Facts.has(GymPoolIvy.FACT) else "gym_pool/log"
	pages.position = Vector3(0, 1.062, 0.0)
	pages.rotation_degrees.x = 22.0
	add_child(pages)
