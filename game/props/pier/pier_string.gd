extends Prop
## Bulbs on a wire that sags between two hooks. The first hook is the origin.

@export var to := Vector3(4, 0, 0)
@export var sag := 0.35
@export var gap := 0.32
@export var color := Color("ffbe6e")


func _ready() -> void:
	var path: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		path.append(to * t + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	tube(path, 0.006, "#1d1a18 r0.8")
	var hung := PackedVector3Array()
	for point: Vector3 in path:
		hung.append(point + Vector3.DOWN * 0.035)
	PierBulbs.along(self, hung, gap, color, 0.0, 0.028)
