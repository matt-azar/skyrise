extends MeshInstance3D
## One sculpted thing, for scenes that `models` in the props' data can place.

## The file it is in, under art/models.
@export var file := ""
@export var thing := ""


func _ready() -> void:
	mesh = Sculpted.mesh(file, thing)
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
