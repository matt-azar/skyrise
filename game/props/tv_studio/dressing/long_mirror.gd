extends Prop
## A full-length mirror. It shows the room behind whoever stands here, and only that.


func _ready() -> void:
	var glass := TvMirror.make(Vector2(0.68, 1.72))
	glass.position = Vector3(0, 1.05, 0.035)
	add_child(glass)
